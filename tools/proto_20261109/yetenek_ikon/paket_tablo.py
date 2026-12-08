# Paket ön izleme tablosu: seçilen paketlerin 8x6 ikonları etiketli (A1..F8), oyunda KULLANILANLAR kırmızı çerçeveli.
# Yeni karakter ikonu ararken aday seçmek için. Kullanım: python -I paket_tablo.py CIKTI.png FAI CRY PRI ...
import os, sys, json
from PIL import Image, ImageDraw
import ikon_secim as K

HERE = os.path.dirname(os.path.abspath(__file__))
CELL, GAP, LBL = 56, 6, 14


def main():
    out, codes = sys.argv[1], sys.argv[2:]
    icons = K.load_icons()
    used = set(json.load(open(os.path.join(HERE, "out", "kullanilan.json"), encoding="utf-8")))
    pw = 8 * (CELL + GAP) + 24
    ph = 6 * (CELL + GAP + LBL) + 30
    cols = 2
    rows = (len(codes) + cols - 1) // cols
    im = Image.new("RGB", (cols * pw, rows * ph), K.BG)
    d = ImageDraw.Draw(im)
    f, fb = K.font(11), K.font(16, True)
    for i, code in enumerate(codes):
        ox, oy = (i % cols) * pw + 8, (i // cols) * ph + 4
        d.text((ox, oy), code, fill=K.GOLD, font=fb)
        for r in range(6):
            for c in range(8):
                key = "%s-%s%d" % (code, "ABCDEF"[r], c + 1)
                x, y = ox + c * (CELL + GAP), oy + 24 + r * (CELL + GAP + LBL)
                im.paste(icons[key].resize((CELL, CELL), Image.NEAREST), (x, y))
                if key in used:
                    d.rectangle((x - 2, y - 2, x + CELL + 1, y + CELL + 1), outline=(220, 40, 40), width=2)
                d.text((x + 2, y + CELL), "ABCDEF"[r] + str(c + 1), fill=K.DIM if key not in used else (220, 90, 90), font=f)
    im.save(out)


if __name__ == "__main__":
    main()
