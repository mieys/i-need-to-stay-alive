#!/usr/bin/env python3
"""Babaannenin BEBEK KUCAKTA kareleri (2026-12-13).

Kullanim (repo kokunden, once tools/import_bebek.py):
    python -I tools/gen_babaanne_kucak.py

Babaannenin idle/walk karelerinin ustune bebek (gogsunde) + bebegi altindan saran kollar bindirilir. Arkadan (up) bebek
omzunun ustunden bakar (babaannenin arkasinda cizilir). Yazar: assets/npc/babaanne/sheets/kucak_{idle,walk,rock,cry}.png;
klipler oyunda babaanne_npc.gd'de SpriteFrames'e eklenir (carry_idle/carry_walk/carry_rock/carry_cry).
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GRANNY = os.path.join(ROOT, "assets", "npc", "babaanne", "sheets")
BABY = os.path.join(ROOT, "assets", "npc", "bebek", "sheets")
CELL = 48
DIRS4 = ["down", "left", "right", "up"]
BABY_ROW = {"down": 0, "left": 1, "right": 2, "up": 0}
SHIFT_X = {"down": 0, "left": -3, "right": 3, "up": 5}
BABY_TOP = 16
BABY_TOP_UP = 7
BABY_ART_TOP = 32
ARM_ROW = 14
OUT = (103, 27, 56, 255)
SLEEVE = (214, 125, 133, 255)
HAND = (240, 204, 180, 255)
ROCK_X = [0, 1, 0, -1]


def cell(img, c, r):
    return img.crop((c * CELL, r * CELL, (c + 1) * CELL, (r + 1) * CELL))


def arms(fr, d, x0, x1, y):
    px = fr.load()
    n = x1 - x0
    if d == "down":
        hands = range(x0 + n // 2 - 2, x0 + n // 2 + 2)
    elif d == "right":
        hands = range(x1 - 4, x1 - 1)
    else:
        hands = range(x0 + 1, x0 + 4)
    for x in range(x0, x1):
        px[x, y - 1] = OUT
        px[x, y + 1] = OUT
        px[x, y] = OUT if x in (x0, x1 - 1) else (HAND if x in hands else SLEEVE)


def compose(g, b, d, dx=0):
    gt = g.getbbox()[1]
    out = Image.new("RGBA", (CELL, CELL))
    top = (BABY_TOP_UP if d == "up" else BABY_TOP) + gt
    shifted = Image.new("RGBA", (CELL, CELL))
    shifted.alpha_composite(b, (SHIFT_X[d] + dx, top - BABY_ART_TOP))
    if d == "up":
        out.alpha_composite(shifted)
        out.alpha_composite(g)
        return out
    out.alpha_composite(g)
    out.alpha_composite(shifted)
    bb = shifted.getbbox()
    arms(out, d, bb[0] - 1, bb[2] + 1, top + ARM_ROW)
    return out


def sheet(granny_name, granny_frames, baby_name, baby_frames, rock=False):
    g = Image.open(os.path.join(GRANNY, f"{granny_name}.png")).convert("RGBA")
    b = Image.open(os.path.join(BABY, f"{baby_name}.png")).convert("RGBA")
    frames = max(granny_frames, baby_frames)
    out = Image.new("RGBA", (frames * CELL, 4 * CELL))
    for r, d in enumerate(DIRS4):
        for c in range(frames):
            gf = cell(g, c % granny_frames, r)
            bf = cell(b, c % baby_frames, BABY_ROW[d])
            out.alpha_composite(compose(gf, bf, d, ROCK_X[c % 4] if rock else 0), (c * CELL, r * CELL))
    return out


def main():
    jobs = {
        "kucak_idle": ("idle", 4, "idle", 4, False),
        "kucak_walk": ("walk", 6, "idle", 4, False),
        "kucak_rock": ("idle", 4, "idle", 4, True),
        "kucak_cry": ("idle", 4, "cry", 4, False),
    }
    for name, (gn, gf, bn, bfn, rock) in jobs.items():
        sheet(gn, gf, bn, bfn, rock).save(os.path.join(GRANNY, f"{name}.png"))
        print("yazildi:", name)


if __name__ == "__main__":
    main()
