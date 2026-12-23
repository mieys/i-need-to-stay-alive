import os
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__))
F = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 16)
CHARS = [(1, "Talon"), (2, "Oakley"), (3, "Matthew"), (4, "Lyra"), (5, "Felix"), (7, "Aldric"), (8, "Elara"), (9, "Flint"),
         (10, "Seraphine"), (11, "Morgana"), (12, "Ulric"), (13, "Damian"), (14, "Hadime"), (15, "Hazel"), (16, "Freya"), (17, "Bram")]
BOX = (180, 150, 460, 370)
W, H = BOX[2] - BOX[0], BOX[3] - BOX[1]
G, TH, COLS = 4, 22, 4
rows = (len(CHARS) + COLS - 1) // COLS
c = Image.new("RGB", (COLS * (W + G), rows * (H + TH + G)), (24, 18, 14))
d = ImageDraw.Draw(c)
for i, (cid, name) in enumerate(CHARS):
    x, y = (i % COLS) * (W + G), (i // COLS) * (H + TH + G)
    d.text((x + 6, y + 2), name, font=F, fill=(240, 226, 200))
    p = f"{here}/out/oyun/c{cid}_v0_3.png"
    if os.path.exists(p):
        c.paste(Image.open(p).convert("RGB").crop(BOX), (x, y + TH))
c.save(f"{here}/out/oyun_16_karakter.png")
print(c.size)
