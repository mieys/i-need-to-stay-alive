# PAZAR SILAH & KALKAN BOLMESI prototipleri ozeti (2026-12-02): SU AN + A-C, pazar bolgesi, 2x2.
#   out/ozet.png - her varyantin pazar bolgesi (ust raf dahil) %60
# Kullanim: python -I ozet.py   (silahhane_run.ps1 sonrasi)
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
FONT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "assets", "fonts", "m5x7.ttf"))
CELLS = [("SU_AN", "ŞU AN - silah/kalkan/eşya tek listede karışık"),
         ("A", "A - Üç Bölme (listede ayrı başlık)"),
         ("B", "B - Sekmeler"),
         ("C", "C - Silah Rafı (üstte ayrı panel)")]
CROP = (296, 0, 1624, 936)
S = 0.6
GAP = 16
LABEL_H = 40
font = ImageFont.truetype(FONT, 32)

cw, ch = int((CROP[2] - CROP[0]) * S), int((CROP[3] - CROP[1]) * S)
img = Image.new("RGB", (GAP + 2 * (cw + GAP), GAP + 2 * (LABEL_H + ch + GAP)), (20, 14, 9))
draw = ImageDraw.Draw(img)
for n, (key, label) in enumerate(CELLS):
    p = os.path.join(OUT, key + ".png")
    if not os.path.exists(p):
        continue
    x = GAP + (n % 2) * (cw + GAP)
    y = GAP + (n // 2) * (LABEL_H + ch + GAP)
    draw.text((x, y - 4), label, font=font, fill=(243, 230, 204))
    img.paste(Image.open(p).convert("RGB").crop(CROP).resize((cw, ch), Image.LANCZOS), (x, y + LABEL_H))
img.save(os.path.join(OUT, "ozet.png"))
print("ozet", img.size)
