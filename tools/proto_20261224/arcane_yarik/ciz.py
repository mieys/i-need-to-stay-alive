"""Arcane yarığı görünüş prototipleri: A Kara Güneş / B Boşluk Girdabı / C Kaos Çiçeği (oyuna bağlı DEĞİL).
Her biri <ad>_open (16 kare, 20 fps) + <ad>_pop (10 kare, 25 fps); 1 px = 1 dünya birimi, düz alfa bantları, nokta doku yok."""
import math, os
import numpy as np
from PIL import Image

T = math.tau
W, H = 136, 120


def tuval(w, h):
    global W, H, X, Y
    W, H = w, h
    Y, X = np.mgrid[0:H, 0:W].astype(float)
    X += .5 - W / 2; Y += .5 - H / 2


tuval(W, H)
PALE, PINK, VIO, DEEP, DARK = (251, 224, 255), (240, 112, 255), (156, 72, 232), (74, 28, 128), (24, 9, 42)
HERE = os.path.dirname(os.path.abspath(__file__))


def eo(x):
    x = min(1., max(0., x)); return 1 - (1 - x) ** 3


class L:
    def __init__(s): s.c = np.zeros((H, W, 3)); s.a = np.zeros((H, W))
    def put(s, m, col, a=1.):
        if a <= 0: return
        k = m * a
        out = k + s.a * (1 - k)
        s.c = np.where(out[..., None] > 0, (np.array(col) * k[..., None] + s.c * (s.a * (1 - k))[..., None]) / np.maximum(out, 1e-6)[..., None], 0)
        s.a = out
    def img(s): return Image.fromarray(np.dstack([s.c, np.round(s.a * 255)]).clip(0, 255).astype('uint8'), 'RGBA')


def disc(x, y, r, sq=1.): return ((X - x) ** 2 + ((Y - y) / sq) ** 2) <= r * r


def union(cs, k=1., grow=0.):
    m = np.zeros((H, W), bool)
    for x, y, r in cs:
        if r * k + grow > .5: m |= disc(x, y, r * k + grow)
    return m


def wisp(l, ang, r, sq, size, bend, cols, a=1.):
    """İçeri çekilen kavisli dolgun kuyruk."""
    for col, k in cols:
        cs = []
        for i in range(40):
            u = i / 39
            rr, aa = r + u * 15, ang - bend * u
            cs.append((math.cos(aa) * rr, math.sin(aa) * rr * sq, max(size * (1 - u) ** .8 * k, .95 if k >= 1 else 0)))
        l.put(union(cs), col, a)


def burst(l, q, R, sq, arms, tight, rot):
    """Dolgun patlama; ortadan dışa kıvrılan duman kollarına çözülür."""
    r, th = np.hypot(X, Y / sq), np.arctan2(Y / sq, X)
    e = eo(q * 1.7); edge = R * e * (1 + .06 * np.sin(7 * th + 1) + .04 * np.sin(11 * th - 2))
    u = r / np.maximum(edge, 1)
    v = np.cos(arms * th + tight * np.log(np.maximum(r, 1) / R) - rot - q * 3) + .35 * np.cos((arms + 2) * th + 2)
    d = max(0., (q - .22) / .78)
    thr = -1.5 + 2.75 * d + (1 - u) * 1.5 * min(1, d * 2.4)
    ins = (u <= 1) & (u >= .7 * d)
    l.put(ins & (v > thr - .28), DEEP, .85); l.put(ins & (v > thr), VIO)
    l.put(ins & (v > thr + .3) & (u < .95), PINK); l.put(ins & (v > thr + .75) & (u < .84 - .2 * d), PALE)


def a_open(i, n=16, R0=15, reach=34, k=1.):
    l, t = L(), i / 20
    g = eo(t / .35); squeeze = max(0., (i - (n - 4)) / 4)
    R = R0 * g * (1 - .6 * squeeze ** 2)
    th, r = np.arctan2(Y, X), np.hypot(X, Y)
    for j in range(5):
        ph = (t * 2.1 + j / 5) % 1
        wisp(l, j * T / 5 + t * 3 + ph * 1.4, R + reach * (1 - ph), .85, 3.6 * k * min(1, ph * 4) * g, .8, ((DEEP, 1.25), (VIO, 1.), (PINK, .5)), .9)
    tongue = k * (4.5 + 2.6 * np.sin(5 * th + t * 9) + 1.6 * np.sin(8 * th - t * 13))
    l.put(r <= R + (tongue + 5) * g, DEEP, .45)
    l.put(r <= R + tongue * g, VIO)
    l.put(r <= R + (1.8 + .35 * tongue) * g, PINK)
    l.put(r <= R + 1.4, PALE)
    l.put(r <= R, DARK)
    l.put((r <= R * .8) & (np.hypot(X + R * .25, Y + R * .3) > R * .8), DEEP)
    return l.img()


def a_pop(i, R=46, n=10):
    l, q = L(), (i + 1) / n
    burst(l, q, R, .88, 5, 4.5, 0.)
    if q < .45: l.put(disc(0, 0, R * .435 * (1 - q / .45) ** .6), PALE)
    return l.img()


