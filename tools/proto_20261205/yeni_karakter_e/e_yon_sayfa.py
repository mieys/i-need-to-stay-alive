# e_yon_capture.gd çıktısını (out/yon/<yön>_<A|B>_<kare>.png) tek sayfada birleştirir: satır = yön x (A yerinde / B hedefin tersine uçuş),
# sütun = 8 kare (fly_ döngüsü). Kullanım: python -I e_yon_sayfa.py  -> out/e_yon_sayfa.png
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "out", "yon")
DIRS = [("down", "aşağı"), ("up", "yukarı"), ("left", "sol"), ("right", "sağ")]
ROWS = [("A", "yerinde, hedef bu yönde"), ("B", "hedefin TERSİNE uçuyor")]
N, W = 8, 150

FONT = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 16)
first = Image.open(os.path.join(SRC, "down_A_0.png"))
h = round(first.height * W / first.width)
lab = 30
sheet = Image.new("RGB", (N * W, len(DIRS) * len(ROWS) * (h + lab)), (24, 18, 14))
d = ImageDraw.Draw(sheet)
y = 0
for key, tr in DIRS:
    for r, desc in ROWS:
        d.text((8, y + 6), "%s (%s) - %s" % (tr, key, desc), fill=(240, 220, 200), font=FONT)
        for i in range(N):
            im = Image.open(os.path.join(SRC, "%s_%s_%d.png" % (key, r, i))).convert("RGB").resize((W, h), Image.LANCZOS)
            sheet.paste(im, (i * W, y + lab))
        y += h + lab
sheet.save(os.path.join(HERE, "out", "e_yon_sayfa.png"))
print(sheet.size)

## yakın plan: oyuncunun çevresi (ham karede karakter ~x 307, y 440-580), 2x en yakın; her yönün A satırından 4 kare
BOX, Z, K = (227, 380, 387, 620), 2, [0, 2, 4, 6]
cw, ch = (BOX[2] - BOX[0]) * Z, (BOX[3] - BOX[1]) * Z
zoom = Image.new("RGB", (2 * len(K) * cw + 20, len(DIRS) * (ch + lab)), (24, 18, 14))
d = ImageDraw.Draw(zoom)
for j, (key, tr) in enumerate(DIRS):
    y = j * (ch + lab)
    for h, (r, desc) in enumerate(ROWS):
        x0 = h * (len(K) * cw + 20)
        d.text((x0 + 8, y + 6), "%s (%s) - %s" % (tr, key, desc), fill=(240, 220, 200), font=FONT)
        for i, k in enumerate(K):
            im = Image.open(os.path.join(SRC, "%s_%s_%d.png" % (key, r, k))).convert("RGB").crop(BOX).resize((cw, ch), Image.NEAREST)
            zoom.paste(im, (x0 + i * cw, y + lab))
zoom.save(os.path.join(HERE, "out", "e_yon_yakin.png"))
print(zoom.size)
