#!/usr/bin/env python3
"""Damian Q Kan Emme: eliyle kan cekme pozu + kan gorselleri (2026-12-07).

Poz (assets/characters/vampir/sheets/drain.png, 2 sutun x 4 yon, 48 px):
  Kaynak: kullanicinin Desktop/Karakter/damian.png sayfasi (6x buyutulmus 384x1968, 48'lik kare, satir basina 8).
  asagi 143, sol 148, sag 152 = Freya'nin duvar pozunun (wallhold_) ayni kareleri; Damian'da elde tirpan var, tirpan renkleri silinir.
  yukari 229 = elini kaldirdigi arka kare (147'de el kanadin arkasinda kaliyor).
  sutun 0 = el ileri, sutun 1 = ayni poz, govde 1 px geri yaslanmis (asilma).
  Klip drain_<yon>: 7 kare @10 fps, dongu yok (scripts/vampir_math.gd DRAIN_TIME 0,7 ile ayni olmali; klip varsa yeniden yazilir).
Gorseller (assets/fx/vampir_kan_cekme/):
  parca.png  16 yon x 4 boy kan parcasi; ust blok dolgu, alt blok kontur (once tum konturlar, sonra dolgular cizilir -> birlesik gorunur)
  el.png     eldeki kan buyusu: satir 0 hale, 1 arka girdap, 2 top (8 boy), 3 on girdap, 4 emilme
  yara.png   yaratiktan kopma sicramasi (6 kare)
Kullanim (repo kokunden): python tools/gen_damian_kan_cekme.py
"""
import math
import os
import re

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "Karakter", "damian.png")
CHAR = os.path.join(ROOT, "assets", "characters")
SHEETS = os.path.join(CHAR, "vampir", "sheets")
FRAMES = os.path.join(CHAR, "vampir_frames.tres")
FX = os.path.join(ROOT, "assets", "fx", "vampir_kan_cekme")

ROWS = [("down", 143), ("left", 148), ("right", 152), ("up", 229)]
ORDER = [0, 1, 0, 1, 0, 1, 1]
FPS = 10.0
SCYTHE = {(48, 20, 20), (70, 25, 10), (78, 33, 14), (75, 70, 68), (110, 106, 105), (154, 146, 144), (207, 197, 195)}

RAMP = [(51, 9, 20), (120, 20, 36), (184, 40, 58), (236, 92, 100), (255, 198, 196)]


def pose_cells():
    big = np.array(Image.open(SRC).convert("RGBA"))
    small = big[::6, ::6]
    assert (np.repeat(np.repeat(small, 6, 0), 6, 1) == big).all(), "damian.png tam 6x degil"
    out = []
    for d, i in ROWS:
        y, x = (i // 8) * 48, (i % 8) * 48
        c = small[y:y + 48, x:x + 48].copy()
        if d != "up":
            for rgb in SCYTHE:
                c[(c[:, :, :3] == rgb).all(axis=2)] = 0
        lean = c.copy()
        if d in ("left", "right"):
            s = 1 if d == "left" else -1
            lean[:33] = np.roll(c[:33], s, axis=1)
        elif d == "down":
            lean[:33] = c[1:34]
        else:
            lean[1:35] = c[:34]
        out.append([c, lean])
    return out


def write_pose():
    cells = pose_cells()
    sheet = np.zeros((48 * 4, 96, 4), np.uint8)
    for r, row in enumerate(cells):
        for k, c in enumerate(row):
            sheet[r * 48:r * 48 + 48, k * 48:k * 48 + 48] = c
    Image.fromarray(sheet).save(os.path.join(SHEETS, "drain.png"))
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"drain_down"' in text:
        for d, _i in ROWS:
            refs = ", ".join('{"duration": 1.0,"texture": SubResource("AtlasTexture_drain_%s_%d")}' % (d, k) for k in ORDER)
            text, n = re.subn(r'\{"frames": \[[^\]]*\],"loop": false,"name": &"drain_%s","speed": [0-9.]+\}' % d,
                              lambda _m: '{"frames": [%s],"loop": false,"name": &"drain_%s","speed": %s}' % (refs, d, FPS), text)
            assert n == 1, (d, n)
        with open(FRAMES, "w", encoding="utf-8", newline="") as f:
            f.write(text)
        print("drain_ klipleri guncellendi")
        return
    ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
    text = text[:ext] + '[ext_resource type="Texture2D" path="res://assets/characters/vampir/sheets/drain.png" id="drain_sheet"]\n' + text[ext:]
    subs, anims = [], []
    for r, (d, _i) in enumerate(ROWS):
        for k in range(2):
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_drain_{d}_{k}"]\natlas = ExtResource("drain_sheet")\n'
                        f'region = Rect2({k * 48}, {r * 48}, 48, 48)\n')
        refs = ", ".join('{"duration": 1.0,"texture": SubResource("AtlasTexture_drain_%s_%d")}' % (d, k) for k in ORDER)
        anims.append('{"frames": [%s],"loop": false,"name": &"drain_%s","speed": %s}' % (refs, d, FPS))
    ri = text.index("[resource]")
    text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    if m:
        text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 9}", 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("drain_ klipleri eklendi")


