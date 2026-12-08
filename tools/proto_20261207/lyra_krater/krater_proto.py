#!/usr/bin/env python3
"""Lyra "Ates ve Buz" finali: meteor kraterinin 4 yeni gorunum prototipi (2026-12-07). Oyuna BAGLI DEGIL.

A Kor Catlaklari / B Gomulu Meteor / C Alev Cemberi / D Soguyan Lav
1 sanat pikseli = 0,903 birim (karakter pikseli); hasar yaricapi 56 birim = RX 62 px. Benek/dither yok, duz tonlar + yumusak isik.
Her varyant: in (12 fps) / loop / out kareleri -> out/<V>.png (tek satir, kare W x H) + out/meta.json
Calistir: python tools/proto_20261207/lyra_krater/krater_proto.py [A B C D]
"""
import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
OUT = os.path.join(HERE, "out")
W, H = 152, 104
CX, CY = 76.0, 60.0
RX, RY = 62.0, 32.0
TAU = math.tau
F = [(86, 18, 20), (182, 44, 28), (236, 112, 36), (255, 186, 64), (255, 242, 178)]
DARK = (44, 14, 16)
YS, XS = np.mgrid[0:H, 0:W]
XS = XS + 0.5
YS = YS + 0.5
U = (XS - CX) / RX
V = (YS - CY) / RY
R = np.hypot(U, V)
ANG = np.arctan2(V, U)
RS = (np.abs(U) ** 2.5 + np.abs(V) ** 2.5) ** (1 / 2.5)
IN_N, OUT_N = 5, 9

_fl = np.array(Image.open(os.path.join(ROOT, "assets", "fx", "burn", "yer_alevi_sheet.png")).convert("RGBA"))
FLAME = [_fl[:, i * 24:i * 24 + 24] for i in range(10)]


class Cv:
    def __init__(self):
        self.c = np.zeros((H, W, 3))
        self.a = np.zeros((H, W))

    def over(self, col, alpha):
        alpha = np.clip(np.asarray(alpha, float), 0, 1)
        if alpha.ndim == 0:
            alpha = np.full((H, W), float(alpha))
        col = np.asarray(col, float)
        na = alpha + self.a * (1 - alpha)
        safe = np.where(na > 0, na, 1)
        self.c = (col * alpha[..., None] + self.c * (self.a * (1 - alpha))[..., None]) / safe[..., None]
        self.a = na

    def fill(self, mask, col, alpha=1.0):
        self.over(col, np.where(mask, alpha, 0.0))

    def px(self, x, y, col):
        xi, yi = int(math.floor(x)), int(math.floor(y))
        if 0 <= xi < W and 0 <= yi < H:
            self.c[yi, xi] = col
            self.a[yi, xi] = 1.0

    def stamp(self, img, x, y):
        h, w = img.shape[:2]
        x0, y0 = int(round(x)), int(round(y))
        for j in range(h):
            for i in range(w):
                if img[j, i, 3] > 0 and 0 <= y0 + j < H and 0 <= x0 + i < W:
                    self.c[y0 + j, x0 + i] = img[j, i, :3]
                    self.a[y0 + j, x0 + i] = 1.0

    def image(self, fade=1.0):
        out = np.zeros((H, W, 4), np.uint8)
        out[..., :3] = np.clip(np.round(self.c), 0, 255)
        out[..., 3] = np.clip(np.round(self.a * 255 * fade), 0, 255)
        return out


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def wob(ang, terms):
    r = 0.0
    for k, amp, ph in terms:
        r = r + amp * np.sin(k * ang + ph)
    return r


def flame(cv, x, y, frame, flip=False):
    f = FLAME[frame]
    if flip:
        f = f[:, ::-1]
    cv.stamp(f, x - 12, y - 26)


def spark(cv, x, y, k):
    cv.px(x, y, F[4] if k < 0.3 else (F[3] if k < 0.6 else (F[2] if k < 0.85 else F[1])))


