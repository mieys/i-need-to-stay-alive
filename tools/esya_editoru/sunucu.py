# -*- coding: utf-8 -*-
"""Efsanevi eşya düzenleyici. Çalıştır: python tools/esya_editoru/sunucu.py
Varsayılanlar scripts/items.gd'den okunur, yalnız değişenler scripts/item_tuning.gd'ye yazılır."""
import argparse
import json
import math
import os
import re
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ITEMS = os.path.join(ROOT, "scripts", "items.gd")
TUNING = os.path.join(ROOT, "scripts", "item_tuning.gd")
BALANCE = os.path.join(ROOT, "scripts", "balance_log.gd")
ICONS = os.path.join(ROOT, "assets", "items")
HEAD = "extends RefCounted\n\nconst DATA := "
# kullanıcının yazdığı yeni pasif tarifleri (oyuna girmez, koda elle işlenir)
NOTES = os.path.join(HERE, "istekler.json")

# yazısı yalnız bir statı tekrar eden pasifler: kendi eşyasından başkasına verilemez
STAT_ONLY = {"kabuk_delen", "zirh_soken_hancer", "sarsilmaz_kabuk"}

# ad: (etiket, birim, en az)
PARAMS = {
    "ruhlarin_akisi": {"speed": ("Orb başına hareket hızı", "%", 0), "time": ("Kaybolma süresi", "sn", 0.5)},
    "anka_kusunun_kalbi": {"hp": ("Can eşiği", "%", 0), "mult": ("Can yenilenme çarpanı", "kat", 1)},
    "ilidaricin_kilici": {"every": ("Kaçıncı saldırı 2 kez", ". saldırı", 1)},
    "canavarlastirma_ozutu": {"percent": ("Mevcut candan ek hasar", "%", 0), "cap": ("Elit / boss tavanı", "hasar", 0)},
    "kralin_kadehi": {"kills": ("Kaç ölümde bir", "düşman", 1), "hp": ("Kazanılan kalıcı can", "can", 1), "radius": ("Sayılan yarıçap (metinde yok)", "px", 0)},
    "zamanbukenin_eldiveni": {"cdr": ("Kalan beklemeden azaltma", "%", 0), "per_sec": ("Saniyede en çok", "kez", 0.1)},
    "isigin_muhafizi": {"time": ("Süre", "sn", 0.5), "attack_speed": ("Saldırı hızı", "%", 0), "power": ("Güç", "güç", 0)},
    "zaman_kiran": {"hp": ("Can eşiği", "can", 0), "invuln": ("Ölümsüzlük", "sn", 0), "freeze": ("Donma", "sn", 0), "cooldown": ("Bekleme süresi", "sn", 0)},
    "gunesin_iradesi": {"hp": ("Can eşiği", "%", 0), "shield_ap": ("Mana kalkanı (gücün yüzdesi)", "%", 0), "heal": ("Yenilenen can", "%", 0),
                        "time": ("Yenilenme süresi", "sn", 0.5), "cooldown": ("Bekleme süresi", "sn", 0)},
    "son_sans": {"power": ("Şans başına güç", "güç", 0)},
    "azrailin_gozu": {"ap": ("İlk vuruş ek hasarı (gücün yüzdesi)", "%", 0)},
    "sifa_feneri": {"heal_power": ("İyileştirme / kalkan gücü", "%", 0)},
    "anka_muhru": {"cooldown": ("Bekleme süresi", "sn", 0)},
    "ruzgar_yuruyen_cizmeleri": {"cap": ("Sıvışma sınırı (normali %40)", "%", 0)},
    "ahenk_bastiyonu": {"ratio": ("Azami candan mana kalkanı", "%", 0)},
    "aegisin_muhafizi": {"threshold": ("Kalkan eşiği", "%", 0), "per_sec": ("Saniyede yenilenen", "%", 0)},
    "kan_kapani": {"chance": ("İhtimal", "%", 0), "ratio": ("Kritik hasarından can", "%", 0)},
    "haydut_kralinin_taci": {"gold": ("Öldürme başına altın", "altın", 0)},
    "kralice_andrea_kitabi": {"dmg": ("Yetenek hasarı artışı", "%", 0)},
    "kor_kuresi": {"percent": ("Saniyede hasar (azami canın)", "%", 0), "radius": ("Aura yarıçapı (metinde yok)", "px", 20)},
    "soguran_hale": {"percent": ("Emilen kalkan", "%", 0), "elite": ("Boss / elitte emilen", "%", 0), "interval": ("Kaç saniyede bir", "sn", 0.5),
                     "radius": ("Aura yarıçapı (metinde yok)", "px", 20)},
    "dev_kani_muskasi": {"percent": ("Azami candan güç", "%", 0)},
    "esintinin_lutfu": {"time": ("Süre", "sn", 0.5), "dodge": ("Sıvışma", "%", 0), "speed": ("Hareket hızı", "%", 0)},
    "yuva_feneri": {"cdr": ("Kalp / ruhani bekleme azalması", "%", 0), "delay": ("Evde dirilme gecikmesi", "sn", 1)},
}