def grid(n):
    ys, xs = np.mgrid[0:n, 0:n]
    c = n / 2.0
    return xs + 0.5 - c, ys + 0.5 - c


def put(tone, mask, val):
    tone[mask] = np.maximum(tone[mask], val[mask] if isinstance(val, np.ndarray) else val)


def disc(tone, gx, gy, cx, cy, r, gloss=True):
    nx, ny = (gx - cx) / r, (gy - cy) / r
    m = nx * nx + ny * ny <= 1.0
    lit = -(nx * 0.5 + ny * 0.86)
    val = np.full(tone.shape, 2)
    val[lit > 0.35] = 3
    val[lit < -0.45] = 1
    if gloss and r >= 1.6:
        val[np.hypot(nx + 0.35, ny + 0.45) < 0.38] = 4
    put(tone, m, val)


def outline(tone):
    f = tone > 0
    o = np.zeros_like(f)
    o[1:] |= f[:-1]
    o[:-1] |= f[1:]
    o[:, 1:] |= f[:, :-1]
    o[:, :-1] |= f[:, 1:]
    return o & ~f


def rgba(tone, with_outline=True):
    out = np.zeros(tone.shape + (4,), np.uint8)
    for t in range(1, 5):
        out[tone == t] = RAMP[t] + (255,)
    if with_outline:
        out[outline(tone)] = RAMP[0] + (255,)
    return out


PIECE = 18
SIZES = [(0.9, 2.6), (1.25, 3.8), (1.75, 5.0), (2.3, 6.0)]


def pieces():
    gx, gy = grid(PIECE)
    sheet = np.zeros((PIECE * 8, PIECE * 16, 4), np.uint8)
    for si, (r, tail) in enumerate(SIZES):
        for di in range(16):
            a = di * math.tau / 16
            dx, dy = math.cos(a), math.sin(a)
            tone = np.zeros((PIECE, PIECE), int)
            hx, hy = dx * tail * 0.35, dy * tail * 0.35
            steps = 14
            for k in range(steps + 1):
                u = k / steps
                rr = max(0.62, r * (1 - u) ** 0.8)
                wob = math.sin(u * 5.0 + si) * 0.5 * u
                m = np.hypot(gx - (hx - dx * tail * u - dy * wob), gy - (hy - dy * tail * u + dx * wob)) <= rr
                put(tone, m, 2 if u < 0.65 else 1)
            if si == 3:
                put(tone, np.hypot(gx - (hx - dx * 2.0 - dy * 1.9), gy - (hy - dy * 2.0 + dx * 1.9)) <= 1.6, 2)
            disc(tone, gx, gy, hx, hy, max(r, 0.8))
            x, y = di * PIECE, si * PIECE
            sheet[y:y + PIECE, x:x + PIECE] = rgba(tone, False)
            ol = np.zeros((PIECE, PIECE, 4), np.uint8)
            ol[outline(tone)] = RAMP[0] + (255,)
            sheet[y + 4 * PIECE:y + 5 * PIECE, x:x + PIECE] = ol
    return sheet


HAND = 44
NF = 8


def arc_comet(tone, gx, gy, phase, rx, ry, tilt, length, width, front):
    ct, st = math.cos(tilt), math.sin(tilt)
    n = 40
    for k in range(n + 1):
        u = k / n
        a = phase - length * u
        if (math.sin(a) > 0) != front:
            continue
        px, py = math.cos(a) * rx, math.sin(a) * ry
        x, y = px * ct - py * st, px * st + py * ct
        r = width * (math.sin(math.pi * min(1.0, (1 - u) * 1.15)) ** 0.7 if u > 0.13 else 0.55 + u * 3.4)
        if r < 0.45:
            continue
        m = np.hypot(gx - x, gy - y) <= max(r, 0.62)
        put(tone, m, 3 if u < 0.35 else (2 if u < 0.7 else 1))
        if u < 0.16:
            put(tone, np.hypot(gx - x, gy - y) <= 0.6, 4)