# ---------------------------------------------------------------- A
def make_cracks():
    rng = random.Random(9)
    segs = []

    def line(u, v, h, steps, length, w0, zig, branch):
        st = length / steps
        for i in range(steps):
            hh = h + zig * (0.42 if i else 0.2)
            zig = -zig
            nu, nv = u + math.cos(hh) * st, v + math.sin(hh) * st
            wa, wb = w0 * (1 - i / steps), w0 * (1 - (i + 1) / steps)
            segs.append((CX + u * RX, CY + v * RY, CX + nu * RX, CY + nv * RY, math.hypot(u, v), math.hypot(nu, nv), wa, wb))
            u, v = nu, nv
            if branch and i in (1, 3):
                line(u, v, h - zig * 0.75, 3, 0.30 if i == 1 else 0.2, wb * 0.75 + 0.1, zig, False)
    n = 9
    for i in range(n):
        a = i * TAU / n + rng.uniform(-0.1, 0.1) + 0.34
        big = i % 2 == 0
        line(math.cos(a) * 0.08, math.sin(a) * 0.08, a, 6 if big else 4, rng.uniform(0.84, 0.92) if big else rng.uniform(0.5, 0.62), 2.0 if big else 1.5, 1 if i % 3 else -1, big)
    D = np.full((H, W), 99.0)
    S = np.zeros((H, W))
    for x0, y0, x1, y1, s0, s1, wa, wb in segs:
        dx, dy = x1 - x0, y1 - y0
        L = dx * dx + dy * dy + 1e-6
        t = np.clip(((XS - x0) * dx + (YS - y0) * dy) / L, 0, 1)
        d = np.hypot(XS - x0 - t * dx, YS - y0 - t * dy) - (wa + (wb - wa) * t) - 0.1
        m = d < D
        D[m] = d[m]
        S[m] = (s0 + (s1 - s0) * t)[m]
    pit = R / 0.13 + 0.12 * np.sin(3 * ANG + 1) + 0.08 * np.sin(5 * ANG)
    dp = (pit - 1) * 6.0
    m = dp < D
    D[m] = dp[m]
    S[m] = (R * 0.5)[m]
    return D, S


def var_a():
    D, S = make_cracks()
    N = 24
    spots = [(-0.42, -0.2, 0), (0.4, 0.16, 6), (0.12, -0.5, 12), (-0.2, 0.44, 17), (0.62, -0.28, 20)]
    sparks = [(random.Random(i).uniform(-0.7, 0.7), random.Random(i + 50).uniform(-0.6, 0.6), i * 3) for i in range(8)]

    def frame(t, grow, cool, fi):
        cv = Cv()
        cv.over((34, 20, 18), 0.62 * (1 - ss(0.35, 1.02, R)) * min(1, grow * 1.4))
        vis = S <= grow * 1.02
        dist = np.where(vis, D, 99.0)
        puls = 0.5 + 0.5 * np.sin(TAU * (1.4 * S - t))
        halo = np.clip(1 - np.maximum(dist, 0) / 7.5, 0, 1) ** 2 * (0.34 + 0.26 * puls) * (1 - cool) * (1.1 - 0.6 * S)
        cv.over((255, 116, 38), halo)
        cv.fill(dist <= 1.0, DARK, 0.95)
        heat = 1.02 - 0.62 * S + 0.34 * (puls - 0.5) - cool * 1.1
        core = dist <= 0
        cv.fill(core, (66, 20, 20))
        cv.fill(core & (heat > 0.06), F[1])
        cv.fill(core & (heat > 0.34), F[2])
        cv.fill(core & (heat > 0.60) & (dist <= -0.35), F[3])
        cv.fill(core & (heat > 0.82) & (dist <= -0.9), F[4])
        if fi is not None:
            for u, v, ph in sorted(spots, key=lambda q: q[1]):
                k = (fi - ph) % N
                if k < 14:
                    seq = [0, 1, 2, 3, 4, 5, 6, 3, 4, 5, 6, 7, 8, 9]
                    flame(cv, CX + u * RX, CY + v * RY, seq[k], ph % 2 == 1)
            for u, v, ph in sparks:
                k = ((fi - ph) % N) / N
                if k < 0.7:
                    spark(cv, CX + u * RX + math.sin(k * 9 + ph) * 2, CY + v * RY - k * 30, k / 0.7)
        return cv.image(1 - ss(0.45, 1.0, cool))
    return ([frame(0, (i + 1) / IN_N, 0, None) for i in range(IN_N)], [frame(i / N, 1, 0, i) for i in range(N)],
            [frame(i / N, 1, (i + 1) / OUT_N, None) for i in range(OUT_N)])


