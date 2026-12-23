import os
from PIL import Image
T, P = os.environ["TEMP"], os.path.dirname(os.path.abspath(__file__))
def kare(f):
    s = Image.new("RGB", (804, 360))
    for i, (k, c) in enumerate((("D", 5), ("Y", 1))):
        im = Image.open(f"{T}/ari_cap_{k}_sag_{c}/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        s.paste(im.crop((w // 2 - 100, h // 2 - 80, w // 2 + 100, h // 2 + 100)).resize((400, 360), 0), (i * 404, 0))
    return s
im = [kare(f) for f in range(2, 98)]
ref = Image.new("RGB", (804, 360 * 5))
for i, f in enumerate((8, 20, 32, 44, 70)): ref.paste(im[f], (0, i * 360))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
o = P + "/out/3_oyunda.gif"
q[0].save(o, save_all=True, append_images=q[1:], duration=30, loop=0); print(len(im), os.path.getsize(o) // 1024, "KB")
im[30].save(os.environ["S"] + "/g.png")