# pasif olarak çalışan gizli statlar: (etiket, yüzde mi)
HIDDEN = {
    "item_flat_hit_damage": ("Vuruş başı ek hasar", False),
    "item_damage_mult_bonus": ("Hasar çarpanı", True),
    "item_melee_mult_bonus": ("Yakın silah hasarı", True),
    "item_ranged_mult_bonus": ("Menzilli silah hasarı", True),
    "item_vitamin_regen_bonus": ("Hasar sonrası can yenilenmesi", False),
    "item_shield_delay_reduction": ("Kalkan yenilenme beklemesi azalması (sn)", False),
    "item_ap_percent": ("Güç artışı", True),
    "item_extra_lifesteal": ("Ek can emme", True),
    "item_pickup_range_percent": ("Toplama menzili artışı", True),
}


def read(path):
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()


def write(path, text):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    os.replace(tmp, path)


def gd_block(text, name):
    m = re.search(r"const %s := \{(.*?)\r?\n\}" % name, text, re.S)
    if not m:
        raise ValueError("items.gd içinde %s bulunamadı" % name)
    return json.loads("{" + re.sub(r",(\s*[}\]])", r"\1", m.group(1)).rstrip().rstrip(",") + "}")


def load_tuning():
    if not os.path.exists(TUNING):
        return {}
    text = read(TUNING).replace("\r\n", "\n")
    if not text.startswith(HEAD):
        raise ValueError("item_tuning.gd beklenen biçimde değil")
    return json.loads(text[len(HEAD):])


def load_items():
    text = read(ITEMS)
    return gd_block(text, "DEFS"), gd_block(text, "STAT_LABELS")


def own_passives(key, d):
    return [key] if "passive" in d else []


def current(key, d, tuning):
    over = tuning.get(key, {})
    vals = dict(d.get("vals", {}))
    vals.update(over.get("vals", {}))
    return {"stats": over.get("stats", d.get("stats", {})), "vals": vals,
            "passives": over.get("passives", own_passives(key, d)),
            "removed": over.get("removed", False)}


def load_notes():
    return json.loads(read(NOTES)) if os.path.exists(NOTES) else {}


def save_notes(changes):
    if not changes:
        return
    defs, _ = load_items()
    notes = load_notes()
    for key, text in changes.items():
        if key not in defs or not isinstance(text, str) or len(text) > 4000:
            raise ValueError("geçersiz pasif tarifi: %s" % key)
        if text.strip():
            notes[key] = text
        else:
            notes.pop(key, None)
    write(NOTES, json.dumps(notes, ensure_ascii=False, indent="\t") + "\n")


def payload():
    defs, labels = load_items()
    tuning = load_tuning()
    items, library = [], {}
    for key, d in defs.items():
        if "passive" in d:
            now = current(key, d, tuning)
            library[key] = {"name": d["name"], "kademe": d["kademe"], "text": d["passive"],
                            "stats": now["stats"], "vals": now["vals"], "statOnly": key in STAT_ONLY}
        if d.get("kademe") != 3:
            continue
        items.append({
            "key": key, "name": d["name"], "cost": d["cost"],
            "recipe": [{"key": k, "name": defs[k]["name"]} for k in d.get("recipe", [])],
            "base": {"stats": d.get("stats", {}), "vals": d.get("vals", {}), "passives": own_passives(key, d), "removed": False},
            "now": current(key, d, tuning),
        })
    return {"items": items, "library": library, "labels": labels, "hidden": HIDDEN, "notes": load_notes(),
            "params": {k: {n: list(v) for n, v in p.items()} for k, p in PARAMS.items()}}


