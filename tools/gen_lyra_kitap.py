"""Lyra Q (Buyu Degisimi): elindeki kitap kareleri -> assets/characters/buyucu/sheets/kitap.png (kullanilan yer: scripts/fx_mage_swap.gd).
Kaynak yalniz oyunun kendi kareleri: read.png'deki kitap + onu tutan el, idle / walk / run govdesine oturtulur; yana kosarken kitap one alinir, kol yeni uzatilir.
Sutunlar: 0-3 idle, 4-9 walk, 10-15 run. Satirlar: sayfa rengi (0 sade, 1 Set 1 buz, 2 Set 2 ates, 3 parlama) x yon (down, left, right). Yukari bakarken kitap gorunmez.
Kullanim (repo kokunden): python tools/gen_lyra_kitap.py  -> sonra Godot --headless --path . --import"""
import os
from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = os.path.join(ROOT, "assets", "characters", "buyucu", "sheets")
h = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
PAGE_HI, PAGE_LO = h("e4cabe"), h("bca499")
GLOW = {0: (h("d2f0ff"), h("78bcf4")), 1: (h("ffe08a"), h("f58a34"))}
FLASH = (h("fffbe8"), h("fff0c4"))
SH = {f: Image.open(os.path.join(SHEETS, f + ".png")).convert("RGBA") for f in ("read", "run", "walk", "idle")}
ROW = {"down": 0, "left": 1, "right": 2, "up": 3}
PH = [None, GLOW[0], GLOW[1], FLASH]
SPAN = {"down": {23: (19, 28), 24: (19, 28), 25: (19, 28), 26: (19, 28), 27: (19, 28), 28: (18, 28), 29: (18, 27), 30: (19, 25)},
        "right": {22: (31, 32), 23: (26, 32), 24: (25, 32), 25: (25, 32), 26: (24, 31), 27: (24, 31), 28: (25, 31), 29: (26, 31), 30: (27, 30)}}
DX = (4, 5, 5, 4, 5, 5)
ARM0 = ((23, 28), (25, 25), (25, 24), (23, 28), (25, 25), (25, 24))
SLEEVE = ((23, 18, 18, 255), (58, 45, 56, 255), (25, 25, 30, 255), (23, 18, 18, 255))


def sleeve(c, x0, y0, x1, y1):
    p = c.load()
    for x in range(x0, x1 + 1):
        y = round(y0 + (y1 - y0) * (x - x0) / max(1, x1 - x0))
        for k, col in enumerate(SLEEVE):
            p[x, y + k] = col


ERASE = {0: (27, 26, 33), 1: (27, 25, 30), 2: (28, 23, 29), 3: (26, 27, 31), 4: (27, 24, 30), 5: (28, 23, 29)}


def fr(f, d, i):
    r = ROW[d]
    return SH[f].crop((i * 48, r * 48, i * 48 + 48, r * 48 + 48))


def top(im):
    return im.getbbox()[1]


def read(d, g):
    c = fr("read", d, 0)
    if g:
        p = c.load()
        for y in range(18, 34):
            for x in range(10, 38):
                if p[x, y] == PAGE_HI: p[x, y] = g[0]
                elif p[x, y] == PAGE_LO: p[x, y] = g[1]
    return c


def patch(d, g):
    c, o = read(d, g), Image.new("RGBA", (48, 48))
    for y, (a, b) in SPAN[d].items():
        o.paste(c.crop((a, y, b + 1, y + 1)), (a, y))
    return o


def run(d, i, g):
    if d == "up":
        return fr("run", d, i)
    if d == "left":
        return ImageOps.mirror(run("right", i, g))
    c = fr("run", d, i)
    dy = top(c) - 2
    if d == "down":
        cut = (33, 32, 28)[i % 3]
        up = fr("run", d, i % 3)
        c.paste(up.crop((0, 0, 48, cut)), (0, 0))
        c.alpha_composite(patch(d, g), (0, dy))
    else:
        x0, y0, y1 = ERASE[i]
        c.paste((0, 0, 0, 0), (x0, y0, 48, y1 + 1))
        o = Image.new("RGBA", (48, 48))
        o.paste(patch(d, g), (DX[i], dy - 1))
        sleeve(c, ARM0[i][0], ARM0[i][1], 25 + DX[i], 25 + dy)
        c.alpha_composite(o)
    return c


def walk(d, i, g):
    c = fr("walk", d, i)
    dy = top(c) - 2
    cut = 33 if d in ("down", "up") else 32
    c.paste((0, 0, 0, 0), (0, 0, 48, cut + dy))
    c.paste(read(d, g).crop((0, 0, 48, cut)), (0, dy))
    return c


def idle(d, i, g):
    c = Image.new("RGBA", (48, 48))
    dy = top(fr("idle", d, i)) - 2
    r = read(d, g)
    c.paste(r.crop((0, 33, 48, 48)), (0, 33))
    c.paste(r.crop((0, 0, 48, 33)), (0, dy)) if dy >= 0 else c.paste(r.crop((0, 0, 48, 34)), (0, dy))
    return c


CLIPS = ((idle, 4), (walk, 6), (run, 6))
DIRS = ("down", "left", "right")

if __name__ == "__main__":
    im = Image.new("RGBA", (48 * 16, 48 * len(PH) * len(DIRS)))
    for r, g in enumerate(PH):
        for k, d in enumerate(DIRS):
            x = 0
            for fn, n in CLIPS:
                for i in range(n):
                    im.paste(fn(d, i, g), (x, (r * len(DIRS) + k) * 48))
                    x += 48
    im.save(os.path.join(SHEETS, "kitap.png"))
    print("kitap.png", im.size)