# ---------------------------------------------------------------- B
def var_b():
    N = 24
    w1 = wob(ANG, [(4, 0.016, 0.4), (7, 0.026, 4.4), (11, 0.024, 0.7), (17, 0.016, 2.2)])
    w2 = wob(ANG, [(4, 0.014, 1.4), (7, 0.02, 0.2), (12, 0.016, 2.7)])
    outer = RS / (0.98 + w1)
    crest = RS / (0.83 + w2)
    U2, V2 = (XS - CX) / RX, (YS - CY - 4.0) / RY
    R2 = (np.abs(U2) ** 2.4 + np.abs(V2) ** 2.4) ** (1 / 2.4)
    floor = R2 / (0.68 + w2 * 0.8)
    light = -(U * 0.55 + V * 0.83) / np.maximum(R, 0.01)
    rng = random.Random(8)
    chunks = [(rng.uniform(0, TAU), rng.uniform(0.84, 0.98), rng.choice((2, 2, 3))) for _ in range(10)]
    sparks = [(rng.uniform(-0.4, 0.4), rng.uniform(-0.15, 0.3), i * 2.4) for i in range(10)]
    rx, ry = 16.0, 12.5
    rk_u, rk_v = (XS - CX) / rx, (YS - (CY - 1.5)) / ry
    rk_a = np.arctan2(rk_v, rk_u)
    rk_r = np.hypot(rk_u, rk_v) / (1 + wob(rk_a, [(2, 0.06, 0.5), (3, 0.06, 2.0), (5, 0.05, 1.0)]))
    crack_lines = [[(-11, -3), (-5, -5), (-1, -1), (5, -3), (9, 1), (13, 0)], [(-1, -1), (-3, 4), (-8, 7)], [(5, -3), (7, -8), (5, -11)], [(0, 0), (3, 5), (2, 10)]]
    cd = np.full((H, W), 99.0)
    for ln in crack_lines:
        for (x0, y0), (x1, y1) in zip(ln, ln[1:]):
            x0, x1, y0, y1 = CX + x0, CX + x1, CY - 1.5 + y0, CY - 1.5 + y1
            dx, dy = x1 - x0, y1 - y0
            t = np.clip(((XS - x0) * dx + (YS - y0) * dy) / (dx * dx + dy * dy), 0, 1)
            cd = np.minimum(cd, np.hypot(XS - x0 - t * dx, YS - y0 - t * dy))

    def frame(t, grow, cool, fi):
        cv = Cv()
        br = 0.5 + 0.5 * math.sin(TAU * t)
        cv.over((34, 22, 18), 0.6 * (1 - ss(0.84, 1.14, R)) * grow)
        slope = (outer <= 1.0) & (crest > 1.0)
        cv.fill(slope, (92, 60, 44))
        cv.fill(slope & (light > 0.25), (128, 88, 60))
        cv.fill(slope & (light > 0.25) & (crest < 1.11), (164, 118, 80))
        cv.fill(slope & (light < -0.35), (66, 42, 34))
        wall = (crest <= 1.0) & (floor > 1.0)
        cv.fill(wall, (70, 32, 26))
        cv.fill(wall & (light < -0.15), (94, 46, 32))
        cv.fill(wall & (light < -0.6), (122, 66, 42))
        cv.fill(wall & (floor < 1.07) & (cool < 0.4), (140, 38, 28))
        fl = (crest <= 1.0) & (floor <= 1.0)
        wave = (0.06 * np.sin(3 * ANG + TAU * t) + 0.05 * np.sin(5 * ANG - TAU * t + 1)
                + 0.11 * np.sin(4 * ANG + 0.9) * ss(0.2, 0.6, floor) + 0.08 * np.sin(9 * ANG + 2.0) * ss(0.35, 0.8, floor))
        heat = 1.0 - floor + wave + 0.08 * br - cool * 1.2 + (1 - grow) * 0.8
        cv.fill(fl, F[0])
        cv.fill(fl & (heat > -0.12), F[1])
        cv.fill(fl & (heat > 0.24), F[2])
        cv.fill(fl & (heat > 0.46), F[3])
        for a, rr, sz in chunks:
            x, y = CX + math.cos(a) * rr * RX, CY + math.sin(a) * rr * RY
            m = np.hypot((XS - x), (YS - y) * 1.2)
            cv.fill(m <= sz + 1, (38, 24, 22))
            cv.fill(m <= sz, (104, 66, 48))
            cv.fill((m <= sz) & (XS + YS < x + y - sz * 0.5), (158, 112, 78))
        rise = 6 * (1 - grow)
        body = rk_r <= 1.0
        edge = (rk_r <= 1.14) & ~body
        cv.fill(edge, (38, 18, 18))
        lit = -(rk_u * 0.5 + rk_v * 0.87)
        cv.fill(body, (70, 38, 32))
        cv.fill(body & (lit > 0.12), (104, 60, 44))
        cv.fill(body & (lit > 0.52), (150, 96, 66))
        hot = 0.75 + 0.35 * br - cool * 1.3
        cv.fill(body & (lit < -0.62) & (hot > 0.3), F[1])
        cv.fill(body & (cd < 1.5) & (hot > 0.1), F[1])
        cv.fill(body & (cd < 0.95) & (hot > 0.35), F[2])
        cv.fill(body & (cd < 0.6) & (hot > 0.6), F[3])
        cv.fill(body & (cd < 0.55) & (hot > 0.95), F[4])
        if fi is not None:
            for u, v, ph in sparks:
                k = ((fi - ph) % N) / N
                if k < 0.75:
                    spark(cv, CX + u * RX + math.sin(k * 8 + ph) * 2.5, CY + v * RY - k * 44, k / 0.75)
        sm = np.zeros((H, W))
        for s0, amp in ((0.0, 1.0), (2.4, 0.8)):
            hh = (CY - 10 - YS) / 44.0
            xx = CX + (s0 - 1.2) * 3 + np.sin(hh * 6.5 - TAU * t + s0) * (1.5 + 5 * hh)
            wd = 2.0 + 4.0 * hh
            sm = np.maximum(sm, np.where((hh > 0) & (hh < 1), np.exp(-((XS - xx) / np.maximum(wd, 0.5)) ** 2) * np.sin(math.pi * np.clip(hh, 0, 1)) * 0.34 * amp, 0))
        cv.over((86, 78, 80), sm * grow * (1 - cool))
        return cv.image(1 - ss(0.5, 1.0, cool))
    return ([frame(0, (i + 1) / IN_N, 0, None) for i in range(IN_N)], [frame(i / N, 1, 0, i) for i in range(N)],
            [frame(i / N, 1, (i + 1) / OUT_N, None) for i in range(OUT_N)])


