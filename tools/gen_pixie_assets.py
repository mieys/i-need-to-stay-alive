import math, os, sys
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "..", "Genel iconlar", "Fairy-Skill-Icons-Pixel-Art2-720x480.webp")
FX = os.path.join(ROOT, "assets", "fx", "pixie")
SK = os.path.join(ROOT, "assets", "skills")
ST = os.path.join(ROOT, "assets", "ui", "status")
XS = [35, 118, 201, 284, 368, 451, 534, 617]
YS = [16, 91, 166, 241, 316, 391]
ICONS = {"pixie_isilti": (2, 1), "pixie_kanat": (1, 1), "pixie_dilek": (2, 0), "pixie_passive": (3, 7), "pixie_dilek_guc": (3, 5), "pixie_dilek_sifa": (3, 1), "pixie_dilek_form": (2, 6)}
K = 0.9
REDR = ["a02a78", "f0508c", "ff9fb4", "fff0ee"]
BLUER = ["2f6fd0", "4fb0ff", "a8e2ff", "f6fdff"]
GREENR = ["2f8f4a", "5fce5c", "b8f294", "f9ffec"]


def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def icons():
    im = Image.open(SRC).convert("RGB")
    for n, (r, c) in ICONS.items():
        cell = im.crop((XS[c] + 1, YS[r] + 1, XS[c] + 67, YS[r] + 67))
        cell.resize((144, 144), Image.LANCZOS).convert("RGBA").save(os.path.join(SK, n + "_icon.png"))


class Cel:
    def __init__(self, w, h, ox, oy):
        self.a = np.zeros((h, w, 4))
        self.ox, self.oy = ox, oy
        y, x = np.mgrid[0:h, 0:w]
        self.x, self.y = x + 0.5 - ox, y + 0.5 - oy

    def over(self, rgb, al):
        d = self.a
        na = al + d[..., 3] * (1 - al)
        s = np.where(na > 0, na, 1)
        for i in range(3):
            d[..., i] = (rgb[i] * al + d[..., i] * d[..., 3] * (1 - al)) / s
        d[..., 3] = na

    def glow(self, p, r, col, a):
        q = np.hypot(self.x * K - p[0], self.y * K - p[1]) / r
        v = np.where(q < 0.35, 0.85 - 0.5 * q / 0.35, np.clip(0.35 * (1 - (q - 0.35) / 0.65), 0, 1))
        self.over(hx(col), v * a)

    def stamps(self, pts, ramp):
        m = np.zeros(self.x.shape)
        for (px, py), r, k in pts:
            r = max(r / K, 0.4)
            v = 1 - np.hypot(self.x - px / K, self.y - py / K) / r
            m = np.maximum(m, np.where(v > 0, np.maximum(0.01, v * k), 0))
        for lo, hi, c, a in ((0, .16, 0, .75), (.16, .40, 1, .92), (.40, .62, 2, .92), (.62, 9, 3, .92)):
            self.over(hx(ramp[c]), np.where((m > lo) & (m <= hi), a, 0))

    def put(self, img, at):
        x0, y0 = round(at[0] / K + self.ox), round(at[1] / K + self.oy)
        h, w = img.shape[:2]
        sub = np.zeros_like(self.a)
        sub[y0:y0 + h, x0:x0 + w] = img / 255.0
        d = self.a
        al = sub[..., 3:]
        self.a = np.where(al > 0, sub, d)

    def img(self):
        return (np.clip(self.a, 0, 1) * 255 + 0.5).astype(np.uint8)


def orbit(rx, ry, cy, head, arc, w, back):
    n = max(12, int(arc * rx / 0.7))
    out = []
    for i in range(n):
        q = i / (n - 1)
        th = head - arc * q
        if (math.sin(th) < 0) == back:
            out.append(((math.cos(th) * rx, cy + math.sin(th) * ry), max(0.8, w * (1 - q) ** 0.7), 1 - 0.5 * q))
    return out


SWORD = ["...a...", "..aba..", "..aba..", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", ".abcba.", "aabcbaa", "addddda", ".aadaa.", "..ada..", "...a..."]
SC = {"a": "9a2f9c", "b": "ff93cf", "c": "fff4fb", "d": "ffd27a"}


def pix(rows, cols):
    im = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, l in enumerate(rows):
        for x, ch in enumerate(l):
            if ch in cols:
                im[y, x] = tuple(int(v * 255 + .5) for v in hx(cols[ch])) + (255,)
    return im


def sheet(name, rows):
    Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in rows], 0)).save(os.path.join(FX, name + ".png"))


