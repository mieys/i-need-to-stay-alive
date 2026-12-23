import sys, os
from PIL import Image
o, k, kr = sys.argv[1:4]; fr = list(range(int(sys.argv[4]), int(sys.argv[5])))
n = 11; s = None
for i, f in enumerate(fr):
    im = Image.open(f"{os.environ['TEMP']}/ari_cap_{k}_sag_{kr}/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
    im = im.crop((w // 2 - 85, h // 2 - 75, w // 2 + 85, h // 2 + 90))
    if s is None: W, H = im.size; s = Image.new("RGB", (W * n, H * -(-len(fr) // n)))
    s.paste(im, (i % n * W, i // n * H))
s.save(o)
