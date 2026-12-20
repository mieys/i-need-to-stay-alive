import sys, os, glob
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); st = int(sys.argv[1]); out = sys.argv[2]; picks = sys.argv[3].split(',')
rows = []
for m in range(3):
    r = []
    for p in picks:
        ph, n = p.split(':'); fs = sorted(glob.glob(f"{here}/out/oyunda/set{st}/s{st}_m{m}_{ph}*.png")); r.append(Image.open(fs[min(int(n), len(fs)-1)]).convert('RGB'))
    rows.append(r)
w, h = rows[0][0].size; im = Image.new('RGB', (w*len(picks), h*3))
for y, r in enumerate(rows):
    for x, i in enumerate(r): im.paste(i, (x*w, y*h))
im.save(out)
