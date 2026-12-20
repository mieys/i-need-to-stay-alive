import numpy as np
from PIL import Image

DIR = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/tools/proto_20261216/ada_doku2/"
KAROLAR = {"a": (0, 0), "b": (32, 64), "c": (0, 96), "d": (320, 80)}
im = Image.open(DIR + "kaynak.png").convert("RGB")
for ad, (x, y) in KAROLAR.items():
    t = im.crop((x, y, x + 16, y + 16))
    t.save(DIR + "doku_%s.png" % ad)
    a = np.array(t).reshape(-1, 3)
    renk, say = np.unique(a, axis=0, return_counts=True)
    taban = renk[say.argmax()]
    print(ad, "taban_l %.4f" % (float(taban @ [0.299, 0.587, 0.114]) / 255.0))
