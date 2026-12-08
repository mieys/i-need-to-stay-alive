#!/usr/bin/env python3
"""Seraphine Q / E: bagi eliyle gonderme pozu + eldeki isik (2026-12-07).

Poz (assets/characters/melek/sheets/bond.png, 3 sutun x 4 yon, 48 px):
  Kaynak: kullanicinin Desktop/Karakter/Seraphine.png sayfasi (6x buyutulmus, 48'lik kare, satir basina 8).
  sutun 0 = isik elde toplanir, 1 = el ileri (bag gider), 2 = el halkaya kalkar (bag halkaya cikar).
  yan: 236 265 237 / 232 261 233. asagi: 252 253 225. yukari: 230 229 229 (el 3 px yukari).
  asagi 225 ve yukari kareler tek elli; ikinci el ayni karenin aynasindan (bag dosta yakin elden ciksin diye iki el gerekir).
  Klip bond_<yon>: sutun 0 1 2 0, kare sureleri DUR (sn) = scripts/melek_bond_math.gd CAST_* (test kilitli).
Gorsel (assets/fx/melek_bond/hand.png): satir 0 yesil (Q), 1 mavi (E); 25 px hucre:
  0-5 toplanma, 6-9 dongu, 10-13 halkaya otururken kuculme, 14-18 halkaya varis parlamasi.
Sonra: python -I tools/gen_melek_bond_fx.py (hale tablosu yeni sayfayi da okur).
Kullanim (repo kokunden): python -I tools/gen_seraphine_el_bagi.py
"""
import math
import os
import re

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "Karakter", "Seraphine.png")
CHAR = os.path.join(ROOT, "assets", "characters")
FRAMES = os.path.join(CHAR, "melek_frames.tres")
SHEET = os.path.join(CHAR, "melek", "sheets", "bond.png")
HAND = os.path.join(ROOT, "assets", "fx", "melek_bond", "hand.png")

DIRS = ["down", "left", "right", "up"]
SIDE = {"left": [232, 261, 233], "right": [236, 265, 237]}
COLS = 3
ORDER = [0, 1, 2, 0]
DUR = [0.12, 0.32, 0.26, 0.10]
FPS = 10.0

LIFE = [(22, 64, 30), (46, 142, 60), (96, 208, 98), (178, 248, 160), (242, 255, 230)]
MANA = [(18, 34, 88), (40, 88, 186), (86, 148, 242), (166, 208, 255), (238, 248, 255)]
CREAM = (255, 250, 228)
CELL = 25


def source():
    big = np.array(Image.open(SRC).convert("RGBA"))
    small = big[::6, ::6]
    assert (np.repeat(np.repeat(small, 6, 0), 6, 1) == big).all(), "Seraphine.png tam 6x degil"
    return small


def colors(c, y0, y1, x0, x1):
    blk = c[y0:y1, x0:x1].reshape(-1, 4)
    return {tuple(int(v) for v in p[:3]) for p in blk if p[3] > 0}


def both_hands_down(c, hair):
    """225: soldaki kalkik kol saga aynalanir, sagdaki inik kol silinir (elbise soldan, sac orgusu haric)."""
    skin = colors(c, 14, 18, 12, 15) | colors(c, 27, 31, 29, 31)
    o = c.copy()
    m = c[:, ::-1]
    rgb = lambda p: tuple(int(v) for v in p[:3])
    for y in range(13, 27):
        for x in range(29, 39):
            if not (y >= 18 and rgb(m[y, x]) in hair):
                o[y, x] = m[y, x]
    dark = c[32, 24].copy()
    for y in range(26, 32):
        for x in range(27, 33):
            o[y, x] = m[y, x]
            if rgb(m[y, x]) in hair or rgb(m[y, x]) in skin:
                o[y, x] = dark if x == 27 else (0, 0, 0, 0)
    return o


