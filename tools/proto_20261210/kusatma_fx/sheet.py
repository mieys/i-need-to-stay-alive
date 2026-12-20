import os
import re
import sys
from collections import defaultdict

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "out", "oyun")
DST = os.path.join(HERE, "out")
PICK = int(sys.argv[1]) if len(sys.argv) > 1 else 10
COLS = 4

clips = defaultdict(list)
for f in sorted(os.listdir(SRC)):
    m = re.match(r"(.+)_(\d{3})\.png$", f)
    if m:
        clips[m.group(1)].append(os.path.join(SRC, f))

for clip, files in clips.items():
    n = min(PICK, len(files))
    idx = [round(i * (len(files) - 1) / max(n - 1, 1)) for i in range(n)]
    imgs = [Image.open(files[i]).convert("RGB") for i in idx]
    big = clip.startswith("kusatma_") and clip != "kusatma_isaret"
    scale = 0.5 if big else 1
    w = int(imgs[0].width * scale)
    h = int(imgs[0].height * scale)
    cols = 3 if big else COLS
    rows = (len(imgs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (w + 4) + 4, rows * (h + 4) + 4), (20, 20, 24))
    for k, im in enumerate(imgs):
        im = im.resize((w, h), Image.NEAREST if not big else Image.BILINEAR)
        sheet.paste(im, (4 + (k % cols) * (w + 4), 4 + (k // cols) * (h + 4)))
    out = os.path.join(DST, "sheet_%s.png" % clip)
    sheet.save(out)
    print(out, sheet.size, len(files))
