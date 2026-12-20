import json, os, sys
from PIL import Image
S = os.path.dirname(os.path.abspath(__file__))
ROOT = "."
d = json.load(open(os.path.join(S, "tiles.json"), encoding="utf-8"))
meta = open("scripts/kale_vadisi_meta.gd", encoding="utf-8").read()
import re
seg = meta[meta.index("ORMAN_AGACLARI"):]
first = seg[:seg.index("]]") + 2]
TRUNK = tuple(float(v) for v in re.search(r"Vector2\(([\d.]+), ([\d.]+)\)", first).groups())
CELLS = {(int(a), int(b)) for a, b in re.findall(r"Vector2i\((\d+), (\d+)\)", first)}
rx, ry, rw, rh = d["region"]
cache = {}
def tile(t):
    p = t["tex"].replace("res://", "")
    if p not in cache:
        cache[p] = Image.open(os.path.join(ROOT, p)).convert("RGBA")
    x, y, w, h = t["r"]
    im = cache[p].crop((x, y, x + w, y + h))
    alt = t["alt"]
    if alt & 16384:
        im = im.transpose(Image.TRANSPOSE)
    if alt & 4096:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if alt & 8192:
        im = im.transpose(Image.FLIP_TOP_BOTTOM)
    return im
def blit(dst, t):
    im = tile(t)
    cx, cy = t["c"]
    px = (cx - rx) * 16 + 8 - im.width // 2 - t["o"][0]
    py = (cy - ry) * 16 + 8 - im.height // 2 - t["o"][1]
    dst.alpha_composite(im, (px, py)) if px >= 0 and py >= 0 else dst.paste(im, (px, py), im)
bg = Image.new("RGBA", (rw * 16, rh * 16), (40, 60, 40, 255))
tree = Image.new("RGBA", bg.size, (0, 0, 0, 0))
for t in d["tiles"]:
    mine = tuple(t["c"]) in CELLS and t["layer"].endswith("Ağaç 0")
    blit(tree if mine else bg, t)
base = (TRUNK[0] - rx * 16, TRUNK[1] - ry * 16)
