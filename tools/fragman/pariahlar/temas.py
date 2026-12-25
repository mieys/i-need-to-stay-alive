import json, os, sys
from PIL import Image, ImageDraw
src, dst = sys.argv[1], sys.argv[2]
adim = int(sys.argv[3]) if len(sys.argv) > 3 else 15
ks = sorted(f for f in os.listdir(src) if f.startswith("f_"))[::adim]
W, H = 640, 360
n = 4
im = Image.new("RGB", (W * n, H * ((len(ks) + n - 1) // n)))
for i, f in enumerate(ks):
    a = Image.open(os.path.join(src, f)).convert("RGB").resize((W, H), Image.LANCZOS)
    ImageDraw.Draw(a).text((6, 4), "%.1f" % (int(f[2:6]) / 30), fill=(255, 255, 0))
    im.paste(a, (W * (i % n), H * (i // n)))
im.save(dst, quality=85)
