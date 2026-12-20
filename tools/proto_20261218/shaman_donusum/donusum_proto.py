#!/usr/bin/env python3
"""Shaman R - KAYAYLA KAPLANIP GOLEME DONUSME prototipi (2026-12-18; oyuna bagli DEGIL).

Tum tas parcalari oyundaki golem sayfasindan (golem_sheet.png) kesilir; yeni cizim yok. Akis (saniye, R basisindan):
  0.00-0.30  taslar topraktan sokulup Shaman'in cevresinde yukselir
  0.28-0.74  ayaktan basa dogru govdeye yapisir
  0.74-0.90  tas kabuk titrer, aralarindan golemin kor rengi sizar
  0.88-1.36  bacaklar topraktan cikip kabugu yukari iter, govde / kollar / bas / tac / dikenler yerine oturur
  1.36       yere basis: catlak halkasi + cakil
Cikti out/: donusum.gif (x4 yakin + x2 oyun olcegi), yavas.gif (x4, 1/3 hiz), kareler.png
Kullanim: python tools/proto_20261218/shaman_donusum/donusum_proto.py
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261116", "shaman_golem"))
import golem_proto as G  # noqa: E402

OUT = os.path.join(HERE, "out")
TG, TC = G.T_PACK, G.T_CHAR
SHEET = G.load("assets", "characters", "shaman", "golem_sheet.png")
ODAK = G.load("assets", "characters", "shaman", "sheets", "odak.png")
IDLE = G.load("assets", "characters", "shaman", "sheets", "idle.png")
CW, CH = 128, 156
FEET = (64, 90)
SW, SH_ = 150, 120
OX, OY = 75, 96
INK = (35, 32, 32)
AMBER = [(122, 56, 20), (172, 100, 46), (220, 146, 60), (244, 188, 66)]
T_STOMP = 1.36
T_SHED = 1.08
PRE, POST = 0.6, 1.5


def cell(clip_row, f):
    return SHEET.crop((f * CW, clip_row * CH, f * CW + CW, clip_row * CH + CH))


FRONT, BACK = cell(0, 0), cell(3, 0)


def arr(im):
    return np.asarray(im).astype(int).copy()


def is_green(a):
    return (a[..., 3] > 0) & (a[..., 1] > a[..., 2] * 2.2) & (a[..., 1] > a[..., 0] * 1.15)


def is_warm(a):
    return (a[..., 3] > 0) & (a[..., 0] > a[..., 1] * 1.35) & (a[..., 0] > 70)


BODY = None


def body_tones():
    a = arr(BACK)
    m = (a[..., 3] > 0) & ~is_green(a) & ~is_warm(a)
    col, n = np.unique(a[m][:, :3], axis=0, return_counts=True)
    col = col[n > 6]
    return col[np.argsort(col.sum(1))]


BODY = body_tones()
INK = tuple(int(v) for v in BODY[0])


def edge_of(m):
    p = np.pad(m, 1)
    inner = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m & ~inner


def cut(src, cx, cy, rx, ry, seed, lift=0):
    """Golem dokusundan kose kirpik bir tas keser, kenarini golemin kontur rengiyle kapatir; lift = kac ton acik."""
    rnd = random.Random(seed)
    wob = [rnd.uniform(0.86, 1.1) for _ in range(7)]
    a = arr(src)
    w, h = int(rx * 2 + 4), int(ry * 2 + 4)
    x0, y0 = int(cx - w / 2), int(cy - h / 2)
    c = a[y0:y0 + h, x0:x0 + w].copy()
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = (xx + 0.5 - w / 2) / rx, (yy + 0.5 - h / 2) / ry
    an = (np.arctan2(dy, dx) / (2 * math.pi) % 1.0) * 7
    i0 = an.astype(int) % 7
    k = an - an.astype(int)
    wb = np.array(wob)
    r = wb[i0] * (1 - k) + wb[(i0 + 1) % 7] * k
    m = (np.abs(dx) ** 2.5 + np.abs(dy) ** 2.5) ** 0.4 <= r
    bad = is_green(c) | is_warm(c) | (c[..., 3] == 0)
    idx = np.argmin(((c[..., None, :3] - BODY[None, None]) ** 2).sum(-1), axis=-1)
    idx[bad] = len(BODY) // 2
    light = -0.55 * dx - 0.85 * dy
    idx = np.clip(idx, 1, None) + (light > 0.45).astype(int) + (light > 0.85).astype(int) - (light < -0.6).astype(int) + lift
    idx = np.clip(idx, 1, len(BODY) - 1)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = BODY[idx]
    out[..., 3] = np.where(m, 255, 0)
    out[edge_of(m), :3] = INK
    ys, xs = np.nonzero(m)
    return Image.fromarray(out[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA")


def art(src, x0, y0, x1, y1):
    """Ressamin kendi kapali tasi (yumruk / ayak) oldugu gibi."""
    a = arr(src)[y0:y1, x0:x1]
    a[is_green(a)] = 0
    a = a.astype(np.uint8)
    m = a[..., 3] > 0
    a[edge_of(m), :3] = INK
    return Image.fromarray(a, "RGBA")


FISTL, FISTR = art(FRONT, 41, 80, 53, 89), art(BACK, 75, 80, 87, 89)
FOOTL, FOOTR = art(FRONT, 54, 84, 63, 91), art(FRONT, 65, 84, 74, 91)
CHEST_A = cut(BACK, 63, 74, 6, 4.6, 3)
CHEST_B = cut(BACK, 64, 64, 5.4, 4.6, 5)
SLAB_A = cut(BACK, 80, 84, 5.2, 4.2, 9)
SLAB_B = cut(BACK, 47, 84, 5.2, 4.4, 11)
SMALL_A = cut(BACK, 66, 78, 4.2, 3.6, 14)
SMALL_B = cut(BACK, 59, 66, 4.0, 3.6, 15)


def pebble(rows):
    """Kucuk cakil: kontursuz, ustu acik alti koyu (rakam = BODY tonu, '.' = bos)."""
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c != ".":
                im.putpixel((x, y), tuple(int(v) for v in BODY[min(len(BODY) - 1, int(c))]) + (255,))
    return im


_hi, _mid, _lo = len(BODY) - 1, len(BODY) // 2, 1
PEB = [pebble(["%d%d" % (_hi, _mid), "%d%d" % (_mid, _lo)]),
       pebble([".%d%d" % (_hi, _mid), "%d%d%d" % (_hi, _mid, _lo), ".%d%d" % (_lo, _lo)]),
       pebble(["%d%d%d" % (_hi, _hi, _mid), "%d%d%d" % (_mid, _lo, _lo)])]

# (tas, hedef x, hedef y (merkez, ayaga gore), yerden cikis acisi (derece), yaricap)
SHELL = [
    (FOOTL, -5, -3, 205, 25), (FOOTR, 5, -3, -28, 26),
    (FISTL, -7, -8, 165, 30), (FISTR, 7, -8, 18, 30), (CHEST_A, 0, -7, 100, 18),
    (SLAB_A, -5, -13, 225, 32), (SLAB_B, 5, -13, -50, 30),
    (CHEST_B, 0, -14, 70, 23),
    (SMALL_A, -10, -16, 185, 36), (SMALL_B, 10, -16, 0, 36),
    (SLAB_B, -5, -20, 140, 30), (SLAB_A, 5, -20, 40, 30),
    (CHEST_A, 0, -24, 265, 24),
]
N = len(SHELL)
_by_angle = sorted(range(N), key=lambda i: SHELL[i][3] % 360)
T_OUT = [0.0] * N
for _k, _i in enumerate(_by_angle):
    T_OUT[_i] = 0.02 + 0.018 * ((_k * 5) % N)
T_HIT = [0.32 + 0.034 * i for i in range(N)]
FLY = 0.15
T_FULL = T_HIT[-1]


# ------------------------------------------------------------------------------------------------ golem parcalari
PARTS = ("kolL", "kolR", "govde", "bacak", "bas", "tac", "dikenL", "dikenR")
DIRS = ("down", "left", "right", "up")


def segments(d):
    """Golem bekleme karesi 0'i yone gore parcalara boler."""
    a = arr(cell(DIRS.index(d), 0))
    op = a[..., 3] > 0
    yy, xx = np.mgrid[0:CH, 0:CW]
    green, warm = is_green(a), is_warm(a)
    lab = np.full((CH, CW), "", dtype=object)
    if d == "down":
        green &= ~((xx > 56) & (xx < 71) & (yy > 54))
        crown = warm & (a[..., 2] > 28) & (yy < 70) & ~((xx >= 58) & (xx <= 69) & (yy >= 55))
        body, legs = (xx >= 54) & (xx <= 73) & (yy >= 67), (xx >= 54) & (xx <= 74) & (yy >= 82)
        head = (xx >= 56) & (xx <= 71) & (yy >= 53) & (yy <= 67)
        sl = ((yy < 70) & (xx < 55)) | ((yy < 54) & (xx < 60))
        sr = (yy < 72) & (xx > 73)
        mid = 64
    elif d == "left":
        crown = warm & (a[..., 2] > 28) & (yy < 72) & ~((xx <= 61) & (yy >= 57) & (yy <= 68) & (a[..., 0] > 150))
        body, legs = (xx <= 69), (xx <= 70) & (yy >= 82)
        head = (xx <= 62) & (yy <= 67)
        sl = xx < 0
        sr = (yy < 72) & (xx > 69)
        mid = 0
    elif d == "right":
        crown = warm & (a[..., 2] > 28) & (yy < 72) & ~((xx >= 66) & (yy >= 57) & (yy <= 68) & (a[..., 0] > 150))
        body, legs = (xx >= 60), (xx >= 58) & (yy >= 82)
        head = (xx >= 65) & (yy <= 67)
        sl = ((yy < 70) & (xx < 60)) | ((yy < 54) & (xx < 63))
        sr = xx < 0
        mid = 200
    else:
        green &= ~((xx > 55) & (xx < 73) & (yy > 56))
        crown = warm & (yy < 66)
        body, legs = (xx >= 55) & (xx <= 72), (xx >= 54) & (xx <= 73) & (yy >= 82)
        head = (xx >= 55) & (xx <= 71) & (yy <= 68)
        sl = (yy < 70) & (xx < 55)
        sr = (yy < 72) & (xx > 71)
        mid = 64
    rest = op & ~green & ~crown
    lab[rest & (xx < mid)] = "kolL"
    lab[rest & (xx >= mid)] = "kolR"
    lab[rest & body] = "govde"
    lab[rest & legs] = "bacak"
    lab[rest & head] = "bas"
    lab[rest & sl] = "dikenL"
    lab[rest & sr] = "dikenR"
    lab[op & crown] = "tac"
    lab[green & (xx < mid)] = "dikenL"
    lab[green & (xx >= mid)] = "dikenR"
    out = {}
    for k in PARTS:
        b = a.copy()
        b[lab != k] = 0
        out[k] = b.astype(np.uint8)
    return out