# ---------------------------------------------------------------- C
def var_c():
    N = 25
    rng = random.Random(5)
    ring = []
    n = 15
    fine = np.linspace(0, TAU, 721)
    arc = np.concatenate([[0], np.cumsum(np.hypot(np.diff(np.cos(fine)) * RX, np.diff(np.sin(fine)) * RY * 1.25))])
    for i in range(n):
        a = float(np.interp((i + 0.5) / n * arc[-1], arc, fine)) + rng.uniform(-0.03, 0.03)
        ring.append((math.cos(a) * 0.90, math.sin(a) * 0.90, rng.randint(0, 4), rng.random() < 0.5, i))
    inner = [(-0.38, -0.18, 0), (0.34, -0.3, 8), (0.1, 0.3, 14), (-0.2, 0.42, 20), (0.5, 0.18, 4)]
    coals = []
    while len(coals) < 13:
        u, v = rng.uniform(-0.72, 0.72), rng.uniform(-0.7, 0.7)
        if math.hypot(u, v) < 0.74 and all(math.hypot(u - q[0], v - q[1]) > 0.27 for q in coals):
            coals.append((u, v, rng.uniform(3.2, 5.2), rng.uniform(0, TAU)))

    def frame(t, grow, cool, fi):
        cv = Cv()
        edge = R + wob(ANG, [(4, 0.02, 1), (7, 0.018, 2), (11, 0.012, 0)])
        cv.over((42, 22, 16), 0.88 * (1 - ss(0.80, 1.06, edge)) * min(1, grow * 1.5))
        br = 0.5 + 0.5 * math.sin(TAU * t)
        cv.over((255, 104, 34), (0.30 + 0.08 * br) * ss(0.30, 0.90, R) * (1 - ss(0.90, 1.16, R)) * grow * (1 - cool))
        for u, v, sz, ph in coals:
            x, y = CX + u * RX, CY + v * RY
            d = np.hypot((XS - x) / (sz * 1.9), (YS - y) / (sz * 1.15))
            h = (0.55 + 0.45 * math.sin(TAU * t + ph)) * grow * max(0.0, 1 - cool * 1.3)
            cv.over((255, 92, 30), np.clip(1 - d, 0, 1) ** 1.5 * 0.75 * h)
        items = []
        for u, v, ph, fl, i in ring:
            if fi is not None:
                fr = 2 + (fi + ph) % 5
            elif cool > 0:
                k = cool * OUT_N - 1 - (i % 4)
                fr = 2 + ((int(cool * OUT_N) + ph) % 5) if k < 0 else 7 + int(k)
                if fr > 9:
                    continue
            else:
                k = grow * IN_N - (i % 3)
                fr = int(k) - 1
                if fr < 0:
                    continue
                fr = min(fr, 2)
            items.append((v, u, fr, fl))
        if fi is not None:
            seq = [0, 1, 2, 3, 4, 5, 6, 2, 3, 4, 5, 7, 8, 9]
            for u, v, ph in inner:
                k = (fi - ph) % N
                if k < len(seq):
                    items.append((v, u, seq[k], ph % 8 == 0))
        for v, u, fr, fl in sorted(items, key=lambda q: q[0]):
            flame(cv, CX + u * RX, CY + v * RY + 2, fr, fl)
        return cv.image(1 - ss(0.55, 1.0, cool))
    return ([frame(0, (i + 1) / IN_N, 0, None) for i in range(IN_N)], [frame(i / N, 1, 0, i) for i in range(N)],
            [frame(i / N, 1, (i + 1) / OUT_N, None) for i in range(OUT_N)])


