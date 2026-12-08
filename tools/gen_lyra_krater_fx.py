#!/usr/bin/env python3
"""Lyra "Ates ve Buz" finali (buyucu_rf): meteor krateri "Soguyan Lav" (2026-12-07, prototip D secildi).

assets/fx/evolution/buyucu_crater_sheet.png (8 sutun, kare 152x104) + buyucu_crater_frames.tres, 12 fps:
  in   5 kare  : erimis golet acilir
  loop 30 kare : kayan koyu kabuklar, parlak catlaklar, patlayan baloncuk, yukselen kivilcim
  out  9 kare  : catlaklar kapanir, sogur, solar
1 sanat pikseli = 0,903 birim (karakter pikseli); RX 62 px = 56 birim hasar yaricapi. Zemin merkezi karede (76, 60).
scripts/evo_area.gd CRATER_ART_RADIUS / CRATER_GROUND_ART / CRATER_OUT_TIME bu sayilara bagli. Benek / dither yok.
Kullanim (repo kokunden): python tools/gen_lyra_krater_fx.py   (sonra Godot --headless --import)
"""
import math
import os
import random

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "fx", "evolution")
COLS, FPS = 8, 12.0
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


def spark(cv, x, y, k):
    cv.px(x, y, F[4] if k < 0.3 else (F[3] if k < 0.6 else (F[2] if k < 0.85 else F[1])))


def lav():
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


def write(parts):
    frames = [f for _n, fr, _l in parts for f in fr]
    rows = (len(frames) + COLS - 1) // COLS
    sh = np.zeros((rows * H, COLS * W, 4), np.uint8)
    for k, f in enumerate(frames):
        y, x = (k // COLS) * H, (k % COLS) * W
        sh[y:y + H, x:x + W] = f
    Image.fromarray(sh).save(os.path.join(OUT, "buyucu_crater_sheet.png"))
    subs, anims, k = [], [], 0
    for name, fr, loop in parts:
        refs = []
        for _ in fr:
            subs.append('[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, %d, %d, %d)\n'
                        % (k, (k % COLS) * W, (k // COLS) * H, W, H))
            refs.append('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % k)
            k += 1
        anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (", ".join(refs), "true" if loop else "false", name, FPS))
    text = ('[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/evolution/buyucu_crater_sheet.png" id="1"]\n\n'
            + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n")
    with open(os.path.join(OUT, "buyucu_crater_frames.tres"), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("buyucu_crater", sh.shape[1], sh.shape[0], k, "kare")


if __name__ == "__main__":
    i, l, o = lav()
    write([("in", i, False), ("loop", l, True), ("out", o, False)])
