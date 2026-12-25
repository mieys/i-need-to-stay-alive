"""Lyra Q - oyunun kendi kitap cizimlerinden iki kitap:
  k1 = elindeki kitap: Lyra'nin read_ animasyonu, yalniz sayfa renkleri setin rengine doner -> out/sheets/k1_<hedef>.png (48x48 kareler, satir 0 down / 1 left / 2 right / 3 up)
  k2 = havadaki kitap: evin masasindaki acik kitap (harita/Ev ici/Kitap_masa.png) + ayni paketin kapali kitabi, mor kapak -> k2_front_<hedef>.png"""
import os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(HERE, "out", "sheets")
h = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
PAGE_HI, PAGE_LO = h("e4cabe"), h("bca499")
GLOW = {0: (h("d2f0ff"), h("78bcf4")), 1: (h("ffe08a"), h("f58a34"))}
FLASH = (h("fffbe8"), h("fff0c4"))
INK = {0: h("2f7fd6"), 1: h("e0641e")}
COVER = {h("344672"): h("8a52a3"), h("242745"): h("3a1f38")}
EDGE, P1, P2, P3, P4 = h("3f2e29"), h("f8efd5"), h("ecdfc1"), h("cdbfac"), h("b3a398")


def held(new):
    src = Image.open(os.path.join(ROOT, "assets/characters/buyucu/sheets/read.png")).convert("RGBA")
    old = 1 - new
    seq = ((0, None), (1, GLOW[old]), (1, FLASH), (2, GLOW[new]), (2, GLOW[new]), (0, None))
    im = Image.new("RGBA", (48 * len(seq), 192))
    for i, (f, g) in enumerate(seq):
        for r in range(4):
            c = src.crop((f * 48, r * 48, f * 48 + 48, r * 48 + 48))
            if g:
                p = c.load()
                for y in range(18, 34):
                    for x in range(10, 38):
                        if p[x, y] == PAGE_HI: p[x, y] = g[0]
                        elif p[x, y] == PAGE_LO: p[x, y] = g[1]
            im.paste(c, (i * 48, r * 48))
    im.save(os.path.join(OUT, "k1_%d.png" % new))
    return im


def open_book(ink):
    b = Image.open(os.path.join(ROOT, "harita/Ev içi/Kitap_masa.png")).convert("RGBA").crop((12, 13, 25, 23))
    p = b.load()
    for y in range(b.height):
        for x in range(b.width):
            if p[x, y][3] < 255: p[x, y] = (0, 0, 0, 0)
            elif p[x, y] in COVER: p[x, y] = COVER[p[x, y]]
    if ink:
        for x, y in ((3, 2), (4, 2), (2, 4), (3, 4), (4, 4), (8, 2), (9, 2), (8, 4), (9, 4), (10, 4)):
            p[x, y] = ink
    return b


def closed_book():
    W, D, M, L = h("3a1f38"), h("5f3560"), h("78437f"), h("8a52a3")
    b = Image.new("RGBA", (8, 11))
    p = b.load()
    for x in range(1, 7):
        p[x, 0] = W
        p[x, 1] = L if x > 1 else D
        for y in range(2, 8): p[x, y] = D if x == 1 else (L if x == 6 else M)
        p[x, 8], p[x, 9], p[x, 10] = P4, P3, EDGE
    for y in range(1, 8): p[0, y] = p[7, y] = W
    for y in (8, 9): p[0, y] = p[7, y] = EDGE
    return b


def with_page(b, step):
    """Cevrilen sayfa: 0 sag yarida kalkik, 1 sirtta dik, 2 sol yarida"""
    c = Image.new("RGBA", (13, 14))
    c.alpha_composite(b, (0, 4))
    p = c.load()
    cols = {0: ((7, 3), (8, 2), (9, 2), (10, 3)), 1: ((6, 1),), 2: ((5, 3), (4, 2), (3, 2), (2, 3))}[step]
    for x, top in cols:
        p[x, top - 1] = EDGE
        for y in range(top, 10): p[x, y] = P1 if step != 2 else P2
    if step == 1:
        for y in range(1, 9): p[5, y] = p[7, y] = EDGE if y < 5 else p[5, y]
    else:
        last = cols[-1][0]
        for y in range(3, 10): p[last, y] = P3
    return c


def fade(im, k):
    im.putalpha(im.getchannel("A").point(lambda v: int(v * k)))
    return im


def floating(new):
    old = 1 - new
    o, n, c = open_book(INK[old]), open_book(INK[new]), closed_book()
    seq = [fade(c.copy(), 0.6), c, o, with_page(o, 0), with_page(n, 1), with_page(n, 2), n, n, n, c, fade(c.copy(), 0.5)]
    ys = (29, 28, 27, 27, 26, 26, 26, 26, 27, 28, 29)
    im = Image.new("RGBA", (64 * len(seq), 64))
    for i, b in enumerate(seq):
        im.alpha_composite(b, (i * 64 + 48 - b.width // 2, ys[i] + 5 - b.height))
    im.save(os.path.join(OUT, "k2_front_%d.png" % new))
    Image.new("RGBA", im.size).save(os.path.join(OUT, "k2_back_%d.png" % new))
    return im


pv = Image.new("RGBA", (704, 48 * 4 + 128), (30, 101, 72, 255))
for new in (0, 1):
    k1 = held(new)
    pv.alpha_composite(k1.crop((0, 0, 288, 48)), (0, new * 96))
    pv.alpha_composite(k1.crop((0, 96, 288, 144)), (0, new * 96 + 48))
    pv.alpha_composite(floating(new), (0, 192 + new * 64))
pv.resize((pv.width * 2, pv.height * 2), 0).save(os.path.join(HERE, "out", "kitap_sayfa.png"))
