#!/usr/bin/env python3
"""Hadime E Lanet Cukuru: kara buyu ritueli (2026-12-07).

Poz: ritual_<yon> klibi (assets/characters/hadime_frames.tres), Hadime'nin KENDI karelerinden:
  shrug 2 (eller yanda acilir) -> pickup 3 (eller basin ustunde; 2. hali govde 1 px inik = sheets/ritual.png) -> pickup 2 -> pickup 0 (egilir)
  -> pickup 1 (eller yerde) -> pickup 0 (dogrulur). Kare sureleri ORDER, toplam = scripts/hadime_math.gd RITUAL_TIME (test kilitli).
Gorseller (assets/fx/hadime/rituel/):
  buyu.png    eldeki kara buyu, hucre 44: satir 0 hale, 1 arka girdap, 2 kure (8 boy), 3 on girdap
  parca.png   yerden kureye sarmal cikan lanet seritlerinin noktalari, hucre 8: 4 boy x (mor, leylak, yesil, acik yesil, kontur)
  leke.png    yere birakilan buyu lekesi (14 kare), leke_buyuk.png = Genisleyen Cukur (x1,5, germe yok)
  sicrama.png kurenin yere degdigi sicrama (6 kare)
Kullanim (repo kokunden): python tools/gen_hadime_rituel.py
"""
import math
import os
import re

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHAR = os.path.join(ROOT, "assets", "characters")
SHEETS = os.path.join(CHAR, "hadime", "sheets")
FRAMES = os.path.join(CHAR, "hadime_frames.tres")
FX = os.path.join(ROOT, "assets", "fx", "hadime", "rituel")

DIRS = ["down", "left", "right", "up"]
FPS = 20.0
ORDER = [("shrug", 2, 2), ("pickup", 3, 2), ("ritual", 0, 2), ("pickup", 3, 2), ("pickup", 2, 1), ("pickup", 0, 1), ("pickup", 1, 5), ("pickup", 0, 1)]

INK = (18, 6, 26)
DEEP = (42, 15, 58)
VIOLET = (91, 42, 134)
LILAC = (150, 92, 204)
GREEN_D = (46, 128, 44)
GREEN = (111, 220, 74)
GREEN_L = (200, 255, 154)
WHITE = (240, 255, 226)


def write_pose():
    src = np.array(Image.open(os.path.join(SHEETS, "pickup.png")).convert("RGBA"))
    sheet = np.zeros((48 * 4, 48, 4), np.uint8)
    for r in range(4):
        c = src[r * 48:r * 48 + 48, 3 * 48:4 * 48]
        low = c.copy()
        low[1:31] = c[:30]
        low[0] = 0
        sheet[r * 48:r * 48 + 48] = low
    Image.fromarray(sheet).save(os.path.join(SHEETS, "ritual.png"))
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"ritual_down"' in text:
        print("ritual_ klipleri zaten var")
        return
    ids = {}
    for name in ("shrug", "pickup"):
        ids[name] = re.search(r'path="res://assets/characters/hadime/sheets/%s\.png" id="([^"]+)"' % name, text).group(1)
    ids["ritual"] = "ritual_sheet"
    ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
    text = text[:ext] + '[ext_resource type="Texture2D" path="res://assets/characters/hadime/sheets/ritual.png" id="ritual_sheet"]\n' + text[ext:]
    subs, anims = [], []
    for r, d in enumerate(DIRS):
        refs = []
        for name, col, dur in ORDER:
            sid = f"AtlasTexture_ritual_{d}_{name}{col}"
            block = f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{ids[name]}")\nregion = Rect2({col * 48}, {r * 48}, 48, 48)\n'
            if block not in subs:
                subs.append(block)
            refs.append('{"duration": %.1f,"texture": SubResource("%s")}' % (dur, sid))
        anims.append('{"frames": [%s],"loop": false,"name": &"ritual_%s","speed": %s}' % (", ".join(refs), d, FPS))
    ri = text.index("[resource]")
    text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    if m:
        text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 1 + len(subs)}", 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("ritual_ klipleri eklendi", len(subs))


def grid(w, h=None):
    h = h or w
    ys, xs = np.mgrid[0:h, 0:w]
    return xs + 0.5 - w / 2.0, ys + 0.5 - h / 2.0


