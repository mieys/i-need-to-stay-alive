import glob, sys
from PIL import Image, ImageDraw, ImageFont
out, items = sys.argv[1], [a.split("=") for a in sys.argv[2:]]
fnt = ImageFont.truetype("../../../assets/fonts/m5x7.ttf", 32)
seq = [sorted(glob.glob(f"out/{k}_[0-9]*.png")) for k, _ in items]
n = min(map(len, seq)); ims = []
for i in range(n):
    p = [Image.open(s[i]).convert("RGB") for s in seq]
    w, h = p[0].size
    o = Image.new("RGB", (w * len(p) + 6 * (len(p) - 1), h + 40), (24, 20, 28))
    d = ImageDraw.Draw(o)
    for j, im in enumerate(p):
        o.paste(im, (j * (w + 6), 40)); d.text((j * (w + 6) + 10, 3), items[j][1], font=fnt, fill=(255, 240, 220))
    ims.append(o)
ref = Image.new("RGB", (ims[0].width, ims[0].height * 5))
for i in range(5): ref.paste(ims[(i + 1) * (n - 1) // 5], (0, i * ims[0].height))
pal = ref.quantize(255, dither=0)
q = [im.quantize(palette=pal, dither=0) for im in ims]
q[0].save(out, save_all=True, append_images=q[1:], duration=[30, 30, 40] * (n // 3) + [40] * (n % 3), loop=0)
print(out, n, ims[0].size)
