"""oyun_run.ps1 karelerinden ozet: python oyun_sayfa.py <cikti.png> <kare...>"""
import os
import sys

from PIL import Image

d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "oyun")
ims = [Image.open(os.path.join(d, "k_%03d.png" % int(f))).convert("RGB") for f in sys.argv[2:]]
w, h = ims[0].size
W = Image.new("RGB", (w, h * len(ims)))
for i, im in enumerate(ims):
    W.paste(im, (0, i * h))
W.save(sys.argv[1])
print(W.size)
