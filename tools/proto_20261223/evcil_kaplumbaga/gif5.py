import os, sys
from PIL import Image, ImageDraw, ImageFont
T, out = os.environ["TEMP"], sys.argv[1]
ad = {"N": "Normal kalkan", "M": "Kaplumbağa kalkanı", "O": "Yeşil kalkanda"}
F, G = ImageFont.truetype("arialbd.ttf", 20), ImageFont.truetype("arialbd.ttf", 16)
def kare(f, alt):
    g = []
    for k in "NMO":
        im = Image.open(f"{T}/kap_cap_{k}_sag/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        im = im.crop((w // 2 - 185, h // 2 - 130, w // 2 + 135, h // 2 + 140)); p = ImageDraw.Draw(im)
        p.text((8, 240), ad[k], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if k == "O": p.text((312, 6), alt, font=G, fill="#9fe0ff", anchor="ra", stroke_width=3, stroke_fill="black")
        if 12 <= f < 24: p.text((8, 6), "Kalkan kırıldı!", font=G, fill="#ffd27a", stroke_width=3, stroke_fill="black")
        g.append(im)
    s = Image.new("RGB", (g[0].width * 3 + 6, g[0].height))
    for i, x in enumerate(g): s.paste(x, (i * (x.width + 3), 0))
    return s
im, du = [], []
for f in range(4, 76): im.append(kare(f, "gerçek hız")); du.append(30)
for f in range(11, 62): im.append(kare(f, "yavaş")); du.append(100)
ref = Image.new("RGB", (im[0].width, im[0].height * 5))
for i, f in enumerate((4, 14, 20, 34, 44)): ref.paste(im[f], (0, i * im[0].height))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
q[0].save(out, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(out) // 1024, "KB")
im[80].save(sys.argv[2])
