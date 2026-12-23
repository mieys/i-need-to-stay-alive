import os, sys
from PIL import Image, ImageDraw, ImageFont
T, out = os.environ["TEMP"], sys.argv[1]
ad = {"A": "A  Kabuk Kubbe", "B": "B  Zıplayan Kabuk", "C": "C  Dönen Plakalar"}
F, G = ImageFont.truetype("arialbd.ttf", 20), ImageFont.truetype("arialbd.ttf", 16)
def kare(f, alt):
    g = []
    for k in "ABC":
        im = Image.open(f"{T}/kap_cap_{k}_sag/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        im = im.crop((w // 2 - 165, h // 2 - 125, w // 2 + 135, h // 2 + 145)); p = ImageDraw.Draw(im)
        p.text((8, 240), ad[k], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if k == "C": p.text((292, 6), alt, font=G, fill="#9fe0ff", anchor="ra", stroke_width=3, stroke_fill="black")
        if 12 <= f < 24: p.text((8, 6), "Kalkan kırıldı!", font=G, fill="#ffd27a", stroke_width=3, stroke_fill="black")
        g.append(im)
    s = Image.new("RGB", (g[0].width * 3 + 6, g[0].height))
    for i, x in enumerate(g): s.paste(x, (i * (x.width + 3), 0))
    return s
im, du = [], []
for f in range(4, 66): im.append(kare(f, "gerçek hız")); du.append(30)
for f in range(10, 54): im.append(kare(f, "yavaş")); du.append(100)
ref = Image.new("RGB", (im[0].width, im[0].height * 5))
for i, f in enumerate((4, 15, 20, 30, 38)): ref.paste(im[f], (0, i * im[0].height))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
q[0].save(out, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(out) // 1024, "KB")
im[76].save(sys.argv[2])