def spiral(l, R, rot, sq, a=1., tight=2.6, hole=.2):
    r, th = np.hypot(X, Y / sq), np.arctan2(Y / sq, X)
    u = r / max(R, .1)
    v = np.cos(3 * th + tight * 3 * np.log(np.maximum(u, .05)) * .55 - rot * 3)
    thr = -.55 + 1.35 * u
    ins = u <= 1
    l.put(ins & (v > thr - .45), DEEP, a * .8)
    l.put(ins & (v > thr - .05), VIO, a)
    l.put(ins & (v > thr + .38), PINK, a)
    l.put(ins & (v > thr + .78) & (u < .8), PALE, a)
    l.put(u <= hole + .07, PALE, a); l.put(u <= hole, DARK, a)


def b_open(i):
    l, t = L(), i / 20
    g = eo(t / .4); R = 50 * g * (1 - .5 * max(0., (i - 12) / 4) ** 2)
    l.put(np.hypot(X, Y / .55) <= R * .82, DARK, .5)
    spiral(l, R, t * 7, .55)
    return l.img()


def b_pop(i):
    l, q = L(), (i + 1) / 10
    burst(l, q, 48, .6, 3, 6.5, 2.)
    h = 42 * eo(q * 2.2); k = (1 - q) ** .7
    if q < .75:
        for col, w in ((VIO, 10), (PINK, 6.5), (PALE, 3)):
            yy = np.clip(-Y / max(h, 1), 0, 1)
            l.put((Y <= 2) & (-Y <= h) & (np.abs(X) <= w * k * (1 - yy) ** .6), col, .9)
    return l.img()


def petal(l, ang, ln, wd, bend, cols):
    for col, k in cols:
        cs = []
        for i in range(20):
            u = i / 19; aa = ang + bend * u * u
            cs.append((math.cos(aa) * ln * u, math.sin(aa) * ln * u * .85, wd * math.sin(math.pi * min(1, u * .88 + .12)) ** .8 * k))
        l.put(union(cs), col)


def c_open(i):
    l, t = L(), i / 20
    g = eo(t / .4); s = max(0., (i - 12) / 4); pul = 1 + .12 * math.sin(t * 18)
    for j in range(7):
        ph = (t * 1.9 + j * .618) % 1
        wisp(l, j * T / 7 + ph * 1.1, 6 + 40 * (1 - ph), .85, 2.7 * min(1, ph * 4) * g, .5, ((VIO, 1.3), (PINK, .9), (PALE, .45)), .95)
    R = 10 * g * pul * (1 - .55 * s)
    for k, col, a in ((2.7, VIO, .22), (2., VIO, .4), (1.5, PINK, .75)): l.put(disc(0, 0, R * k), col, a)
    n = 5
    for j in range(n): petal(l, j * T / n + t * 2.4, R * 2.1, R * .5, .7, ((DEEP, 1.2), (PINK, .85)))
    l.put(disc(0, 0, R), PALE); l.put(disc(0, 0, R * .55), (255, 255, 255))
    return l.img()


def c_pop(i):
    l, q = L(), (i + 1) / 10
    e = eo(q * 1.6); die = max(0., (q - .4) / .6)
    for ring, (n, ln, wd, off) in enumerate(((8, 45, 9., 0.), (8, 31, 7.5, T / 16))):
        for j in range(n):
            petal(l, j * T / n + off + q * .5, ln * e, wd * (1 - die) ** .8 * (.5 + .5 * e), .75,
                  ((DEEP, 1.2), (VIO if ring == 0 else PINK, .95), (PINK if ring == 0 else PALE, .5)))
    l.put(disc(0, 0, 15 * (1 - q) ** .7), PALE)
    return l.img()


def main():
    for nm, fo, fp in (('A', a_open, a_pop), ('B', b_open, b_pop), ('C', c_open, c_pop)):
        for kind, fn, n in (('open', fo, 16), ('pop', fp, 10)):
            fr = [fn(i) for i in range(n)]
            for k, f in enumerate(fr):
                a = np.asarray(f)[..., 3]
                if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any(): print('kenar', nm, kind, k)
            s = Image.new('RGBA', (W * n, H))
            for k, f in enumerate(fr): s.paste(f, (k * W, 0))
            s.save(os.path.join(HERE, 'sayfa', '%s_%s.png' % (nm, kind)))
    o = Image.new('RGBA', (W * 9, H * 3), (92, 128, 62, 255))
    for r, nm in enumerate('ABC'):
        k = 0
        for kind, idx in (('open', (2, 6, 10, 13, 15)), ('pop', (0, 2, 4, 6))):
            s = Image.open(os.path.join(HERE, 'sayfa', '%s_%s.png' % (nm, kind)))
            for i in idx:
                f = s.crop((i * W, 0, i * W + W, H)); o.paste(f, (k * W, r * H), f); k += 1
    o.resize((o.width * 2, o.height * 2), 0).convert('RGB').save(os.path.join(HERE, 'sayfa', 'kontak.png'))


if __name__ == '__main__':
    main()
