import os, sys
from PIL import Image, ImageDraw, ImageFont
T, out = os.environ["TEMP"], sys.argv[1]
ad = {"A": "1  Altın kenar", "B": "2  Baykuş gözleri", "C": "3  İkisi birden"}
F, G = ImageFont.truetype("arialbd.ttf", 18), ImageFont.truetype("arialbd.ttf", 15)
def kare(f, alt):
    g = []
    for k in "ABC":
        im = Image.open(f"{T}/av_cap_{k}_sag/kare/{k}_sag_{f:03d}.png").convert("RGB").crop((0, 20, 472, 340)); p = ImageDraw.Draw(im)
        p.text((8, 294), ad[k], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if k == "C": p.text((464, 4), alt, font=G, fill="#9fe0ff", anchor="ra", stroke_width=3, stroke_fill="black")
        for v in (45, 61, 76, 95):
            if v <= f < v + 9: p.text((8, 4), "Kritik vuruş", font=G, fill="#ffd27a", stroke_width=3, stroke_fill="black")
        g.append(im)
    s = Image.new("RGB", (472 * 3 + 6, 320))
    for i, x in enumerate(g): s.paste(x, (i * 475, 0))
    return s
im, du = [], []
for f in range(0, 126, 2): im.append(kare(f, "gerçek hız")); du.append(70)
for f in range(18, 56, 2): im.append(kare(f, "yavaş")); du.append(200)
ref = Image.new("RGB", (im[0].width, 320 * 4))
for i, f in enumerate((6, 14, 24, 40)): ref.paste(im[f], (0, i * 320))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
q[0].save(out, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(out) // 1024, "KB")
im[20].save(sys.argv[2])
