import re
import sys
import numpy as np
from PIL import Image

KOK = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/"
DIR = KOK + "tools/proto_20261209/ada_doku/"
TMX = KOK + "harita/dort_kose.tmx"
T = 16
R = 12


def katman(tmx, ad):
    m = re.search(r'name="' + re.escape(ad) + r'"[^>]*>.*?<data encoding="csv">(.*?)</data>', tmx, re.S)
    return np.array([int(x) for x in m.group(1).replace("\n", "").split(",") if x], dtype=np.int64)


def kutu(a, r):
    for ax in (0, 1):
        c = np.cumsum(np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)], mode="edge"), axis=ax)
        a = (np.take(c, range(2 * r + 1, c.shape[ax]), axis=ax) - np.take(c, range(0, c.shape[ax] - 2 * r - 1), axis=ax)) / (2 * r + 1)
    return a


def mesafe(hedef, r):
    d = np.full(hedef.shape, float(r + 1))
    H, W = hedef.shape
    p = np.pad(hedef, r, constant_values=False)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            l = (dx * dx + dy * dy) ** 0.5
            if l > r:
                continue
            s = p[r + dy:r + dy + H, r + dx:r + dx + W]
            d = np.where(s & (l < d), l, d)
    return d


def main():
    tmx = open(TMX, encoding="utf8").read()
    W = int(re.search(r'<map [^>]*? width="(\d+)"', tmx).group(1))
    H = int(re.search(r'<map [^>]*? height="(\d+)"', tmx).group(1))
    cim = katman(tmx, "Zemin Çimen").reshape(H, W)
    top = katman(tmx, "Zemin Toprak").reshape(H, W)
    kiyi = katman(tmx, "Su ayrıntılar 2").reshape(H, W)
    plato = katman(tmx, "Orman parçaları 2").reshape(H, W)
    for ad in ("Su altı", "Su", "Su ayrıntılar 3"):
        kiyi = kiyi + katman(tmx, ad).reshape(H, W)
    set_ = np.array(Image.open(KOK + "harita/orman tileset/PNG/Ground_grass.png").convert("RGBA"))
    cols = set_.shape[1] // T
    ham = np.zeros((H * T, W * T, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            g = cim[y, x] & 0x0FFFFFFF
            if 0 < g < 438:
                i = g - 1
                ham[y * T:(y + 1) * T, x * T:(x + 1) * T] = set_[(i // cols) * T:(i // cols + 1) * T, (i % cols) * T:(i % cols + 1) * T]
    a = ham[..., 3] > 0
    gorunur_toprak = np.kron(((top > 0) & (kiyi == 0) & (plato == 0)).astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    toprak = gorunur_toprak & ~a
    alan = np.kron(((cim > 0) | ((top > 0) & (kiyi == 0) & (plato == 0))).astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    f = kutu((~toprak).astype(np.float64), 3)
    ic = f >= 0.5
    sdf = np.where(ic, mesafe(~ic, R), -mesafe(ic, R))
    gy, gx = np.gradient(kutu(f, 2))

    doku = np.array(Image.open(DIR + "doku.png").convert("RGB")).astype(np.float64)
    ken = np.array(Image.open(DIR + "kenar.png").convert("RGBA")).astype(np.float64)
    yy, xx = np.mgrid[0:H * T, 0:W * T]
    renk = doku[yy % 64, xx % 64]
    SINIR = 8
    r = np.clip(np.round(SINIR - sdf), 0, 15).astype(int)
    boy = 40
    yatay = np.abs(gy) >= np.abs(gx)
    ust = yatay & (gy < 0)
    alt = yatay & (gy >= 0)
    sol = ~yatay & (gx < 0)
    sag = ~yatay & (gx >= 0)
    ux = 12 + xx % boy
    uy = 12 + yy % boy
    fy = np.where(ust, r, np.where(alt, 63 - r, uy))
    fx = np.where(sol, r, np.where(sag, 63 - r, ux))
    k = ken[fy, fx]
    ka = k[..., 3] / 255.0
    golge = (k[..., :3].max(-1) < 20) & (ka > 0)
    ka = np.where(sdf > SINIR, 1.0, np.where(sdf < -SINIR, 0.0, ka))
    golge &= (sdf <= SINIR) & (sdf >= -SINIR)
    alan &= mesafe(a, 10) <= 9
    ka = np.where(alan, ka, 0.0)
    golge &= alan
    b_doku = np.array(Image.open(DIR + "out/doku_piksel.png").convert("RGB")).astype(np.float64)
    S = b_doku.shape[0]
    tam = ka >= 0.5
    golge_k = golge & ~tam & (ka > 0.12) & (sdf > -6)
    rgb = np.where(golge_k[..., None], 0.0, b_doku[yy % S, xx % S])
    alfa = np.where(tam & ~golge_k, 255.0, np.where(golge_k, 72.0, 0.0))
    Image.fromarray(np.dstack([rgb, alfa]).round().astype(np.uint8)).save(DIR + "out/zemin_piksel.png")
    print("tamam", W * T, H * T, "toprak px", int(toprak.sum()), "kenar px", int(((sdf > -SINIR) & (sdf < SINIR) & alan).sum()))


main()
