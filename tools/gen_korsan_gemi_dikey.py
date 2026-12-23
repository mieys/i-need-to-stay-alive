import math
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'proto_20261222', 'flint_gemi'))
import parca as m

K = m.K
VW, VH = 96, 150
HW, HL = 21, 78
TOP, CX = 44, 48
FACE = 11
DARK, GOLD1, GOLD2 = (48, 24, 19, 255), (153, 123, 55, 255), (138, 107, 53, 255)
SHADE = (66, 39, 29, 255)
SIDE = [(100, 67, 41, 255), (91, 59, 38, 255), (91, 59, 38, 255), (66, 39, 29, 255)]
WAT1, WAT2 = (43, 65, 103, 255), (57, 102, 143, 255)
small = Image.open(K + '/yalı/Tiled_foles/Small_boat_v2_1-Sheet.png').convert('RGBA').crop((0, 0, 48, 112))
big = Image.open(K + '/yalı/Tiled_foles/Boat2.png').convert('RGBA').crop((0, 0, 160, 112))
guns = Image.open(K + '/Zindan Esyalari Assetleri/Tiled_files/Cannon_restricted_size.png').convert('RGBA')
sp, bp = small.load(), big.load()


def half(t):
    if t < 0.42:
        return HW * math.sin(math.pi / 2 * (t / 0.42)) ** 0.8
    return HW - (3.0 * ((t - 0.42) / 0.58) ** 2)


def hull(bow_up):
    im = Image.new('RGBA', (VW, VH))
    p = im.load()
    mask = set()
    for i in range(HL):
        h = max(1, round(half((i + 0.5) / HL)))
        y = TOP + (i if bow_up else HL - 1 - i)
        for x in range(CX - h, CX + h):
            mask.add((x, y))
    low = {}
    for x, y in mask:
        low[x] = max(low.get(x, 0), y)
    for x, y0 in low.items():
        for k in range(1, FACE + 1):
            c = SIDE[(k - 1) % 4]
            if k == FACE or (x - 1 not in low) or (x + 1 not in low):
                c = DARK
            p[x, min(VH - 1, y0 + k)] = c
    depth = {}
    ring = set(mask)
    d = 0
    while ring and d < 6:
        edge = {q for q in ring if any((q[0] + a, q[1] + b) not in ring for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
        for q in edge:
            depth[q] = d
        ring -= edge
        d += 1
    for q in mask:
        k = depth.get(q, 9)
        if k == 0:
            c = DARK
        elif k == 1:
            c = GOLD1
        elif k == 2:
            c = GOLD2
        elif k == 3:
            c = SHADE
        else:
            c = sp[22 + (q[0] - CX) % 14, 68 + (q[1] % 6)]
        p[q] = c
    for t in (0.36, 0.86):
        y = TOP + round(HL * (t if bow_up else 1 - t))
        for x in range(CX - HW, CX + HW):
            if depth.get((x, y), 9) > 3 and (x, y) in mask:
                for k in range(5):
                    p[x, y + k] = [GOLD1, GOLD2, GOLD2, SHADE, SHADE][k]
    solid = {(x, y) for x in range(VW) for y in range(VH) if p[x, y][3]}
    return im, solid


def rigging():
    im = Image.new('RGBA', (VW, VH))
    p = im.load()
    base = TOP + HL // 2 + 8
    for k in range(60):
        for x in range(5):
            c = bp[86 + x, 34 + k % 8] if k > 1 else bp[86 + x, 27]
            if bp[86 + x, 40 + k % 6][3]:
                p[CX - 2 + x, base - 59 + k] = bp[86 + x, 48 + k % 8] if k > 1 else DARK
    oy = base - 59 - 26
    for x in range(67, 113):
        line = 13 + (x - 68) * 43 / 43
        for y in range(10, 60):
            r, g, b, a = bp[x, y]
            if not a:
                continue
            cream = r > 120 and r - b < 62 and y - line > 0 and y - line < 17
            yard = abs(y - line) <= 3.2
            if yard or (cream and sail_ok(x, y)):
                p[CX - 88 + x, y + oy] = (r, g, b, 255)
    ropes = Image.new('RGBA', (VW, VH))
    rp = ropes.load()
    for x0, y0, y1 in ((CX - 18, 31 + oy, TOP + HL // 2 + 2), (CX + 15, 57 + oy, TOP + HL // 2 + 4)):
        for y in range(y0, y1):
            for k, c in enumerate(((60, 40, 39, 255), (176, 151, 122, 255) if y % 3 else (153, 128, 111, 255), (60, 40, 39, 255))):
                rp[x0 + k, y] = c
    return im, ropes


def sail_ok(x, y):
    n = 0
    for a in range(-2, 3):
        for b in range(-2, 3):
            r, g, bb, al = bp[x + a, y + b]
            n += 1 if al and r > 185 and g > 165 else 0
    return n >= 6


def gun(left):
    c = guns.crop((224, 0, 256, 32)) if left else guns.crop((0, 0, 32, 32))
    q = c.load()
    for x in range(32):
        for y in range(32):
            if q[x, y][3] < 255:
                q[x, y] = (0, 0, 0, 0)
    return c.crop(c.getbbox())


def water(solid, n):
    im = Image.new('RGBA', (VW, VH))
    p = im.load()
    r1 = 2.6 + 0.8 * math.sin(math.tau * n / 12)
    r2 = r1 + 2.4
    body = [q for q in solid if any((q[0] + a, q[1] + b) not in solid for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for r, c in ((r2, WAT2), (r1, WAT1)):
        k = int(r) + 1
        off = [(a, b) for a in range(-k, k + 1) for b in range(-k, k + 1) if a * a + b * b <= r * r]
        for x, y in body:
            if y < TOP + 6:
                continue
            for a, b in off:
                if 0 <= x + a < VW and 0 <= y + b < VH:
                    p[x + a, y + b] = c
    return im


(rig, ropes), gl, gr = rigging(), gun(True), gun(False)
bob = [0, 0, 0, 1, 1, 2, 2, 2, 2, 1, 1, 0]
out = Image.new('RGBA', (VW * 12, VH * 2))
for row, up in enumerate((True, False)):
    h, solid = hull(up)
    ship = h.copy()
    ship.alpha_composite(ropes)
    for t in ((0.5, 0.74) if up else (0.24, 0.5)):
        y = TOP + round(HL * t) - 10
        ship.alpha_composite(gl, (CX - HW - 11, y))
        ship.alpha_composite(gr, (CX + HW + 11 - gr.width, y))
    ship.alpha_composite(rig)
    for n in range(12):
        f = water(solid, n)
        f.alpha_composite(ship.crop((0, 0, VW, VH - bob[n])), (0, bob[n]))
        out.paste(f, (n * VW, row * VH))
out = m.ghost(out)
out.save(os.path.join(ROOT, 'assets', 'fx', 'korsan', 'gemi_dikey_sheet.png'))
if len(sys.argv) > 1:
    z = Image.new('RGBA', (VW * 2 + 170, VH), (104, 150, 80, 255))
    z.alpha_composite(out.crop((0, 0, VW, VH)), (0, 0))
    z.alpha_composite(out.crop((0, VH, VW, VH * 2)), (VW, 0))
    z.alpha_composite(Image.open(os.path.join(ROOT, 'assets', 'fx', 'korsan', 'gemi_sheet.png')).convert('RGBA').crop((0, 0, 160, 112)), (VW * 2, 10))
    z.resize((z.width * 4, z.height * 4), 0).save(sys.argv[1])
