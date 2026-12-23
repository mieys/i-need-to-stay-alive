import os, sys
from PIL import Image
K = os.path.join(os.environ["TEMP"], "felix_dash_kare", sys.argv[1]); d = sys.argv[2]; kinds = sys.argv[3]
fr = [1, 4, 8, 12, 15, 18, 22, 27]
box = (60, 40, 412, 270)
w, h = box[2] - box[0], box[3] - box[1]
s = Image.new("RGB", (w * 4, h * 2 * len(kinds)))
for r, k in enumerate(kinds):
    for i, f in enumerate(fr):
        s.paste(Image.open(f"{K}/{k}_{d}_{f:02d}.png").convert("RGB").crop(box), (i % 4 * w, (r * 2 + i // 4) * h))
s.save(sys.argv[4])
