"""Pixie guclendirme taslaklari icin sayfalar (yalniz prototip)."""
import math, os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".."))
import import_pixie as P
OUT = os.path.join(HERE, "sheets")
small = P.load_small("C:/Users/perva/Desktop/Pixie.png")


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def tone(v, ramp, alpha):
    out = np.zeros(v.shape + (4,), np.uint8)
    for t, c, a in zip(*(ramp and ([r[0] for r in ramp], [hx(r[1]) for r in ramp], alpha))):
        out[v >= t] = c + (a,)
    return out


def sheet(name, frames):
    Image.fromarray(np.concatenate(frames, 1)).save(os.path.join(OUT, name + ".png"))


# --- odunc kanat: Pixie'nin kanat bicimi, isiktan
def light(cell):
    out = np.zeros_like(cell)
    for src, col, a in ((P.OUT, "c04fc4", 235), (P.EDGE, "ee8fe0", 215), (P.MID, "ffc9f2", 190), (P.LIT, "fff2fc", 200)):
        m = P.among(cell, (src,))
        out[m] = hx(col) + (a,)
    return out


full = P.split(P.frame(small, 4))[1]
rows = []
for d in ("down", "left", "right", "up"):
    fr = []
    for i in range(8):
        b = math.cos(2 * math.pi * i / 8)
        if d in ("down", "up"):
            c = P.wings_front(full, b)
        else:
            back = 1 if d == "left" else -1
            wing = P.split(P.frame(small, 52 if d == "left" else 58))[1]
            c = P.wings_side(wing, (23 if d == "left" else 24, 29), back, b)
            c = np.roll(c, -3, axis=0)
        fr.append(light(c))
    rows.append(np.concatenate(fr, 1))
Image.fromarray(np.concatenate(rows, 0)).save(os.path.join(OUT, "kanat.png"))

# --- alev halesi 44x60, 20 kare, dongulu (yukari kayan yumusak gurultu)
W, H, N = 44, 60, 20
gy, gx = np.mgrid[0:H, 0:W] + 0.5
x, up = gx - W / 2, (H - 5) - gy
rng = np.random.default_rng(9)
PER = 5
g1, g2 = rng.random((PER, 16)), rng.random((PER * 2, 24))


def noise(g, u, v):
    n, m = g.shape
    u, v = u % m, v % n
    iu, iv = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - iu, v - iv
    fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
    c = lambda i, j: g[(iv + j) % n, (iu + i) % m]
    return (c(0, 0) * (1 - fu) + c(1, 0) * fu) * (1 - fv) + (c(0, 1) * (1 - fu) + c(1, 1) * fu) * fv


def cleaned(v, t, least=9):
    seen = v < t
    for y0, x0 in zip(*np.nonzero(~seen)):
        if seen[y0, x0]:
            continue
        st, blob = [(y0, x0)], []
        seen[y0, x0] = True
        while st:
            y, xx = st.pop()
            blob.append((y, xx))
            for yy, x2 in ((y + 1, xx), (y - 1, xx), (y, xx + 1), (y, xx - 1)):
                if 0 <= yy < v.shape[0] and 0 <= x2 < v.shape[1] and not seen[yy, x2]:
                    seen[yy, x2] = True
                    st.append((yy, x2))
        if len(blob) < least:
            for q in blob:
                v[q] = 0
    return v


fr = []
for f in range(N):
    q = f / N
    n = 0.65 * noise(g1, x / 5.2 + 8, up / 10.5 - q * PER) + 0.35 * noise(g2, x / 3.4 + 12, up / 6.0 - q * PER * 2)
    wide = 16.5 * np.clip(1 - np.maximum(up, 0) / 62, 0.05, 1) ** 0.8
    v = 0.98 - (np.abs(x) / wide) ** 2.2 * 0.62 - np.maximum(up, 0) / 47 + (n - 0.5) * (0.55 + np.clip(up, 0, 40) / 34)
    v = np.where(up < 0, v - (up / 4.0) ** 2 * 0.9 - (x / 15) ** 2 * 0.4, v)
    fr.append(tone(cleaned(v, 0.20), [(0.20, "9b2fa8"), (0.40, "e04fb4"), (0.66, "ff93c4"), (0.98, "ffe3ee")], [190, 210, 225, 235]))
sheet("alev", fr)

