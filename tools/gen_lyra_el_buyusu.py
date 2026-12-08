#!/usr/bin/env python3
"""Lyra Meteor Patlamasi: havaya kalkmis ellerdeki buyu (2026-12-07). Karakter pikseli, meteor paleti, benek/dither YOK.

assets/fx/buyucu/
  r_hand_flame.png  12 kare 17x23, dongu: avucta yanan alev topu; tutunma noktasi = avuc (alt orta, satir 21)
  r_hand_draw.png   15 kare 49x49, dongu: DIS yandan ele cekilen kor zerreleri (can cubuguna / yuze binmez); merkez = alev topu
  r_hand_bolt.png    8 kare 13x72, tek: meteor cagrilirken elden goge firlayan kor; tutunma noktasi = avuc (alt orta)
scripts/fx_buyucu_meteor_channel.gd kullanir (kare sayilari scripts/buyucu_fx.gd SHEETS).
Kullanim (repo kokunden): python tools/gen_lyra_el_buyusu.py [--onizle cikti.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "fx", "buyucu")
TAU = math.tau
FIRE = [(86, 18, 20), (182, 44, 28), (236, 112, 36), (255, 186, 64), (255, 242, 178)]


def blank(w, h):
    return np.full((h, w), -1, int)


def to_rgba(tone):
    out = np.zeros(tone.shape + (4,), np.uint8)
    for t in range(5):
        out[tone == t] = FIRE[t] + (255,)
    return out


def outline(tone):
    f = tone >= 0
    o = np.zeros_like(f)
    o[1:] |= f[:-1]
    o[:-1] |= f[1:]
    o[:, 1:] |= f[:, :-1]
    o[:, :-1] |= f[:, 1:]
    tone[o & ~f] = 0


def dot(tone, x, y, t):
    xi, yi = int(math.floor(x)), int(math.floor(y))
    if 0 <= yi < tone.shape[0] and 0 <= xi < tone.shape[1]:
        tone[yi, xi] = max(tone[yi, xi], t)


def flame_frame(k, n):
    w, h = 17, 23
    tone = blank(w, h)
    ph = TAU * k / n
    cx, base = 8.5, 20.0
    height = 11.6 + 1.2 * math.sin(ph * 2.0 + 0.6)
    for y in range(h):
        t = (base - (y + 0.5)) / height
        if t < 0.0 or t > 1.0:
            continue
        half = 3.9 * math.pow(math.sin(math.pi * min(1.0, math.pow(t, 0.62))), 0.8)
        if t < 0.34:
            half = max(half, 3.9 * math.sqrt(max(0.0, 1.0 - ((t - 0.3) / 0.32) ** 2)))
        sway = (1.9 * math.sin(ph - t * 4.2) + 0.7 * math.sin(ph * 2 - t * 6.0)) * t * t * 1.3
        for x in range(w):
            d = abs(x + 0.5 - cx - sway)
            if d > half:
                continue
            inner = 1.0 - d / max(half, 0.5)
            heat = inner * (1.15 - t * 0.95)
            v = 1
            if heat > 0.16:
                v = 2
            if heat > 0.42:
                v = 3
            if heat > 0.66 and t < 0.5:
                v = 4
            tone[y, x] = v
    side = k % n
    for s0, sx in ((0, -1), (n // 2, 1)):
        a = ((side - s0) % n) / n
        if a < 0.55:
            px = cx + sx * (3.6 + a * 3.0)
            py = base - 5.0 - a * 10.0
            dot(tone, px, py, 3 if a < 0.3 else 2)
    body = tone.copy()
    outline(body)
    body[tone >= 0] = tone[tone >= 0]
    return body


def draw_frame(k, n):
    w = h = 49
    tone = blank(w, h)
    c = 24.5
    for i in range(6):
        u = ((k / n) + i / 6.0) % 1.0
        a0 = [2.0, 3.3, 2.55, 3.8, 1.7, 3.0][i]
        for tail in range(5):
            v = u - tail * 0.022
            if v < 0.0 or u > 0.97:
                continue
            e = v * v
            r = 22.0 * (1.0 - e) + 3.0
            a = a0 + 0.5 * e
            lvl = 3 if u > 0.55 else 2
            if tail == 0:
                lvl += 1
            if tail >= 3:
                lvl -= 1
            if u < 0.12:
                lvl = 1 if tail == 0 else -1
            if lvl > 0:
                dot(tone, c + math.cos(a) * r, c + math.sin(a) * r * 0.9, lvl)
    return tone


def bolt_frame(k):
    w, h = 13, 72
    tone = blank(w, h)
    cx, base = 6, 68
    head = [4, 16, 31, 45, 57, 64, 66, 66][k]
    tail = [3, 13, 22, 24, 18, 9, 0, 0][k]
    if k < 6:
        for i in range(tail + 1):
            y = base - head + 2 + i
            if y > base:
                break
            f = i / max(1, tail)
            wd = 1 if f < 0.55 else 0
            for dx in range(-wd, wd + 1):
                v = 4 if f < 0.2 and dx == 0 else (3 if f < 0.45 else (2 if f < 0.8 else 1))
                if dx != 0:
                    v = max(1, v - 1)
                if 0 <= y < h:
                    tone[y, cx + dx] = max(tone[y, cx + dx], v)
        hy = base - head
        for (dx, dy, v) in ((0, -1, 3), (0, 0, 4), (-1, 0, 3), (1, 0, 3), (0, 1, 4), (-1, 1, 3), (1, 1, 3), (0, 2, 4)):
            if 0 <= hy + dy < h:
                tone[hy + dy, cx + dx] = max(tone[hy + dy, cx + dx], v)
        full = tone.copy()
        outline(full)
        full[tone >= 0] = tone[tone >= 0]
        tone = full
    if k < 2:
        ln = [5, 3][k]
        for i in range(-ln, ln + 1):
            dot(tone, cx + i + 0.5, base - 5 + 0.5, 4 if abs(i) < 2 else 3)
    for (s, sx, sy) in ((1, -3, 22), (2, 3, 34), (3, -2, 48), (4, 3, 58), (3, 2, 14)):
        a = k - s
        if 0 <= a <= 3:
            dot(tone, cx + sx + 0.5, base - sy - a * 2 + 0.5, [4, 3, 2, 1][a])
    return tone


def strip(frames):
    return np.concatenate([to_rgba(f) for f in frames], axis=1)


SHEETS = {
    "r_hand_flame": lambda: [flame_frame(k, 12) for k in range(12)],
    "r_hand_draw": lambda: [draw_frame(k, 15) for k in range(15)],
    "r_hand_bolt": lambda: [bolt_frame(k) for k in range(8)],
}

if __name__ == "__main__":
    made = {n: strip(f()) for n, f in SHEETS.items()}
    if "--onizle" in sys.argv:
        k = 3
        W = max(a.shape[1] for a in made.values()) * k
        H = sum(a.shape[0] * k + 8 for a in made.values())
        im = Image.new("RGBA", (W, H), (104, 140, 88, 255))
        y = 0
        for a in made.values():
            im.alpha_composite(Image.fromarray(a).resize((a.shape[1] * k, a.shape[0] * k), 0), (0, y))
            y += a.shape[0] * k + 8
        im.convert("RGB").save(sys.argv[sys.argv.index("--onizle") + 1])
    else:
        for n, a in made.items():
            Image.fromarray(a).save(os.path.join(OUT, n + ".png"))
            print(n, a.shape[1], a.shape[0])
