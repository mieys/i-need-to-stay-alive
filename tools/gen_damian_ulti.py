import os
from PIL import Image

K = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(K, "assets", "characters", "vampir")
OUT = os.path.join(K, "assets", "fx", "vampir_ulti")
os.makedirs(OUT, exist_ok=True)
CW, CH = 96, 112
ORDER = [3, 2, 1, 0]
KOYU, ACIK = (150, 16, 36), (255, 84, 84)

sheet = Image.open(os.path.join(SRC, "bat_sheet.png")).convert("RGBA")
kanat = Image.new("RGBA", (CW * 4, CH))
for n, c in enumerate(ORDER):
    im = sheet.crop((c * CW, 0, (c + 1) * CW, CH))
    px = im.load()
    for y in range(CH):
        for x in range(CW):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if abs(x - 47.5) < 9:
                px[x, y] = (0, 0, 0, 0)
            elif r > 64 and r > b * 1.6:
                px[x, y] = (min(255, int(r * 1.25)), min(255, int(g * 1.1)), min(255, int(b * 1.2)), 255)
            else:
                px[x, y] = (min(255, int(r * 0.9 + 31)), int(g * 0.75), min(255, int(b * 0.9 + 13)), 255)
    kanat.paste(im, (n * CW, 0))
kanat.save(os.path.join(OUT, "kanat.png"))

dogum = Image.new("RGBA", (48, 16))
for n in range(3):
    im = Image.open(os.path.join(SRC, "mini_bat_%d.png" % (n + 1))).convert("RGBA")
    px = im.load()
    for y in range(16):
        for x in range(16):
            r, g, b, a = px[x, y]
            if a:
                t = min(1.0, (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 * 1.6)
                px[x, y] = tuple(int(KOYU[i] + (ACIK[i] - KOYU[i]) * t) for i in range(3)) + (255,)
    dogum.paste(im, (n * 16, 0))
dogum.save(os.path.join(OUT, "dogum.png"))