def hand_sheet():
    gx, gy = grid(HAND)
    rr = np.hypot(gx, gy)
    sheet = np.zeros((HAND * 5, HAND * NF, 4), np.uint8)

    def place(row, k, im):
        sheet[row * HAND:(row + 1) * HAND, k * HAND:(k + 1) * HAND] = im

    for k in range(NF):
        ph = k / NF
        beat = 0.5 + 0.5 * math.sin(math.tau * ph)
        halo = np.zeros((HAND, HAND, 4), np.uint8)
        halo[rr <= 6.8 + beat * 1.0] = (196, 12, 44, 80)
        halo[rr <= 5.2 + beat * 0.8] = (222, 26, 58, 128)
        halo[rr <= 3.5 + beat * 0.5] = (255, 96, 112, 170)
        place(0, k, halo)
        for row, front in ((1, False), (3, True)):
            tone = np.zeros((HAND, HAND), int)
            for j in range(3):
                arc_comet(tone, gx, gy, math.tau * (ph / 1.0 + j / 3.0), 6.4 - j * 0.5, 3.2 + j * 0.5, -0.42 + j * 0.5, 1.5, 0.8, front)
            place(row, k, rgba(tone))
        r = 1.3 + 2.2 * k / (NF - 1)
        tone = np.zeros((HAND, HAND), int)
        disc(tone, gx, gy, 0, 0, r)
        for j in range(3):
            a = j * math.tau / 3 + k * 0.9
            disc(tone, gx, gy, math.cos(a) * r * 0.55, math.sin(a) * r * 0.55, r * 0.62, False)
        put(tone, np.hypot(gx + r * 0.34, gy + r * 0.42) < max(0.75, r * 0.26), 4)
        place(2, k, rgba(tone))

    for k in range(NF):
        u = k / (NF - 1)
        im = np.zeros((HAND, HAND, 4), np.uint8)
        hr = 7.0 * (1 - u) ** 0.8
        if u < 0.95:
            im[rr <= hr] = (196, 12, 44, 92)
            im[rr <= hr * 0.72] = (222, 26, 58, 150)
            im[rr <= hr * 0.48] = (255, 96, 112, 190)
        tone = np.zeros((HAND, HAND), int)
        if u < 0.6:
            s = 1 - u / 0.6
            for front in (False, True):
                for j in range(3):
                    arc_comet(tone, gx, gy, math.tau * (u * 0.9 + j / 3.0), (6.4 - j * 0.5) * s + 0.9, (3.2 + j * 0.5) * s + 0.9, -0.42 + j * 0.5, 1.5, 0.6 + 0.4 * s, front)
            disc(tone, gx, gy, 0, 0, 3.5 * s + 0.7)
        body = rgba(tone)
        m = body[:, :, 3] > 0
        im[m] = body[m]
        arm = [0, 0, 0, 2, 3, 4, 2, 1][k]
        if arm:
            for s in range(-arm, arm + 1):
                c = RAMP[4] if abs(s) <= arm // 2 else RAMP[3]
                im[HAND // 2, HAND // 2 + s] = c + (255,)
                im[HAND // 2 + s, HAND // 2] = c + (255,)
        place(4, k, im)
    return sheet


WOUND = 30


def wound():
    gx, gy = grid(WOUND)
    sheet = np.zeros((WOUND, WOUND * 6, 4), np.uint8)
    for k in range(6):
        u = k / 5
        tone = np.zeros((WOUND, WOUND), int)
        if u < 0.5:
            disc(tone, gx, gy, 0, 0, 2.9 * (1 - u) + 0.6)
        for a, far, wide in ((-2.75, 0.75, 0.8), (-2.05, 1.1, 1.0), (-1.35, 0.9, 1.15), (-0.55, 1.15, 0.85), (0.35, 0.6, 0.7)):
            d = 2.0 + 7.0 * far * (1 - (1 - u) ** 2)
            w = 1.7 * wide * (1 - u) ** 0.8
            if w < 0.5:
                continue
            for q in range(6):
                v = q / 5
                disc(tone, gx, gy, math.cos(a) * (d - 3.6 * v), math.sin(a) * (d - 3.6 * v) * 0.85 + 2.0 * u * u, max(0.62, w * (1 - v * 0.75)), False)
        sheet[:, k * WOUND:(k + 1) * WOUND] = rgba(tone)
    return sheet


def main():
    write_pose()
    os.makedirs(FX, exist_ok=True)
    for name, im in (("parca", pieces()), ("el", hand_sheet()), ("yara", wound())):
        Image.fromarray(im).save(os.path.join(FX, name + ".png"))
        print(name, im.shape)


if __name__ == "__main__":
    main()
