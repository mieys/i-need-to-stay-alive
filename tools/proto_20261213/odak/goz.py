import os
from collections import Counter
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
BAND = (12, 19)


def sheet(c):
    d = os.path.join(ROOT, "assets", "characters", c, "sheets")
    for n in ("shrug.png", "spellcast.png"):
        if os.path.exists(os.path.join(d, n)):
            return Image.open(os.path.join(d, n)).convert("RGBA")


def eye_colors(c):
    files = [n for n in os.listdir(os.path.join(ROOT, "assets", "characters", c, "sheets")) if n.endswith(".png")]
    inb, tot = Counter(), Counter()
    for n in files:
        im = Image.open(os.path.join(ROOT, "assets", "characters", c, "sheets", n)).convert("RGBA")
        if im.width % 48 or im.height % 48 or im.height < 144:
            continue
        px = im.load()
        for row in range(3):
            for col in range(im.width // 48):
                for y in range(48):
                    for x in range(48):
                        p = px[col * 48 + x, row * 48 + y]
                        if p[3] == 0:
                            continue
                        k = p[:3]
                        tot[k] += 1
                        if BAND[0] <= y <= BAND[1] and 14 <= x <= 34:
                            inb[k] += 1
    return {k for k, v in inb.items() if v >= 3 and v / tot[k] >= 0.97}


def eye_pixels(frame, cols):
    px = frame.load()
    return [(x, y) for y in range(BAND[0], BAND[1] + 1) for x in range(14, 35) if px[x, y][3] and px[x, y][:3] in cols]


SCLERA = (255, 240, 247)


def close_eyes(frame, row):
    if row == 3:
        return frame, 0
    out = frame.copy()
    px = frame.load()
    op = out.load()
    scl = [(x, y) for y in range(12, 20) for x in range(14, 35) if px[x, y][3] and px[x, y][:3] == SCLERA]
    if not scl:
        return out, 0
    cx = sum(x for x, _ in scl) / len(scl)
    eye = set(scl)
    for x, y in scl:
        if row == 0:
            ix = x + (1 if x < cx else -1)
        elif row == 1:
            ix = x - 1
        else:
            ix = x + 1
        if 0 <= ix < 48 and px[ix, y][3] and px[ix, y][:3] != SCLERA:
            eye.add((ix, y))
    groups = {}
    for x, y in eye:
        key = None
        for g in groups:
            if any(abs(x - gx) <= 2 and abs(y - gy) <= 1 for gx, gy in groups[g]):
                key = g
                break
        if key is None:
            key = len(groups)
            groups[key] = []
        groups[key].append((x, y))
    for pts in groups.values():
        ys = [y for _, y in pts]
        y0, y1 = min(ys), max(ys)
        xs = sorted({x for x, _ in pts})
        skin = None
        for x in xs:
            for yy in (y1 + 1, y1 + 2):
                if yy < 48 and px[x, yy][3] and (x, yy) not in eye and px[x, yy][:3] != SCLERA:
                    skin = px[x, yy]
                    break
            if skin:
                break
        lash = None
        for x in xs:
            if y0 - 1 >= 0 and px[x, y0 - 1][3]:
                c = px[x, y0 - 1]
                if lash is None or sum(c[:3]) < sum(lash[:3]):
                    lash = c
        if skin is None:
            continue
        if lash is None or sum(lash[:3]) > sum(skin[:3]) - 120:
            lash = (52, 32, 28, 255)
        for x, y in pts:
            op[x, y] = skin
        for x in xs:
            op[x, y1] = lash
    return out, len(groups)