# ---------------------------------------------------------------- D
def var_d():
    N = 30
    rng = random.Random(12)
    seeds = []
    tries = 0
    while len(seeds) < 15 and tries < 4000:
        tries += 1
        a, r = rng.uniform(0, TAU), math.sqrt(rng.random()) * 0.98
        u, v = math.cos(a) * r, math.sin(a) * r
        if all(math.hypot(u - q[0], v - q[1]) > (0.30 if len(seeds) % 3 else 0.46) for q in seeds):
            seeds.append((u, v, rng.uniform(0, TAU), rng.choice((-1, 1))))
    seeds += [(math.cos(k * TAU / 14 + 0.2) * 1.22, math.sin(k * TAU / 14 + 0.2) * 1.22, 0.0, 0) for k in range(14)]
    bub = [(-0.16, 0.12, 2, 3.0), (0.2, -0.1, 12, 3.6), (0.02, 0.26, 21, 2.6), (-0.1, -0.22, 26, 2.4)]
    sparks = [(rng.uniform(-0.5, 0.5), rng.uniform(-0.4, 0.4), i * 4) for i in range(7)]

    def frame(t, grow, cool, fi):
        cv = Cv()
        lim = (0.93 + wob(ANG, [(4, 0.016, 3.6), (5, 0.02, 4.4), (8, 0.016, 1.1)])
               + 0.012 * np.sin(5 * ANG + TAU * t)) * (0.35 + 0.65 * grow)
        e = RS / lim
        dist_px = (e - 1) * lim * RY * 1.15
        cv.over((30, 17, 16), 0.62 * (1 - ss(0.96, 1.16, e)) * grow)
        halo = np.clip(1 - np.maximum(dist_px, 0) / 8.0, 0, 1) ** 2 * (0.5 + 0.1 * math.sin(TAU * t)) * (1 - cool)
        cv.over((255, 106, 34), halo)
        pool = e <= 1.0
        f1 = np.full((H, W), 9.0)
        f2 = np.full((H, W), 9.0)
        for u, v, ph, sgn in seeds:
            uu = u + sgn * 0.05 * math.cos(TAU * t + ph)
            vv = v + sgn * 0.05 * math.sin(TAU * t + ph)
            d = np.hypot(U - uu, V - vv)
            near = d < f1
            f2 = np.where(near, f1, np.minimum(f2, d))
            f1 = np.where(near, d, f1)
        seam = f2 - f1
        width = 0.10 + 0.34 * (1 - ss(0.05, 0.62, R)) + 0.018 * np.sin(TAU * t + 2 * ANG)
        width = width * (1 - cool * 1.15) + (1 - grow) * 0.5
        k = seam / np.maximum(width, 0.001)
        molten = pool & (k < 1.0) & (width > 0.015)
        plate = pool & ~molten
        cv.fill(pool, (62, 28, 26))
        pl = plate.copy()
        up = np.zeros_like(pl)
        up[1:, 1:] = pl[:-1, :-1]
        cv.fill(pl & ~up, (112, 58, 44))
        dn = np.zeros_like(pl)
        dn[:-1, :-1] = pl[1:, 1:]
        cv.fill(pl & ~dn, (38, 16, 18))
        hot = (1 - cool * 0.9) * (1 - 0.85 * ss(0.42, 0.92, R) * grow)
        cv.fill(molten, F[1])
        cv.fill(molten & (k < 0.35 + 0.50 * hot), F[2])
        cv.fill(molten & (k < 0.52 * hot), F[3])
        cv.fill(molten & (k < 0.22 * hot) & (R < 0.62), F[4])
        cv.fill(pool & (dist_px > -2.2) & (cool < 0.6), F[1])
        cv.fill(pool & (dist_px > -1.1), DARK)
        if fi is not None:
            for u, v, ph, sz in bub:
                q = (fi - ph) % N
                if q < 9:
                    x, y = CX + u * RX, CY + v * RY
                    if q < 7:
                        r = sz * (0.35 + 0.65 * min(1, q / 5))
                        d = np.hypot(XS - x, (YS - y) * 1.15)
                        cv.fill(d <= r + 0.9, F[1])
                        cv.fill(d <= r, F[3])
                        cv.px(x - r * 0.4, y - r * 0.4, (255, 250, 228))
                    else:
                        r = sz + (q - 6) * 1.6
                        for j in range(8):
                            cv.px(x + math.cos(j * TAU / 8) * r, y + math.sin(j * TAU / 8) * r * 0.7 - (q - 6), F[4] if q == 7 else F[3])
            for u, v, ph in sparks:
                q = ((fi - ph) % N) / N
                if q < 0.65:
                    spark(cv, CX + u * RX + math.sin(q * 9 + ph) * 2, CY + v * RY - q * 34, q / 0.65)
        return cv.image(1 - ss(0.6, 1.0, cool))
    return ([frame(0, (i + 1) / IN_N, 0, None) for i in range(IN_N)], [frame(i / N, 1, 0, i) for i in range(N)],
            [frame(i / N, 1, (i + 1) / OUT_N, None) for i in range(OUT_N)])