# --- cicek: ayak altinda acilan isik yapraklari 72x40, 20 kare
W2, H2, N2 = 72, 40, 20
gy, gx = np.mgrid[0:H2, 0:W2] + 0.5
px, py = gx - W2 / 2, (gy - H2 / 2) / 0.52
r = np.hypot(px, py)
fr = []
for f in range(N2):
    q = f / N2
    open_ = 1 + 0.12 * math.exp(-((q - 0.15) / 0.12) ** 2)
    lit = np.zeros((H2, W2))
    for n, R, rot, k in ((7, 31, math.pi / 2, 0.62), (7, 20, math.pi / 2 + math.pi / 7, 0.95)):
        for i in range(n):
            a = rot + 2 * math.pi * i / n
            u, w = px * math.cos(a) + py * math.sin(a), -px * math.sin(a) + py * math.cos(a)
            t = np.clip(u / (R * open_), 0, 1)
            half = R * 0.30 * np.sin(np.pi * t ** 0.8) ** 0.7
            e = np.where((u > 0) & (u < R * open_), 1 - np.abs(w) / np.maximum(half, 1e-3), 0)
            m = e > 0
            lit[m] = np.minimum(1.0, 0.12 + e[m] ** 0.7 * k * (1.0 - 0.35 * t[m]))
    c = r < 6.5
    lit[c] = 1.0
    wave = np.exp(-((r - 38 * q) / 5) ** 2) * (1 - q)
    lit = np.where(lit > 0, lit + 0.3 * wave, 0)
    fr.append(tone(lit, [(0.02, "2c8a48"), (0.30, "59c95a"), (0.58, "aeee84"), (0.90, "f7ffe4")], [185, 205, 220, 240]))
sheet("cicek", fr)

# --- dolgun yildiz vurus 25x25, 6 kare
S = 25
gy, gx = np.mgrid[0:S, 0:S] + 0.5 - S / 2
RAMP = [(0.02, "a637ae"), (0.20, "ec6fd6"), (0.42, "ffc0ef"), (0.62, "fffafd")]


def yildiz(R, dx=0.0, dy=0.0, p=0.66):
    return 1 - ((np.abs(gx - dx) / R) ** p + (np.abs(gy - dy) / R) ** p)


fr = [tone(1 - np.hypot(gx, gy) / 5.5, RAMP, [255] * 4), tone(yildiz(10.5), RAMP, [255] * 4), tone(yildiz(12.4), RAMP, [255] * 4)]
for R, inner, d in ((12.4, 7.0, 0.8), (11.5, 9.0, 1.6), (10.0, 9.4, 2.3)):
    v = yildiz(R)
    v[(yildiz(inner, d, d, 0.8) > 0)] = 0
    fr.append(tone(cleaned(np.where(v > 0, v + 0.12, 0), 0.02, 4), RAMP[:3], [255] * 3))
sheet("vurus", fr)

# --- isik kilici 7x17
B = ["...a...", "..aba..", "..aba..", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", "aabcbaa", "addddda", ".aadaa.", "..ada..", "...a..."]
C = {"a": "9a2f9c", "b": "ff93cf", "c": "fff4fb", "d": "ffd27a"}
im = np.zeros((17, 7, 4), np.uint8)
for y, l in enumerate(B):
    for xx, ch in enumerate(l):
        if ch != ".":
            im[y, xx] = hx(C[ch]) + (255,)
sheet("kilic", [im])

# --- minik peri 15x13, 4 kare
F = [["ww.........ww", "wvw.......wvw", ".wvw.....wvw.", "..wvw.a.wvw..", "...wabbbaw...", "....abccba...", "....abccba...", "...wabbbaw...", "..ww.aaa.ww..", "............."],
     [".............", "ww.........ww", "wvvw.....wvvw", ".wvvw.a.wvvw.", "..wwabbbaww..", "....abccba...", "....abccba...", "...wabbbaw...", "...w.aaa.w...", "............."],
     [".............", ".............", ".............", "......a......", ".wwwabbbawww.", "wvvvabccbvvvw", ".wwwabccbwww.", "....abbba....", ".....aaa.....", "............."],
     [".............", ".............", ".............", "......a......", "....abbba....", ".wwwabccbwww.", "wvvwabccbwvvw", "ww..abbba..ww", ".....aaa.....", "............."]]
C = {"a": ("c44fd0", 255), "b": ("ffb0ee", 255), "c": ("ffffff", 255), "w": ("e8a8f4", 235), "v": ("fff0ff", 200)}
fr = []
for rows_ in F:
    im = np.zeros((10, 13, 4), np.uint8)
    for y, l in enumerate(rows_):
        for xx, ch in enumerate(l):
            if ch != ".":
                im[y, xx] = hx(C[ch][0]) + (C[ch][1],)
    fr.append(im)
sheet("peri", fr)
# --- topuk kanadi 9x7, 3 kare
A = [["......www", "....wwvvw", "..wwvvvw.", ".wvvvww..", "wvvww....", ".ww......", "........."], [".........", "...wwwww.", ".wwvvvvvw", "wvvvvwww.", ".wwww....", ".........", "........."], [".........", ".........", ".www.....", "wvvvwww..", ".wwvvvvw.", "...wwwww.", "........."]]
C = {"w": ("c768d8", 245), "v": ("fff0ff", 235)}
fr = []
for rows_ in A:
    im = np.zeros((7, 9, 4), np.uint8)
    for y, l in enumerate(rows_):
        for xx, ch in enumerate(l):
            if ch != ".":
                im[y, xx] = hx(C[ch][0]) + (C[ch][1],)
    fr.append(im)
sheet("topuk", fr)
