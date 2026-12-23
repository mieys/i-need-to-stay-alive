import os, sys
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__))
F = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 18)
CHARS = [(3, "Matthew"), (17, "Bram"), (16, "Freya"), (11, "Morgana")]
COLS = ["ŞU AN", "ORTA (~%85)", "KÜÇÜK (~%75)"]
BOX = (200, 165, 440, 345)
Z = 2
FRAME = int(sys.argv[1]) if len(sys.argv) > 1 else 3
W, H = (BOX[2] - BOX[0]) * Z, (BOX[3] - BOX[1]) * Z
LW, TH, G = 100, 28, 4
c = Image.new("RGB", (LW + 3 * (W + G), TH + len(CHARS) * (H + G)), (24, 18, 14))
d = ImageDraw.Draw(c)
for j, t in enumerate(COLS):
    d.text((LW + j * (W + G) + 8, 4), t, font=F, fill=(240, 226, 200))
for i, (cid, name) in enumerate(CHARS):
    y = TH + i * (H + G)
    d.text((8, y + H // 2 - 10), name, font=F, fill=(240, 226, 200))
    for v in range(3):
        p = f"{here}/out/boy/c{cid}_v{v}_{FRAME}.png"
        if os.path.exists(p):
            im = Image.open(p).convert("RGB").crop(BOX)
            c.paste(im.resize((im.width * Z, im.height * Z), 0), (LW + v * (W + G), y))
c.save(f"{here}/out/boy_karsilastirma.png")
print(c.size)
