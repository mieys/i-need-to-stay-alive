# -*- coding: utf-8 -*-
"""ARASHI KEN rüzgar efektleri (karakter 18). 1 sanat pikseli = 1 dünya birimi; düz alfa bantları, dither yok.
  yumruk      Q 1. / 2. vuruş: sağa bakan rüzgar yumruğu (üstten sağ el; sol el = dikey ayna)
  alkis       Q 3. vuruş: iki açık el iki yandan gelip çarpışır (sağa bakar)
  patlama_130 içe kıvrılan rüzgar şeritleri (çarpışma)
  esinti      küçük isabet: dışa açılan birkaç ince rüzgar kıvrımı
  tekme       uçan tekmenin önündeki rüzgar başı (sağa bakar, ayakla kayar)
  savurma     dönen tekme: gövdenin çevresinde dönen üç rüzgar kolu
  hortum_arka / hortum_on    R döngüsü, taşınan yaratıklar iki katmanın arasında
Kullanım (proje kökünden): python tools/gen_arashi_fx.py [ad ...]   (sonra godot --headless --import)
"""
import math
import os
import random
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "fx", "arashi")
RAMP = np.array([(84, 112, 134), (116, 152, 168), (154, 192, 198), (198, 226, 224), (240, 250, 246)], float)