def both_hands_up(c):
    """229 / 230 (arkadan): sag yari (kalkik el) sola aynalanir."""
    o = c.copy()
    o[8:, :24] = c[8:, :23:-1]
    return o


def lift_hands(c, n=3):
    """arkadan kalkik eller n px yukari; bilek kanada kadar uzar"""
    o = c.copy()
    for xs in (slice(10, 16), slice(32, 38)):
        hand = c[13:17, xs].copy()
        o[13 - n:17 - n, xs] = hand
        for y in range(17 - n, 17):
            o[y, xs] = c[16, xs]
    return o


def pose_cells():
    s = source()

    def cell(i):
        y, x = (i // 8) * 48, (i % 8) * 48
        return s[y:y + 48, x:x + 48].copy()
    far = both_hands_up(cell(229))
    hair = colors(cell(228), 9, 18, 19, 29)
    return {
        "down": [cell(252), cell(253), both_hands_down(cell(225), hair)],
        "left": [cell(i) for i in SIDE["left"]],
        "right": [cell(i) for i in SIDE["right"]],
        "up": [both_hands_up(cell(230)), far, lift_hands(far)],
    }


def write_pose():
    cells = pose_cells()
    sheet = np.zeros((48 * 4, 48 * COLS, 4), np.uint8)
    for r, d in enumerate(DIRS):
        for k, c in enumerate(cells[d]):
            sheet[r * 48:r * 48 + 48, k * 48:k * 48 + 48] = c
    Image.fromarray(sheet).save(SHEET)


def clip(d):
    refs = ", ".join('{"duration": %s,"texture": SubResource("AtlasTexture_bond_%s_%d")}' % (round(t * FPS, 3), d, k) for k, t in zip(ORDER, DUR))
    return '{"frames": [%s],"loop": false,"name": &"bond_%s","speed": %s}' % (refs, d, FPS)


def write_clips():
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"bond_down"' in text:
        for d in DIRS:
            text, n = re.subn(r'\{"frames": \[[^\]]*\],"loop": false,"name": &"bond_%s","speed": [0-9.]+\}' % d, lambda _m: clip(d), text)
            assert n == 1, (d, n)
    else:
        ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
        text = text[:ext] + '[ext_resource type="Texture2D" path="res://assets/characters/melek/sheets/bond.png" id="bond_sheet"]\n' + text[ext:]
        subs = []
        for r, d in enumerate(DIRS):
            for k in range(COLS):
                subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_bond_{d}_{k}"]\natlas = ExtResource("bond_sheet")\n'
                            f'region = Rect2({k * 48}, {r * 48}, 48, 48)\n')
        ri = text.index("[resource]")
        text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
        end = text.rindex("}]")
        text = text[:end] + "}, " + ", ".join(clip(d) for d in DIRS) + "]" + text[end + 2:]
        m = re.search(r"load_steps=(\d+)", text)
        if m:
            text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 4 * COLS + 1}", 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def blank():
    return np.zeros((CELL, CELL, 4), np.float64)


def over(img, mask_a, rgb):
    a = np.clip(mask_a, 0.0, 1.0)
    ia = img[:, :, 3]
    out = a + ia * (1 - a)
    for k in range(3):
        img[:, :, k] = np.where(out > 0, (rgb[k] * a + img[:, :, k] * ia * (1 - a)) / np.maximum(out, 1e-6), 0)
    img[:, :, 3] = out


GY, GX = np.mgrid[0:CELL, 0:CELL]
DX, DY = GX - CELL // 2, GY - CELL // 2
DIST = np.hypot(DX, DY)


def soft(img, r, pal, strength):
    """kenarsiz yumusak isima (dama / basamak yok)"""
    over(img, strength * np.clip(1.0 - DIST / r, 0, 1) ** 1.8, pal[2])


def orb(img, r, pal):
    if r <= 0:
        return
    over(img, (DIST <= r + 0.9).astype(float), pal[1])
    over(img, (DIST <= r).astype(float), pal[3])
    over(img, (np.hypot(DX + 0.25 * r, DY + 0.3 * r) <= r * 0.62).astype(float), CREAM)


