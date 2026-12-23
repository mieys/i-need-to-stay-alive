import sys, os
from PIL import Image
o, ks, fr = sys.argv[1], sys.argv[2], [int(x) for x in sys.argv[3].split(",")]; s = None; n = 4
for y, k in enumerate(ks):
    for x, f in enumerate(fr):
        im = Image.open(f"{os.environ['TEMP']}/av_cap_{k}_sag/kare/{k}_sag_{f:03d}.png").convert("RGB"); w, h = im.size
        im = im.crop((0, 20, 472, 340))
        if s is None: W, H = im.size; r = -(-len(fr) // n); s = Image.new("RGB", (W * n, H * r * len(ks)))
        s.paste(im, (x % n * W, (y * r + x // n) * H))
s.save(o)
