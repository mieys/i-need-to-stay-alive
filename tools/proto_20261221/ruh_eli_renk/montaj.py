import os, sys
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__))
F = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 16)
CHARS = [(3, "Matthew"), (2, "Oakley"), (17, "Bram"), (16, "Freya"), (11, "Morgana"), (13, "Damian")]
COLS = sys.argv[3].split("|") if len(sys.argv) > 3 else ["ŞU AN (mavi)", "A: DOLGUN", "B: SOLUK"]
SUB = sys.argv[2] if len(sys.argv) > 2 else "kare"
BOX = (160, 130, 480, 380)
FRAME = int(sys.argv[1]) if len(sys.argv) > 1 else 3
W, H = BOX[2] - BOX[0], BOX[3] - BOX[1]
LW, TH, G = 92, 26, 4
BG = (24, 18, 14)
c = Image.new("RGB", (LW + 3 * (W + G), TH + len(CHARS) * (H + G)), BG)
d = ImageDraw.Draw(c)
for j, t in enumerate(COLS):
    d.text((LW + j * (W + G) + 8, 4), t, font=F, fill=(240, 226, 200))
for i, (cid, name) in enumerate(CHARS):
    y = TH + i * (H + G)
    d.text((8, y + H // 2 - 9), name, font=F, fill=(240, 226, 200))
    for v in range(3):
        p = f"{here}/out/{SUB}/c{cid}_v{v}_{FRAME}.png"
        if os.path.exists(p):
            c.paste(Image.open(p).convert("RGB").crop(BOX), (LW + v * (W + G), y))
c.save(f"{here}/out/karsilastirma_{SUB}.png")
print(c.size)
