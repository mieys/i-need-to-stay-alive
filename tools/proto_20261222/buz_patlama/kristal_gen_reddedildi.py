# -*- coding: utf-8 -*-
"""BUZ ASASI patlaması (madde 1444): dolgulu, yüzeyli buz. Bulut / ince halka / kürdan sarkıt YOK.

Her yarıçap (52 / 70 / 88) için assets/fx/enchant/:
  buz_zemin_<R>    yaratıkların ALTINDA: tırtıklı buz tabakası, dolu alan = etki yarıçapı; çatlak hücreleri köşeli parçalar halinde eriyip gider
  buz_patlama_<R>  yavaşlatan patlama: ortadan dışa fışkıran kristaller, sonra kırılıp savrulur
  buz_donma_<R>    donduran patlama: aynı dil, dikine büyüyen daha iri ve daha çok kristal, biraz daha uzun durur
1 sanat pikseli = 1 dünya birimi, merkez = yaratığın ayağı = karenin ortası.
Kullanım (proje kökünden): python -I tools/gen_buz_patlama_fx.py   (sonra godot --headless --import)
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "assets", "fx", "enchant")
TAU = math.tau
RADII = (52, 70, 88)
FPS = 24
N = 13
RY = 0.6

LINE = (24, 48, 112)
DEEP = (40, 92, 184)
MID = (72, 152, 228)
LITE = (134, 210, 248)
PALE = (198, 238, 254)
WHITE = (246, 254, 255)
G_LINE = (52, 104, 178)
G_TONES = [(104, 176, 232), (128, 196, 242), (152, 212, 248), (178, 226, 252)]


class Cv:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.X = xx + 0.5 - w / 2.0
        self.Y = yy + 0.5 - h / 2.0

    def put(self, m, c):
        self.a[m, :3] = c
        self.a[m, 3] = 255

    def poly(self, pts):
        m = np.zeros((self.h, self.w), bool)
        n = len(pts)
        for i in range(n):
            x0, y0 = pts[i]
            x1, y1 = pts[(i + 1) % n]
            if y0 == y1:
                continue
            c = (y0 > self.Y) != (y1 > self.Y)
            m ^= c & (self.X < (x1 - x0) * (self.Y - y0) / (y1 - y0) + x0)
        return m

    def img(self):
        return Image.fromarray(self.a, "RGBA")


def grow4(m):
    p = np.pad(m, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:] | m


def ease(t):
    t = min(1.0, max(0.0, t))
    return 1.0 - (1.0 - t) ** 3


def crystal(cv, bx, by, tx, ty, w, hot=0):
    """Kökü (bx,by), ucu (tx,ty) olan yüzeyli kristal; w = en geniş yeri. hot: 1 = beyaza yakın (ilk kare)."""
    dx, dy = tx - bx, ty - by
    ln = math.hypot(dx, dy)
    if ln < 4.0 or w < 2.2:
        return
    ux, uy = dx / ln, dy / ln
    px, py = -uy, ux
    if px * -0.6 + py * -0.8 < 0:
        px, py = -px, -py
    h = w / 2.0

    def P(s, k):
        return (bx + ux * ln * s + px * h * k, by + uy * ln * s + py * h * k)

    tip, foot = P(1.0, 0.12), P(0.0, 0.0)
    l0, l1 = P(0.04, 0.62), P(0.62, 1.0)
    r0, r1 = P(0.04, -0.62), P(0.54, -1.0)
    ridge0, ridge1 = P(0.0, 0.05), P(0.7, -0.05)
    body = cv.poly([foot, l0, l1, tip, r1, r0])
    if body.sum() < 6:
        return
    cv.put(grow4(body), G_LINE if hot else LINE)
    tones = (WHITE, PALE, PALE, LITE) if hot else (PALE, LITE, MID, DEEP)
    cv.put(body, tones[2])
    cv.put(body & cv.poly([ridge0, l0, l1, tip, ridge1]), tones[1])
    cv.put(body & cv.poly([l1, tip, ridge1]), tones[0])
    cv.put(body & cv.poly([ridge0, ridge1, r1, r0]), tones[2])
    cv.put(body & cv.poly([P(0.0, -0.3), P(0.42, -0.5), r1, r0]), tones[3])
    if w >= 7 and not hot:
        cv.put(body & cv.poly([P(0.3, 0.45), P(0.62, 0.62), P(0.6, 0.9), P(0.26, 0.72)]), WHITE)


def shard(cv, x, y, size, ang):
    """Uçan köşeli kırık: üç yüzeyli küçük üçgenimsi parça."""
    if size < 3.0:
        return
    c, s = math.cos(ang), math.sin(ang)

    def P(a, b):
        return (x + (a * c - b * s) * size, y + (a * s + b * c) * size)

    A, B, C, D, O = P(1.0, 0.0), P(-0.2, 0.62), P(-0.85, -0.1), P(0.05, -0.58), P(-0.05, 0.02)
    body = cv.poly([A, B, C, D])
    if body.sum() < 5:
        return
    cv.put(grow4(body), LINE)
    faces = [([A, B, O], 0), ([B, C, O], 1), ([C, D, O], 2), ([D, A, O], 3)]
    cv.put(body, MID)
    for pts, _i in faces:
        mx = sum(p[0] for p in pts[:2]) / 2 - x
        my = sum(p[1] for p in pts[:2]) / 2 - y
        lit = (-0.6 * mx - 0.8 * my) / max(1.0, size)
        cv.put(body & cv.poly(pts), WHITE if lit > 0.3 else LITE if lit > 0.0 else MID if lit > -0.3 else DEEP)


def star_pts(rng, n, r, sq, lo=0.62, hi=1.0):
    out = []
    for k in range(n * 2):
        a = TAU * (k + rng.uniform(-0.28, 0.28)) / (n * 2)
        q = r * (rng.uniform(0.9, 1.0) * hi if k % 2 == 0 else rng.uniform(0.94, 1.08) * lo)
        out.append((math.cos(a) * q, math.sin(a) * q * sq))
    return out


def ground(R):
    rng = random.Random(R * 7 + 3)
    W, H = int(2 * R + 8), int(2 * R * RY + 10) // 2 * 2
    edge = star_pts(rng, 11, 1.0, 1.0, 0.86, 1.0)
    seeds = [(0.0, 0.0)]
    for ring, cnt in ((0.36, 6), (0.68, 10), (0.95, 14)):
        off = rng.random()
        for k in range(cnt):
            a = TAU * (k + off + rng.uniform(-0.3, 0.3)) / cnt
            q = ring + rng.uniform(-0.09, 0.09)
            seeds.append((math.cos(a) * q, math.sin(a) * q))
    tone = [rng.randrange(4) for _ in seeds]
    life = [0.95 - 0.5 * math.hypot(*s) + rng.uniform(-0.1, 0.1) for s in seeds]
    base = Cv(W, H)
    D = np.stack([np.hypot(base.X - sx * R, base.Y / RY - sy * R) for sx, sy in seeds])
    order = np.argsort(D, axis=0)
    own = order[0]
    d1 = np.take_along_axis(D, order[:1], 0)[0]
    d2 = np.take_along_axis(D, order[1:2], 0)[0]
    gap = (d2 - d1) / 2.0
    frames = []
    for i in range(N):
        cv = Cv(W, H)
        g = (0.42, 0.8, 1.0)[i] if i < 3 else 1.0
        area = cv.poly([(x * R * g, y * R * RY * g) for x, y in edge])
        if i == 0:
            cv.put(area, PALE)
            cv.put(cv.poly([(x * R * g * 0.7, y * R * RY * g * 0.7) for x, y in edge]), WHITE)
        else:
            t = max(0.0, (i - 4) / float(N - 5))
            keep = np.zeros_like(area)
            for k in range(len(seeds)):
                m = area & (own == k)
                if not m.any():
                    continue
                cut = 0.0
                if i > 4:
                    cut = max(0.0, t - (1.0 - life[k]) * 0.45) / max(0.05, life[k]) * R * 0.24
                m &= gap > cut
                if i > 4 and (m.sum() < 12 or not (m & ~grow4(~m)).any()):
                    continue
                cv.put(m, G_TONES[min(3, tone[k] + 1)] if i < 3 else G_TONES[tone[k]])
                rim = m & ~(np.pad(m, 1)[2:, 1:-1])
                keep |= m
                if i > 4:
                    cv.put(m & ~(np.pad(m, 1)[:-2, 1:-1]), WHITE)
                    cv.put(rim, G_LINE)
            if i <= 4:
                crack = area & (gap < 0.75)
                cv.put(crack, WHITE)
                inner = area.copy()
                for _ in range(2):
                    inner &= ~grow4(~inner)
                cv.put(area & ~inner, WHITE)
            if 2 <= i <= 4:
                cv.put(grow4(keep) & ~keep, G_LINE)
        frames.append(cv.img())
    return frames


def plan(R, freeze):
    """Kristaller: (yön, kök uzaklığı, boy, yükseklik, en) - elle dengelenmiş düzensizlik."""
    rng = random.Random((R + 11) * (5 if freeze else 3))
    out = []
    n = {52: 7, 70: 9, 88: 11}[R] + (2 if freeze else 0)
    for k in range(n):
        a = TAU * (k + rng.uniform(-0.36, 0.36)) / n + 0.35
        big = k % 2 == 0
        vary = (1.18, 0.8, 0.82, 1.2, 1.05, 0.62, 0.74, 1.0, 1.15, 0.7, 0.9, 1.1, 0.8)[k]
        ln = R * (0.5 if big else 0.36) * vary
        up = R * (0.3 if big else 0.18) * vary * (1.35 if freeze else 1.0)
        front = max(0.0, math.sin(a))
        up *= 1.0 - 0.75 * front
        ln *= 1.0 + 0.3 * front
        w = (R * 0.075 + 5.2) * (1.0 if big else 0.76) * (1.12 if freeze else 1.0) * (0.55 + 0.45 * vary)
        out.append([a, R * (0.1 if big else 0.2), ln, up, w, 0.0])
    tall = [(-0.10, -0.06, -0.14, 0.62, 1.25), (0.13, 0.0, 0.2, 0.48, 1.05), (-0.2, 0.05, -0.34, 0.36, 0.9)]
    if not freeze:
        tall = [(-0.03, 0.05, 0.3, 0.34, 1.0), (-0.12, 0.08, -0.3, 0.24, 0.8)]
    if tall:
        for (ox, oy, lean, hh, ww) in tall:
            out.append([None, (ox * R, oy * R), lean * R * 0.6, hh * R * 1.05, (R * 0.075 + 5.2) * ww * 1.15, 0.0])
    return out


def top(R, freeze):
    rng = random.Random(R * 13 + (1 if freeze else 0))
    cr = plan(R, freeze)
    W = int(2 * R + 20)
    H = int(2 * (R * (0.98 if freeze else 0.82) + 12))
    items = []
    for c in cr:
        if c[0] is None:
            (bx, by), lean, hh, w = c[1], c[2], c[3], c[4]
            tx, ty = bx + lean, by - hh
        else:
            a, d, ln, up, w = c[:5]
            bx, by = math.cos(a) * d, math.sin(a) * d * RY
            tx, ty = bx + math.cos(a) * ln, by + math.sin(a) * ln * RY - up
        items.append((by, bx, tx, ty, w))
    items.sort(key=lambda q: q[0])
    snap = 6 if freeze else 5
    bits = []
    for (by, bx, tx, ty, w) in items:
        for s in (0.3, 0.68, 0.95) if w > R * 0.075 + 4.6 else (0.4, 0.85):
            x, y = bx + (tx - bx) * s, by + (ty - by) * s
            a = math.atan2(ty - by, tx - bx) + rng.uniform(-0.35, 0.35)
            v = R * rng.uniform(0.045, 0.085)
            vx, vy = math.cos(a) * v, math.sin(a) * v * 0.55 - rng.uniform(0.6, 1.6)
            bits.append((x, y, vx, vy, w * (0.72 if s < 0.8 else 0.5), rng.uniform(0, TAU), rng.uniform(-0.5, 0.5), rng.uniform(0.75, 1.15)))
    spray = []
    for _k in range(6 + R // 16):
        a = TAU * (_k + rng.uniform(-0.35, 0.35)) / (6 + R // 16)
        v = R * rng.uniform(0.15, 0.2)
        spray.append((math.cos(a) * v, math.sin(a) * v * RY - R * 0.045, rng.uniform(3.6, 5.2), rng.uniform(0, TAU), rng.uniform(-0.6, 0.6)))
    flash = star_pts(rng, 8, 1.0, 0.8, 0.52, 1.0)
    frames = []
    for i in range(N):
        cv = Cv(W, H)
        if i == 0:
            cv.put(cv.poly([(x * R * 0.42, y * R * 0.42 - 4) for x, y in flash]), LITE)
            cv.put(cv.poly([(x * R * 0.31, y * R * 0.31 - 4) for x, y in flash]), WHITE)
        elif i < snap:
            g = (0, 0.66, 1.06, 1.0, 1.0, 1.0)[i]
            for (by, bx, tx, ty, w) in items:
                crystal(cv, bx, by, bx + (tx - bx) * g, by + (ty - by) * g, w * (0.85 if i == 1 else 1.0), hot=1 if i == 1 else 0)
        else:
            k = i - snap + 1
            q = k / float(N - snap + 1)
            for (x, y, vx, vy, s, a, va, lf) in bits:
                dist = sum(0.86 ** j for j in range(k))
                shard(cv, x + vx * dist, y + vy * dist + 0.16 * k * k, s * (1.0 - (q / lf) ** 1.6) if q < lf else 0, a + va * k)
        if 2 <= i <= 6:
            for (vx, vy, s, a, va) in spray:
                dist = sum(0.84 ** j for j in range(i)) + 1.0
                shard(cv, vx * dist, vy * dist + 0.2 * i * i - 3, s * (1.0 - (i / 8.0) ** 2), a + va * i)
        frames.append(cv.img())
    return frames


def save(name, frames):
    w, h = frames[0].size
    for k, f in enumerate(frames):
        a = np.array(f)[..., 3]
        if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
            print("KENAR", name, k)
    st = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        st.paste(f, (i * w, 0))
    st.save(os.path.join(OUT, name + "_sheet.png"), optimize=True)
    t = '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/enchant/%s_sheet.png" id="1"]\n\n' % name
    for i in range(len(frames)):
        t += '[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, 0, %d, %d)\n\n' % (i, i * w, w, h)
    fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(len(frames)))
    t += '[resource]\nanimations = [{\n"frames": [%s],\n"loop": false,\n"name": &"play",\n"speed": %.1f\n}]\n' % (fr, FPS)
    with open(os.path.join(OUT, name + "_frames.tres"), "w", encoding="utf8", newline="\n") as fh:
        fh.write(t)
    print(name, len(frames), w, h)


if __name__ == "__main__":
    for R in RADII:
        save("buz_zemin_%d" % R, ground(R))
        save("buz_patlama_%d" % R, top(R, False))
        save("buz_donma_%d" % R, top(R, True))
