"""Kaplumbaga kalkan efekti kareleri: A Kabuk Kubbe, B Ziplayan Kabuk, C Donen Plakalar. 96x96 hucre, ayak (48, 82), 30 fps. arka + on katman."""
import sys, os, math
import numpy as np
from PIL import Image
OUT = sys.argv[1]
W, FX, FY = 96, 48, 82
K = [(41, 32, 48), (84, 44, 62), (125, 70, 58), (166, 100, 62), (200, 136, 82), (236, 186, 120), (255, 236, 200)]
M = [(14, 22, 70), (36, 70, 164), (74, 136, 232), (150, 204, 255), (228, 244, 255)]
AYDIN = np.array([-0.45, 0.62, 0.64]); AYDIN /= np.linalg.norm(AYDIN)
TAU = math.tau
def ease(x): x = min(1, max(0, x)); return 1 - (1 - x) ** 3
def sm(a, b, x): x = min(1, max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x)
def yon(lon, lat): return np.array([math.cos(lat) * math.sin(lon), math.sin(lat), math.cos(lat) * math.cos(lon)])
def plaka_yonleri():
    r = math.radians
    p = [yon(0, r(a)) for a in (74, 34, 2)]
    for s in (-1, 1): p += [yon(s * r(47), r(a)) for a in (48, 16)]
    for s in (-1, 1): p += [yon(s * r(88), r(a)) for a in (32, 2)]
    p += [yon(r(l), r(-48)) for l in (-84, -56, -28, 0, 28, 56, 84)]
    return np.array(p)
PL = plaka_yonleri()
def halka_yonleri():
    r = math.radians
    p = [yon(0, r(88))]
    for i in range(8): p += [yon(r(i * 45), r(a)) for a in ((36, 2) if i % 2 == 0 else (50, 16))]
    return np.array(p + [yon(r(l), r(-48)) for l in range(0, 360, 30)])
PH = halka_yonleri()
def ince(m): return np.count_nonzero(m.any(0)) < 7 or np.count_nonzero(m) < 22 or np.count_nonzero(m) < 0.42 * np.count_nonzero(m.any(0)) * np.count_nonzero(m.any(1))
ALT = 0.24
def kabuk(rx, ry, taban, don=0.0):
    """on yuzun plaka haritasi; doner: etiket, kenar uzakligi, parlaklik (dizi: ry*2 x rx*2)"""
    h, w = int(math.ceil(ry * (1 + ALT))) + 3, int(math.ceil(rx * 2)) + 2
    y, x = np.mgrid[0:h, 0:w]
    nx = (x - w / 2 + 0.5) / rx; ny = (ry + 1 - y - 0.5) / ry
    ny = np.where(ny < 0, ny / ALT, ny)
    ic = nx * nx + ny * ny <= 1
    if taban is not None: ic &= ny > taban
    nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
    n = np.stack([nx, ny, nz], -1)
    c, s = math.cos(don), math.sin(don)
    m = np.stack([nx * c - nz * s, ny, nx * s + nz * c], -1)
    q = PL if don == 0 else PH
    d = m @ q.T
    o = np.argsort(-d, -1)
    d1 = np.arccos(np.clip(np.take_along_axis(d, o[..., :1], -1)[..., 0], -1, 1)); d2 = np.arccos(np.clip(np.take_along_axis(d, o[..., 1:2], -1)[..., 0], -1, 1))
    return ic, o[..., 0], d2 - d1, n @ AYDIN, q
def sil(ic):
    k = np.zeros_like(ic); k[1:-1, 1:-1] = ic[1:-1, 1:-1] & ~(ic[:-2, 1:-1] & ic[2:, 1:-1] & ic[1:-1, :-2] & ic[1:-1, 2:]); k[0] |= ic[0]; k[-1] |= ic[-1]; k[:, 0] |= ic[:, 0]; k[:, -1] |= ic[:, -1]
    return k
def boya(ic, et, kn, isik, q, ek_kalin=0.075):
    h, w = ic.shape
    r = np.zeros((h, w), int)
    for i in range(len(q)):
        m = ic & (et == i)
        if not m.any(): continue
        ort = isik[m].mean()
        b = 2 + (ort > 0.12) + (ort > 0.62)
        r[m] = b
        r[m & (kn > 0.20) & (isik > ort - 0.02)] = min(5, b + 1)
        r[m & (kn > 0.34) & (isik > ort + 0.04)] = min(5, b + 1 + (b > 3))
    r[ic & (kn < ek_kalin)] = 1
    r[sil(ic)] = 0
    return r
