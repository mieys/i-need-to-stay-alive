import sys, os
from PIL import Image
o, d = sys.argv[1], sys.argv[2]
fr = [int(x) for x in sys.argv[4].split(",")]
ks = sys.argv[3].split(",")
def yol(k, f):
    for a in sorted(os.listdir(os.environ["TEMP"])):
        if a.startswith("evcil_cap_"):
            q = os.path.join(os.environ["TEMP"], a, "kare", f"{k}_{d}_{f:03d}.png")
            if os.path.exists(q): yield os.path.getmtime(q), q
g = [[Image.open(max(yol(k, f))[1]).convert("RGB") for f in fr] for k in ks]
w, h = g[0][0].size
s = Image.new("RGB", (w * len(ks), h * len(fr)))
for i, r in enumerate(g):
    for j, im in enumerate(r): s.paste(im, (i * w, j * h))
s.save(o); print(s.size)
