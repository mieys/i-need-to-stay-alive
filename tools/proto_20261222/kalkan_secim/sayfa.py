import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = "C:/Users/perva/Desktop/I need to stay alive/Genel iconlar/kalkan/Transperent"
f = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 20)
COLS, CW, CH = 8, 144, 164
sh = Image.new("RGB", (COLS * CW, 6 * CH), (34, 37, 40))
d = ImageDraw.Draw(sh)
for n in range(1, 49):
    x, y = ((n - 1) % COLS) * CW, ((n - 1) // COLS) * CH
    d.rectangle((x + 4, y + 4, x + CW - 5, y + CH - 5), fill=(62, 82, 55), outline=(255, 210, 80) if n == 3 else None, width=4)
    im = Image.open(f"{SRC}/Icon{n}.png").convert("RGBA").resize((128, 128), Image.NEAREST)
    sh.paste(im, (x + 8, y + 30), im)
    d.text((x + 12, y + 6), f"{n}" + (" şu an" if n == 3 else ""), font=f, fill=(255, 245, 215))
sh.save(os.path.join(HERE, "sayfa.png"))
