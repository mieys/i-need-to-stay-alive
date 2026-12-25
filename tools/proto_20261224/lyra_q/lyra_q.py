"""Lyra Q (Buyu Degisimi) - sade prototip sayfalari A / B / C (64x64, 20 fps; kare merkezi = karakter karesinin merkezi).
D sayfa kullanmaz (parilti.gdshader). Cikti: out/sheets/<a|b|c>_<back|front>_<hedef set>.png
  python -I tools/proto_20261224/lyra_q/lyra_q.py"""
import math, os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
for d in ("tools", "tools/proto_20261016", "tools/proto_20261012"):
    sys.path.insert(0, os.path.join(ROOT, d))
import pixfx as P
import gen_buyucu_buyu as B
OUT = os.path.join(HERE, "out", "sheets")
os.makedirs(OUT, exist_ok=True)
W = 64
KIND = {0: "ice", 1: "fire"}
HX = 43
PALM = (34, 33, 31, 30, 29, 29, 29, 30, 31, 32)


def cv():
    return P.Canvas(W, W)


def alpha(c, k):
    c.rgba[:, :, 3] = (c.rgba[:, :, 3] * k).astype(np.uint8)


def over(dst, src):
    m = src.filled()
    dst.rgba[m] = src.rgba[m]


def save(name, frames):
    im = Image.new("RGBA", (W * len(frames), W))
    for i, c in enumerate(frames):
        im.paste(c.image(), (i * W, 0))
    im.save(os.path.join(OUT, name + ".png"))


def book(c, bx, by, hw, lines, page=None):
    """Kucuk acik kitap; hw yarim genislik, page: cevrilen sayfanin evresi 0..1"""
    X, Y = c.grid()
    dx = np.abs(X - bx)
    cover = (dx <= hw + 1) & (Y >= by - 2.5) & (Y <= by + 3.5)
    pages = (dx <= hw) & (Y >= by - 3.5 - (dx > 1)) & (Y <= by + 2.5)
    c.put(cover, B.COVER[2])
    c.put(pages, B.PAGE[3])
    c.put(pages & (dx < 1), B.PAGE[2])
    if hw >= 4:
        for row in (-2, 0):
            for side in (-1, 1):
                for i in (2, 3):
                    c.px(bx + side * i - 0.5, by + row, lines[2])
    c.put(P.outline_of(cover | pages) & ~c.filled(), B.COVER[0])
    if page is not None:
        xe = bx + hw * math.cos(page * math.pi)
        lift = 3.0 * math.sin(page * math.pi)
        m = P.poly_mask(c, [(bx, by - 3.5), (xe, by - 3.5 - lift), (xe, by + 2.5 - lift), (bx, by + 2.5)])
        c.put(m, B.PAGE[4])


def closed(c, bx, by):
    X, Y = c.grid()
    m = (np.abs(X - bx) <= 2.5) & (np.abs(Y - by) <= 3.5)
    c.put(m, B.COVER[2])
    c.put(m & (X < bx - 1.5), B.COVER[3])
    c.px(bx - 0.5, by - 0.5, B.GOLD[3])
    c.put(P.outline_of(m) & ~c.filled(), B.COVER[0])


def a_book(new):
    pn, po = B.SET_PAL[new], B.SET_PAL[1 - new]
    fr = []
    x, y = 45, 27
    for k in range(11):
        c = cv()
        if k == 0:
            closed(c, x, y)
            alpha(c, 0.6)
        elif k == 1:
            book(c, x, y, 3, po)
        elif k == 2:
            book(c, x, y, 5, po)
        elif k <= 5:
            book(c, x, y, 5, po if k == 3 else pn, (k - 2.5) / 3.0)
        elif k <= 7:
            book(c, x, y, 5, pn)
        elif k == 8:
            book(c, x, y, 3, pn)
        else:
            closed(c, x, y)
            alpha(c, 1.0 if k == 9 else 0.45)
        fr.append(c)
    return [cv() for _ in fr], fr


def spark(c, x, y, s, new, k):
    """Tek zerre, s 0..1 buyukluk"""
    if s >= 0.95:
        B.mote(c, KIND[new], x, y, k)
        return
    pal = P.ICE if new == 0 else P.FIRE
    P.puffs(c, [(x, y, 0.8 + 1.3 * s)], pal)


def b_hand(new):
    pal = B.SET_PAL[new]
    fr = []
    for k in range(10):
        c = cv()
        HY = PALM[k] - 4
        if k <= 2:
            spark(c, HX, HY, (0.4, 1.0, 0.4)[k], 1 - new, k)
        elif k == 3:
            P.disc_flash(c, HX, HY, 2.6, core=P.CREAM, rim=pal[3])
        elif k <= 8:
            spark(c, HX, HY, (0.5, 1.0, 1.0, 1.0, 0.4)[k - 4], new, k)
        else:
            spark(c, HX, HY, 0.0, new, k)
            alpha(c, 0.5)
        fr.append(c)
    return [cv() for _ in fr], fr


def c_swap(new):
    """Eski set zerresi arkaya kayip soner, yenisi arkadan one gelir - yarim tur."""
    n = 11
    back, front = [], []
    for k in range(n):
        b, f = cv(), cv()
        u = P.ease_out((k + 0.5) / n) if k < n else 1.0
        for who, base in ((1 - new, 0.0), (new, math.pi)):
            ang = 0.35 + base - u * math.pi
            x, y = 32 + 14.0 * math.cos(ang), 34 + 4.5 * math.sin(ang)
            if who == new:
                s = min(1.0, k / 3.0) if k < 9 else (0.5 if k == 9 else 0.1)
            else:
                s = 1.0 if k < 4 else max(0.0, 1.0 - (k - 3) / 3.0)
            if s <= 0.0:
                continue
            c = cv()
            pal = P.ICE if who == 0 else P.FIRE
            if k < 8:
                for tr in range(24, 0, -1):
                    at = ang + tr * 0.045 * (1.0 - k / 9.0)
                    c.px(32 + 14.0 * math.cos(at), 34 + 4.5 * math.sin(at), pal[3 if tr < 13 else 2], 255 if tr < 13 else 150)
            spark(c, x, y, s, who, k)
            over(f if math.sin(ang) > 0 else b, c)
        back.append(b)
        front.append(f)
    return back, front


if __name__ == "__main__":
    pv = Image.new("RGBA", (W * 11, W * 6), (110, 140, 80, 255))
    for r, (nm, fn) in enumerate((("a", a_book), ("b", b_hand), ("c", c_swap))):
        for new in (0, 1):
            bk, fr = fn(new)
            save("%s_back_%d" % (nm, new), bk)
            save("%s_front_%d" % (nm, new), fr)
            for i in range(len(fr)):
                for s in (bk[i], fr[i]):
                    pv.alpha_composite(s.image(), (i * W, (r * 2 + new) * W))
    pv.resize((pv.width * 2, pv.height * 2), 0).save(os.path.join(HERE, "out", "sayfalar.png"))
