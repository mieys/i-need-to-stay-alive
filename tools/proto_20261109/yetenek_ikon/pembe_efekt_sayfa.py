# Pembe (karakter 16) yetenek ikonları - 2. kaynak. Kullanıcı 2026-12-05: "skill ikonları için masaüstünde skill icon 1-2-3
# klasörlerinden içerik araştır. seçeceğim efektleri pixel arta dönüştürüp kullanacağız" (Genel iconlar sayfası pembe_sayfa.py
# bunun yerine geçti). Klasörler büyük ölçüde aynı dosyaları içerir: md5 ile tekilleşir (300 ikon, 256 px boyalı çizim).
# Etiket: "1-N" = skill icon 1/skill N.png, "3-N" = skill icon N.png (1 ve 3'te aynı), "2-Nb" = skill icon 2/skill N(1).png.
# Her aday 2 kare: orijinal + KABA piksel önizleme (48 px kutu ortalama, pembeye toplanmış ton, 24 renk, dither YOK, x3).
# Asıl piksel art seçimden sonra elle/araçla yapılır. Çıktı out/pembe2/index.html + ikonlar.webp. Kullanım: python -I pembe_efekt_sayfa.py
import os, sys, re, json, hashlib
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sayfa_hazirla as SH  # noqa: E402
import pembe_sayfa as P  # noqa: E402  (gather + PINK + önceki tur adayları)
import ikon_secim as K  # noqa: E402

DESK = os.path.join(os.path.expanduser("~"), "Desktop")
CELL = 144
KARAKTER = "Pembe · Cam Perisi"
PEMBE = [
    (1, "Q", "Pembe Cam", "pembe_cam_duvar_icon", "3 yüklü cam duvar: iter, vurur, kırılana kadar yolu keser.",
     ["1-13", "2-12", "3-1", "1-83", "2-52b", "2-13", "1-86", "3-6"]),
    (2, "E", "Süper Uçuş", "pembe_ucus_icon", "Dik süzülür; elleriyle 3 atışlık büyü salvoları yağdırır.",
     ["3-63", "2-23b", "3-65", "3-5", "2-84b", "3-2", "2-16", "2-54b"]),
    (3, "R", "Kristal Işın", "pembe_kristal_isin_icon", "8 sn hasar almaz, göğsünden sonsuz ışın; yön tuşlarıyla yavaşça döner.",
     ["1-31", "3-10", "2-39b", "2-72b", "1-51", "3-71", "2-24b", "3-18"]),
    (4, "P", "Pembe Zırh (pasif)", "pembe_passive_icon", "Pasif henüz yazılmadı; saydam pembe zırh fikri için.",
     ["3-69", "2-63b", "3-79", "1-77", "3-16", "2-7b", "1-46", "3-11"]),
]
IDS = list("abcdefghijklmnopqrstuvwxyz")
INTRO = ("İki tur bir arada. Küçük harfli kareler (a, b...): skill icon 1-2-3 klasörlerinden; her adayın solu orijinal çizim, "
         "sağı KABA piksel önizleme (48 px, pembe) - seçtiğin efekti piksel arta ayrıca düzgünce çevireceğiz. Büyük harfli, "
         "'önceki tur' yazanlar (A, B...): Genel iconlar'dan, 3 tonda (pembe · iki ton · eflatun). Önceki turdaki seçimlerin "
         "korundu; Q'da yeni sayfada seçtiğin kaldı.")


def load_items():
    """etiket -> dosya yolu (md5 tekil)."""
    items, seen = {}, set()
    for k, d in [(3, "skill icon 3"), (1, "skill icon 1"), (2, "skill icon 2")]:
        p = os.path.join(DESK, d)
        for f in sorted(os.listdir(p), key=lambda f: (f.startswith("skill icon"), int(re.findall(r"\d+", f)[0]), f)):
            h = hashlib.md5(open(os.path.join(p, f), "rb").read()).hexdigest()
            if h in seen:
                continue
            seen.add(h)
            n = re.findall(r"\d+", f)[0]
            lab = "3-" + n if f.startswith("skill icon") else "%d-%s%s" % (k, n, "b" if "(1)" in f else "")
            items[lab] = os.path.join(p, f)
    return items


