#!/usr/bin/env python3
"""Ninja (id 20) varliklari: onaylanan efekt sayfalari (tools/proto_20261225/ninja/sayfa), yetenek ikonlari (paketlerden) ve portre zemini.

Kullanim (repo kokunden): python tools/gen_ninja_assets.py
"""
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAYFA = os.path.join(ROOT, "tools", "proto_20261225", "ninja", "sayfa")
FX = os.path.join(ROOT, "assets", "fx", "ninja")
SK = os.path.join(ROOT, "assets", "skills")
PACK = os.path.join(ROOT, "..", "Genel iconlar")
THIEF = os.path.join(PACK, "Thief-Skills-Pixel-Art-Icon-Pack2.webp")
EXOTIC = os.path.join(PACK, "ıvır zıvır", "PNG", "Background", "Icon9.png")
XS = [94, 254, 414, 574, 734, 894, 1054, 1214]
YS = [58, 202, 346, 490, 634, 778]
ICONS = {"ninja_zehir": (1, 6), "ninja_golge": (1, 5), "ninja_passive": (2, 3)}
SHEETS = {"yay": "yay", "hat": "hat", "kesik": "kesik", "iz": "iz", "duman": "duman", "shuriken": "shuriken", "sbomba": "bomba"}


def icons():
    im = Image.open(THIEF).convert("RGB")
    for n, (r, c) in ICONS.items():
        cell = im.crop((XS[c] + 2, YS[r] + 2, XS[c] + 130, YS[r] + 130))
        cell.resize((144, 144), Image.LANCZOS).convert("RGBA").save(os.path.join(SK, n + "_icon.png"))
    ex = Image.open(EXOTIC).convert("RGBA")
    ex.resize((ex.width * 9, ex.height * 9), Image.NEAREST).resize((144, 144), Image.BOX).save(os.path.join(SK, "ninja_shuriken_icon.png"))


def zemin():
    sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261108", "portre_tema"))
    import gen_portre_odak as Od
    import gen_portre_tema as G
    im = G.bands(["#151a30", "#1f2744", "#2d3558", "#433a5c"], [3, 3, 3, 2])
    for y, x0, x1 in ((3, 21, 23), (4, 20, 24), (5, 20, 24), (6, 20, 24), (7, 21, 23)):
        G.px(im, [(x, y) for x in range(x0, x1 + 1)], "#d8404a")
    G.px(im, [(4, 4), (9, 9), (14, 3), (2, 13), (25, 14)], "#c9d4ff")
    Od.blur(im, 0.7).save(os.path.join(ROOT, "assets", "ui", "portrait_bg", "20.png"))


os.makedirs(FX, exist_ok=True)
for a, b in SHEETS.items():
    shutil.copyfile(os.path.join(SAYFA, a + ".png"), os.path.join(FX, b + ".png"))
icons()
zemin()
