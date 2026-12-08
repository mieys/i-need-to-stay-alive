# Pembe (karakter 16, Cam Perisi) yetenek ikonları için seçim sayfası. Kullanıcı 2026-12-05: "genel iconlar klasöründe
# yetenek ikonları için yeni ikon assetleri araştır. renk ayarı verip seçelim". Adaylar oyunda KULLANILMAYAN paket
# ikonları (out/kullanilan.json + uygula.py SON* tabloları dışı; aşağıda kontrol edilir). Her aday 3 tonda (TONLAR;
# parlaklık korunur, çizim aynı). Çıktı out/pembe/index.html + ikonlar.webp.
# Kullanım: python -I pembe_sayfa.py
import os, sys, json
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ikon_secim as K  # noqa: E402
import sayfa_hazirla as SH  # noqa: E402
import uygula as U  # noqa: E402
import renk_ayar as R  # noqa: E402

CELL = 120
KARAKTER = "Pembe · Cam Perisi"
# (no, yuva, ad, mevcut dosya, açıklama, [önerim, diğerleri...])
PEMBE = [
    (1, "Q", "Pembe Cam", "pembe_cam_duvar_icon", "3 yüklü cam duvar: iter, vurur, kırılana kadar yolu keser.",
     ["DEB-C2", "PAL-D5", "MON-F6", "CRY-B8", "CRY-A4", "DRU-D1"]),
    (2, "E", "Süper Uçuş", "pembe_ucus_icon", "6 sn uçar, %30 hız; yakındaki yaratıklara durmadan diken bıçak atar.",
     ["FAI-E3", "THI-D4", "SWO-F5", "DM1-C1", "ARC-B8", "MON-F1", "AER-F4", "THI-C4"]),
    (3, "R", "Kristal Işın", "pembe_kristal_isin_icon", "8 sn hasar almaz, göğsünden sonsuz ışın; yön tuşlarıyla yavaşça döner.",
     ["ARC-F6", "DM1-B5", "PRI-C3", "CUR-D5", "LIG-A4", "PAL-E5", "CRY-D5"]),
    (4, "P", "Pembe Zırh (pasif)", "pembe_passive_icon", "Pasif henüz yazılmadı; saydam pembe zırh fikri için.",
     ["DEB-E3", "CRY-C8", "PRI-E1", "BUF-C8", "DM1-E2", "DRU-F8", "PAL-D7"]),
]
PINK, LILAC = (240, 110, 195), (200, 110, 235)
SPREAD = 0.45  # topla: her pikselin tonu hedefe çekilir, eski ton farkının bu kadarı kalır (çok renkli ikon tek aileye iner)


def gather(im, rgb, spread=SPREAD):
    """YIQ'da tüm tonları rgb'nin tonu etrafına toplar; parlaklık (Y) ve doygunluk aynı -> çizim/ışık değişmez."""
    import numpy as np
    a = R._yiq(im)
    ang, mag = np.arctan2(a[..., 2], a[..., 1]), np.hypot(a[..., 1], a[..., 2])
    t = R.yiq_angle(rgb)
    na = t + ((ang - t + np.pi) % (2 * np.pi) - np.pi) * spread
    return R._rgb(np.stack([a[..., 0], mag * np.cos(na), mag * np.sin(na)], axis=-1))


# ton adı -> işlev (yalnız TON değişir; parlaklık ikonun kendisinden). "iki ton": yalnız baskın ton döner, ikinci renk kalır
TONLAR = [("pembe", lambda im: gather(im, PINK)), ("iki ton", lambda im: R.rotate_hue(im, PINK)),
          ("eflatun", lambda im: gather(im, LILAC))]
IDS = list("abcdefghijklmnopqrstuvwxyz")

INTRO = ("Pembe'nin 4 ikonu için Genel iconlar'dan oyunda KULLANILMAYAN adaylar. Her aday 3 tonda: pembe (bütün renkler pembeye "
         "toplandı) · iki ton (yalnız ana renk pembe, ikinci renk kalır) · eflatun. Yalnız renk tonu değişti, çizim ve ışık aynı. Soldaki küçük kare şu anki geçici ikon. Bir kare seç; başka ton ya da "
         "düzeltme istersen nota yaz.")


def used_keys():
    used = set(json.load(open(os.path.join(HERE, "out", "kullanilan.json"), encoding="utf-8")))
    for name in dir(U):
        tab = getattr(U, name)
        if name.startswith("SON") and isinstance(tab, dict):
            for v in tab.values():
                if isinstance(v, (list, tuple)) and v and isinstance(v[0], str):
                    used.add(v[0])
    return used


def main():
    flat = [k for r in PEMBE for k in r[5]]
    clash = sorted(set(flat) & used_keys())
    assert not clash, "kullanılmış ikon aday olmuş: %s" % clash
    assert len(flat) == len(set(flat)), "aynı aday iki kez"
    out = os.path.join(HERE, "out", "pembe")
    os.makedirs(out, exist_ok=True)
    icons = K.load_icons()
    rows, tinted = [], {}
    for i, (no, slot, name, cur, desc, keys) in enumerate(PEMBE):
        opts = [{"id": "mevcut", "label": "şu an", "icon": cur, "tag": "cur", "col": 0}]
        for j, k in enumerate(keys):
            base = icons[k].convert("RGB").resize((144, 144), Image.LANCZOS)
            for t, (tname, fn) in enumerate(TONLAR):
                tkey = "%s+%s" % (k, tname)
                tinted[tkey] = fn(base)
                opts.append({"id": "%s_%s" % (IDS[j], tname.replace(" ", "")), "label": "%s %s" % (IDS[j], tname), "icon": tkey,
                             "tag": "rec" if (j == 0 and t == 0) else "tint", "col": len(opts)})
        rows.append({"no": no, "row": i, "karakter": KARAKTER, "yuva": slot, "yetenek": name, "mevcut": cur,
                     "desc": desc, "opts": opts})
    cols = max(len(r["opts"]) for r in rows)
    sheet = Image.new("RGB", (cols * CELL, len(rows) * CELL), (20, 14, 9))
    for r in rows:
        y = r["row"] * CELL
        for o in r["opts"]:
            if o["tag"] == "cur":
                c = SH.current_icon(o["icon"])
                sheet.paste(c, ((CELL - c.width) // 2, y + (CELL - c.height) // 2), c)
            else:
                sheet.paste(tinted[o["icon"]].resize((CELL, CELL), Image.LANCZOS), (o["col"] * CELL, y))
    sheet.save(os.path.join(out, "ikonlar.webp"), "WEBP", quality=92, method=6)
    tpl = open(os.path.join(HERE, "sayfa_sablon.html"), encoding="utf-8").read()
    tpl = tpl.replace("<title>Yetenek İkonu Seçimi</title>", "<title>Pembe Yetenek İkonları</title>")
    tpl = tpl.replace("<h1>Yetenek İkonu Seçimi</h1>", "<h1>Pembe Yetenek İkonları</h1>")
    data = json.dumps({"cols": cols, "rows": rows, "intro": INTRO, "coll": "pembe_secim"}, ensure_ascii=False)
    open(os.path.join(out, "index.html"), "w", encoding="utf-8", newline="\n").write(tpl.replace("/*VERI*/{}", data))
    print("tamam", len(rows), "yetenek,", len(flat), "aday,", os.path.getsize(os.path.join(out, "ikonlar.webp")) // 1024, "KB")


if __name__ == "__main__":
    main()