def flat(path, size):
    im = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", im.size, (20, 14, 9, 255))
    bg.alpha_composite(im)
    return bg.convert("RGB").resize((size, size), Image.LANCZOS)


def pixel_preview(path):
    small = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", small.size, (20, 14, 9, 255))
    bg.alpha_composite(small)
    small = bg.convert("RGB").resize((48, 48), Image.BOX)
    small = P.gather(small, P.PINK, 0.5)
    small = small.quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    return small.resize((CELL, CELL), Image.NEAREST)


def main():
    items = load_items()
    keys = [k for r in PEMBE for k in r[5]]
    assert len(keys) == len(set(keys)), "aynı aday iki kez"
    miss = [k for k in keys if k not in items]
    assert not miss, "bulunamadı: %s" % miss
    out = os.path.join(HERE, "out", "pembe2")
    os.makedirs(out, exist_ok=True)
    rows, cells = [], {}
    gicons = K.load_icons()
    for i, (no, slot, name, cur, desc, ks) in enumerate(PEMBE):
        opts = [{"id": "mevcut", "label": "şu an", "icon": cur, "tag": "cur", "col": 0}]
        for j, k in enumerate(ks):
            cells[k] = flat(items[k], CELL)
            cells[k + "+px"] = pixel_preview(items[k])
            opts.append({"id": IDS[j], "label": "%s · %s" % (IDS[j], k), "icon": k, "tag": "rec" if j == 0 else "", "col": len(opts)})
            opts.append({"id": IDS[j] + "_px", "label": IDS[j] + " piksel", "icon": k + "+px", "tag": "tint", "col": len(opts)})
        ## önceki tur (Genel iconlar, pembe_sayfa.py): kullanıcı "bundan önceki öneriler eksik" -> aynı kartta, BÜYÜK harf + "önceki
        ## tur"; kimlik "g" önekli (pembe_sayfa.py'deki a_pembe -> ga_pembe; db'deki eski seçimler bu kimliklerle taşındı)
        old = next(r for r in P.PEMBE if r[0] == no)
        for j, k in enumerate(old[5]):
            base = gicons[k].convert("RGB").resize((144, 144), Image.LANCZOS)
            for tname, fn in P.TONLAR:
                key = "%s+%s" % (k, tname)
                cells[key] = fn(base).resize((CELL, CELL), Image.LANCZOS)
                opts.append({"id": "g%s_%s" % (IDS[j], tname.replace(" ", "")), "label": "%s %s" % (IDS[j].upper(), tname),
                             "icon": key, "tag": "old", "col": len(opts)})
        rows.append({"no": no, "row": i, "karakter": KARAKTER, "yuva": slot, "yetenek": name, "mevcut": cur, "desc": desc,
                     "opts": opts})
    cols = max(len(r["opts"]) for r in rows)
    sheet = Image.new("RGB", (cols * CELL, len(rows) * CELL), (20, 14, 9))
    for r in rows:
        y = r["row"] * CELL
        for o in r["opts"]:
            if o["tag"] == "cur":
                c = SH.current_icon(o["icon"])
                sheet.paste(c, ((CELL - c.width) // 2, y + (CELL - c.height) // 2), c)
            else:
                sheet.paste(cells[o["icon"]], (o["col"] * CELL, y))
    sheet.save(os.path.join(out, "ikonlar.webp"), "WEBP", quality=92, method=6)
    tpl = open(os.path.join(HERE, "sayfa_sablon.html"), encoding="utf-8").read()
    tpl = tpl.replace("<title>Yetenek İkonu Seçimi</title>", "<title>Pembe Yetenek İkonları</title>")
    tpl = tpl.replace("<h1>Yetenek İkonu Seçimi</h1>", "<h1>Pembe Yetenek İkonları</h1>")
    data = json.dumps({"cols": cols, "rows": rows, "intro": INTRO, "coll": "pembe_secim2"}, ensure_ascii=False)
    open(os.path.join(out, "index.html"), "w", encoding="utf-8", newline="\n").write(tpl.replace("/*VERI*/{}", data))
    print("tamam", len(rows), "yetenek,", len(keys), "aday,", os.path.getsize(os.path.join(out, "ikonlar.webp")) // 1024, "KB")


if __name__ == "__main__":
    main()