def spike_order(b, side):
    """Her diken kokten uca 0..1 (kok = govdeye yakin alt uc)."""
    m = b[..., 3] > 0
    lab = np.zeros(m.shape, int)
    n = 0
    for y, x in zip(*np.nonzero(m)):
        if lab[y, x]:
            continue
        n += 1
        st = [(y, x)]
        lab[y, x] = n
        while st:
            cy, cx = st.pop()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if m[ny, nx] and not lab[ny, nx]:
                        lab[ny, nx] = n
                        st.append((ny, nx))
    o = np.zeros(m.shape)
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        v = -ys + (xs * -0.35 if side == "L" else xs * 0.35)
        o[ys, xs] = (v - v.min()) / max(1e-6, v.max() - v.min())
    return o


_DIR = {}
for _d in DIRS:
    _sg = segments(_d)
    _hx = {}
    for _k in ("kolL", "kolR"):
        _xs = np.nonzero(_sg[_k][80:, :, 3])[1]
        _hx[_k] = round((_xs.min() + _xs.max() + 1) / 2 - FEET[0]) if len(_xs) else None
    _DIR[_d] = (_sg, {"dikenL": spike_order(_sg["dikenL"], "L"), "dikenR": spike_order(_sg["dikenR"], "R")}, _hx)
