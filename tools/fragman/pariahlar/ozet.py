import os, sys, json
from PIL import Image, ImageDraw
kok, dst, ids = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
W, H, N = 424, 238, 6
im = Image.new("RGB", (W * N, H * 2 * len(ids)))
for r, i in enumerate(ids):
    d = os.path.join(kok, "%02d" % int(i))
    o = json.load(open(os.path.join(d, "olay.json"), encoding="utf-8"))
    ts = []
    for s in sorted(o["olay"].values()):
        ts += [s + 0.25, s + 0.75, s + 1.3, s + 1.9]
    for j, t in enumerate(ts[:12]):
        k = min(int(t * 30), o["kare"] - 1)
        a = Image.open(os.path.join(d, "f_%04d.jpg" % k)).convert("RGB").resize((W, H), Image.LANCZOS)
        ImageDraw.Draw(a).text((5, 3), "%s  %.1f" % (i, t), fill=(255, 255, 0))
        im.paste(a, (W * (j % N), H * (r * 2 + j // N)))
im.save(dst, quality=86)
