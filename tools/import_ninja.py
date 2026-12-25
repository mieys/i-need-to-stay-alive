#!/usr/bin/env python3
"""Ninja sprite sayfasini oyuna alir. Kullanim (repo kokunden): python tools/import_ninja.py [--src "C:/Users/perva/Desktop/NINJA.png"]

Kaynak Arashi / Pixie / Bram ile ayni sablon (tools/import_demirci.py). Katana her karede sirtta cizili.
"""
import argparse
import os

import numpy as np
from PIL import Image

import import_arashi as base
from import_demirci import CELL, CHAR_DIR, GAME_DIR_ROWS, SRC_DIR_ORDER, build_sheet, frame, load_small

KEY = "ninja"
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
DASH = {"down": [42], "up": [48], "left": [54], "right": [60]}


def rows_sheet(rows):
    n = len(rows["down"])
    arr = np.zeros((4 * CELL, n * CELL, 4), np.uint8)
    for d, row in GAME_DIR_ROWS:
        for i, c in enumerate(rows[d]):
            arr[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = c
    return arr, n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(os.path.expanduser("~"), "Desktop", "NINJA.png"))
    small = load_small(ap.parse_args().src)
    base.KEY = KEY
    sheet_dir = os.path.join(CHAR_DIR, KEY, "sheets")
    os.makedirs(sheet_dir, exist_ok=True)
    entries = []

    def save(name, arr, n, loop, fps):
        Image.fromarray(arr).save(os.path.join(sheet_dir, name + ".png"))
        entries.append((name, CELL, n, loop, fps))

    for name, start, n, loop, fps in BLOCKS:
        save(name, build_sheet(small, start, n), n, loop, fps)
    arr, n = rows_sheet({d: [frame(small, i) for i in idx] for d, idx in DASH.items()})
    save("dash", arr, n, False, 6.0)
    arr, n = rows_sheet(base.odak_rows(small))
    save("odak", arr, n, True, 5.0)
    blocks = {name: start for name, start, *_ in BLOCKS}
    rows = {d: SRC_DIR_ORDER.index(d) for d, _ in GAME_DIR_ROWS}
    strike = {d: [frame(small, blocks["strike"] + r * 4 + i) for i in range(4)] for d, r in rows.items()}
    power = {d: [frame(small, blocks["power"] + r * 4 + i) for i in range(4)] for d, r in rows.items()}
    arr, n = rows_sheet({d: [strike[d][0]] * 2 + [strike[d][1]] * 3 + [strike[d][2]] + [power[d][1]] * 5 for d in rows})
    save("bomb", arr, n, False, 20.0)
    arr, n = rows_sheet(strike)
    save("kesis", arr, n, False, 14.0)
    base.write_frames(entries)
    Image.fromarray(frame(small, 0)).save(os.path.join(CHAR_DIR, f"{KEY}_portrait.png"))


if __name__ == "__main__":
    main()
