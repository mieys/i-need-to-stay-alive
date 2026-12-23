import os
from PIL import Image
T, P = os.environ["TEMP"], os.path.dirname(os.path.abspath(__file__))
def oku(d, f): return Image.open(f"{T}/pen_oyun_A_{d}/kare/{d}_{f:03d}.png").convert("RGB")
im, du = [], []
for d, a, b in (("sag", 2, 56), ("solust", 2, 90)):
    for f in range(a, b): im.append(oku(d, f)); du.append(30)
ref = Image.new("RGB", (im[0].width, im[0].height * 5))
for i, f in enumerate((10, 22, 36, 74, 86)): ref.paste(im[f], (0, i * im[0].height))
pal = ref.quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
o = P + "/out/2_oyunda_saydam.gif"
q[0].save(o, save_all=True, append_images=q[1:], duration=du, loop=0); print(len(im), im[0].size, os.path.getsize(o) // 1024, "KB")