def koy(im, renk, maske, ox, oy, a=255):
    ys, xs = np.nonzero(maske)
    ys2, xs2 = ys + oy, xs + ox
    t = (ys2 >= 0) & (ys2 < W) & (xs2 >= 0) & (xs2 < W)
    im[ys2[t], xs2[t], :3] = renk[ys[t], xs[t]]; im[ys2[t], xs2[t], 3] = a if np.isscalar(a) else a[ys[t], xs[t]]
def bos(): return np.zeros((W, W, 4), np.uint8)
PAL = np.array(K, np.uint8); MAV = np.array([M[0], M[1], M[1], M[2], M[2], M[3], M[4]], np.uint8)
def tek(renk, sh): o = np.zeros(sh + (3,), np.uint8); o[:] = renk; return o
def yaz(ad, on, arka):
    for t, k in (("on", on), ("arka", arka)):
        n = len(k); s = Image.new("RGBA", (W * 8, W * -(-n // 8)))
        for i, f in enumerate(k): s.paste(Image.fromarray(f), (i % 8 * W, i // 8 * W))
        s.save(f"{OUT}/{ad}_{t}.png")
    print(ad, len(on))
def elips(im, cx, cy, rx, ry, renk, a, ic_oran=0.0, ust=None):
    y, x = np.mgrid[0:W, 0:W]
    e = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2
    m = (e <= 1) & (e > ic_oran ** 2)
    if ust is True: m &= y < cy
    if ust is False: m &= y >= cy
    im[m] = (*renk, a)

RX, RY = 26.0, 39.0
def mavi_kubbe(on, t, bas, son, rx=RX, ry=RY, dip=FY + 4):
    """kapanmis kabugun mavi kalkan izi: bas'ta tam, sonra parlak bir cizgiyle tepeden ayaga iner"""
    ic, et, kn, isik, q = kabuk(rx, ry, None)
    r = boya(ic, et, kn, isik, q); h, w = ic.shape
    a = np.full(ic.shape, 88, np.uint8); a[r <= 1] = 215
    c = MAV[np.minimum(r, 5)].copy()
    k = (t - bas) / (son - bas)
    m = ic
    if k > 0:
        y, x = np.mgrid[0:h, 0:w]
        kes = (sm(0, 1, k) * 1.02) * (h - 4)
        yer = kes / ry; en = rx * math.sqrt(max(0.02, 1 - max(0, 1 - yer) ** 2))
        egri = kes + en * ALT * np.sqrt(np.clip(1 - ((x - w / 2 + .5) / en) ** 2, 0, 1)) - 2
        m = ic & (y >= egri)
        l = m & (y < egri + 2.2); c[l] = M[4]; a[l] = 255
        l = m & (y >= egri + 2.2) & (y < egri + 4.2); c[l] = M[3]; a[l] = 215
    koy(on, c, m, FX - w // 2, dip - h, a)
# ---------- A: plakalar yerden tepeye kapanir, parlar, mavi kalkana donusup iner
def a_kare(f):
    t = f / 30.0
    on, ar = bos(), bos()
    ic, et, kn, isik, q = kabuk(RX, RY, None)
    r = boya(ic, et, kn, isik, q); h, w = ic.shape
    ox, oy = FX - w // 2, FY + 4 - h
    if t >= 0.6:
        mavi_kubbe(on, t, 0.86, 1.16)
    for i in range(len(q)):
        m = ic & (et == i)
        if not m.any(): continue
        al = 1 - np.nonzero(m)[0].mean() / h
        k = (t - (0.01 + 0.2 * al + 0.02 * (i % 2))) / 0.13
        don = 0.46 + 0.13 * al
        if k <= 0 or (t >= don and t >= 0.6): continue
        if k < 1 and ince(m): continue
        e = ease(k); uz = (1 - e) * 16
        dx, dy = int(round(q[i][0] * uz)), int(round(-q[i][1] * uz * 0.7 + (1 - e) * 4))
        g = r
        if 1 <= k < 1.55: g = np.where(g > 0, np.minimum(6, g + 1 + (g > 1)), g)
        a = 255; s0 = PAL[g]
        if t >= don:
            a = np.full(ic.shape, 88, np.uint8); a[r <= 1] = 215; s0 = MAV[np.minimum(r, 5)]
            if t < don + 0.05: a[:] = 255; s0 = MAV[np.minimum(6, r + 2)]
        koy(on, s0, m, ox + dx, oy + dy, a)
    return on, ar

# ---------- B: kaplumbaganin kabugu ziplar, karaktere kapanir, geri doner; kapandigi yerde mavi kalkan kalir
B0 = (FX - 26, FY - 2)
def b_kare(f):
    t = f / 30.0
    on, ar = bos(), bos()
    if t >= 0.54: mavi_kubbe(on, t, 0.9, 1.2)
    if t < 0.34: yk = t / 0.34; boy = ease(yk * 1.05); don = -(1 - yk) * TAU
    elif t < 0.54: yk = 1; boy = 1; don = 0.0
    else: yk = max(0, 1 - (t - 0.54) / 0.34); boy = ease(yk); don = (1 - yk) * TAU
    if yk > 0:
        hx, hy = FX, FY + 4 - RY * ALT
        x = B0[0] + (hx - B0[0]) * sm(0, 1, yk); y = B0[1] + (hy - B0[1]) * sm(0, 1, yk) - math.sin(math.pi * yk) * 22
        rx, ry = 7.5 + (RX - 7.5) * boy, 9 + (RY - 9) * boy
        otur = t - 0.34
        if 0 <= otur < 0.16:
            z = math.sin(math.pi * otur / 0.16); rx += 3 * z; ry -= 6 * z
        ic, et, kn, isik, q = kabuk(rx, ry, None, 0 if yk == 1 else don)
        g = boya(ic, et, kn, isik, q, 0.075 if boy > 0.7 else 0.05); h, w = ic.shape
        if 0 <= otur < 0.07: g = np.where(g > 0, np.minimum(6, g + 2), g)
        koy(on, PAL[g], ic, int(round(x - w / 2)), int(round(y + ry * ALT)) - h, 255)
    if 0.36 < t < 0.53:
        k2 = (t - 0.36) / 0.22; R = 26 + 12 * ease(k2); kal = 0.66 + 0.24 * k2
        for im, u in ((ar, True), (on, False)):
            t2 = bos(); elips(t2, FX, FY - 2, R, R * 0.34, K[5], 255, kal, u); mm = (t2[..., 3] > 0) & (im[..., 3] == 0); im[mm] = t2[mm]
    return on, ar

# ---------- C: alti buyuk plaka karakterin cevresinde doner, birlesip kabuga kapanir ve icine cekilir
def poligon(cx, cy, gx, gy):
    a = np.array([(-.55, -1), (.55, -1), (1, 0), (.55, 1), (-.55, 1), (-1, 0)]); return a * [gx, gy] + [cx, cy]
def doldur(im, pts, renk, a=255):
    from PIL import ImageDraw
    t = Image.new("L", (W, W)); ImageDraw.Draw(t).polygon([tuple(p) for p in pts], fill=255); m = np.array(t) > 0
    im[m] = (*renk, a); return m
def c_kare(f):
    t = f / 30.0
    on, ar = bos(), bos()
    gir = ease(t / 0.22); cik = sm(0.98, 1.24, t)
    if cik >= 1: return on, ar
    aci = 1.1 * t * TAU * (1 - 0.32 * t) + 0.3
    R = (40 - 12 * gir) * (1 - 0.85 * cik)
    mv = t > 0.8
    ps = []
    for i in range(5):
        th = aci + i * TAU / 5
        ps.append((math.sin(th), i, th))
    for z, i, th in sorted(ps):
        x = FX + math.cos(th) * R; y = FY - 15 + z * R * 0.3 + (1 - gir) * 12 - 2 * math.sin(t * 9 + i * 2) * (1 - cik)
        yuz = abs(z); gx = max(2.2, (3.0 + 7.0 * yuz)) * (0.45 + 0.55 * gir) * (1 - 0.6 * cik); gy = 9.0 * (0.45 + 0.55 * gir) * (1 - 0.6 * cik)
        im = on if z >= 0 else ar
        P5 = [M[0], M[1], M[2], M[3], M[4]] if mv else [K[0], K[2], K[3], K[4], K[5]]
        if z < 0: P5 = [P5[0], P5[0] if mv else K[1], P5[1], P5[2], P5[3]]
        cx, cy = round(x), round(y)
        doldur(im, poligon(cx, cy, gx + 1.4, gy + 1.4), P5[0])
        doldur(im, poligon(cx, cy, gx, gy), P5[1])
        if gx > 3.5:
            doldur(im, poligon(cx - 0.6, cy - 0.8, gx * 0.74, gy * 0.76), P5[2]); doldur(im, poligon(cx - 1, cy - 1.6, gx * 0.44, gy * 0.46), P5[3])
        else: doldur(im, poligon(cx - 0.5, cy - 1, gx * 0.45, gy * 0.7), P5[2])
        if 0.8 < t < 0.87: doldur(im, poligon(cx, cy, gx, gy), M[4])
    return on, ar
for ad, fn, n in (("A", a_kare, 40), ("B", b_kare, 40), ("C", c_kare, 38)):
    k = [fn(f) for f in range(n)]; yaz(ad, [x[0] for x in k], [x[1] for x in k])
