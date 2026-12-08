#!/usr/bin/env python3
"""Morgana Q / E: tek elle buyu savurma + iskeletleri yonetme pozlari ve eldeki ruh alevi (2026-12-07).

Kaynak: kullanicinin Desktop/Karakter/morgana.png sayfasi (6x buyutulmus 384x1968, 48'lik kare, satir basina 8).
  Sag yon = sol yonun aynasi (sayfadaki el sallama kareleri 232-239 birebir ayna; savurma blogunun saginda el govdenin arkasinda kaliyor).
assets/characters/necromancer/sheets/
  throw.png    4 sutun x 4 yon: cagirma. throw_<yon> 4 kare @10 fps
  command.png  5 sutun x 4 yon: emir. 0-1 el havada (ipler baglanir), 2 savurus, 3-4 el uzatilmis (iskeletleri yonetir)
               command_<yon> kareleri + sureleri ORDER / DUR (toplam = scripts/necro_command.gd TIME, test kilitli)
assets/fx/necro/emir_alev.png  18 kare 17x23: avuctaki ruh alevi (Lyra'nin el alevi sekli, necro summon paleti); tutunma = avuc, alt orta
               0-2 dogus, 3-14 dongu, 15-17 parlama (buyu salinirken). Sayilar scripts/fx_necro_command.gd ile ayni
Kullanim (repo kokunden): python tools/gen_morgana_emir.py [--onizle cikti.png]   (klip varsa .tres'e dokunmaz)
"""
import math
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_lyra_el_buyusu import flame_frame, blank, outline, dot, TAU

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "Karakter", "morgana.png")
SHEETS = os.path.join(ROOT, "assets", "characters", "necromancer", "sheets")
FRAMES = os.path.join(ROOT, "assets", "characters", "necromancer_frames.tres")
FLAME = os.path.join(ROOT, "assets", "fx", "necro", "emir_alev.png")
DIRS = ["down", "left", "right", "up"]
SOUL = [(28, 12, 39), (26, 110, 110), (61, 196, 176), (150, 245, 214), (230, 255, 245)]

THROW = {"down": [156, 157, 158, 159], "left": [164, 165, 166, 167], "up": [231, 229, 161, 163]}
COMMAND = {"down": [225, 226, 157, 158, "lean"], "left": [233, 234, 166, 166, "lean"], "up": [231, 230, 161, 229, "lean"]}
ORDER = [0, 1, 2, 3, 4, 3, 4]
DUR = [1.0, 1.0, 0.5, 1.0, 1.0, 1.0, 1.0]
FPS = 10.0


def load_src():
    big = np.array(Image.open(SRC).convert("RGBA"))
    small = big[::6, ::6]
    assert (np.repeat(np.repeat(small, 6, 0), 6, 1) == big).all(), "morgana.png tam 6x degil"
    return small


def cell(src, i):
    y, x = (i // 8) * 48, (i % 8) * 48
    return src[y:y + 48, x:x + 48].copy()


def lean(c, d):
    out = c.copy()
    if d == "left":
        out[:33] = np.roll(c[:33], -1, axis=1)
    elif d == "down":
        out[1:34] = c[:33]
        out[0] = 0
    else:
        out[:33] = c[1:34]
    return out


def build(src, table):
    cols = len(table["down"])
    sheet = np.zeros((48 * 4, 48 * cols, 4), np.uint8)
    for r, d in enumerate(DIRS):
        ids = table["left" if d == "right" else d]
        prev = None
        for k, i in enumerate(ids):
            c = lean(prev, "left" if d == "right" else d) if i == "lean" else cell(src, i)
            prev = c
            sheet[r * 48:r * 48 + 48, k * 48:k * 48 + 48] = c[:, ::-1] if d == "right" else c
    return sheet


def add_clips(name, cols, order, dur):
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if f'&"{name}_down"' in text:
        print(name, "klipleri zaten var")
        return
    ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
    text = text[:ext] + f'[ext_resource type="Texture2D" path="res://assets/characters/necromancer/sheets/{name}.png" id="{name}_sheet"]\n' + text[ext:]
    subs, anims = [], []
    for r, d in enumerate(DIRS):
        for k in range(cols):
            subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{name}_{d}_{k}"]\natlas = ExtResource("{name}_sheet")\n'
                        f'region = Rect2({k * 48}, {r * 48}, 48, 48)\n')
        refs = ", ".join('{"duration": %s,"texture": SubResource("AtlasTexture_%s_%s_%d")}' % (t, name, d, k) for k, t in zip(order, dur))
        anims.append('{"frames": [%s],"loop": false,"name": &"%s_%s","speed": %s}' % (refs, name, d, FPS))
    ri = text.index("[resource]")
    text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    if m:
        text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 1 + 4 * cols}", 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print(name, "klipleri eklendi")


