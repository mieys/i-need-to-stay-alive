import glob
from PIL import Image, ImageDraw, ImageFont
fnt = ImageFont.truetype("../../../assets/fonts/m5x7.ttf", 32)
NAMES = {"a": "A  %15 büyük, pembe hale", "b": "B  %22 büyük, parlayan kanat", "c": "C  %30 büyük, altın ışık"}
seq = {k: sorted(glob.glob(f"out/f_{k}_[0-9]*.png")) for k in "abc"}
n = min(map(len, seq.values()))
ims = []
for i in range(n):
    p = [Image.open(seq[k][i]).convert("RGB") for k in "abc"]
    w, h = p[0].size
    o = Image.new("RGB", (w * 3 + 12, h + 40), (24, 20, 28))
    d = ImageDraw.Draw(o)
    for j, k in enumerate("abc"):
        o.paste(p[j], (j * (w + 6), 40))
        d.text((j * (w + 6) + 8, 3), NAMES[k], font=fnt, fill=(255, 240, 220))
    ims.append(o)
ref = Image.new("RGB", (ims[0].width, ims[0].height * 6))
for i in range(6):
    ref.paste(ims[(i + 1) * (n - 1) // 7], (0, i * ims[0].height))
pal = ref.quantize(255, dither=0)
q = [im.quantize(palette=pal, dither=0) for im in ims]
q[0].save("out/pixie_final_form.gif", save_all=True, append_images=q[1:], duration=50, loop=0)
base = Image.open(seq["a"][3]).convert("RGB")
w, h = base.size
cut = (w // 2 - 86, h // 2 - 92, w // 2 + 86, h // 2 + 88)
cw, ch = (cut[2] - cut[0]) * 2, (cut[3] - cut[1]) * 2
W = Image.new("RGB", (cw * 4 + 18, ch * 2 + 46), (24, 20, 28))
d = ImageDraw.Draw(W)
for j, (k, nm) in enumerate([("", "Şu anki Pixie"), *NAMES.items()]):
    x = j * (cw + 6)
    d.text((x + 8, 3), nm, font=fnt, fill=(255, 240, 220))
    for r_, i in enumerate((36, 70)):
        im = base if k == "" else Image.open(seq[k][i]).convert("RGB")
        if k == "" and r_:
            continue
        dy = 34 if k == "" else 0
        W.paste(im.crop((cut[0], cut[1] + dy, cut[2], cut[3] + dy)).resize((cw, ch), 0), (x, 40 + r_ * (ch + 6)))
W.save("out/pixie_final_form.png")
print(n, ims[0].size, W.size)