def edge_of(f):
    o = np.zeros_like(f)
    o[1:] |= f[:-1]
    o[:-1] |= f[1:]
    o[:, 1:] |= f[:, :-1]
    o[:, :-1] |= f[:, 1:]
    return o & ~f


def paint(im, mask, rgb, a=255):
    im[mask] = tuple(rgb) + (a,)


HAND = 44
NF = 8


def comet(gx, gy, phase, rx, ry, tilt, length, width, front):
    ct, st = math.cos(tilt), math.sin(tilt)
    body = np.zeros(gx.shape, int)
    for k in range(41):
        u = k / 40
        a = phase - length * u
        if (math.sin(a) > 0) != front:
            continue
        px, py = math.cos(a) * rx, math.sin(a) * ry
        x, y = px * ct - py * st, px * st + py * ct
        r = width * (math.sin(math.pi * min(1.0, (1 - u) * 1.15)) ** 0.7 if u > 0.13 else 0.55 + u * 3.4)
        if r < 0.45:
            continue
        m = np.hypot(gx - x, gy - y) <= max(r, 0.62)
        body[m] = np.maximum(body[m], 3 if u < 0.3 else (2 if u < 0.65 else 1))
    return body


def magic_sheet():
    gx, gy = grid(HAND)
    rr = np.hypot(gx, gy)
    sheet = np.zeros((HAND * 4, HAND * NF, 4), np.uint8)

    def place(row, k, im):
        sheet[row * HAND:(row + 1) * HAND, k * HAND:(k + 1) * HAND] = im

    for k in range(NF):
        ph = k / NF
        beat = 0.5 + 0.5 * math.sin(math.tau * ph)
        halo = np.zeros((HAND, HAND, 4), np.uint8)
        paint(halo, rr <= 7.2 + beat * 0.9, VIOLET, 60)
        paint(halo, rr <= 5.9 + beat * 0.6, VIOLET, 120)
        place(0, k, halo)
        for row, front in ((1, False), (3, True)):
            im = np.zeros((HAND, HAND, 4), np.uint8)
            tone = np.zeros((HAND, HAND), int)
            for j in range(2):
                tone = np.maximum(tone, comet(gx, gy, math.tau * (ph + j / 2.0), 7.6, 2.6, -0.22, 1.9, 0.75, front))
            for t, c in ((1, VIOLET), (2, GREEN), (3, GREEN_L)):
                paint(im, tone == t, c)
            place(row, k, im)
        r = 1.3 + 3.1 * k / (NF - 1)
        im = np.zeros((HAND, HAND, 4), np.uint8)
        body = rr <= r
        paint(im, edge_of(body), INK)
        paint(im, body, VIOLET)
        lit = -(gx * 0.5 + gy * 0.86) / r
        paint(im, body & (lit > 0.62), LILAC)
        paint(im, np.hypot(gx - 0.2 * r, gy - 0.2 * r) <= r * 0.72, INK)
        if r >= 3.0:
            paint(im, rr <= max(1.0, r * 0.34), GREEN)
            paint(im, rr <= 0.8, WHITE)
        else:
            paint(im, rr <= 0.8, GREEN)
        place(2, k, im)
    return sheet


DOT = 8
DOT_R = [0.62, 1.0, 1.45, 1.9]


def pieces():
    gx, gy = grid(DOT)
    sheet = np.zeros((DOT * 5, DOT * len(DOT_R), 4), np.uint8)
    for i, r in enumerate(DOT_R):
        m = np.hypot(gx - 0.5, gy - 0.5) <= r
        for row, c in enumerate((VIOLET, LILAC, GREEN, GREEN_L, INK)):
            im = np.zeros((DOT, DOT, 4), np.uint8)
            paint(im, edge_of(m) if row == 4 else m, c)
            sheet[row * DOT:(row + 1) * DOT, i * DOT:(i + 1) * DOT] = im
    return sheet


BLOT_W, BLOT_H, BLOT_N = 96, 48, 14
GROW = [0.3, 0.58, 0.8, 0.93, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.84, 0.66, 0.44, 0.2]


