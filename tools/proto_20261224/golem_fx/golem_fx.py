#!/usr/bin/env python3
"""Golem darbe / Q / E efektleri, noktasiz: dolu kutle, konturlu buyuk tas, dolu kama yarik. Ince halka, kivilcim, 1-3 px kirinti yok.
Iki aile: a = toz dalgasi, b = yer iri plakalar halinde kalkar. Cikti out/<aile>_<ad>.png (yatay serit) + out/onizleme.png
Kullanim: python tools/proto_20261224/golem_fx/golem_fx.py
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261218", "shaman_donusum"))
import donusum_proto as D  # noqa: E402

OUT = os.path.join(HERE, "out")
TEXEL = 1.212
SQ = 0.5
TOZ = [(110, 90, 66), (142, 118, 86), (174, 149, 110), (203, 181, 141)]
PLAKA = [(62, 47, 34), (112, 88, 62), (124, 99, 70), (156, 128, 92)]
TOPRAK, YARIK, KOR, KOR2 = (58, 44, 32), (38, 28, 22), (190, 92, 34), (244, 172, 72)
STONES = [D.SLAB_A, D.CHEST_A, D.SLAB_B, D.CHEST_B, D.SMALL_A, D.SMALL_B]
SHEETS = {"slam": (160, 88, 80, 50, 90.0, 11, 24.0), "quake": (256, 144, 128, 76, 140.0, 14, 22.0), "land": (272, 152, 136, 80, 150.0, 14, 24.0)}


def smooth(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3 - 2 * u)


def out3(u):
    return 1 - (1 - max(0.0, min(1.0, u))) ** 3


def blur(a, k, n=2):
    for _ in range(n):
        for ax in (0, 1):
            p = np.pad(a, [(k, k) if i == ax else (0, 0) for i in (0, 1)], mode="edge")
            c = np.cumsum(np.insert(p, 0, 0, axis=ax), axis=ax)
            m = 2 * k + 1
            a = (np.take(c, range(m, c.shape[ax]), axis=ax) - np.take(c, range(0, c.shape[ax] - m), axis=ax)) / m
    return a


def components(m):
    lab, n = np.zeros(m.shape, int), 0
    for y, x in zip(*np.nonzero(m)):
        if lab[y, x]:
            continue
        n += 1
        st = [(y, x)]
        lab[y, x] = n
        while st:
            cy, cx = st.pop()
            for qy, qx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= qy < m.shape[0] and 0 <= qx < m.shape[1] and m[qy, qx] and not lab[qy, qx]:
                    lab[qy, qx] = n
                    st.append((qy, qx))
    return lab, n


def drop_small(m, least):
    lab, n = components(m)
    if n == 0:
        return m
    size = np.bincount(lab.ravel())
    size[0] = 0
    return m & (size[lab] >= least)


def over(im, mask, col, alpha):
    a = np.zeros(mask.shape + (4,), np.uint8)
    a[mask] = tuple(col) + (int(round(alpha * 255)),)
    im.alpha_composite(Image.fromarray(a, "RGBA"))


def dust(im, puffs, alpha):
    """Butun topaklar TEK kutle: isik kutlenin tamamindan, 4 duz ton, kucuk leke yok."""
    if alpha <= 0:
        return
    w, h = im.size
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    H = np.zeros((h, w))
    for x, y, r in puffs:
        if r < 1.5:
            continue
        H = np.maximum(H, np.sqrt(np.clip(r * r - (xx - x) ** 2 - ((yy - y) / 0.82) ** 2, 0, None)))
    m = drop_small(H > 0, 40)
    if not m.any():
        return
    S = 0.8 * blur(H, 1, 1) + 0.8 * blur(H, 4, 2)
    gy, gx = np.gradient(S)
    L = 0.62 * gy + 0.3 * gx
    lev = np.digitize(L, (-0.42, 0.02, 0.46))
    lev = np.digitize(blur(lev.astype(float), 1, 1), (0.5, 1.5, 2.5))
    img = np.zeros((h, w, 4), np.uint8)
    for k in range(1, 4):
        up = lev >= k
        up = drop_small(up & m, 14)
        up = ~drop_small(~up & m, 14) & m
        lev = np.where(up, np.maximum(lev, k), np.minimum(lev, k - 1))
    img[..., :3] = np.array(TOZ)[lev]
    img[..., 3] = np.where(m, int(round(alpha * 255)), 0)
    im.alpha_composite(Image.fromarray(img, "RGBA"))


def dent(im, cx, cy, r, alpha, seed):
    rnd = random.Random(seed)
    w = [rnd.uniform(0.86, 1.12) for _ in range(9)]
    pts = [(cx + math.cos(k * 2 * math.pi / 9) * r * w[k], cy + math.sin(k * 2 * math.pi / 9) * r * w[k] * SQ) for k in range(9)]
    poly(im, pts, TOPRAK, alpha)


def poly(im, pts, col, alpha):
    if alpha <= 0:
        return
    m = Image.new("1", im.size)
    ImageDraw.Draw(m).polygon(pts, fill=1)
    over(im, np.asarray(m), col, alpha)


def wedges(seed, n, lo, hi):
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        a = (i + 0.5) * 2 * math.pi / n + rnd.uniform(-0.16, 0.16)
        L = rnd.uniform(lo, hi)
        k = [rnd.uniform(-0.16, 0.16) for _ in range(4)]
        out.append((a, L, k))
    return out


def fissures(im, cx, cy, ws, grow, wid, alpha, heat):
    """Dipte genis, uca dogru incelen DOLU yarik; hepsi tek maske (ust uste binen yer koyulasmaz)."""
    def mask(scale, reach):
        m = Image.new("1", im.size)
        d = ImageDraw.Draw(m)
        for a, L, ks in ws:
            left, right = [], []
            for j in range(5):
                u = j / 4
                aa = a + (ks[j - 1] if j else 0)
                rr = L * grow * reach * u
                x, y = cx + math.cos(aa) * rr, cy + math.sin(aa) * rr * SQ
                ww = max(0.0, wid * scale * (1 - u) ** 0.8)
                nx, ny = -math.sin(a), math.cos(a)
                left.append((x + nx * ww, y + ny * ww * 0.7))
                right.append((x - nx * ww, y - ny * ww * 0.7))
            d.polygon(left + right[::-1], fill=1)
        return drop_small(np.asarray(m), 12)
    over(im, mask(1.0, 1.0), YARIK, alpha)
    if heat > 0:
        over(im, mask(0.55, 0.72), KOR, alpha * heat)
        over(im, mask(0.26, 0.48), KOR2, alpha * heat)


def stone(im, k, x, y, ground):
    """Konturlu buyuk tas; yer cizgisinin altinda kalan kismi gorunmez (topraga gomulur)."""
    s = STONES[k % len(STONES)]
    x, y = int(round(x - s.width / 2)), int(round(y - s.height))
    vis = min(s.height, int(round(ground)) - y)
    if vis >= 6 and x > 0 and y > 0 and x + s.width < im.width:
        im.alpha_composite(s.crop((0, 0, s.width, vis)), (x, y))


def ring_puffs(cx, cy, r, size, u, rnd_seed, start, lift=0.0):
    """Kabaran toz cephesi: iri / ufak topaklar ic ice; dagilirken komsular birlikte kuculur, birkac obek kalir."""
    rnd = random.Random(rnd_seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    n = max(9, int(2 * math.pi * r * 1.15 / size))
    out = []
    for k in range(n):
        a = 2 * math.pi * (k + rnd.uniform(-0.3, 0.3)) / n
        lob = 0.5 + 0.3 * math.sin(3 * a + ph[0]) + 0.2 * math.sin(4 * a + ph[1])
        big = rnd.uniform(0.78, 1.25)
        s = size * big * (1 - 0.3 * smooth((u - start - 0.22 * lob) / (0.95 - start)))
        rr = max(0.0, r - s * 0.95 - rnd.uniform(0, 0.35) * size)
        out.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * SQ - s * 0.42 - lift, s))
    return sorted(out, key=lambda p: p[1])


def skirt(im, cx, cy, r0, r1, alpha, seed):
    """Cephenin arkasinda yere yayilan ince toz: tek duz ton, dalgali kenar."""
    if alpha <= 0 or r1 <= 3:
        return
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(4)]
    yy, xx = np.mgrid[0:im.height, 0:im.width].astype(float)
    dx, dy = xx - cx, (yy - cy) / SQ
    d, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    w1 = 1 + 0.05 * np.sin(5 * a + ph[0]) + 0.04 * np.sin(8 * a + ph[1])
    w0 = 1 + 0.12 * np.sin(4 * a + ph[2]) + 0.08 * np.sin(7 * a + ph[3])
    over(im, (d <= r1 * w1) & (d >= r0 * w0), TOZ[1], alpha)


def plates(seed, n, R):
    """Yer dairesi iri duzensiz plakalara bolunur (Voronoi, yer duzleminde)."""
    rnd = random.Random(seed)
    pts = [(0.0, 0.0)]
    inner = max(4, n // 3)
    for k in range(inner):
        a = (k + rnd.uniform(-0.2, 0.2)) * 2 * math.pi / inner
        pts.append((math.cos(a) * R * 0.42, math.sin(a) * R * 0.42))
    outer = n - inner
    for k in range(outer):
        a = (k + 0.5 + rnd.uniform(-0.22, 0.22)) * 2 * math.pi / outer
        q = rnd.uniform(0.76, 0.86)
        pts.append((math.cos(a) * R * q, math.sin(a) * R * q))
    return pts


def heave(im, cx, cy, R, pts, u, back, hmax, heat):
    h, w = im.height, im.width
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    dx, dy = xx - cx, (yy - cy) / SQ
    ds = np.stack([np.hypot(dx - px, dy - py) for px, py in pts])
    own = ds.argmin(0)
    two = np.sort(ds, axis=0)
    gap = two[1] - two[0]
    a = np.arctan2(dy, dx)
    ins = np.hypot(dx, dy) <= R * (0.95 + 0.05 * np.sin(5 * a + 1) + 0.03 * np.sin(9 * a))
    info = []
    for k, (px, py) in enumerate(pts):
        q = math.hypot(px, py) / R
        t0 = 0.3 * (1 - q) if back else 0.3 * q
        v = (u - t0) / 0.3
        lift = hmax * (1 - 0.35 * q) * math.sin(math.pi * max(0.0, min(1.0, v)))
        al = 0.0 if v <= 0 else fade(u, 0.56 + 0.1 * (1 - q), 0.98, 0.95)
        info.append((py, k, lift, al))
    for lv in sorted({c[3] for c in info if c[3] > 0}):
        ks = [c[1] for c in info if c[3] == lv]
        cell_m = ins & np.isin(own, ks)
        over(im, cell_m, YARIK, lv * 0.85)
        if heat > 0:
            over(im, cell_m & (gap < 2.6) & (np.hypot(dx, dy) < R * 0.8), KOR, lv * heat)
    for _py, k, lift, al in sorted(info):
        if al <= 0:
            continue
        top = drop_small(ins & (own == k) & (gap > 3.4), 20)
        if not top.any():
            continue
        L = int(round(lift))
        shift = lambda m, d: np.vstack([m[d:], np.zeros((d, w), bool)]) if d else m
        T = shift(top, L)
        wall = np.zeros_like(top)
        for d in range(0, L + 1):
            wall |= shift(top, d)
        wall &= ~T
        over(im, wall, PLAKA[0], al)
        over(im, T, PLAKA[1 + (k * 7 % 3 == 0)], al)
        rim = T & ~np.vstack([np.zeros((2, w), bool), T[:-2]])
        over(im, rim, PLAKA[3], al)


def mound(cx, cy, size, seed):
    rnd = random.Random(seed)
    return [(cx + math.cos(k * 1.05) * size * 0.95 * (k > 0), cy + math.sin(k * 1.05) * size * 0.4 * (k > 0) - size * 0.3,
             size * (0.72 if k else 0.95) * rnd.uniform(0.9, 1.1)) for k in range(7)]


def thrown(rnd, n, R, lo, hi, hmin, hmax):
    return [((k + rnd.uniform(0.2, 0.8)) * 2 * math.pi / n, rnd.uniform(lo, hi) * R, rnd.uniform(hmin, hmax), rnd.randrange(6), rnd.uniform(0.44, 0.6)) for k in range(n)]


def fly(im, cx, cy, list_, u):
    for a, dist, h, k, land in sorted(list_, key=lambda c: math.sin(c[0])):
        v = u / land
        q = min(1.0, v)
        gx, gy = cx + math.cos(a) * dist * (0.25 + 0.75 * q), cy + math.sin(a) * dist * (0.25 + 0.75 * q) * SQ
        sink = 0 if v < 1.08 else 13 * smooth((v - 1.08) / 0.62)
        stone(im, k, gx, gy - 4 * h * q * (1 - q) + sink, gy + 1 if v >= 1 else 9999)


def fade(u, a, b, top=1.0):
    return round(top * (1 - smooth((u - a) / (b - a))) * 5) / 5


CFG = {"slam": (5, 3, 8.5, 3.2), "quake": (8, 5, 13.0, 5.0), "land": (6, 4, 12.0, 4.0)}


def frame(fam, name, i):
    W, H, cx, cy, Rw, n, _fps = SHEETS[name]
    nw, ns, size, wid = CFG[name]
    R = Rw / TEXEL
    u = (i + 0.6) / n
    im = Image.new("RGBA", (W, H))
    if fam == "b":
        heave(im, cx, cy, R * 0.97, plates(17 + len(name), {"slam": 11, "quake": 19, "land": 19}[name], R), u, name == "land",
              {"slam": 7, "quake": 13, "land": 10}[name], (1 - smooth((u - 0.4) / 0.3)) if name == "quake" else 0.0)
        return im
    rnd = random.Random(len(name) * 7 + 1)
    pull = name == "land"
    hit = u if not pull else (u - 0.3) / 0.7
    heat = {"slam": 0.0, "quake": 1.0, "land": 0.0}[name] * (1 - smooth((u - 0.35) / 0.35))
    reach = R * (0.36 if name == "slam" else 0.62 if name == "quake" else 0.4)
    al = fade(u, 0.62, 1.0)
    if hit > 0:
        dent(im, cx, cy, (R * 0.2 + 3) * out3(hit * 4), al * 0.6, 5)
        fissures(im, cx, cy, wedges(31 + nw, nw, reach * 0.75, reach), out3(hit * 3.2), wid, al, heat)
    da = fade(u, 0.42, 0.98, 0.95)
    if fam == "a":
        if pull and u < 0.42:
            v = u / 0.42
            r = R * (1 - 0.8 * v ** 1.4)
            skirt(im, cx, cy, r * 0.8, min(R, r * 1.25), 0.3, 4)
            dust(im, ring_puffs(cx, cy, r, size * (0.5 + 0.4 * v), 0.0, 3, 0.5), 0.75)
        if hit > 0:
            top = 0.62 if pull else 1.0
            r = 12 + (R * top - 12) * out3(hit * 1.05)
            skirt(im, cx, cy, r * 0.95 * smooth((hit - 0.18) / 0.6), r * 0.95, fade(u, 0.5, 0.95, 0.4), 6)
            fly(im, cx, cy, thrown(rnd, ns, R, 0.3, 0.55, 9, 20 if name != "slam" else 12), hit)
            dust(im, ring_puffs(cx, cy, r, size * (0.85 + 0.4 * hit), hit, 11, 0.3, 2 * hit), da)
            if hit < 0.42:
                dust(im, mound(cx, cy - 6 * hit, size * 1.1 * (1 - smooth((hit - 0.12) / 0.3)), 2), da)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for fam in "ab":
        for name, (W, H, _x, _y, _r, n, _f) in SHEETS.items():
            fr = [frame(fam, name, i) for i in range(n)]
            strip = Image.new("RGBA", (W * n, H))
            for i, f in enumerate(fr):
                strip.paste(f, (i * W, 0))
            strip.save(os.path.join(OUT, "%s_%s.png" % (fam, name)))
            rows.append([fr[int(q * n)] for q in (0.08, 0.25, 0.42, 0.6, 0.76, 0.9)])
    sheet = Image.new("RGBA", (272 * 6, 152 * 6), (92, 122, 62, 255))
    for y, r in enumerate(rows):
        for x, f in enumerate(r):
            sheet.alpha_composite(f, (x * 272 + (272 - f.width) // 2, y * 152 + (152 - f.height) // 2))
    sheet.save(os.path.join(OUT, "onizleme.png"))


if __name__ == "__main__":
    main()
