import base64
import glob
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "scripts", "bleed_anchor_table.gd")
WOUND_Y = 0.6
BIG_HALF = 10.0
CUT = {
    0: [(-3, -2), (-2, -1), (-1, -1), (0, 0), (1, 0), (2, 1), (3, 2)],
    1: [(-6, -4), (-5, -3), (-4, -3), (-3, -2), (-2, -1), (-1, -1), (0, 0), (1, 1), (2, 1), (3, 2), (4, 3), (5, 3), (6, 4)],
}
SLOT = {0: [(0, -1, 1), (0, 3, 1), (0, 1, -1)], 1: [(0, -3, 1), (0, 3, 1), (0, 0, -1)]}
RUN = {0: [(2, 2), (-1, 1)], 1: [(4, 4), (-2, 1)]}
RUN_MAX = {0: 5, 1: 8}


def runs(mask):
    out = []
    for row in mask:
        best, s = (0, -1), -1
        for x in range(len(row) + 1):
            on = x < len(row) and row[x]
            if on and s < 0:
                s = x
            if not on and s >= 0:
                if x - 1 - s > best[1] - best[0]:
                    best = (s, x - 1)
                s = -1
        out.append(best)
    return out


def frame(mask):
    if mask.sum() < 20:
        return None
    r = runs(mask)
    w = [b - a + 1 for a, b in r]
    ys = [y for y in range(len(w)) if w[y] >= 5] or [y for y in range(len(w)) if w[y] >= 1]
    top = ys[0]
    lo = [y for y in range(len(w)) if w[y] >= 3] or ys
    bot = lo[-1]
    h = bot - top + 1
    body = [y for y in range(top + int(h * 0.45), int(np.ceil(top + h * 0.8))) if w[y] > 0] or ys
    ax = int(round(sum((r[y][0] + r[y][1]) / 2.0 for y in body) / len(body)))
    half = float(np.median([w[y] for y in body])) / 2.0
    return ax, int(round(top + h * WOUND_Y)), half


def solid(mask, x, y):
    return 0 <= y < mask.shape[0] and 0 <= x < mask.shape[1] and bool(mask[y, x])


def span(mask, ax, ay, slot, big):
    ox, oy, s = slot
    dy = dict(CUT[big])
    lim = 6 if big else 3
    n = []
    for side in (-1, 1):
        c = 0
        for d in range(1, lim + 1):
            if not solid(mask, ax + ox + side * d, ay + oy + dy[s * side * d]):
                break
            c = d
        n.append(c)
    return n[0] << 4 | n[1] if solid(mask, ax + ox, ay + oy) else 0xFF


def run_len(mask, ax, ay, slot, off, big):
    x, y, n = ax + slot[0] + off[0], ay + slot[1] + off[1], 0
    while n < RUN_MAX[big] and solid(mask, x, y + n):
        n += 1
    return n


CACHE = {}


def sheet(path, cell):
    if (path, cell) not in CACHE:
        im = np.array(Image.open(os.path.join(ROOT, path[6:])).convert("RGBA"))[:, :, 3] >= 250
        cols = max(1, im.shape[1] // cell)
        ms = [im[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell] for y in range(4) for x in range(cols)]
        CACHE[(path, cell)] = (ms, [frame(m) if m.size else None for m in ms])
    return CACHE[(path, cell)]


def main():
    rows = {}
    for scn in sorted(glob.glob(os.path.join(ROOT, "scenes", "creatures", "*.tscn"))):
        t = open(scn, encoding="utf-8").read()
        ids = {m.group(2): m.group(1) for m in re.finditer(r'\[ext_resource type="Texture2D"[^\]]*?path="([^"]+)"[^\]]*? id="([^"]+)"', t)}
        cell = int((re.search(r"^cell_size = (\d+)", t, re.M) or [0, 128])[1])
        used = {m.group(2): m.group(1) for m in re.finditer(r'^(\w*texture) = ExtResource\("([^"]+)"\)', t, re.M)}
        walk = next((ids.get(r) for r, p in used.items() if p == "walk_texture"), None) or next((ids.get(r) for r, p in used.items() if p == "texture"), None)
        for rid, prop in used.items():
            path = ids.get(rid)
            if path and prop != "death_texture":
                rows["%s|%d" % (path, cell)] = (path, cell, walk or path)
    lines, stat = [], []
    for key in sorted(rows):
        path, cell, walk = rows[key]
        ms, fr = sheet(path, cell)
        good = [f for f in fr if f]
        if not good:
            continue
        big = 1 if np.median([f[2] for f in sheet(walk, cell)[1] if f] or [0]) >= BIG_HALF else 0
        raw, last = bytearray([big]), good[0]
        for m, f in zip(ms, fr):
            f = f or last
            last = f
            ax, ay, _ = f
            c = [span(m, ax, ay, s, big) for s in SLOT[big]]
            rl = [run_len(m, ax, ay, SLOT[big][i], RUN[big][i], big) for i in range(2)]
            raw += bytes([min(ax, 255), min(ay, 255), c[0], c[1], c[2], rl[0] << 4 | rl[1]])
        stat.append((float(np.median([f[2] for f in good])), key))
        lines.append('\t"%s": "%s",' % (key, base64.b64encode(bytes(raw)).decode()))
    s = "extends RefCounted\n\n\nconst STRIDE := 6\nconst ROWS := {\n" + "\n".join(lines) + "\n}\n"
    open(OUT, "w", encoding="utf-8", newline="\n").write(s)
    print("YAZILDI", len(lines), os.path.getsize(OUT))
    if "-v" in sys.argv:
        for h, k in sorted(stat):
            if "alk" in k:
                print("%.1f %s" % (h, k.split("/")[-1]))


main()
