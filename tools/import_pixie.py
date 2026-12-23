#!/usr/bin/env python3
"""Pixie sprite sayfasini oyuna alir. Kullanim (repo kokunden): python tools/import_pixie.py [--src "C:/Users/perva/Desktop/Pixie.png"]

Kaynak Arashi / Bram ile ayni sablon. fly_ klibi cizilir: kanat renkleri sayfada baska yerde yok, kanat bedenden renkle ayrilir ve kok noktasindan dondurulur.
Yukseklik kareye pisirilmis (64 px hucre).
"""
import argparse
import math
import os

import numpy as np
from PIL import Image

import import_arashi as base
from import_demirci import CELL, CHAR_DIR, GAME_DIR_ROWS, build_sheet, frame, load_small

KEY = "pixie"
FLY, FLY_N, FLY_FPS, LIFT = 64, 5, 30.0, 8
BEAT = [1.0, 0.05, -1.0, -0.45, 0.45]
SMEAR = {1: (0.7, 0.4), 3: (-0.85,), 4: (0.0,)}
OUT, EDGE, MID, LIT = (87, 77, 14), (106, 118, 19), (116, 166, 46), (161, 207, 76)
HAIR = [(91, 20, 95), (124, 40, 104), (175, 57, 124), (208, 91, 180)]
BLOCKS = [
    ("idle", 0, 4, True, 4.0),
    ("walk", 16, 6, True, 8.0),
    ("run", 40, 6, True, 12.0),
    ("power", 64, 4, False, 10.0),
    ("strike", 80, 4, False, 10.0),
    ("chop", 96, 4, False, 10.0),
    ("hurt", 172, 2, False, 6.0),
    ("downed", 180, 2, False, 4.0),
    ("death", 188, 3, False, 5.0),
    ("eat", 200, 3, False, 6.0),
    ("shrug", 252, 4, False, 10.0),
    ("sit", 284, 4, True, 4.0),
]


def among(cell, cols):
    m = np.zeros(cell.shape[:2], bool)
    for c in cols:
        m |= (cell[..., :3] == c).all(-1)
    return m & (cell[..., 3] > 0)


def split(cell):
    w = among(cell, (OUT, EDGE, MID, LIT))
    body, wing = cell.copy(), cell.copy()
    body[w] = 0
    wing[~w] = 0
    return body, wing, w


def turn(cell, root, ang, sx=1.0):
    """parcayi kok noktasi cevresinde dondurur (saat yonu arti), once yatay kisaltir; 8 kat Scale2x'ten orneklenir."""
    big = base.scale2x(base.scale2x(base.scale2x(cell)))
    gy, gx = np.mgrid[0:CELL, 0:CELL] + 0.5
    dx, dy = gx - root[0], gy - root[1]
    c, s = math.cos(ang), math.sin(ang)
    ux, uy = (dx * c + dy * s) / sx + root[0], -dx * s + dy * c + root[1]
    ix, iy = np.floor(ux * 8).astype(int), np.floor(uy * 8).astype(int)
    ok = (ix >= 0) & (iy >= 0) & (ix < CELL * 8) & (iy < CELL * 8)
    out = np.zeros_like(cell)
    out[ok] = big[iy[ok], ix[ok]]
    return out


def outlined(cell):
    a = np.pad(cell[..., 3] > 0, 1)
    inner = a[:-2, 1:-1] & a[2:, 1:-1] & a[1:-1, :-2] & a[1:-1, 2:]
    out = cell.copy()
    out[(cell[..., 3] > 0) & ~inner] = OUT + (255,)
    return out


def over(dst, src):
    m = src[..., 3] > 0
    dst[m] = src[m]
    return dst


def blend(dst, src):
    a = src[..., 3:4] / 255.0
    da = dst[..., 3:4] / 255.0
    oa = a + da * (1 - a)
    rgb = (src[..., :3] * a + dst[..., :3] * da * (1 - a)) / np.maximum(oa, 1e-6)
    dst[...] = np.concatenate([rgb, oa * 255.0], -1).round().astype(np.uint8)
    return dst


def smeared(draw, i):
    """hizli karelerde kanadin gectigi yer yari saydam iz olarak kalir"""
    out = np.zeros((CELL, CELL, 4), np.uint8)
    for k, b in enumerate(SMEAR.get(i, ())):
        g = draw(b)
        g[g[..., 3] > 0, 3] = 70 + 50 * k
        over(out, g)
    return over(out, draw(BEAT[i]))


def wings_front(full, b):
    out = np.zeros_like(full)
    for lower in (True, False):
        for side in (-1, 1):
            p = full.copy()
            p[:26 if lower else 0] = 0
            if not lower:
                p[26:] = 0
            if side < 0:
                p[:, 24:] = 0
            else:
                p[:, :24] = 0
            deg = (-6 + 12 * b) if lower else (-14 + 32 * b)
            over(out, outlined(turn(p, (24.0, 25.5), math.radians(-side * deg), 0.88 + 0.12 * (1 - abs(b)))))
    return out


def wings_side(full, root, back, b):
    out = np.zeros_like(full)
    for lower in (True, False):
        p = full.copy()
        if lower:
            p[:root[1]] = 0
        else:
            p[root[1]:] = 0
        deg = (-8 + 14 * b) if lower else (-14 + 34 * b)
        over(out, outlined(turn(p, (root[0] + 0.5, root[1] + 0.0), math.radians(-back * deg))))
    return out