SEG, SPK, HOLE_X = _DIR["down"]
YON = "down"
OYUN = False  # True: oyun katmanlari (buyuk golge ve basis sonrasi golem cizilmez; onlari oyun cizer)


def set_dir(d):
    global SEG, SPK, HOLE_X, YON
    SEG, SPK, HOLE_X = _DIR[d]
    YON = d

# parca -> (baslangic, sure, (dx, dy) baslangic kaymasi, topraktan mi)
JOIN = {
    "bacak": (0.88, 0.12, (0, 10), True),
    "govde": (0.98, 0.07, (0, 3), False),
    "kolL": (1.00, 0.13, (-9, 34), True),
    "kolR": (1.05, 0.13, (9, 34), True),
    "bas": (1.07, 0.08, (0, 9), False),
    "tac": (1.17, 0.09, (0, 12), False),
}
SPIKE_T = {"dikenL": (1.20, 0.15), "dikenR": (1.23, 0.15)}
ORDER = ["dikenL", "dikenR", "tac", "kolL", "kolR", "bacak", "bas", "govde"]


def tone(im, n):
    """Carpma ani: kontur haric her piksel n ton acilir."""
    a = arr(im)
    m = a[..., 3] > 0
    ink = m & (np.abs(a[..., :3] - np.array(INK)).sum(-1) < 12)
    a[m & ~ink, :3] = np.clip(a[m & ~ink, :3] + np.array([26, 28, 16]) * n, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def stage():
    return Image.new("RGBA", (SW, SH_))


def put(lay, im, x, y, clip_y=None):
    """Merkezi (x, y) (ayaga gore golem pikseli); clip_y verilirse o yerin altinda kalan satirlar topraktadir."""
    px, py = round(OX + x - im.width / 2), round(OY + y - im.height / 2)
    if clip_y is not None:
        keep = round(OY + clip_y) - py
        if keep <= 0:
            return
        if keep < im.height:
            im = im.crop((0, 0, im.width, keep))
    lay.alpha_composite(im, (px, py))


def hole(lay, x, y, k, rx=5, ry=2):
    """Tasin ciktigi toprak cukuru."""
    if k <= 0:
        return
    a = round(min(k, 1) * 4) / 4
    px = lay.load()
    for j in range(-ry - 1, ry + 2):
        for i in range(-rx - 1, rx + 2):
            d = (i / (rx + 0.4)) ** 2 + (j / (ry + 0.4)) ** 2
            if d > 1:
                continue
            c = (58, 42, 30) if d < 0.5 else ((122, 92, 58) if j > 0 else (86, 64, 42))
            px[round(OX + x) + i, round(OY + y) + j] = c + (int(235 * a),)


def shadow(lay, x, y, rx, ry, al=60):
    s = Image.new("RGBA", lay.size)
    from PIL import ImageDraw
    ImageDraw.Draw(s).ellipse((round(OX + x - rx), round(OY + y - ry), round(OX + x + rx), round(OY + y + ry)), fill=(0, 0, 0, al))
    lay.alpha_composite(s)


RND = random.Random(8)
CHIPS = []
for i, (im, tx, ty, an, r) in enumerate(SHELL):
    for j in range(2):
        s = 1 if tx > 0 or (tx == 0 and j) else -1
        CHIPS.append((T_HIT[i], tx + s * 4, ty, s * RND.uniform(22, 48), RND.uniform(-46, -20), RND.randrange(3)))
for j in range(14):
    an = 2 * math.pi * j / 14 + RND.uniform(-0.15, 0.15)
    CHIPS.append((T_STOMP, 16 * math.cos(an), -1 + 5 * math.sin(an), 62 * math.cos(an), RND.uniform(-78, -44), RND.randrange(3), 22 * math.sin(an)))


def shell_lift(t):
    return -8 * G.ease_out((t - 0.88) / 0.12)


def ember(shell, g):
    """Kabuk taslarinin arasindan sizan kor (g = 0..1)."""
    a = np.asarray(shell.getchannel("A")) > 0
    fill = a.copy()
    for ax in (0, 1):
        f1 = np.maximum.accumulate(a, axis=ax)
        f2 = np.flip(np.maximum.accumulate(np.flip(a, ax), axis=ax), ax)
        fill &= f1 & f2 if ax == 0 else True
        if ax == 0:
            base = f1 & f2
        else:
            fill = base & f1 & f2
    s = np.asarray(shell).copy()
    gap = fill & ~a
    lv = AMBER[min(3, int(g * 3.9))]
    s[gap] = lv + (255,)
    near = np.pad(gap, 1)
    near = near[:-2, 1:-1] | near[2:, 1:-1] | near[1:-1, :-2] | near[1:-1, 2:]
    seam = a & near & (np.abs(s[..., :3].astype(int) - np.array(INK)).sum(-1) < 12)
    s[seam] = AMBER[min(1, int(g * 2))] + (255,)
    # bitisik taslarin ortak konturu da akkorlasir: icte kalan kontur pikselleri
    p = np.pad(a, 3)
    inner = np.ones_like(a)
    for dy, dx in ((-3, 0), (3, 0), (0, -3), (0, 3)):
        inner &= p[3 + dy:3 + dy + a.shape[0], 3 + dx:3 + dx + a.shape[1]]
    ink = inner & (np.abs(s[..., :3].astype(int) - np.array(INK)).sum(-1) < 12)
    yy, xx = np.mgrid[0:SH_, 0:SW]
    wave = (OY - yy) / 34.0 < g * 1.15
    s[ink & wave] = AMBER[min(3, int(g * 3.2))] + (255,)
    return Image.fromarray(s, "RGBA")


def render(t):
    """-> (alt katman, arka taslar, shaman|None, on katman); hepsi golem pikselinde, shaman ayri pikselde."""
    ground, back, front = stage(), stage(), stage()
    jolt = 1 if any(0 <= t - h < 0.03 for h in T_HIT) else 0
    sha = None
    if t < 0:
        f = int((t + 5) * 5) % (IDLE.width // 48)
        r = DIRS.index(YON) * 48
        sha = (IDLE.crop((f * 48, r, f * 48 + 48, r + 48)), 0, 0)
    elif t < 1.02:
        f = int(t * 10) % 6
        trem = 0
        if t > T_FULL:
            trem = [0, 1, 0, -1][int(t * 33) % 4]
        r = DIRS.index(YON) * 48
        sha = (ODAK.crop((f * 48, r, f * 48 + 48, r + 48)), trem * TG, (shell_lift(t) + jolt) * TG)
    if OYUN:
        pass
    elif t < 1.0:
        shadow(ground, 0, 0, G.lerp(7, 12, G.smooth(t / 0.9)), G.lerp(3, 4, G.smooth(t / 0.9)), 64)
    else:
        shadow(ground, 0, 0, G.lerp(12, 23, G.ease_out((t - 1.0) / 0.15)), G.lerp(4, 6, G.ease_out((t - 1.0) / 0.15)), 70)
    if t >= 0:
        # kabuk taslari
        shell = stage()
        for i, (im, tx, ty, an, r) in enumerate(SHELL):
            gx, gy = r * math.cos(math.radians(an)), r * 0.5 * math.sin(math.radians(an))
            u = t - T_OUT[i]
            if u < 0:
                continue
            hole(ground, gx, gy, min(u / 0.05, 1) * (1 - G.smooth((t - 0.95) / 0.5)), im.width // 2, 2)
            t0 = T_HIT[i] - FLY
            top = 9 + (i * 7) % 6
            if t < t0:
                z = top * G.ease_out(u / max(0.10, t0 - T_OUT[i])) - im.height / 2 * (1 - min(1, u / 0.08))
                shadow(ground, gx, gy, im.width * 0.4, 1.5, 50)
                put(back if gy < 0 else front, im, gx + (1 if int(t * 30 + i) % 4 == 0 else 0), gy - z, gy + 1 if u < 0.1 else None)
            elif t < T_HIT[i]:
                k = G.ease_in((t - t0) / FLY)
                sx, sy = gx, gy - top
                mx, my = (sx * 1.1 + tx * 0.2), min(sy, ty) - 7
                x = (1 - k) ** 2 * sx + 2 * k * (1 - k) * mx + k * k * tx
                y = (1 - k) ** 2 * sy + 2 * k * (1 - k) * my + k * k * ty
                put(back if gy < 0 and k < 0.5 else front, im, x, y)
            elif t >= T_SHED and i >= 7:
                # golemin basi cikarken ust taslar dokulur
                w = t - T_SHED - 0.012 * (N - 1 - i)
                w = max(0.0, w)
                s = 1 if tx > 0 or (tx == 0 and i % 2) else -1
                y0 = ty * 1.1 - 8
                x = tx * 1.1 + s * (58 + 5 * (i % 4)) * w
                y = y0 - 46 * w + 300 * w * w
                fl = 1 - im.height / 2 + (i % 3)
                if y >= fl and w > 0.08:
                    y = fl
                    vy = (46 + math.sqrt(46 * 46 + 4 * 300 * (fl - y0))) / 600
                    x = tx * 1.1 + s * (58 + 5 * (i % 4)) * (vy + (1 - math.exp(-(w - vy) * 8)) / 8)
                    sink = round(G.ease_in((w - vy - 0.12) / 0.22) * (im.height + 1))
                    put(back, im, x, y + sink, 1 + (i % 3))
                else:
                    put(back, im, x, y)
            elif t < 1.12:
                tr = [0, 1, 0, -1][int(t * 33) % 4] if t > T_FULL + 0.02 and t < 0.9 else 0
                sp = 1 + 0.10 * G.smooth((t - 0.80) / 0.12)
                pic = tone(im, 2) if t - T_HIT[i] < 0.035 else im
                put(shell, pic, tx * sp + tr, ty * sp + shell_lift(t) + jolt)
        # tas araliklarindan sizan kor
        g = G.smooth((t - T_FULL) / 0.14)
        if g > 0 and t < 1.12:
            shell = ember(shell, g)
        front.alpha_composite(shell)
        # golem parcalari
        if t < T_STOMP:
            for k in ORDER:
                if k in SPIKE_T:
                    t0, d = SPIKE_T[k]
                    q = (t - t0) / d
                    if q <= 0:
                        continue
                    b = SEG[k].copy()
                    b[SPK[k] > G.ease_out(q) * 1.01] = 0
                    paste_cell(front, Image.fromarray(b, "RGBA"), 0, 0)
                    continue
                t0, d, (dx, dy), soil = JOIN[k]
                q = (t - t0) / d
                if q <= 0:
                    continue
                e = G.ease_out(q)
                im = Image.fromarray(SEG[k], "RGBA")
                if 1 <= q < 1 + 0.04 / d:
                    im = tone(im, 1)
                if soil and k != "bacak":
                    if HOLE_X[k] is not None:
                        hole(ground, HOLE_X[k], 0, 1, 9, 2)
                paste_cell(front, im, dx * (1 - e), dy * (1 - e), soil)
        else:
            u = t - T_STOMP
            f = int(u * 7) % 4
            if not OYUN:
                paste_cell(front, cell(DIRS.index(YON), f), 0, 1 if u < 0.07 else 0)
            ek = 1 - G.smooth((u - 0.25) / 0.5)
            for hx in HOLE_X.values():
                if hx is not None:
                    hole(ground, hx, 0, ek, 9, 2)
            ring(ground, u)
    for c in CHIPS:
        u = t - c[0]
        if 0 <= u < 0.5:
            vy2 = c[6] if len(c) > 6 else 0
            x = c[1] + c[3] * u
            y = c[2] + c[4] * u + 190 * u * u
            floor = (c[2] if len(c) > 6 else 1) + vy2 * u
            y = min(y + vy2 * u, floor)
            if u < 0.42 or int(u * 60) % 2:
                put(front, PEB[c[5]], x, y)
    return ground, back, sha, front


def paste_cell(lay, im, dx, dy, soil=False):
    dx, dy = round(dx), round(dy)
    if soil and dy > 0:
        im = im.crop((0, 0, CW, FEET[1] + 1 - dy))
    x, y = OX - FEET[0] + dx, OY - FEET[1] + dy
    lay.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))


def ring(lay, u):
    """Yere basis: iceriden disariya acilan kirik toprak catlaklari (1 px, duz ton)."""
    if u > 0.75:
        return
    k = G.ease_out(u / 0.14)
    a = round((1 - G.smooth((u - 0.3) / 0.45)) * 4) / 4
    if a <= 0:
        return
    px = lay.load()
    rnd = random.Random(4)
    for i in range(11):
        an = 2 * math.pi * i / 11 + rnd.uniform(-0.18, 0.18)
        ln = rnd.uniform(16, 26) * k
        x, y = 17 * math.cos(an), 6 * math.sin(an)
        for s in range(int(ln)):
            an2 = an + (0.55 if (s // 4) % 2 else -0.55)
            x += math.cos(an2)
            y += 0.55 * math.sin(an2)
            X, Y = round(OX + x), round(OY + y)
            if 0 <= X < SW and 0 <= Y < SH_ - 1:
                px[X, Y] = (50, 38, 28, int(230 * a))
                if s < ln * 0.5:
                    px[X, Y + 1] = (122, 92, 58, int(200 * a))


_bg = {}


def panel(t, z, w, h, foot):
    """w x h dunya birimi, foot = ayak noktasi."""
    if (z, w, h) not in _bg:
        old = G.ZOOM
        G.ZOOM = z
        _bg[(z, w, h)] = G.make_bg(w, h)
        G.ZOOM = old
    can = _bg[(z, w, h)].copy()
    fx, fy = foot[0] * z, foot[1] * z
    ground, back, sha, front = render(t)

    def bl(im, ax, ay, tex, ox=0.0, oy=0.0):
        s = z * tex
        r = im.resize((round(im.width * s), round(im.height * s)), Image.NEAREST)
        lay = Image.new("RGBA", can.size)
        lay.paste(r, (round(fx - ax * s + ox * z), round(fy - ay * s + oy * z)))
        can.alpha_composite(lay)
    bl(ground, OX, OY, TG)
    bl(back, OX, OY, TG)
    if sha:
        bl(sha[0], 24, 40, TC, sha[1], sha[2])
    bl(front, OX, OY, TG)
    return can


def frame(t):
    big = panel(t, 4, 124, 104, (62, 82))
    sm = panel(t, 2, 124, 208, (62, 130))
    out = Image.new("RGBA", (big.width + sm.width + 6, big.height), (24, 18, 14, 255))
    out.paste(big, (0, 0))
    out.paste(sm, (big.width + 6, 0))
    G.text(out, (8, 0), "Yakın")
    G.text(out, (big.width + 14, 0), "Oyun ölçeği")
    return out


def save_gif(path, frames, ms):
    mix = Image.new("RGB", (frames[0].width, frames[0].height * 5))
    for i in range(5):
        mix.paste(frames[min(len(frames) - 1, int(len(frames) * (0.1 + 0.18 * i)))].convert("RGB"), (0, i * frames[0].height))
    pal = mix.quantize(255, method=Image.Quantize.MEDIANCUT, dither=0)
    q = [f.convert("RGB").quantize(palette=pal, dither=0) for f in frames]
    q[0].save(path, save_all=True, append_images=q[1:], duration=ms, loop=0, disposal=1)


def main():
    os.makedirs(OUT, exist_ok=True)
    dt = 0.03
    ts = [-PRE + i * dt for i in range(int((PRE + T_STOMP + POST) / dt))]
    save_gif(os.path.join(OUT, "donusum.gif"), [frame(t) for t in ts], 30)
    ts = [-0.06 + i * 0.02 for i in range(int((0.06 + T_STOMP + 0.5) / 0.02))]
    save_gif(os.path.join(OUT, "yavas.gif"), [panel(t, 4, 124, 104, (62, 82)) for t in ts], 60)
    keys = [-0.1, 0.14, 0.30, 0.46, 0.62, 0.76, 0.88, 0.95, 1.06, 1.14, 1.24, 1.46]
    sh = Image.new("RGBA", (4 * 378, 3 * 318), (24, 18, 14, 255))
    for i, t in enumerate(keys):
        p = panel(t, 3, 124, 104, (62, 82))
        G.text(p, (6, -2), "%.2f sn" % max(t, 0))
        sh.paste(p, ((i % 4) * 378 + 3, (i // 4) * 318 + 3))
    sh.convert("RGB").save(os.path.join(OUT, "kareler.png"))


if __name__ == "__main__":
    main()
