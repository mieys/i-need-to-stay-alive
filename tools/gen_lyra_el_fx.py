#!/usr/bin/env python3
"""Lyra'nin ellerindeki buyuler: Arcane Lanet / Hortum / Don Nova (2026-12-07). Karakter pikseli, benek / dither YOK.

assets/fx/buyucu/ (kare sayilari scripts/buyucu_fx.gd SHEETS):
  lanet_el.png      8 kare 33x33: avuca cekilen mor iplikler + buyuyen kure (sonra ayni yerde lanet_eye acilir)
  hortum_el.png    12 kare 32x40: avucta donen, buyuyen kum hunisi; tutunma = avuc (16, 37)
  hortum_dogus.png  8 kare 48x72: elden kopan huninin yere inerken tam hortuma donusmesi (golgesiz); zemin satiri 64 (hortum_loop ile ayni)
  hortum_inis.png   5 kare 64x24: yere degince acilan toz
  buz_el.png       10 kare 57x57: iki el arasinda buz kuresi (odak 0,5 sn = 10 kare @20)
  buz_salma.png     7 kare 113x81: kurenin patlayip disari salinmasi
  buz_avuc.png      6 kare 41x33: savrulan sol elden cikan soguk yay (sag el aynasi)
Kullanim (repo kokunden): python -I tools/gen_lyra_el_fx.py [--onizle cikti.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "proto_20261116", "hortum"))
import gen_hortum_v2 as HV  # noqa: E402

P = HV.P
OUT = os.path.join(os.path.dirname(HERE), "assets", "fx", "buyucu")
TAU = math.tau
HEX = [(46, 10, 50), (112, 28, 124), (182, 64, 200), (236, 140, 240), (255, 230, 250)]
ICE = [(22, 52, 112), (54, 122, 204), (116, 194, 246), (190, 236, 255), (248, 254, 255)]


class Pix:
    def __init__(self, w, h, pal):
        self.w, self.h, self.pal = w, h, pal
        self.t = np.full((h, w), -1, int)
        self.halo = np.zeros((h, w), int)

    def dot(self, x, y, v):
        xi, yi = int(math.floor(x)), int(math.floor(y))
        if v >= 0 and 0 <= xi < self.w and 0 <= yi < self.h:
            self.t[yi, xi] = max(self.t[yi, xi], v)

    def line(self, x0, y0, x1, y1, v0, v1):
        n = max(1, int(math.ceil(max(abs(x1 - x0), abs(y1 - y0)) * 1.5)))
        for i in range(n + 1):
            f = i / n
            self.dot(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, int(round(v0 + (v1 - v0) * f)))

    def grid(self):
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        return xs + 0.5, ys + 0.5

    def outline(self):
        f = self.t >= 1
        o = np.zeros_like(f)
        o[1:] |= f[:-1]
        o[:-1] |= f[1:]
        o[:, 1:] |= f[:, :-1]
        o[:, :-1] |= f[:, 1:]
        self.t[o & (self.t < 0)] = 0

    def rgba(self):
        a = np.zeros((self.h, self.w, 4), np.uint8)
        for lv, al in ((1, 60), (2, 110)):
            a[self.halo == lv] = self.pal[2] + (al,)
        for v in range(5):
            a[self.t == v] = self.pal[v] + (255,)
        return a


def pull(p, cx, cy, u, r0, r1, a0, turn, tail, sq=1.0):
    """disaridan merkeze donerek cekilen iplik; u 0..1"""
    if u <= 0.0 or u >= 1.0:
        return
    last = None
    for i in range(7):
        v = max(0.0, u - tail * i / 6.0)
        e = v * v * (3.0 - 2.0 * v)
        r = r0 + (r1 - r0) * e
        a = a0 + turn * e
        q = (cx + math.cos(a) * r, cy + math.sin(a) * r * sq)
        if last is not None:
            lv = (4 if i == 1 else (3 if i < 4 else 2))
            if u < 0.2:
                lv -= 1
            p.line(last[0], last[1], q[0], q[1], lv, lv)
        last = q


def orb(p, cx, cy, r, hot=0):
    X, Y = p.grid()
    d = np.hypot(X - cx, Y - cy)
    m = d <= r
    lit = -((X - cx) * 0.55 + (Y - cy) * 0.83) / max(r, 0.5)
    v = np.where(lit > 0.3, 3, np.where(lit < -0.4, 1, 2)) + hot
    v = np.clip(v, 1, 4)
    v = np.where(np.hypot(X - cx + r * 0.3, Y - cy + r * 0.35) < r * 0.34, 4, v)
    p.t[m] = np.maximum(p.t[m], v[m])


def curse_hand(k, n=8):
    p = Pix(33, 33, HEX)
    c = 16.5
    g = (k + 1) / n
    r = 0.9 + 3.1 * g ** 0.8
    orb(p, c, c, r, 1 if k % 2 else 0)
    p.outline()
    for i in range(7):
        u = g * 1.55 - i * 0.11
        pull(p, c, c, u, 14.5, 2.0, i * TAU / 7 + 0.4, 2.1, 0.26)
    return p.rgba()


def ice_orb(p, cx, cy, r, spin, hot):
    """altigen buz kristali: kose kose, yuzleri ayri ton"""
    X, Y = p.grid()
    dx, dy = X - cx, Y - cy
    ang = np.arctan2(dy, dx) - spin
    sec = np.floor(ang / (TAU / 6)) % 6
    loc = (ang % (TAU / 6)) - TAU / 12
    rr = np.hypot(dx, dy) * np.cos(loc) / math.cos(TAU / 12)
    m = rr <= r
    tone = np.array([2, 1, 2, 3, 3, 2])[sec.astype(int)] + hot
    tone = np.where(rr < r * 0.42, 4, tone)
    tone = np.clip(tone, 1, 4)
    p.t[m] = np.maximum(p.t[m], tone[m])


def ice_hand(k, n=10):
    p = Pix(57, 57, ICE)
    c = 28.5
    g = (k + 1) / n
    r = 1.2 + 4.0 * min(1.0, g * 1.15) ** 0.8
    if k == n - 1:
        r -= 1.2
    X, Y = p.grid()
    d = np.hypot(X - c, Y - c)
    p.halo[d <= r + 5.0 * g] = 1
    p.halo[d <= r + 2.4 * g] = 2
    ice_orb(p, c, c, r, k * 0.22, 1 if k >= n - 2 else 0)
    p.outline()
    for i in range(12):
        u = g * 1.75 - i * 0.085
        pull(p, c, c, u, 26.0 - (i % 3) * 4.0, 4.0, i * TAU * 0.382 + 0.2, 1.5 if i % 2 else -1.2, 0.2)
    if k >= n - 3:
        ln = [4, 7, 9][k - (n - 3)]
        for s in (-1, 1):
            p.line(c, c, c + s * ln, c, 4, 3)
            p.line(c, c, c, c + s * ln, 4, 3)
    return p.rgba()


def shard(p, x, y, a, ln, wd, v):
    """uzun baklava buz kiymigi: bir yuzu acik, bir yuzu koyu, koyu kontur"""
    X, Y = p.grid()
    dx, dy = math.cos(a), math.sin(a)
    u = (X - x) * dx + (Y - y) * dy
    s = -(X - x) * dy + (Y - y) * dx
    m = np.abs(u) / max(ln, 0.6) + np.abs(s) / max(wd, 0.6) <= 1.0
    tone = np.where(s < 0.0, v, max(1, v - 2))
    tone = np.where(u > ln * 0.45, 4, tone)
    p.t[m] = np.maximum(p.t[m], tone[m])


def ice_release(k, n=7):
    w, h = 113, 81
    p = Pix(w, h, ICE)
    cx, cy = w / 2.0, h / 2.0
    X, Y = p.grid()
    d = np.hypot(X - cx, Y - cy)
    f = (k + 1) / n
    e = 1.0 - (1.0 - f) ** 2
    for i in range(14):
        a = i * TAU / 14 + 0.13 * (i % 3)
        sp = 0.66 + 0.34 * ((i * 5) % 7) / 6.0
        r = 4.0 + 46.0 * e * sp
        ln = (5.6 if i % 2 else 4.2) * (1.0 - 0.78 * f ** 1.6)
        if ln < 0.9:
            continue
        shard(p, cx + math.cos(a) * r, cy + math.sin(a) * r * 0.7, math.atan2(math.sin(a) * 0.7, math.cos(a)), ln, ln * 0.36, 3)
    p.outline()
    if k < 3:
        r = [6.5, 4.5, 2.5][k]
        p.halo[d <= r + 6] = 1
        p.halo[d <= r + 3] = 2
        p.t[d <= r] = 4
        for s in (-1, 1):
            p.line(cx, cy, cx + s * (r + 8), cy, 4, 3)
            p.line(cx, cy, cx, cy + s * (r + 5), 4, 3)
    for i in range(10):
        a = i * TAU / 10 + 0.5
        r = 8.0 + (30.0 + 5.0 * (i % 4)) * e
        p.dot(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.7, 4 if k < 4 else (3 if k < 6 else 2))
    return p.rgba()


def ice_palm(k, n=6):
    """sol el: avuctan (34, 16) sola savrulan soguk hilal + kirintilar"""
    p = Pix(41, 33, ICE)
    hx, hy = 34.0, 16.5
    X, Y = p.grid()
    f = (k + 0.7) / n
    e = 1.0 - (1.0 - f) ** 2
    dx, dy = X - hx, (Y - hy) / 0.82
    r = np.hypot(dx, dy)
    a = np.abs(np.arctan2(dy, -dx))
    for R, th, v in ((3.0 + 26.0 * e, 3.3 - 2.0 * f, 4), (3.0 + 17.0 * e, 1.9 - 1.3 * f, 3)):
        span = 1.05 - 0.4 * f
        half = th * np.clip(1.0 - (a / span) ** 2, 0.0, 1.0)
        m = (r <= R) & (r > R - half) & (a < span) & (half > 0.35)
        tone = np.where(r > R - 1.1, v, v - 1) - (1 if k >= 4 else 0)
        p.t[m] = np.maximum(p.t[m], tone[m])
    if k < 3:
        orb(p, hx, hy, [3.4, 2.6, 1.6][k], 1)
    for i in range(5):
        aa = math.pi + (i - 2) * 0.4
        rr = 4.0 + (20.0 + 3.0 * (i % 3)) * e
        p.dot(hx + math.cos(aa) * rr, hy + math.sin(aa) * rr, 4 if k < 3 else (3 if k < 5 else 2))
    return p.rgba()


def with_shape(m, width, fn):
    """HV.c_shape yerine: m 0 = avuctaki huni (alti ince), 1 = yerdeki toz sutunu"""
    real = HV.c_shape

    def shape(t, seed, g, e):
        rad1, sway1 = real(t, seed, g, e)

        def rad(s):
            s = np.clip(s, 0, 1)
            return (1.0 - m) * (1.0 + width * s ** 0.85) + m * rad1(s)

        def sway(s):
            return sway1(s) * (0.35 + 0.65 * m)
        return rad, sway
    HV.c_shape = shape
    try:
        return fn()
    finally:
        HV.c_shape = real


HAND_G, HAND_W = 0.44, 6.0


def funnel(w, h, x, base, ph, height, width):
    """avuctaki huni: sade gövde, sarmal seritler, golge yaninda kontur; tepede tek donen serit"""
    p = Pix(w, h, HV.SAND)
    X, Y = p.grid()
    s = (base - Y) / height
    xc = x + 1.3 * np.clip(s, 0, 1) ** 1.4 * np.sin(ph + s * 2.4)
    rr = 0.9 + width * np.clip(s, 0, 1) ** 0.85
    u = (X - xc) / rr
    top = 1.0 - 0.16 * (u * np.sin(ph * 2.0) + 0.5 * np.cos(ph * 2.0 + u * 2.2))
    body = (s >= 0) & (s <= top) & (np.abs(u) <= 1)
    th = np.arcsin(np.clip(u, -1, 1))
    band = np.sin(th * 1.5 + s * height * 0.95 - ph * 3.0)
    tone = np.where(u < -0.3, 4, np.where(u > 0.5, 2, 3))
    tone = np.where(band > 0.35, np.minimum(tone + 1, 4), np.where(band < -0.45, np.maximum(tone - 1, 1), tone))
    p.t[body] = tone[body]
    p.outline()
    edge = (p.t == 0)
    p.t[edge & (X < xc - 0.5) & (s > 0.12)] = -1
    p.t[edge & (p.t == 0)] = 1
    for j in range(2):
        sq = 0.42 + 0.4 * j
        a0 = -ph * 2.0 + j * math.pi
        R = 0.9 + width * sq ** 0.85 + 2.0
        for i in range(15):
            a = a0 + i / 14.0 * 1.9
            if math.cos(a) > -0.1:
                p.dot(x + math.sin(a) * R, base - sq * height + math.cos(a) * R * 0.36, 4 if 3 < i < 11 else 3)
    return p.rgba()


def wind_hand(k, n=12):
    f = (k + 1) / n
    return funnel(32, 40, 16.0, 38.0, TAU * k / 6.0, 46.0 * (0.12 + (HAND_G - 0.12) * f), 1.8 + (HAND_W - 1.8) * f)


def wind_birth(k, n=8):
    f = (k + 1) / n
    if k < 4:
        g = HAND_G + 0.1 * (k + 1)
        out = np.zeros((72, 48, 4), np.uint8)
        out[:] = funnel(48, 72, 24.0, 64.0, TAU * (12 + k) / 6.0, 46.0 * g, HAND_W + 0.7 * k)
        return out
    m = [0.55, 0.75, 0.9, 1.0][k - 4]
    cv = P.Canvas(48, 72)
    with_shape(m, HAND_W + 2.4, lambda: HV.c_body(cv, 24.0, 64.0, HV.LOOP - n + k, [0.9, 0.96, 1.0, 1.0][k - 4], 0.0, 0.0))
    return cv.rgba


def wind_land(k, n=5):
    cv = P.Canvas(64, 24)
    f = (k + 1) / n
    for j in range(5):
        HV.stroke(cv, HV.arc_pts(32.0, 12.0, 8.0 + 20.0 * (1 - (1 - f) ** 2) + (j % 2) * 2.0, 0.36, j * TAU / 5 + 0.5 * f, 1.0 - 0.6 * f, 2.6 - 1.8 * f),
                  HV.SAND[4] if k < 2 else HV.SAND[3], HV.SAND[2], 170, thin_col=HV.SAND[3])
    HV.fade(cv, [1, 1, 1, 0.75, 0.5][k])
    return cv.rgba


SHEETS = {
    "lanet_el": (curse_hand, 8), "hortum_el": (wind_hand, 12), "hortum_dogus": (wind_birth, 8), "hortum_inis": (wind_land, 5),
    "buz_el": (ice_hand, 10), "buz_salma": (ice_release, 7), "buz_avuc": (ice_palm, 6),
}

if __name__ == "__main__":
    made = {n: np.concatenate([np.asarray(f(k)) for k in range(c)], axis=1) for n, (f, c) in SHEETS.items()}
    if "--onizle" in sys.argv:
        k = 2
        W = max(a.shape[1] for a in made.values()) * k
        im = Image.new("RGBA", (W, sum(a.shape[0] * k + 8 for a in made.values())), (104, 140, 88, 255))
        y = 0
        for a in made.values():
            im.alpha_composite(Image.fromarray(a.astype(np.uint8)).resize((a.shape[1] * k, a.shape[0] * k), 0), (0, y))
            y += a.shape[0] * k + 8
        im.convert("RGB").save(sys.argv[sys.argv.index("--onizle") + 1])
    else:
        for n, a in made.items():
            Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, n + ".png"))
            print(n, a.shape[1], a.shape[0])
