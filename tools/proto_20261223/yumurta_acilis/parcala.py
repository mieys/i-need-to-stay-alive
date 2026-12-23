import json, os, random
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
src = Image.open(os.path.join(D, "../../../assets/ui/ruh_magaza/pet_egg.png")).convert("RGBA")
p = src.load()
N = 30
YUVA = {9: [(2, 6)], 10: [(1, 7)], 11: [(1, 7)], 12: [(1, 8)], 13: [(1, 8)], 14: [(0, 9)], 15: [(0, 8)], 16: [(0, 7), (27, 29)],
    17: [(1, 7), (11, 11), (25, 29)], 18: [(1, 8), (10, 12), (24, 29)], 19: [(1, 13), (25, 28)], 20: [(2, 13), (26, 28)],
    21: [(3, 14), (25, 27)], 22: [(4, 16), (22, 27)], 23: [(4, 16), (21, 26)], 24: [(4, 16), (20, 25)]}
opaque = {(x, y) for x in range(N) for y in range(N) if p[x, y][3] > 127}
nest = {(x, y) for (x, y) in opaque if y >= 25 or any(a <= x <= b for a, b in YUVA.get(y, []))}
shell = opaque - nest
edge = {q for q in shell if sum(p[q][:3]) < 30}
vein = {q for q in shell - edge if p[q][0] > p[q][1] * 1.12 and not (p[q][0] > 200 and p[q][1] > 180)}
plate = {(x, y) for y, (a, b) in {10: (13, 17), 11: (12, 17), 12: (12, 18), 13: (12, 18), 14: (13, 18)}.items() for x in range(a, b + 1)}
FRONT = [17, 18, 19, 18, 17, 18, 19, 20, 19, 18, 17, 18, 19, 20, 19, 18, 17, 18, 19, 18, 17, 16, 17, 18, 17, 16, 15, 15, 15, 15]
BACK = [13, 13, 13, 13, 13, 13, 13, 13, 12, 13, 14, 13, 12, 11, 12, 13, 14, 13, 12, 12, 13, 14, 13, 12, 13, 14, 13, 13, 13, 13]

def new():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))

def paste(im, pts, f=None):
    q = im.load()
    for a in pts:
        q[a] = f(a) if f else p[a]
    return im

paste(new(), opaque).save(os.path.join(D, "parca/yumurta.png"))
low = {(x, y) for (x, y) in shell if y >= FRONT[x]}
front = paste(new(), nest | low)
q = front.load()
for (x, y) in low:
    if y == FRONT[x]:
        q[x, y] = (236, 226, 120, 255)
front.save(os.path.join(D, "parca/yuva_on.png"))
back = new(); q = back.load()
for (x, y) in shell:
    if BACK[x] <= y < FRONT[x]:
        q[x, y] = (12, 10, 2, 255) if y == BACK[x] or (x, y) in edge else ((150, 146, 52, 255) if y == BACK[x] + 1 else ((74, 78, 22, 255) if y < BACK[x] + 4 else (44, 46, 14, 255)))
back.save(os.path.join(D, "parca/yuva_arka.png"))
cx, cy = 15, 12
dist = lambda a: ((a[0] - cx) ** 2 + (a[1] - cy) ** 2) ** 0.5
for i, r in enumerate([5.6, 9.0, 99]):
    paste(new(), {a for a in vein if dist(a) <= r}, lambda a: (255, 244, 176, 255) if dist(a) < r * 0.8 else (255, 206, 92, 255)).save(os.path.join(D, "parca/catlak%d.png" % (i + 1)))
hole = paste(new(), plate, lambda a: (20, 9, 8, 255) if a[1] > 10 else (6, 2, 2, 255))
hole.save(os.path.join(D, "parca/delik.png"))
random.seed(7)
up = {a for a in shell if a[1] < FRONT[a[0]] and a not in plate}
seeds = [(12, 2), (19, 2), (24, 5), (6, 6), (10, 6), (16, 6), (21, 8), (26, 10), (10, 11), (21, 13), (25, 15), (15, 16), (20, 17)]
cells = {s: set() for s in seeds}
for a in up:
    cells[min(seeds, key=lambda s: (s[0] - a[0]) ** 2 + (s[1] - a[1]) ** 2 + random.random() * 6)].add(a)
info = []
def shard(pts, name):
    x0, y0 = min(a[0] for a in pts), min(a[1] for a in pts)
    x1, y1 = max(a[0] for a in pts), max(a[1] for a in pts)
    im = paste(new(), pts).crop((x0, y0, x1 + 1, y1 + 1))
    im.save(os.path.join(D, "parca/%s.png" % name))
    info.append({"ad": name, "x": (x0 + x1 + 1) / 2, "y": (y0 + y1 + 1) / 2})
shard(plate, "kabuk_plaka")
for i, s in enumerate(seeds):
    if cells[s]:
        shard(cells[s], "kabuk%d" % i)
json.dump(info, open(os.path.join(D, "parca/kabuk.json"), "w"))
names = ["yumurta", "catlak1", "catlak2", "catlak3", "delik", "yuva_arka", "yuva_on"]
sh = Image.new("RGBA", (N * 8 * 4 + 40, N * 8 * 2 + 20), (60, 50, 44, 255))
def put(ims, i):
    t = new()
    for n in ims: t.alpha_composite(Image.open(os.path.join(D, "parca/%s.png" % n)).convert("RGBA"))
    sh.alpha_composite(t.resize((240, 240), 0), (10 + (i % 4) * 245, 5 + (i // 4) * 245))
for i, c in enumerate([["yumurta"], ["yumurta", "catlak1"], ["yumurta", "catlak2"], ["yumurta", "catlak3", "delik"], ["yuva_arka"], ["yuva_on"], ["yuva_arka", "yuva_on"], ["catlak3"]]):
    put(c, i)
sh.save(os.path.join(D, "out/parcalar.png"))