def sm(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ease(t):
    t = min(1.0, max(0.0, t))
    return 1 - (1 - t) ** 3


def grid(w, h, ox, oy):
    gy, gx = np.mgrid[0:h, 0:w]
    return gx + 0.5 - ox, gy + 0.5 - oy


def shade(d, light, amax=0.86, lo=0.10):
    """yoğunluk -> 5 kademeli alfa + ton."""
    lev = np.digitize(d, [lo, 0.24, 0.38, 0.54, 0.72])
    alpha = np.array([0, 0.22, 0.42, 0.60, 0.74, amax])[lev]
    tone = np.clip(np.digitize(light, [0.22, 0.42, 0.62, 0.82]), 0, 4)
    out = np.zeros(d.shape + (4,))
    out[..., :3] = RAMP[tone]
    out[..., 3] = alpha * 255
    return out


def stamp(buf, gx, gy, xs, ys, ws, es, sq=0.86):
    """şerit: her örnek yalnız kendi penceresine yazar."""
    h, w = buf.shape
    x0, y0 = gx[0, 0], gy[0, 0]
    for x, y, r, e in zip(xs, ys, ws, es):
        if e < 0.03 or r < 0.4:
            continue
        m = r * 1.9
        a, b = max(0, int(x - m - x0)), min(w, int(x + m - x0) + 2)
        c, d = max(0, int(y - m - y0)), min(h, int(y + m - y0) + 2)
        if a >= b or c >= d:
            continue
        r2 = ((gx[c:d, a:b] - x) ** 2 + ((gy[c:d, a:b] - y) / sq) ** 2) / (r * r)
        buf[c:d, a:b] = np.maximum(buf[c:d, a:b], e * np.exp(-r2 * 1.1))


def burst(R):
    n_f, ry, pad = 16, 0.72, 10
    k = R / 52.0
    rnd = random.Random(R * 7 + 3)
    s = np.linspace(0, 1, 70 if R > 60 else 44)
    n = 13 if R > 60 else 7
    wd = (3.4 if R > 60 else 4.4) * k
    strands = []
    for ring, (lo, hi, cnt) in enumerate(((0.86, 1.0, n), (0.5, 0.66, max(4, n - 5)))):
        for i in range(cnt):
            a = 2 * math.pi * (i + 0.5 * ring + rnd.uniform(-0.22, 0.22)) / cnt
            for f in range(2):
                cur = 4.9 * rnd.uniform(0.85, 1.2) * (1 if f == 0 else 0.6)
                dth = 1.15 + cur * s ** 3.0
                hd = a + (0 if f == 0 else rnd.uniform(-0.16, 0.16)) - 0.6
                px = np.cumsum(np.cos(hd + dth) * (1 - 0.55 * s ** 2)) + math.cos(a) * 16
                py = np.cumsum(np.sin(hd + dth) * (1 - 0.55 * s ** 2)) + math.sin(a) * 16
                m = np.hypot(px, py).max()
                ln = R * rnd.uniform(lo, hi) * (1 if f == 0 else 0.84) - wd
                strands.append((px / m * ln, py / m * ln, wd * (1 if f == 0 else 0.6) * rnd.uniform(0.85, 1.15), rnd.uniform(0, 0.07), 1.0 if f == 0 else 0.75, rnd.uniform(0, 6.28)))
    w, h = 2 * (R + pad), 2 * int(R * ry + pad + 6)
    gx, gy = grid(w, h, w / 2, h / 2)
    ang = np.arctan2(gy / ry, gx)
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        ridge = np.zeros((h, w))
        for x, y, wi, dl, al, ph in strands:
            t = max(0.0, q - dl)
            hd = 0.22 + 0.80 * ease(t / 0.34)
            tl = 0.62 * max(0.0, (t - 0.12) / 0.80)
            env = (1 - sm(hd - 0.16, hd + 0.02, s)) * (sm(tl - 0.02, tl + 0.3, s) if tl > 0 else 1.0)
            ww = wi * (0.16 + 1.05 * np.sin(np.pi * np.clip(s, 0, 1) ** 0.8)) * (1 + 0.25 * t) * (0.3 + 0.7 * np.sqrt(np.clip(env, 0, 1))) * (1 - 0.86 * sm(0.3, 0.95, t))
            den = env * al * (1 - 0.8 * sm(0.5, 1.0, t))
            sway = np.sin(s * 6 + ph + i * 0.3) * 1.6 * k * s * min(1.0, t * 3)
            g = 0.36 + 0.64 * ease(t / 0.32)
            stamp(ridge, gx, gy, x * g + sway, y * g * ry - 3 * k * q * s, ww, den)
        rr = np.hypot(gx, gy / ry) / (R * (0.36 + 0.62 * ease(q / 0.34)))
        edge = 1 + 0.05 * np.sin(ang * 5 + 1.3) + 0.04 * np.sin(ang * 9 + 0.4)
        haze = 0.40 * (1 - sm(0.62, 1.0, rr / edge)) * (1 - sm(0.22, 0.85, q))
        d = 1 - (1 - 0.94 * ridge) * (1 - haze)
        up = np.pad(d, 2)
        light = 0.62 * d + 0.6 * (d - 0.55 * up[0:h, 2:w + 2])
        f = shade(d, light, 0.84)
        if q < 0.3:
            core = np.clip(1 - np.hypot(gx, gy / 0.8) / (R * (0.22 + 0.9 * q)), 0, 1)
            m = np.digitize(core * (1 - q / 0.3), [0.12, 0.34, 0.6])
            a = np.array([0, 0.3, 0.55, 0.85])[m][..., None]
            al = f[..., 3:4] / 255
            na = a + al * (1 - a)
            f[..., :3] = (RAMP[4] * a + f[..., :3] * al * (1 - a)) / np.maximum(na, 1e-6)
            f[..., 3:4] = na * 255
        out.append(f)
    return out, 24.0, False


def gust(R):
    n_f, ry, pad = 9, 0.68, 8
    rnd = random.Random(21)
    s = np.linspace(0, 1, 40)
    arms = []
    for i in range(6):
        big = i % 2 == 0
        arms.append((2 * math.pi * i / 6 + rnd.uniform(-0.2, 0.2), rnd.uniform(1.5, 1.9) if big else rnd.uniform(1.0, 1.3), 1.0 if big else rnd.uniform(0.62, 0.74), 4.4 if big else 3.2))
    w, h = 2 * (R + pad), 2 * int(R * ry + pad)
    gx, gy = grid(w, h, w / 2, h / 2)
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        g = 0.34 + 0.66 * ease(q / 0.5)
        ridge = np.zeros((h, w))
        for a, span, ln, wi in arms:
            an = a + 1.1 * ease(q) + span * s
            rr = (R - 4) * ln * g * (0.42 + 0.58 * np.sin(s * math.pi * 0.62) ** 0.9)
            ww = wi * (0.12 + 0.95 * np.sin(np.pi * s ** 1.15)) * (1 - 0.8 * sm(0.45, 1.0, q))
            stamp(ridge, gx, gy, rr * np.cos(an), rr * np.sin(an) * ry, ww, np.full_like(s, 1 - 0.75 * sm(0.6, 1.0, q)))
        haze = 0.26 * (1 - sm(0.5, 1.0, np.hypot(gx, gy / ry) / (R * g))) * (1 - sm(0.1, 0.6, q))
        d = 1 - (1 - 0.92 * ridge) * (1 - haze)
        up = np.pad(d, 2)
        out.append(shade(d, 0.62 * d + 0.6 * (d - 0.55 * up[0:h, 2:w + 2]), 0.82))
    return out, 24.0, False


def ell(x, y, cx, cy, rx, ry, h=1.0, ang=0.0):
    c, s = math.cos(ang), math.sin(ang)
    u, v = ((x - cx) * c + (y - cy) * s) / rx, (-(x - cx) * s + (y - cy) * c) / ry
    return h * np.sqrt(np.clip(1 - np.abs(u) ** 2.6 - np.abs(v) ** 2.6, 0, None))


def solid(hm, k=0.5):
    """yükseklik haritası -> sol üstten ışık (0..1)."""
    p = np.pad(hm, 1, mode="edge")
    dx, dy = (p[1:-1, 2:] - p[1:-1, :-2]) * 0.5, (p[2:, 1:-1] - p[:-2, 1:-1]) * 0.5
    n = np.sqrt(dx * dx + dy * dy + 0.55)
    return np.clip(k + (-dx * 0.55 - dy * 0.75 + 0.35 * 0.74) / n * 0.62, 0, 1)


def flow(x, y, t):
    """yumruğun içindeki akış çizgileri: öne doğru kayan kıvrımlı bantlar."""
    v = np.sin(y * 0.42 + 1.6 * np.sin(x * 0.11 - t * 1.1) + 0.6 * np.sin(x * 0.23 + y * 0.12 - t * 1.7))
    return v


def fist(k):
    n_f, w, h = 12, 2 * int(75 * k), 2 * int(48 * k)
    gx, gy = grid(w, h, int(92 * k), h // 2)
    rnd = random.Random(5)
    tails = [(-21 + 42 * _i / 9.0 + rnd.uniform(-2, 2), rnd.uniform(36, 64), rnd.choice((-1, 1)), rnd.uniform(0, 6.28), rnd.uniform(4.2, 6.6)) for _i in range(10)]
    s = np.linspace(0, 1, 46)
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        z = 0.42 + 0.62 * ease(q / 0.26) - 0.04 * sm(0.3, 0.6, q)
        sq = 1 + 0.16 * (1 - sm(0.0, 0.3, q))
        x, y = gx / (z * sq * k), gy / (z * k)
        hm = ell(x, y, -6, 0, 24, 23, 17)
        hm = np.maximum(hm, ell(x, y, -26, 0, 16, 14, 11))
        for j, (fy, fx) in enumerate(((-16.5, 12), (-5.6, 15.5), (5.6, 15.0), (16.2, 11))):
            hm = np.maximum(hm, ell(x, y, fx, fy, 14, 6.6, 15.5))
            hm = np.maximum(hm, ell(x, y, fx - 5.5, fy, 6.2, 5.6, 19.5))
        hm = np.maximum(hm, ell(x, y, 5, -25, 15, 6.4, 14, 0.24))
        body = hm > 1.6
        gap = np.zeros_like(hm)
        for gy0 in (-11.0, 0.0, 11.0):
            gap = np.maximum(gap, np.exp(-((y - gy0) / 1.0) ** 2) * sm(5, 10, x))
        lit = solid(hm * z * k) + 0.24 * flow(x, y, i * 0.9) * (1 - 0.6 * sm(4, 14, x)) - 0.42 * gap
        life = 1 - sm(0.52, 1.0, q)
        diss = 0.5 + 0.5 * np.sin(x * 0.17 + 2.0 * np.sin(y * 0.13 + 0.8) - i * 0.5) * np.cos(y * 0.15 + 0.5 * np.sin(x * 0.2))
        keep = sm(-0.02, 0.16, life * 1.25 - diss * (1 - life) - sm(-14, -44, x) * 0.55)
        d_body = np.where(body, np.clip(0.5 + hm / 24, 0, 1), 0) * keep
        rim = body & ~((np.roll(body, 1, 0) & np.roll(body, -1, 0)) & (np.roll(body, 1, 1) & np.roll(body, -1, 1)))
        lit = np.where(rim & (x > -26), lit - 0.34, lit)
        ridge = np.zeros((h, w))
        for ty, ln, sg, ph, wi in tails:
            grow = ease(q / 0.35)
            dth = sg * (0.25 * np.sin(s * 5 + ph + i * 0.35) + 4.2 * s ** 4.2)
            px = -np.cumsum(np.cos(dth)) / len(s) * ln * 1.25 * grow
            py = np.cumsum(np.sin(dth)) / len(s) * ln * 0.75 * grow
            env = (1 - sm(0.86, 1.0, s)) * (1 - sm(0.55, 1.0, q)) * sm(0, 0.2, q + 0.1)
            env = env * sm(1.3 * max(0.0, q - 0.35) - 0.05, 1.3 * max(0.0, q - 0.35) + 0.25, s + (0.3 if q < 0.35 else 0))
            stamp(ridge, gx, gy, (-16 + px) * k, (ty * z * 0.86 + py) * k, wi * z * (0.95 - 0.55 * s) * k, env * 0.95)
        up = np.pad(ridge, 2)
        l_t = 0.62 * ridge + 0.6 * (ridge - 0.55 * up[0:h, 2:w + 2])
        d = np.maximum(d_body, ridge * 0.92)
        f = shade(d, np.where(d_body >= ridge * 0.92, lit, l_t), 0.92, 0.12)
        out.append(f)
    return out, 24.0, False


def hand(x, y):
    """sağa uzanan açık el (parmaklar +x), başparmak +y tarafında."""
    hm = ell(x, y, -8, 0, 17, 15, 13)
    hm = np.maximum(hm, ell(x, y, -26, 0, 14, 10, 10))
    for fy, ln, a in ((-10.5, 14, -0.10), (-3.6, 17, -0.03), (3.6, 16, 0.03), (10.2, 13, 0.10)):
        hm = np.maximum(hm, ell(x, y, 14 + (ln - 14), fy * 1.05, ln, 3.9, 11, a))
    hm = np.maximum(hm, ell(x, y, 0, 18.5, 11, 4.6, 11, 0.75))
    return hm


def clap(_):
    n_f, w, h = 8, 140, 190
    gx, gy = grid(w, h, 68, 95)
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        c = sm(0.0, 0.56, q) ** 1.5
        sep = 50 * (1 - c) + 6.0 * c
        thin = 1.0 - 0.52 * c
        z = 1.02 + 0.16 * min(1.0, q * 2.5)
        fade = 1 - sm(0.62, 1.0, q)
        d, l = np.zeros((h, w)), np.zeros((h, w))
        for sg in (-1, 1):
            u, v = gx / z, (gy * sg - sep) / (z * thin)
            hm = hand(u, -v)
            body = hm > 1.4
            rim = body & ~((np.roll(body, 1, 0) & np.roll(body, -1, 0)) & (np.roll(body, 1, 1) & np.roll(body, -1, 1)))
            lit = solid(hm * z, 0.54) + 0.10 * flow(u, v, i * 1.2 + sg) - np.where(rim, 0.34, 0)
            dd = np.where(body, np.clip(0.55 + hm / 24, 0, 1), 0) * fade * (1 - 0.55 * sm(-16, -38, u))
            # el arkasında kalan rüzgar kuyruğu
            tr = np.zeros((h, w))
            s = np.linspace(0, 1, 30)
            for tx, wi in ((-16, 5.0), (-2, 5.6), (13, 4.4)):
                ln = 34 * math.sin(math.pi * min(1.0, q * 1.25)) * (0.8 + 0.02 * tx)
                stamp(tr, gx, gy, tx * z + 5 * np.sin(s * 4 + tx + i * 0.5) * s, sg * (sep + 12 * thin * z + ln * s), wi * (1 - 0.7 * s), 0.7 * (1 - s) * fade)
            up = np.pad(tr, 2)
            lt = 0.62 * tr + 0.6 * (tr - 0.55 * up[0:h, 2:w + 2])
            take = dd > d
            l = np.where(take, lit, l)
            d = np.where(take, dd, d)
            t2 = tr > d
            l = np.where(t2, lt, l)
            d = np.maximum(d, tr)
        out.append(shade(d, l, 0.92, 0.12))
    return out, 26.0, False


def kick_wake(_):
    n_f, w, h = 9, 150, 84
    gx, gy = grid(w, h, 122, 42)
    rnd = random.Random(9)
    s = np.linspace(0, 1, 44)
    side = np.linspace(-1, 1, 61)
    lines = [(sg * rnd.uniform(5, 27), rnd.uniform(48, 86), sg, rnd.uniform(0, 6.28), rnd.uniform(3.6, 5.6)) for _i in range(5) for sg in (-1, 1)]
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        grow, fade = ease((q + 0.12) / 0.4), 1 - sm(0.5, 1.0, q)
        r = np.zeros((h, w))
        for off, half, wi in ((0, 29, 10.0), (-12, 21, 6.4)):
            ww = wi * (0.10 + 0.95 * np.cos(side * math.pi / 2) ** 0.8) * (1 - 0.75 * sm(0.45, 1.0, q))
            stamp(r, gx, gy, 12 + off * (0.8 + 0.3 * q) - 36 * side ** 2 * grow, side * half * grow, ww, np.full_like(side, 1 - 0.85 * (1 - fade)))
        for y0, ln, sg, ph, wi in lines:
            dth = sg * (0.10 + 0.14 * np.sin(s * 5 + ph + i * 0.5) + 3.4 * s ** 5)
            px = -np.cumsum(np.cos(dth)) / len(s) * ln * grow
            py = np.cumsum(np.sin(dth)) / len(s) * ln * 0.4
            tl = 0.8 * max(0.0, (q - 0.35) / 0.6)
            env = (sm(tl - 0.05, tl + 0.25, s) if tl > 0 else 1.0) * np.ones_like(s) * (0.3 + 0.7 * fade)
            stamp(r, gx, gy, -6 - 0.022 * y0 * y0 + px, y0 * grow + py, wi * (0.2 + 0.9 * np.sin(np.pi * s ** 0.8)) * (0.35 + 0.65 * fade), env)
        core = 0.42 * (1 - sm(0.45, 1.0, np.hypot((gx + 14) / 40.0, gy / 22.0) / max(0.3, grow))) * fade
        r = 1 - (1 - r) * (1 - core)
        up = np.pad(r, 2)
        out.append(shade(r, 0.62 * r + 0.6 * (r - 0.55 * up[0:h, 2:w + 2]), 0.88))
    return out, 26.0, False


def sweep(R):
    n_f, ry, pad = 11, 0.66, 10
    s = np.linspace(0, 1, 90)
    w, h = 2 * (R + pad), 2 * int(R * ry + pad)
    gx, gy = grid(w, h, w / 2, h / 2)
    out = []
    for i in range(n_f):
        q = i / (n_f - 1.0)
        g = 0.62 + 0.38 * ease(q / 0.4)
        r = np.zeros((h, w))
        for k in range(3):
            for ln, wi, lag, al in ((1.0, 9.5, 0.0, 1.0), (0.80, 6.0, 0.35, 0.85), (0.63, 3.8, 0.7, 0.7)):
                an = 2 * math.pi * k / 3 - lag + 4.0 * q - 1.75 * (1 - s)
                rr = (R - 7) * ln * g * (0.74 + 0.26 * s)
                ww = wi * (0.08 + 1.0 * np.sin(np.pi * s ** 1.6)) * (1 - 0.82 * sm(0.5, 1.0, q)) * (0.5 + 0.5 * min(1.0, q * 5 + 0.2))
                stamp(r, gx, gy, rr * np.cos(an), rr * np.sin(an) * ry, ww, np.full_like(s, al * (1 - 0.75 * sm(0.62, 1.0, q))))
        up = np.pad(r, 2)
        out.append(shade(r, 0.62 * r + 0.6 * (r - 0.55 * up[0:h, 2:w + 2]), 0.86))
    return out, 24.0, False


T_W, T_H, T_N, T_BASE = 160, 160, 16, 140


def tornado(front):
    """dönen huni: her yükseklik dilimi bir elips; bantlar açıyla kayar, 16 karede tam döngü."""
    hs = np.linspace(0, 1, 520)
    th = np.linspace(0, math.pi, 420) + (0 if front else math.pi)
    HH, TT = np.meshgrid(hs, th, indexing="ij")
    out = []
    for i in range(T_N):
        ph = 2 * math.pi * i / T_N
        rad = 14 + 47 * HH ** 1.2 + 2.4 * np.sin(HH * 9 - ph) * HH
        cx = T_W / 2 + 6 * np.sin(HH * 4.2 - ph) * (0.25 + HH)
        yy = T_BASE - 112 * HH + 0.30 * rad * np.sin(TT)
        xx = cx + rad * np.cos(TT)
        a = TT * 2 + HH * 25 - ph * 3.0
        band = 0.5 + 0.5 * np.sin(a + 0.9 * np.sin(TT * 2 + HH * 7 - ph))
        fine = 0.5 + 0.5 * np.sin(TT * 3 + HH * 58 - ph * 4 + 1.1 * np.sin(HH * 12 + TT - ph))
        den = np.clip(0.18 + 0.60 * band ** 1.4 + 0.26 * fine ** 2, 0, 1)
        den = den * sm(0.0, 0.05, HH) * (0.82 + 0.18 * np.abs(np.cos(TT)))
        torn = 0.5 + 0.5 * np.sin(TT * 4 + 3 * np.sin(TT * 2 - ph) - ph * 2)
        den = den * (1 - sm(0.74 + 0.10 * torn, 0.96 + 0.05 * torn, HH))
        side = np.cos(TT)
        lit = 0.24 + 0.58 * band ** 1.3 + 0.16 * fine - 0.22 * side + 0.10 * HH
        if not front:
            den, lit = den * 0.86, lit * 0.62
        ix, iy = np.clip(xx.astype(int), 0, T_W - 1), np.clip(yy.astype(int), 0, T_H - 1)
        d, l = np.zeros((T_H, T_W)), np.zeros((T_H, T_W))
        order = np.argsort(den, axis=None)
        d[iy.ravel()[order], ix.ravel()[order]] = den.ravel()[order]
        l[iy.ravel()[order], ix.ravel()[order]] = lit.ravel()[order]
        # dipteki toz halkası
        gx, gy = grid(T_W, T_H, T_W / 2, T_BASE)
        dust = np.zeros((T_H, T_W))
        for k in range(8):
            an = 2 * math.pi * k / 8 + ph / 8 * 1.0
            if (math.sin(an) > 0) != front:
                continue
            s = np.linspace(0, 1, 22)
            aa = an - 0.75 * s
            rr = 25 + 9 * s
            stamp(dust, gx, gy, rr * np.cos(aa), rr * np.sin(aa) * 0.42 - 3 * s, 6.4 * (1 - 0.6 * s), 0.62 * (1 - 0.5 * s))
        t2 = dust > d
        l = np.where(t2, dust * 0.8, l)
        d = np.maximum(d, dust)
        f = shade(d, l, 0.80 if front else 0.72, 0.16)
        if front:
            f[..., 3] *= 0.86
        out.append(f)
    return out, 20.0, True


JOBS = {"yumruk": (fist, 1.0), "yumruk_genis": (fist, 1.4), "patlama_175": (burst, 175), "alkis": (clap, 0), "patlama_130": (burst, 130), "esinti": (gust, 34), "tekme": (kick_wake, 0), "savurma": (sweep, 82),
        "hortum_arka": (tornado, False), "hortum_on": (tornado, True)}


def frames_tres(name, n, w, h, fps, loop):
    t = '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/arashi/%s_sheet.png" id="1"]\n\n' % name
    for i in range(n):
        t += '[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, 0, %d, %d)\n\n' % (i, i * w, w, h)
    fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(n))
    return t + '[resource]\nanimations = [{\n"frames": [%s],\n"loop": %s,\n"name": &"play",\n"speed": %.1f\n}]\n' % (fr, "true" if loop else "false", fps)


def run(name):
    fn, arg = JOBS[name]
    fr, fps, loop = fn(arg)
    fr = [np.clip(np.where(f[..., 3:4] < 3, 0, f), 0, 255).astype(np.uint8) for f in fr]
    h, w = fr[0].shape[:2]
    Image.fromarray(np.concatenate(fr, 1)).save(os.path.join(OUT, name + "_sheet.png"))
    with open(os.path.join(OUT, name + "_frames.tres"), "w", encoding="utf8", newline="\n") as fh:
        fh.write(frames_tres(name, len(fr), w, h, fps, loop))
    edge = max(int(f[0, :, 3].max()) + int(f[-1, :, 3].max()) + int(f[:, 0, 3].max()) + int(f[:, -1, 3].max()) for f in fr)
    return "%s %dx%d x%d kenar %d" % (name, w, h, len(fr), edge)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or list(JOBS)
    with Pool(min(4, len(names))) as p:
        for r in p.imap_unordered(run, names):
            print(r)
