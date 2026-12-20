# -*- coding: utf-8 -*-
"""TIRPAN yeni savurus efekti PROTOTIPI "Hasat Hilali" (2026-12-18, oyuna bagli DEGIL).

Eski "Kara Hasat" (madde 512) kirmizi-mor ince halkalardi; tirpan cizimi ise artik zeytin-siyah bicak + acik kemik yesili parlama.
Yeni efekt bicagin KENDI renklerinden dolu, ucu sivri tek hilal: dis kenar parlak, ice dogru kararir, sonunda seritlere ayrilip incelir.
Cerceve tirpan_reap_math.gd ile ayni: merkez = hedef + ANCHOR, +x saldiri yonu, +y bicak tarafi, 1 px = 0,575 dunya px, FX_AT'ta baslar.
Cikti: out/trail.png, out/top.png (yan yana kareler, 60 fps) + out/meta.json.  Calistirma: python -I savurus_ciz.py
"""
import json, math, os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
PX = 0.575
FPS = 60
FX_AT, T0, T1, TF = 0.13, 0.17, 0.27, 0.33
HIT = 0.2345
HW, HH = 112, 76
D2R = math.pi / 180.0


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))


WHITE, BONE, SAGE, OLIVE, MOSS, DEEP, INK = (hx(c) for c in (
    "#fbffe6", "#d7e6af", "#a3b17f", "#5f6b48", "#36402a", "#1c2416", "#0b0f06"))
RAMP = [WHITE, BONE, SAGE, OLIVE, MOSS, DEEP]

ys, xs = np.mgrid[0:HH * 2, 0:HW * 2]
GX, GY = xs + 0.5 - HW, ys + 0.5 - HH
CX, CY = -24.0 / PX, -1.0 / PX
RR = np.hypot(GX - CX, GY - CY)
TH = np.degrees(np.arctan2(GY - CY, GX - CX))


def clamp01(v):
    return np.clip(v, 0.0, 1.0)


def shaft(t):
    if t < FX_AT:
        return -150.0
    if t < T0:
        return -150.0 - 12.0 * (0.5 - 0.5 * math.cos(math.pi * (t - FX_AT) / (T0 - FX_AT)))
    if t < T1:
        x = (t - T0) / (T1 - T0)
        return -162.0 + 260.0 * (0.3 * x + 0.7 * x * x)
    return 98.0 + 22.0 * math.sin(min(1.0, (t - T1) / (TF - T1)) * math.pi * 0.5)


def grip(t):
    if t < T0:
        return -28.0, -6.0
    if t < T1:
        x = (t - T0) / (T1 - T0)
        e = 0.3 * x + 0.7 * x * x
        return -28.0 + 6.0 * e, -6.0 + 8.0 * e
    return -22.0, 2.0


def tip(t):
    a = (shaft(t) + 42.0) * D2R
    g = grip(t)
    return g[0] / PX + math.cos(a) * 38.0, g[1] / PX + math.sin(a) * 38.0


def canvas():
    return np.zeros((HH * 2, HW * 2, 4), np.float32)


def grow(m):
    o = m.copy()
    o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    return o


def paint(L, m, col, a=1.0):
    L[m, :3] = col
    L[m, 3] = 255.0 * a


def clean(m, least):
    """8 komsulu parcalardan `least` pikselden kucukleri sil (tek tuk nokta kalmasin)."""
    o = m.copy()
    left = set(zip(*(v.tolist() for v in np.nonzero(m))))
    while left:
        st = [left.pop()]
        part = list(st)
        while st:
            y, x = st.pop()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    q = (y + dy, x + dx)
                    if q in left:
                        left.remove(q); st.append(q); part.append(q)
        if len(part) < least:
            for y, x in part:
                o[y, x] = False
    return o


START = -162.0 + 40.0
SPAN = 238.0


