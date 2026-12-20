import sys
import numpy as np
from PIL import Image
DIR = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/tools/proto_20261216/ada_doku2/out/"
P = sys.argv[1]
ref = None
for v in sys.argv[2:]:
    a = np.array(Image.open(DIR + "%s_%s.png" % (P, v)).convert("RGB")).astype(float)
    if ref is None:
        ref = a
    r, g, b = ref[..., 0], ref[..., 1], ref[..., 2]
    m = (g > r * 1.8) & (g > b * 1.05) & (g > 70) & (g < 135)
    m = m[1:-1, 1:-1] & m[2:, 1:-1] & m[:-2, 1:-1] & m[1:-1, 2:] & m[1:-1, :-2]
    L = a @ [0.299, 0.587, 0.114]
    d = (np.abs(L[2:, 1:-1] - L[1:-1, 1:-1]) + np.abs(L[1:-1, 2:] - L[1:-1, 1:-1])) / 2
    print(v, "kenar %.2f" % d[m].mean(), "std %.2f" % L[1:-1, 1:-1][m].std(), "px", int(m.sum()))