def kilic():
    sw, rows = pix(SWORD, SC), []
    for back in (True, False):
        fr = []
        for f in range(15):
            c = Cel(72, 46, 36, 26)
            for k in range(3):
                th = math.tau * (f / 15 + k) / 3
                c.stamps(orbit(19, 7, -1, th, 1.5, 2.6, back), REDR)
                if (math.sin(th) < 0) == back:
                    p = (math.cos(th) * 19, math.sin(th) * 7 - 5)
                    c.glow(p, 11, "ff8cbf", 0.5)
                    c.put(sw, (p[0] - 3.1, p[1] - 7.6))
            fr.append(c.img())
        rows.append(fr)
    sheet("kilic", rows)


def sarmal():
    rows = []
    for back in (True, False):
        fr = []
        for f in range(32):
            c = Cel(64, 62, 32, 34)
            if back:
                c.glow((0, -2), 27, "b8ffb3", 0.42)
            for k, ramp in enumerate((GREENR, BLUER)):
                for r in range(2):
                    life, pts = (f / 32 + r * 0.5) % 1.0, []
                    for j in range(80):
                        q = life * 1.35 - j * 0.0049
                        th = q * 9.5 + math.pi * k + r * 1.1
                        if q < 0 or q > 1 or (math.sin(th) < 0) != back:
                            continue
                        env = min(1.0, q * 6, (1 - q) * 5)
                        pts.append(((math.cos(th) * (15 - 4 * q), 13 - 34 * q + math.sin(th) * 4.5), max(0.8, 2.7 * env * (1 - j / 84)), 1 - j / 140))
                    if pts:
                        c.stamps(pts, ramp)
            fr.append(c.img())
        rows.append(fr)
    sheet("sarmal", rows)


GLYPH = [["......#", ".....##", "....##.", "#..##..", ".###...", "..##...", ".#..#.."], [".......", ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."], ["...#...", "...#...", "..###..", "#######", "..###..", "...#...", "...#..."]]
DISC = ["....#####....", "..#########..", ".###########.", ".###########.", "#############", "#############", "#############", "#############", "#############", ".###########.", ".###########.", "..#########..", "....#####...."]


def dilek():
    fr = []
    for g, base in zip(GLYPH, ("d8455f", "4fae4a", "dc9a26")):
        im = np.zeros((13, 13, 4), np.uint8)
        b = hx(base)
        on = np.pad(np.array([[ch == "#" for ch in l] for l in DISC]), 1)
        for y in range(13):
            for x in range(13):
                if not on[y + 1, x + 1]:
                    continue
                rim = not (on[y, x + 1] and on[y + 2, x + 1] and on[y + 1, x] and on[y + 1, x + 2])
                c = b * 0.55 if rim else (b + (1 - b) * 0.28 if x + y < 9 else b)
                im[y, x] = tuple((c * 255 + .5).astype(int)) + (255,)
        for y in range(7):
            for x in range(7):
                if g[y][x] == "#":
                    im[y + 3, x + 3] = (255, 250, 252, 255)
        fr.append(im)
    sheet("dilek", [fr])


def disk():
    fr = []
    for r in range(1, 6):
        y, x = np.mgrid[0:11, 0:11] - 5
        im = np.zeros((11, 11, 4), np.uint8)
        im[np.hypot(x, y) <= r - 0.45] = 255
        fr.append(im)
    sheet("disk", [fr])


def zemin():
    sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261108", "portre_tema"))
    import gen_portre_tema as G
    import gen_portre_odak as Od
    im = G.bands(["#33234f", "#453063", "#5c3d74", "#7a4f82"], [3, 3, 3, 2])
    for x, y in ((4, 5), (22, 4), (25, 13), (2, 15)):
        G.px(im, [(x, y), (x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)], "#ffc4f0")
    G.px(im, [(12, 2), (17, 8), (8, 11), (20, 19), (6, 21)], "#ffe08a")
    Od.blur(im, 0.7).save(os.path.join(ROOT, "assets", "ui", "portrait_bg", "19.png"))


os.makedirs(FX, exist_ok=True)
icons(); kilic(); sarmal(); dilek(); disk(); zemin()
