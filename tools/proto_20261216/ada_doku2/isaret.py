import numpy as np
from PIL import Image

DIR = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/tools/proto_20261216/ada_doku2/"
Y = np.array([0.299, 0.587, 0.114])
for ad in "cd":
    a = np.array(Image.open(DIR + "doku_%s.png" % ad).convert("RGB")).astype(float)
    L = a @ Y
    cols, inv, cnt = np.unique(a.reshape(-1, 3), axis=0, return_inverse=True, return_counts=True)
    taban = cols[cnt.argmax()] @ Y
    isaret = (L > taban + 1).astype(np.int64)
    big = np.tile(isaret, (3, 3))
    lab = np.zeros(big.shape, np.int64)
    n = 0
    for y in range(48):
        for x in range(48):
            if big[y, x] and not lab[y, x]:
                n += 1
                st = [(y, x)]
                lab[y, x] = n
                while st:
                    cy, cx = st.pop()
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < 48 and 0 <= nx < 48 and big[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n
                            st.append((ny, nx))
    out = np.zeros((16, 16, 4), np.uint8)
    out[..., 3] = 255
    parca = set()
    for y in range(16):
        for x in range(16):
            l = lab[y + 16, x + 16]
            if not l:
                continue
            ys, xs = np.nonzero(lab == l)
            assert ys.min() > 0 and xs.min() > 0 and ys.max() < 47 and xs.max() < 47, "sonsuz parca"
            k = np.lexsort((xs, ys))[0]
            ay, ax = ys[k], xs[k]
            sx, sy = ax // 16 - 1, ay // 16 - 1
            out[y, x] = (ax % 16, ay % 16, 1 + (sx + 1) * 3 + (sy + 1), 255)
            parca.add((ax % 16, ay % 16))
    Image.fromarray(out, "RGBA").save(DIR + "isaret_%s.png" % ad)
    print(ad, "taban_l %.4f" % (taban / 255.0), "parca", len(parca), "isaretli px", int(isaret.sum()))
