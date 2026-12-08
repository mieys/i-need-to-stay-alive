#!/usr/bin/env python3
"""Lyra el buyuleri: Arcane Lanet / Hortum / Don Nova pozlari (2026-12-07).

Kaynak: kullanicinin Desktop/Karakter/Lyra.png sayfasi (6x buyutulmus 384x1968, 48'lik kare, satir basina 8).
Cikti: assets/characters/buyucu/sheets/elbuyu.png (10 sutun x 4 yon, 48 px) + buyucu_frames.tres klipleri:
  lanet_<yon>    sutun 0 odak, 1 geri cekme, 2 firlatma   (yan: Freya duvar pozu 148 / 152, tirpan silinir; asagi 224 / 225; yukari 228 / 229)
  hortum_<yon>   sutun 3-4 kollar yana acik, 5 savurma    (meteor govdesi + yana acilan kol)
  donnova_<yon>  sutun 6-7 buz toplama, 8-9 salma          (200 / 206, elindeki nesne silinir)
Kare sureleri = scripts/buyucu_cast.gd (test kilitli). El noktalari da orada; kol degisirse ikisi birlikte degisir.
Kullanim (repo kokunden): python -I tools/gen_lyra_el_pozlari.py [--onizle cikti.png]
"""
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_lyra_meteor_klip as M  # noqa: E402

DIRS = M.DIRS
COLS = 10
FPS = 20.0
CLIPS = {
    "lanet": ([0, 0, 1, 2, 2], [0.10, 0.10, 0.12, 0.10, 0.13]),
    "hortum": ([3, 4, 3, 5, 4, 3], [0.14, 0.12, 0.08, 0.16, 0.16, 0.14]),
    "donnova": ([6, 7, 6, 7, 8, 9], [0.15, 0.12, 0.12, 0.11, 0.10, 0.12]),
}
SCYTHE = {(48, 20, 20), (70, 25, 10), (78, 33, 14), (75, 70, 68), (110, 106, 105), (154, 146, 144), (207, 197, 195)}
HELD = {(158, 153, 146), (233, 229, 224), (45, 40, 40), (68, 82, 74), (40, 45, 42)}
PAL = dict(M.PAL)
PAL["E"] = (29, 29, 34)

ARM_WIDE = [
    (18, 8, "dd"),
    (19, 7, "dffd"),
    (20, 6, "deffjdm"),
    (21, 6, "ddeejllmm"),
    (22, 8, "dddmloEmm"),
    (23, 11, "mloooEmbc"),
    (24, 12, "mmlEoEbcs"),
    (25, 14, "mmEEmbba"),
    (26, 16, "mmmm"),
]
ARM_LOW = [
    (21, 16, "mbc"),
    (22, 14, "mmmbcs"),
    (23, 12, "mmlooEbcc"),
    (24, 10, "mmlooEEbba"),
    (25, 7, "dddmlEEEmm"),
    (26, 6, "dffejdmmm"),
    (27, 6, "dffeed"),
    (28, 7, "ddedd"),
    (29, 9, "d"),
]
ARM_THROW_SIDE = [
    (23, 11, "dd"),
    (24, 10, "dfed"),
    (25, 10, "dfffdmmmmmm"),
    (26, 10, "dffejlooEEE"),
    (27, 11, "ddedmlEEEll"),
    (28, 12, "ddmmmmmmm"),
]
ARM_THROW_DOWN = [
    (22, 16, "mbc"),
    (23, 15, "mbccs"),
    (24, 14, "mloEbb"),
    (25, 13, "mlooEm"),
    (26, 13, "mloEEm"),
    (27, 12, "mmlEEm"),
    (28, 11, "ddmmlm"),
    (29, 10, "dffeddm"),
    (30, 10, "dffeejd"),
    (31, 10, "dfeeejd"),
    (32, 11, "ddeedd"),
    (33, 13, "dd"),
]


def put(img, x, y, ch):
    if ch != "." and 0 <= x < 48 and 0 <= y < 48:
        img[y, x] = PAL[ch] + (255,)


def draw(img, rows, flip=False, dx=0, dy=0, back=False):
    for y, x0, r in rows:
        for k, ch in enumerate(r):
            if back:
                ch = {"f": "e", "e": "j"}.get(ch, ch)
            x = x0 + k + dx
            put(img, 47 - x if flip else x, y + dy, ch)


def without(c, cols):
    o = c.copy()
    for rgb in cols:
        o[(c[:, :, :3] == rgb).all(axis=2)] = 0
    return o


def shift(c, dx=0, dy=0, to=48):
    """ilk `to` satiri kaydirir (ust govde), altta kalan satirlar yerinde"""
    o = c.copy()
    top = c[:to]
    o[:to] = np.roll(np.roll(top, dx, axis=1), dy, axis=0)
    if dy > 0:
        o[:dy] = 0
    elif dy < 0:
        o[to + dy:to] = c[to + dy:to]
    return o


def over(a, b):
    o = a.copy()
    m = b[:, :, 3] > 0
    o[m] = b[m]
    return o


def curse_side(c):
    c = without(c, SCYTHE)
    wind = shift(c, 1, 0, 33)
    bare = c.copy()
    bare[24:29, :22] = 0
    bare[24, 19:22] = c[24, 19:22]
    throw = shift(bare, -1, 0, 33)
    draw(throw, ARM_THROW_SIDE)
    return [c, wind, throw]