def tail(back, i):
    """yandan at kuyrugu: tokadan arkaya savrulan, uca dogru incelen tutam (sola bakisa gore cizilir)"""
    sway = math.sin(2 * math.pi * i / FLY_N)
    p0, p1, p2 = (30.0, 15.0), (35.0, 16.0 + 0.6 * sway), (38.0 + 0.8 * sway, 30.0 - 1.6 * sway)
    gy, gx = np.mgrid[0:CELL, 0:CELL] + 0.5
    best, off, wid = np.full((CELL, CELL), 99.0), np.zeros((CELL, CELL)), np.zeros((CELL, CELL))
    for k in range(81):
        t = k / 80.0
        x = (1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]
        tx, ty = 2 * (1 - t) * (p1[0] - p0[0]) + 2 * t * (p2[0] - p1[0]), 2 * (1 - t) * (p1[1] - p0[1]) + 2 * t * (p2[1] - p1[1])
        n = math.hypot(tx, ty)
        d = np.hypot(gx - x, gy - y)
        m = d < best
        best[m] = d[m]
        off[m] = (((gx - x) * ty - (gy - y) * tx) / n)[m]
        wid[m] = 3.6 * (1.0 - 0.72 * t ** 1.6)
    out = np.zeros((CELL, CELL, 4), np.uint8)
    q = off / np.maximum(wid, 0.1)
    inside = best <= wid
    out[inside] = HAIR[2] + (255,)
    out[inside & (q > 0.05) & (q < 0.55)] = HAIR[3] + (255,)
    out[inside & (q < -0.35)] = HAIR[1] + (255,)
    pad = np.pad(inside, 1)
    core = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    out[inside & ~core] = HAIR[0] + (255,)
    return out if back > 0 else out[:, ::-1]


def side_body(small, idx, back):
    """yandan bakista kanadin altinda kalan sirt: elbise rengi + koyu kenar"""
    body, wing, m = split(frame(small, idx))
    if back < 0:
        body, m = body[:, ::-1].copy(), m[:, ::-1]
    body[18:30, 36:] = 0
    for y in range(23, 33):
        xs = np.nonzero(body[y, :30, 3])[0]
        end = 25 if y < 26 else 26 if y < 30 else 27
        for x in range(xs.max() + 1, end + 1):
            if m[y, x]:
                body[y, x] = ((18, 69, 27) if x == end else (29, 113, 87) if x == end - 1 else (70, 158, 142)) + (255,)
    return (body if back > 0 else body[:, ::-1]), wing


def back_body(small, up, down):
    """arkadan bakista kanadin altinda kalan beden: sac tutamlari on goruntuden, sirt elbise renginden"""
    body, _w, m = split(frame(small, up))
    front = split(frame(small, down))[0]
    hair = among(front, HAIR)
    hair[:, 17:31] = False
    fill = m & hair
    body[fill] = front[fill]
    torso = m & (front[..., 3] > 0) & ~hair
    torso[:24] = False
    body[torso] = front[torso]
    body[torso & ~among(front, [(18, 69, 27), (21, 80, 41)])] = (70, 158, 142, 255)
    return body


def fly_rows(small):
    out = {}
    full = split(frame(small, 4))[1]
    for d, _r in GAME_DIR_ROWS:
        cells = []
        for i in range(FLY_N):
            cell = np.zeros((CELL, CELL, 4), np.uint8)
            if d in ("down", "up"):
                w = np.roll(smeared(lambda b: wings_front(full, b), i), 3, axis=0)
                if d == "down":
                    over(over(cell, w), split(frame(small, 43))[0])
                else:
                    blend(over(cell, back_body(small, 49, 43)), w)
            else:
                back = 1 if d == "left" else -1
                body, wing = side_body(small, 52 if d == "left" else 58, back)
                root = (23 if d == "left" else 24, 29)
                over(cell, tail(back, i))
                over(cell, body)
                blend(cell, smeared(lambda b: wings_side(wing, root, back, b), i))
            big = np.zeros((FLY, FLY, 4), np.uint8)
            o = (FLY - CELL) // 2
            y = o - LIFT
            big[max(0, y):y + CELL, o:o + CELL] = cell[max(0, -y):]
            cells.append(big)
        out[d] = cells
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(os.path.expanduser("~"), "Desktop", "Pixie.png"))
    small = load_small(ap.parse_args().src)
    base.KEY = KEY
    sheet_dir = os.path.join(CHAR_DIR, KEY, "sheets")
    os.makedirs(sheet_dir, exist_ok=True)
    entries = []

    def save(name, arr, cell, n, loop, fps):
        Image.fromarray(arr).save(os.path.join(sheet_dir, name + ".png"))
        entries.append((name, cell, n, loop, fps))

    def rows_sheet(rows, cell):
        n = len(rows["down"])
        arr = np.zeros((4 * cell, n * cell, 4), np.uint8)
        for d, row in GAME_DIR_ROWS:
            for i, c in enumerate(rows[d]):
                arr[row * cell:(row + 1) * cell, i * cell:(i + 1) * cell] = c
        return arr, n

    for name, start, n, loop, fps in BLOCKS:
        save(name, build_sheet(small, start, n), CELL, n, loop, fps)
    arr, n = rows_sheet(base.odak_rows(small), CELL)
    save("odak", arr, CELL, n, True, 5.0)
    arr, n = rows_sheet(fly_rows(small), FLY)
    save("fly", arr, FLY, n, True, FLY_FPS)
    base.write_frames(entries)
    Image.fromarray(frame(small, 0)).save(os.path.join(CHAR_DIR, f"{KEY}_portrait.png"))


if __name__ == "__main__":
    main()
