#!/usr/bin/env python3
"""Space ile eve kalkan aktarma pozu (odak_<yon>): shrug sutun 2 (kollar acik) + kapali goz + 6 karelik nefes.

Kullanim (repo kokunden):  python tools/gen_odak_pose.py demirci arashi
Cikti: sheets/odak.png, <ad>_frames.tres icinde odak_ klipleri. Tekrar calistirmak guvenli.
El noktalari scripts/house_focus_fx.gd PALMS (tum karakterlerde ayni sablon poz).
"""
import os
import re
import sys
from collections import Counter

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARS = os.path.join(ROOT, "assets", "characters")
DIRS = ["down", "left", "right", "up"]
C = 48
POSE_COL = 2
BREATH = [0, 0, 0, 1, 1, 1]
CUT_Y = 31
SCLERA = (255, 240, 247)


def close_eyes(f, row):
    """goz akini + yanindaki irisi ten yapar, alt satira tek sira kirpik cizer (ustteki koyu goz golgesi de ten olur). row: 0 asagi, 1 sol, 2 sag, 3 yukari."""
    out = f.copy()
    if row == 3:
        return out, 0
    px, op = f.load(), out.load()
    scl = [(x, y) for y in range(12, 20) for x in range(14, 35) if px[x, y][3] and px[x, y][:3] == SCLERA]
    if not scl:
        return out, 0
    cx = sum(x for x, _ in scl) / len(scl)
    eye = set(scl)
    for x, y in scl:
        ix = x + ((1 if x < cx else -1) if row == 0 else (-1 if row == 1 else 1))
        if px[ix, y][3] and px[ix, y][:3] != SCLERA:
            eye.add((ix, y))
    groups = []
    for x, y in sorted(eye):
        g = next((g for g in groups if any(abs(x - a) <= 2 and abs(y - b) <= 1 for a, b in g)), None)
        if g is None:
            groups.append([(x, y)])
        else:
            g.append((x, y))
    for pts in groups:
        y0, y1 = min(y for _, y in pts), max(y for _, y in pts)
        xs = sorted({x for x, _ in pts})
        skin = next((px[x, yy] for x in xs for yy in (y1 + 1, y1 + 2)
                     if px[x, yy][3] and (x, yy) not in eye and px[x, yy][:3] != SCLERA), None)
        if skin is None:
            continue
        above = [px[x, y0 - 1] for x in xs if px[x, y0 - 1][3]]
        lash = min(above, key=lambda c: sum(c[:3])) if above else None
        if lash is None or sum(lash[:3]) > sum(skin[:3]) - 120:
            lash = (52, 32, 28, 255)
        for p in pts:
            op[p] = skin
        lid_y = y0 - 1
        shade = {x for x in xs if px[x, lid_y] == lash}
        if shade:
            near = Counter(px[x, y] for y in (lid_y, y0) for x in range(xs[0] - 3, xs[-1] + 4)
                           if px[x, y][3] and px[x, y][0] > px[x, y][2] and px[x, y][:3] != SCLERA and sum(px[x, y][:3]) > sum(lash[:3]) + 120)
            lid = near.most_common(1)[0][0] if near else skin
            for step in (-1, 1):
                for x in list(shade):
                    while px[x + step, lid_y] == lash:
                        x += step
                        shade.add(x)
            for x in shade:
                op[x, lid_y] = lid
        for x in xs:
            op[x, y1] = lash
    return out, len(groups)


def breathe(f, dy):
    out = f.copy()
    if dy:
        out.paste((0, 0, 0, 0), (0, 0, C, CUT_Y + 1))
        out.paste(f.crop((0, 0, C, CUT_Y)), (0, 1))
    return out


def write_sheet(key):
    d = os.path.join(CHARS, key, "sheets")
    shrug = Image.open(os.path.join(d, "shrug.png")).convert("RGBA")
    sheet = Image.new("RGBA", (C * len(BREATH), C * 4))
    closed = []
    for row in range(4):
        f, n = close_eyes(shrug.crop((POSE_COL * C, row * C, (POSE_COL + 1) * C, (row + 1) * C)), row)
        closed.append(n)
        for i, dy in enumerate(BREATH):
            sheet.paste(breathe(f, dy), (i * C, row * C))
    sheet.save(os.path.join(d, "odak.png"), optimize=True)
    return closed


def patch_tres(key):
    path = os.path.join(CHARS, f"{key}_frames.tres")
    with open(path, encoding="utf-8", newline="") as fh:
        txt = fh.read()
    if '&"odak_down"' in txt:
        return False
    assert "\r" not in txt, path
    last = list(re.finditer(r"\[ext_resource [^\n]*\]", txt))[-1].end()
    txt = txt[:last] + f'\n[ext_resource type="Texture2D" path="res://assets/characters/{key}/sheets/odak.png" id="odak_sheet"]' + txt[last:]
    subs, anims = [], []
    for row, d in enumerate(DIRS):
        ids = [f"AtlasTexture_odak_{d}_{k}" for k in range(len(BREATH))]
        subs += [f'[sub_resource type="AtlasTexture" id="{s}"]\natlas = ExtResource("odak_sheet")\nregion = Rect2({k * C}, {row * C}, {C}, {C})\n'
                 for k, s in enumerate(ids)]
        frames = ", ".join('{"duration": 1.0,"texture": SubResource("%s")}' % s for s in ids)
        anims.append('{"frames": [%s],"loop": true,"name": &"odak_%s","speed": 5.0}' % (frames, d))
    assert txt.count("\n[resource]\n") == 1
    txt = txt.replace("\n[resource]\n", "\n" + "\n".join(subs) + "\n[resource]\n")
    end = txt.rindex("]")
    txt = txt[:end] + ", " + ", ".join(anims) + txt[end:]
    txt = re.sub(r"load_steps=(\d+)", lambda m: f"load_steps={int(m[1]) + 1 + len(subs)}", txt, count=1)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(txt)
    return True


def odak_ekle(key):
    closed = write_sheet(key)
    added = patch_tres(key)
    print(f"  odak {key}: kapanan goz {closed}, klip {'eklendi' if added else 'zaten var, sayfa yenilendi'}")


if __name__ == "__main__":
    for k in sys.argv[1:]:
        odak_ekle(k)
