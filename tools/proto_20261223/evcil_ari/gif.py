import os, sys
from PIL import Image, ImageDraw, ImageFont
T, P = os.environ["TEMP"], os.path.dirname(os.path.abspath(__file__))
AD = {"A": "A  Bal damlası", "B": "B  Bal kurdelesi", "C": "C  Bal peteği"}
F, G = ImageFont.truetype("arialbd.ttf", 20), ImageFont.truetype("arialbd.ttf", 16)
def kare(f, alt, kar):
    g = []
    for k in "ABC":
        im = Image.open(f"{T}/ari_cap_{k}_sag_{kar}/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        im = im.crop((w // 2 - 105, h // 2 - 80, w // 2 + 95, h // 2 + 100)).resize((400, 360), 0); p = ImageDraw.Draw(im)
        p.text((8, 330), AD[k], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if k == "C": p.text((392, 6), alt, font=G, fill="#ffe08a", anchor="ra", stroke_width=3, stroke_fill="black")
        g.append(im)
    s = Image.new("RGB", (g[0].width * 3 + 8, g[0].height))
    for i, x in enumerate(g): s.paste(x, (i * (x.width + 4), 0))
    return s
im, du = [], []
for f in range(4, 110): im.append(kare(f, "gerçek hız", 5)); du.append(30)
for f in range(110, 142, 2): im.append(kare(f, "8 saniye bitiyor", 5)); du.append(60)
for f in range(12, 72): im.append(kare(f, "yavaş", 1)); du.append(80)
ref = Image.new("RGB", (im[0].width, im[0].height * 5))
for i, f in enumerate((10, 26, 36, 80, 150)): ref.paste(im[f], (0, i * im[0].height))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
o = P + "/out/1_ari_karsilastirma.gif"
q[0].save(o, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(o) // 1024, "KB")
im[36].save(sys.argv[1])
