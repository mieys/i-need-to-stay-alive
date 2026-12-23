import sys, os
from PIL import Image, ImageDraw, ImageFont
T, D = os.environ["TEMP"], os.path.dirname(os.path.abspath(__file__))
ad = {"A": "A  Soğuk Duman", "B": "B  Kar Dalgası", "C": "C  Kuzey Işığı"}
F = ImageFont.truetype("arialbd.ttf", 24)
ks, ds, out = sys.argv[1].split(","), sys.argv[2].split(","), sys.argv[3]
def tablo(d, f, alt):
    g = []
    for k in ks:
        q = [os.path.join(T, a, "kare", f"{k}_{d}_{f:03d}.png") for a in os.listdir(T) if a.startswith("evcil_cap_")]
        im = Image.open(max((x for x in q if os.path.exists(x)), key=os.path.getmtime)).convert("RGB"); p = ImageDraw.Draw(im)
        p.text((10, im.height - 36), ad[k], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if k == ks[0]: p.text((im.width - 10, 8), alt, font=F, fill="#9fe0ff", anchor="ra", stroke_width=3, stroke_fill="black")
        g.append(im)
    s = Image.new("RGB", (g[0].width, sum(x.height + 3 for x in g) - 3))
    y = 0
    for x in g: s.paste(x, (0, y)); y += x.height + 3
    return s
im, du = [], []
for d in ds:
    for f in range(0, 66, 1): im.append(tablo(d, f, "gerçek hız")); du.append(30)
    for f in range(4, 60, 1): im.append(tablo(d, f, "yavaş")); du.append(90)
ref = Image.new("RGB", (im[0].width, im[0].height * 4))
for i, f in enumerate((12, 22, 34, 44)): ref.paste(im[f], (0, i * im[0].height))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
q[0].save(out, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(out) // 1024, "KB")