def sized_flame(height, wide, ph, sparks):
    tone = blank(17, 23)
    for y in range(23):
        t = (20.0 - (y + 0.5)) / height
        if t < 0.0 or t > 1.0:
            continue
        half = wide * math.pow(math.sin(math.pi * min(1.0, math.pow(t, 0.62))), 0.8)
        if t < 0.34:
            half = max(half, wide * math.sqrt(max(0.0, 1.0 - ((t - 0.3) / 0.32) ** 2)))
        sway = 1.6 * math.sin(ph - t * 4.2) * t * t
        for x in range(17):
            d = abs(x + 0.5 - 8.5 - sway)
            if d > half:
                continue
            heat = (1.0 - d / max(half, 0.5)) * (1.25 - t * 0.9)
            tone[y, x] = 4 if heat > 0.6 and t < 0.62 else 3 if heat > 0.36 else 2 if heat > 0.14 else 1
    for px, py in sparks:
        dot(tone, px, py, 3)
    body = tone.copy()
    outline(body)
    body[tone >= 0] = tone[tone >= 0]
    return body


def flame():
    tones = [sized_flame(h, w, TAU * 0.1 * i, []) for i, (h, w) in enumerate([(4.5, 2.0), (7.5, 2.9), (10.0, 3.5)])]
    tones += [flame_frame(k, 12) for k in range(12)]
    tones += [sized_flame(h, w, TAU * 0.2 * i, sp) for i, (h, w, sp) in enumerate([
        (18.0, 5.6, [(2.5, 9.5), (14.5, 7.5)]), (16.5, 5.0, [(1.5, 5.5), (15.5, 3.5)]), (14.0, 4.4, [])])]
    n = len(tones)
    sheet = np.zeros((23, 17 * n, 4), np.uint8)
    for k, tone in enumerate(tones):
        for t in range(5):
            sheet[:, k * 17:k * 17 + 17][tone == t] = SOUL[t] + (255,)
    return sheet


def main():
    src = load_src()
    throw, command, fl = build(src, THROW), build(src, COMMAND), flame()
    Image.fromarray(throw).save(os.path.join(SHEETS, "throw.png"))
    Image.fromarray(command).save(os.path.join(SHEETS, "command.png"))
    Image.fromarray(fl).save(FLAME)
    add_clips("throw", 4, [0, 1, 2, 3], [1.0] * 4)
    add_clips("command", 5, ORDER, DUR)
    if "--onizle" in sys.argv:
        s = 5
        out = Image.new("RGBA", (9 * 48 * s, 4 * 48 * s + 23 * s), (92, 110, 84, 255))
        for im, x, y in ((throw, 0, 0), (command, 4 * 48, 0), (fl, 0, 4 * 48)):
            p = Image.fromarray(im)
            out.alpha_composite(p.resize((p.width * s, p.height * s), 0), (x * s, y * s))
        out.save(sys.argv[sys.argv.index("--onizle") + 1])


if __name__ == "__main__":
    main()
