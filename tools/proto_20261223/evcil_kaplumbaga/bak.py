import sys, os
from PIL import Image
o, ks = sys.argv[1], sys.argv[2]; fr = [int(x) for x in sys.argv[3].split(",")]; s = None
for y, k in enumerate(ks):
    for x, f in enumerate(fr):
        im = Image.open(f"{os.environ['TEMP']}/kap_cap_{k}_sag/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        im = im.crop((w // 2 - 160, h // 2 - 110, w // 2 + 110, h // 2 + 130))
        if s is None: W, H = im.size; n = len(fr) // 2; s = Image.new("RGB", (W * n, H * 2 * len(ks)))
        s.paste(im, (x % n * W, (y * 2 + x // n) * H))
s.save(o)