def split_stats(stats):
    shown = [(k, v) for k, v in stats.items() if k not in HIDDEN]
    hidden = {k: v for k, v in stats.items() if k in HIDDEN}
    return shown, hidden


def number(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) or abs(v) > 1e6:
        raise ValueError("geçersiz sayı: %r" % (v,))
    v = round(float(v), 6)
    return int(v) if v == int(v) else v


def save(changes):
    defs, labels = load_items()
    tuning = load_tuning()
    before = json.dumps(tuning)
    for key, ch in changes.items():
        d = defs.get(key)
        if not d or d.get("kademe") != 3:
            raise ValueError("bilinmeyen efsanevi eşya: %s" % key)
        entry = {}
        stats = {}
        for name, v in ch["stats"].items():
            if name not in labels and name not in HIDDEN:
                raise ValueError("bilinmeyen stat: %s" % name)
            stats[name] = number(v)
        if split_stats(stats) != split_stats(d.get("stats", {})):
            entry["stats"] = stats
        vals = {}
        for name, v in ch["vals"].items():
            if name not in d.get("vals", {}):
                raise ValueError("bilinmeyen pasif alanı: %s.%s" % (key, name))
            v = number(v)
            label, _unit, low = PARAMS[key][name]
            if v < low:
                raise ValueError("%s - %s en az %s olmalı" % (d["name"], label, low))
            if v != d["vals"][name]:
                vals[name] = v
        if vals:
            entry["vals"] = vals
        passives = list(dict.fromkeys(ch["passives"]))
        for pid in passives:
            if "passive" not in defs.get(pid, {}) or (pid in STAT_ONLY and pid != key):
                raise ValueError("bu eşyaya verilemeyen pasif: %s" % pid)
        if passives != own_passives(key, d):
            entry["passives"] = passives
        if ch.get("removed"):
            entry["removed"] = True
        if entry:
            tuning[key] = entry
        else:
            tuning.pop(key, None)
    if json.dumps(tuning) == before:
        return None
    body = json.dumps(tuning, ensure_ascii=False, indent="\t") if tuning else "{}"
    write(TUNING, HEAD + body + "\n")
    text = read(BALANCE)
    m = re.search(r"const BALANCE_REV := (\d+)", text)
    if not m:
        return 0
    rev = int(m.group(1)) + 1
    write(BALANCE, text[:m.start(1)] + str(rev) + text[m.end(1):])
    return rev


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send(self, code, data, kind="application/json; charset=utf-8"):
        if not isinstance(data, bytes):
            data = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def local_host(self):
        return self.headers.get("Host", "").split(":")[0] in ("127.0.0.1", "localhost")

    def do_GET(self):
        path = self.path.split("?")[0]
        try:
            if not self.local_host():
                self.send(403, {"error": "yalnız bu bilgisayar"})
            elif path == "/":
                with open(os.path.join(HERE, "index.html"), "rb") as f:
                    self.send(200, f.read(), "text/html; charset=utf-8")
            elif path == "/api/veri":
                self.send(200, payload())
            elif re.fullmatch(r"/ikon/[a-z_0-9]+\.png", path) and os.path.exists(os.path.join(ICONS, path[6:])):
                with open(os.path.join(ICONS, path[6:]), "rb") as f:
                    self.send(200, f.read(), "image/png")
            else:
                self.send(404, {"error": "yok"})
        except Exception as e:
            self.send(500, {"error": str(e)})

    def do_POST(self):
        try:
            if not self.local_host() or not self.headers.get("Content-Type", "").startswith("application/json"):
                self.send(403, {"error": "reddedildi"})
                return
            if self.path != "/api/kaydet":
                self.send(404, {"error": "yok"})
                return
            body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
            save_notes(body.get("notes", {}))
            self.send(200, {"rev": save(body["changes"])})
        except Exception as e:
            self.send(400, {"error": str(e)})


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8795)
    ap.add_argument("--no-browser", action="store_true")
    args = ap.parse_args()
    server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    url = "http://127.0.0.1:%d/" % args.port
    print("Eşya düzenleyici: %s   (kapatmak için Ctrl+C)" % url)
    if not args.no_browser:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
