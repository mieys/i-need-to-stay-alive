# Ruh Magazasi orta liste prototipleri - ozet sayfalari (out/ozet_<sayfa>.png). Yakalamalar tam ekran (2560x1440 = kullanicinin olcegi), kirpma 1:1.
#   python -I tools/proto_20261125/ruh_liste/ozet.py
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "m5x7.ttf")
X0, X1, Y0 = 600, 1240, 96  # orta sutun (1920x1080 mantiksal)
VARS = [
    ("now", "ŞU AN (üst üste liste)"),
    ("a", "A - Yuva Izgarası"),
    ("b", "B - Fiyat Rafları"),
    ("c", "C - İki Sütun Kart"),
    ("d", "D - Koleksiyon Albümü"),
]
GAP, HEAD = 24, 70
font = ImageFont.truetype(FONT, 48)
for page in ("silah", "kar", "evcil"):
    crops = []
    for v, t in VARS:
        im = Image.open(os.path.join(OUT, "%s_%s.png" % (v, page))).convert("RGB")
        s = im.width / 1920.0
        crops.append((im.crop((int(X0 * s), int(Y0 * s), int(X1 * s), im.height)), t))
    W = sum(c.width for c, _ in crops) + GAP * (len(crops) - 1)
    H = HEAD + max(c.height for c, _ in crops)
    sheet = Image.new("RGB", (W, H), (24, 18, 14))
    d = ImageDraw.Draw(sheet)
    x = 0
    for c, t in crops:
        d.text((x + 8, 10), t, font=font, fill=(242, 196, 110))
        sheet.paste(c, (x, HEAD))
        x += c.width + GAP
    sheet.save(os.path.join(OUT, "ozet_%s.png" % page))
    print("ozet", page, sheet.size)