VARS = {"A": var_a, "B": var_b, "C": var_c, "D": var_d}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = [a for a in sys.argv[1:] if a in VARS] or list(VARS)
    mp = os.path.join(OUT, "meta.json")
    meta = json.load(open(mp)) if os.path.exists(mp) else {}
    for n in names:
        i, l, o = VARS[n]()
        allf = i + l + o
        cols = 8
        rows = (len(allf) + cols - 1) // cols
        sh = np.zeros((rows * H, cols * W, 4), np.uint8)
        for k, f in enumerate(allf):
            y, x = (k // cols) * H, (k % cols) * W
            sh[y:y + H, x:x + W] = f
        Image.fromarray(sh).save(os.path.join(OUT, n + ".png"))
        meta[n] = {"in": len(i), "loop": len(l), "out": len(o), "w": W, "h": H, "cols": cols, "cx": CX, "cy": CY, "rx": RX}
        print(n, len(allf))
    json.dump(meta, open(mp, "w"))
    k = 3
    im = Image.new("RGBA", (W * k * 3, H * k * len(VARS)), (122, 173, 85, 255))
    for r, n in enumerate(VARS):
        p = os.path.join(OUT, n + ".png")
        if not os.path.exists(p):
            continue
        s = Image.open(p)
        for c, fi in enumerate((2, IN_N + 8, IN_N + meta[n]["loop"] + 4)):
            f = s.crop(((fi % 8) * W, (fi // 8) * H, (fi % 8) * W + W, (fi // 8) * H + H)).resize((W * k, H * k), 0)
            im.alpha_composite(f, (c * W * k, r * H * k))
    im.convert("RGB").save(os.path.join(OUT, "ozet.png"))