def dot(img, x, y, rgb, a=1.0):
    xi, yi = int(round(x)) + CELL // 2, int(round(y)) + CELL // 2
    if 0 <= xi < CELL and 0 <= yi < CELL:
        m = np.zeros((CELL, CELL))
        m[yi, xi] = a
        over(img, m, rgb)


def star(img, n, pal, a=1.0):
    for k in range(1, n + 1):
        col = CREAM if k <= n * 0.45 else pal[3]
        fade = a * (1.0 - 0.55 * (k / (n + 1.0)))
        for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            dot(img, sx * k, sy * k, col, fade)


def hand_cells(pal):
    out = []
    for i in range(6):
        u = (i + 1) / 6.0
        im = blank()
        soft(im, 5.0 + 5.0 * u, pal, 0.5 * u)
        for k in range(3):
            ang = k * math.tau / 3 + 0.5 + u * 2.6
            rad = 7.0 * (1 - u) ** 0.8 + 1.6
            for j in range(12, -1, -1):
                v = j / 12.0
                r2 = rad + 1.9 * v * (1 - u)
                dot(im, math.cos(ang - v * 0.8) * r2, math.sin(ang - v * 0.8) * r2, pal[4] if v < 0.2 else (pal[3] if v < 0.6 else pal[2]))
        orb(im, 2.4 * u, pal)
        out.append(im)
    for i in range(4):
        im = blank()
        soft(im, 10.0 + 0.6 * (i % 2), pal, 0.5)
        star(im, 5 if i % 2 == 0 else 4, pal, 0.85)
        orb(im, 2.4, pal)
        for k in range(2):
            ang = (i / 4.0) * math.pi + k * math.pi
            dot(im, math.cos(ang) * 5.6, math.sin(ang) * 3.2, pal[4])
        out.append(im)
    for i in range(4):
        u = (i + 1) / 4.0
        im = blank()
        soft(im, 9.0 - 3.0 * u, pal, 0.5 - 0.15 * u)
        star(im, 4 - i if i < 3 else 1, pal, 0.8)
        orb(im, 2.4 - 1.1 * u, pal)
        out.append(im)
    for i in range(5):
        u = i / 4.0
        im = blank()
        soft(im, 11.0, pal, 0.55 * (1 - u))
        e = 1 - (1 - u) ** 2
        rx, ry = 5.0 + 6.0 * e, 2.0 + 2.4 * e
        n = 120
        m = np.zeros((CELL, CELL))
        for k in range(n):
            a = math.tau * k / n
            x, y = int(round(math.cos(a) * rx)) + CELL // 2, int(round(math.sin(a) * ry)) + CELL // 2
            m[y, x] = (1 - u) ** 0.8
        over(im, m, pal[4] if i < 2 else pal[3])
        out.append(im)
    return out


def write_hand():
    rows = [hand_cells(LIFE), hand_cells(MANA)]
    sheet = np.zeros((CELL * 2, CELL * len(rows[0]), 4), np.uint8)
    for r, row in enumerate(rows):
        for k, im in enumerate(row):
            px = im.copy()
            px[:, :, 3] *= 255.0
            edge = np.concatenate([px[0, :, 3], px[-1, :, 3], px[:, 0, 3], px[:, -1, 3]])
            assert edge.max() < 1.0, ("hucre kenarina degiyor", r, k, edge.max())
            sheet[r * CELL:(r + 1) * CELL, k * CELL:(k + 1) * CELL] = np.round(px).astype(np.uint8)
    Image.fromarray(sheet).save(HAND)


if __name__ == "__main__":
    write_pose()
    write_clips()
    write_hand()
    print("bond.png, bond_ klipleri, hand.png yazildi; simdi: python -I tools/gen_melek_bond_fx.py")