def blot(mult):
    w, h = int(BLOT_W * mult), int(BLOT_H * mult)
    gx, gy = grid(w, h)
    gy2 = gy * 2.05
    ang = np.arctan2(gy2, gx)
    rr = np.hypot(gx, gy2)
    sheet = np.zeros((h, w * BLOT_N, 4), np.uint8)
    full = 33.0 * mult
    arms = [(-2.7, 0.30, 0.17), (-1.9, 0.18, 0.15), (-0.75, 0.26, 0.16), (0.1, 0.34, 0.15), (0.95, 0.2, 0.17), (1.75, 0.28, 0.14), (2.55, 0.22, 0.16)]
    for k in range(BLOT_N):
        g = GROW[k]
        edge = 0.80 + 0.035 * np.sin(ang * 3 + 0.7) + 0.03 * np.sin(ang * 5 + 2.1 + k * 0.25)
        reach = min(1.0, k / 4.0) if k < 9 else g
        for a0, ln, wd in arms:
            d = np.angle(np.exp(1j * (ang - a0)))
            edge = edge + ln * reach * np.exp(-(d / wd) ** 2)
        rad = full * g * edge
        body = rr <= rad
        im = np.zeros((h, w, 4), np.uint8)
        paint(im, body, INK)
        turn = ang * 2 + np.log(np.maximum(rr, 1.0) / (full * g)) * 3.2 + k * 1.05
        band = body & (rr > full * g * 0.2) & (rr < rad - 2.6)
        paint(im, band & (np.sin(turn) > 0.35), DEEP)
        paint(im, band & (np.sin(turn) > 0.86), VIOLET)
        rim = body & edge_of(~body)
        paint(im, rim, VIOLET)
        hot = np.sin(ang * 3 - k * 0.9) > -0.1
        paint(im, rim & hot, GREEN)
        paint(im, rim & (np.sin(ang * 3 - k * 0.9) > 0.8), GREEN_L)
        core = np.hypot(gx, gy2) <= full * g * 0.17
        paint(im, core, GREEN_D)
        paint(im, np.hypot(gx, gy2) <= full * g * 0.09, GREEN)
        sheet[:, k * w:(k + 1) * w] = im
    return sheet


SPLASH = 48
SPLASH_N = 6


def splash():
    gx, gy = grid(SPLASH)
    sheet = np.zeros((SPLASH, SPLASH * SPLASH_N, 4), np.uint8)
    drops = [(-2.85, 0.95, 1.2), (-2.35, 1.2, 1.6), (-1.75, 0.95, 1.2), (-1.2, 1.25, 1.6), (-0.7, 1.05, 1.3), (-0.25, 1.0, 1.2)]
    ring = [(GREEN_L, 3.5, 1.2), (GREEN, 7.0, 1.0), (GREEN, 10.5, 0.8), (VIOLET, 13.0, 0.7)]
    for k in range(SPLASH_N):
        im = np.zeros((SPLASH, SPLASH, 4), np.uint8)
        if k < len(ring):
            c, rad, wd = ring[k]
            paint(im, np.abs(np.hypot(gx, (gy - 10) * 2.0) - rad) <= wd, c)
        u = (k + 0.7) / SPLASH_N
        tone = np.zeros((SPLASH, SPLASH), bool)
        for a, v, s in drops:
            x = math.cos(a) * v * 18.0 * u
            y = math.sin(a) * v * 21.0 * u + 20.0 * u * u
            r = s * (1 - u) ** 0.5
            if r >= 0.5 and y <= 1.0:
                tone |= np.hypot(gx - x, gy - 10 - y) <= max(r, 0.72)
        paint(im, edge_of(tone), INK)
        paint(im, tone, VIOLET if k else LILAC)
        sheet[:, k * SPLASH:(k + 1) * SPLASH] = im
    return sheet


def main():
    write_pose()
    os.makedirs(FX, exist_ok=True)
    for name, im in (("buyu", magic_sheet()), ("parca", pieces()), ("leke", blot(1.0)), ("leke_buyuk", blot(1.5)), ("sicrama", splash())):
        Image.fromarray(im).save(os.path.join(FX, name + ".png"))
        print(name, im.shape)


if __name__ == "__main__":
    main()