def curse_down(cell):
    c = cell(224)
    throw = c.copy()
    for y in range(20, 28):
        for x in range(0, 20):
            throw[y, x] = c[y, 47 - x]
    throw[27:32, :18] = 0
    throw[20:27, :17] = 0
    draw(throw, ARM_THROW_DOWN)
    return [c, cell(225), throw]


def curse_up(cell):
    return [cell(228), shift(cell(228), 0, 1, 33), cell(229)]


EYES = {"down": (225, 15, 17, 20, 28), "left": (262, 16, 18, 20, 25)}


def open_eyes(body, cell, d):
    if d not in EYES:
        return body
    i, y0, y1, x0, x1 = EYES[d]
    o = body.copy()
    o[y0:y1, x0:x1] = cell(i)[y0:y1, x0:x1]
    return o


def spread(body, d, rows, dy=0):
    img = body.copy()
    if d == "up":
        arms = np.zeros_like(body)
        draw(arms, rows, False, 0, dy, True)
        draw(arms, rows, True, 0, dy, True)
        return over(arms, body)
    dx = 1 if d == "left" else 0
    draw(img, rows, False, dx, dy)
    draw(img, rows, True, dx, dy)
    return img


def gather(cell, i, under):
    c = cell(i)
    o = without(c, HELD)
    u = cell(under)
    for y in range(17, 30):
        for x in range(18, 30):
            if o[y, x, 3] == 0 and u[y, x, 3] > 0:
                o[y, x] = u[y, x]
    return o


def build():
    cell = M.cells()
    rest = {"down": M.body_down(cell), "left": M.body_left(cell), "up": M.body_up(cell)}
    rows = {d: [None] * COLS for d in DIRS}
    rows["down"][0:3] = curse_down(cell)
    rows["left"][0:3] = curse_side(cell(148))
    rows["right"][0:3] = [a[:, ::-1] for a in curse_side(cell(152)[:, ::-1])]
    rows["up"][0:3] = curse_up(cell)
    for d in ("down", "left", "up"):
        b = rest[d]
        rows[d][3] = spread(b, d, ARM_WIDE)
        rows[d][4] = spread(b, d, ARM_WIDE, -1)
        w = open_eyes(b, cell, d)
        rows[d][5] = spread(w, d, ARM_WIDE, -2)
        rows[d][8] = spread(w, d, ARM_LOW, -1)
        rows[d][9] = spread(w, d, ARM_LOW)
    rows["down"][6] = gather(cell, 200, 252)
    rows["left"][6] = gather(cell, 206, 260)
    rows["up"][6] = cell(203)
    for d in ("down", "left", "up"):
        rows[d][7] = shift(rows[d][6], 0, 1, 33)
    for k in range(3, COLS):
        rows["right"][k] = rows["left"][k][:, ::-1]
    sheet = np.zeros((48 * 4, 48 * COLS, 4), np.uint8)
    for r, d in enumerate(DIRS):
        for k in range(COLS):
            sheet[r * 48:r * 48 + 48, k * 48:k * 48 + 48] = rows[d][k]
    return sheet


def clip(name, d):
    order, dur = CLIPS[name]
    refs = ", ".join('{"duration": %s,"texture": SubResource("AtlasTexture_elbuyu_%s_%d")}' % (round(t * FPS, 3), d, k) for k, t in zip(order, dur))
    return '{"frames": [%s],"loop": false,"name": &"%s_%s","speed": %s}' % (refs, name, d, FPS)


def write_clips():
    with open(M.FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"lanet_down"' in text:
        for name in CLIPS:
            for d in DIRS:
                text, n = re.subn(r'\{"frames": \[[^\]]*\],"loop": false,"name": &"%s_%s","speed": [0-9.]+\}' % (name, d), lambda _m: clip(name, d), text)
                assert n == 1, (name, d, n)
    else:
        ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
        text = text[:ext] + '[ext_resource type="Texture2D" path="res://assets/characters/buyucu/sheets/elbuyu.png" id="elbuyu_sheet"]\n' + text[ext:]
        subs = []
        for r, d in enumerate(DIRS):
            for k in range(COLS):
                subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_elbuyu_{d}_{k}"]\natlas = ExtResource("elbuyu_sheet")\n'
                            f'region = Rect2({k * 48}, {r * 48}, 48, 48)\n')
        ri = text.index("[resource]")
        text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
        end = text.rindex("}]")
        text = text[:end] + "}, " + ", ".join(clip(n, d) for n in CLIPS for d in DIRS) + "]" + text[end + 2:]
        m = re.search(r"load_steps=(\d+)", text)
        if m:
            text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 4 * COLS + 1}", 1)
    with open(M.FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)


if __name__ == "__main__":
    s = build()
    if "--onizle" in sys.argv:
        k = 4
        im = Image.new("RGBA", (48 * COLS * k, 192 * k), (104, 140, 88, 255))
        im.alpha_composite(Image.fromarray(s).resize((48 * COLS * k, 192 * k), 0))
        im.convert("RGB").save(sys.argv[sys.argv.index("--onizle") + 1])
    else:
        Image.fromarray(s).save(os.path.join(M.SHEETS, "elbuyu.png"))
        write_clips()
        print("elbuyu.png + klipler yazildi")
