import sys
import numpy as np
from PIL import Image

KOK = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/"
DIR = KOK + "tools/proto_20261209/ada_doku/"
N = 4
TUT = float(sys.argv[1]) if len(sys.argv) > 1 else 0.55
TON = {
    0: (32, 110, 71),
    1: (34, 118, 76),
    2: (39, 131, 81),
    3: (45, 145, 89),
    4: (27, 96, 63),
}


def kutu(a, r):
    o = np.zeros_like(a)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            o += np.roll(np.roll(a, dy, 0), dx, 1)
    return o / (2 * r + 1) ** 2


def parcalar(m):
    H, W = m.shape
    lab = np.full(m.shape, -1, np.int64)
    out = []
    for y in range(H):
        for x in range(W):
            if not m[y, x] or lab[y, x] >= 0:
                continue
            k = len(out)
            st = [(y, x)]
            lab[y, x] = k
            px = []
            while st:
                cy, cx = st.pop()
                px.append((cy, cx))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = (cy + dy) % H, (cx + dx) % W
                    if m[ny, nx] and lab[ny, nx] < 0:
                        lab[ny, nx] = k
                        st.append((ny, nx))
            out.append(px)
    return lab, out


def adacik_sil(m, en_az):
    for deger in (True, False):
        _, ps = parcalar(m == deger)
        for p in ps:
            if len(p) < en_az:
                for y, x in p:
                    m[y, x] = not deger
    return m


def main():
    d = np.array(Image.open(KOK + "assets/map/dort_kose_cimen_doku.png").convert("RGB")).astype(np.float64)
    d = np.tile(d, (N, N, 1))
    L = d @ np.array([0.299, 0.587, 0.114])
    hp = L - kutu(L, 4)
    yaprak = adacik_sil(hp > 5.0, 6)
    lab, ps = parcalar(yaprak)
    rng = np.random.default_rng(7)
    for k, p in enumerate(ps):
        if rng.random() > TUT:
            for y, x in p:
                yaprak[y, x] = False
    isik = adacik_sil(yaprak & (hp > 10.0), 3) & yaprak
    kom = np.zeros_like(yaprak)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        kom |= np.roll(np.roll(yaprak, dy, 0), dx, 1)
    kenar = kom & ~yaprak & (hp < -1.0)
    sinif = np.ones(L.shape, np.int64)
    sinif[adacik_sil(kutu(L, 3) < 84.0, 20)] = 0
    sinif[kenar] = 4
    sinif[yaprak] = 2
    sinif[isik] = 3
    o = np.zeros(L.shape + (3,), np.uint8)
    for k, c in TON.items():
        o[sinif == k] = c
    Image.fromarray(o).save(DIR + "out/doku_piksel.png")
    Image.fromarray(o).resize((o.shape[1] * 3, o.shape[0] * 3), Image.NEAREST).save(DIR + "out/doku_piksel_3x.png")
    print({k: round(float((sinif == k).mean()), 3) for k in TON})


main()