def crescent(L, t):
    if t <= T0 + 0.012 or t >= T1 + 0.19:
        return
    head = shaft(t) + 44.0
    e = clamp01((t - T1) / 0.19)
    span = min(SPAN, head - START)
    span *= 1.0 - 0.42 * e ** 1.4
    if span < 8:
        return
    s = ((head - TH) % 360.0) / span
    ok = s < 1.0
    s = np.where(ok, s, 1.0)
    out = 57.0 - 5.0 * s + 5.0 * e
    wmax = 23.0 * min(1.0, span / 80.0)
    nose = np.sin(clamp01(s * span / 78.0) * math.pi * 0.5) ** 0.7
    w = wmax * nose * (1.0 - s) ** 0.75 * (1.0 - 0.45 * e)
    d = np.where(w > 0.3, (out - RR) / np.maximum(w, 0.3), 9.0)
    ok &= (d >= 0.0) & (d < 1.0) & (w > 1.0)
    split = clamp01((s - 0.30) / 0.6) * 0.5 + 1.1 * e
    for at, k in ((0.40, 0.15), (0.72, 0.20)):
        ok &= ~((np.abs(d - at) < k * split) & (split * k * w > 0.45))
    tone = d * 3.9 + s * 1.7 + e * 1.8
    ok = clean(ok, 26)
    edge = (out - RR < 2.3) & (s < 0.62 - 0.5 * e)
    idx = np.clip(np.floor(tone + 0.55), 1, 5).astype(int)
    idx = np.where(edge, 0, idx)
    al = [1.0, 1.0, 0.96, 0.92, 0.86, 0.80]
    fade = 1.0 if e < 0.45 else (0.8 if e < 0.65 else (0.55 if e < 0.85 else 0.3))
    ol = grow(ok) & ~ok & (s < 0.8)
    paint(L, ol, INK, 0.85 * fade)
    for i in range(6):
        paint(L, ok & (idx == i), RAMP[i], al[i] * fade)


def star(L, x, y, r, a=1.0):
    X, Y = np.abs(GX - x), np.abs(GY - y)
    m = (X / r) ** 0.5 + (Y / r) ** 0.5 < 1.0
    paint(L, grow(m) & ~m, BONE, 0.55 * a)
    paint(L, m, WHITE, a)


WINDS = [  # (yaricap, hilalin basindan geride, boy derece, kalinlik)
    (63.5, 26.0, 74.0, 2.6), (68.0, 66.0, 46.0, 2.0),
]


def winds(L, t):
    if t <= T0 + 0.045 or t >= T1 + 0.15:
        return
    e = clamp01((t - T1) / 0.15)
    for R, lag, ln, w in WINDS:
        mid = shaft(t) + 44.0 - lag - ln * 0.5 - 10.0 * e
        ln2 = min(ln, (mid - START) * 2.0) * (1.0 - 0.5 * e)
        if ln2 < 10.0:
            continue
        u = np.abs((TH - mid + 180.0) % 360.0 - 180.0) / (ln2 * 0.5)
        half = w * 0.5 * np.sqrt(clamp01(1.0 - u)) * (1.0 - 0.35 * e) + 0.2
        m = clean((u < 1.0) & (np.abs(RR - R - 4.0 * e) < half), 8)
        paint(L, m, BONE if e < 0.4 else SAGE, 0.9 if e < 0.4 else (0.65 if e < 0.75 else 0.35))


def impact(L, t):
    k = (t - HIT + 0.012) / 0.10
    if 0.0 < k < 1.0:
        star(L, 0.0, 0.0, 4.0 + 15.0 * math.sin(math.sqrt(k) * math.pi))


def glint(L, t):
    k = (t - (FX_AT + 0.008)) / 0.062
    if 0.0 < k < 1.0:
        x, y = tip(t)
        star(L, x, y, 3.0 + 9.0 * math.sin(k * math.pi))


def main():
    os.makedirs(OUT, exist_ok=True)
    n = int(math.ceil((T1 + 0.18 - FX_AT) * FPS)) + 2
    trail, top = [], []
    for i in range(n):
        t = FX_AT + (i + 0.5) / FPS
        A, B = canvas(), canvas()
        winds(A, t); crescent(A, t)
        glint(B, t); impact(B, t)
        trail.append(A); top.append(B)
    for name, fr in (("trail", trail), ("top", top)):
        for f in fr:
            a = f[..., 3]
            assert a[0].max() == a[-1].max() == a[:, 0].max() == a[:, -1].max() == 0, name + " tuvale sigmiyor"
        Image.fromarray(np.concatenate(fr, 1).round().astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"))
    json.dump({"w": HW * 2, "h": HH * 2, "n": n, "fps": FPS}, open(os.path.join(OUT, "meta.json"), "w"))
    S = 3
    cols = 5
    sh = Image.new("RGBA", (HW * 2 * S * cols // 2, HH * 2 * S * ((n + cols - 1) // cols) // 2), hx("#5c8a48") + (255,))
    for i in range(n):
        im = Image.fromarray(trail[i].round().astype(np.uint8), "RGBA")
        im.alpha_composite(Image.fromarray(top[i].round().astype(np.uint8), "RGBA"))
        im = im.resize((HW * S, HH * S), 0)
        sh.alpha_composite(im, ((i % cols) * HW * S, (i // cols) * HH * S))
    sh.save(os.path.join(OUT, "kareler_ham.png"))
    print(n, sh.size)


if __name__ == "__main__":
    main()
