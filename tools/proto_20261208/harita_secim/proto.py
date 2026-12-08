"""HARİTA SEÇİM EKRANI prototipleri (2026-12-08, oyuna bağlı DEĞİL): ada -> çöl -> bataklık -> dağ sırayla açılır.

Kuşbakışı oyun haritası değil, "normal harita": kıyı çizgisi + bölge renkleri + işaretler. Coğrafya kullanıcının çiziminden.
Simgeler Raven paketi (16x16), bölge amblemleri haritaların kendi sprite'ları, bulut kis_ada_bulut.png, ahşap damar panel_doku.
1 sanat px = 3 ekran px, yazı m5x7 32/48, sayı PixeloidSans 27.
  python -I tools/proto_20261208/harita_secim/proto.py   -> out/A_*.png ... out/ozet.png
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sprites as SP  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = SP.ROOT
S = 3
AW, AH = 640, 360
FONT = os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf')
NUMF = os.path.join(ROOT, 'assets', 'fonts', 'PixeloidSans-Bold.ttf')


def hx(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


HT = {k: hx(v) for k, v in dict(
    DEEP='140e09', WIN_INSET='1a110a', OUTLINE='20150d', WIN_PANEL='271a11', WIN_PANEL2='342316', WIN_PANEL3='3e2b1c',
    WIN_LINE='4b3320', PANEL='5a4734', RIM='6a4a30', RIM_HI='86623f', RIM_LO='4b3320', PLANK='553623', PLANK_HI='5c3b26',
    PLANK_LO='53311a', TEXT='f3e6cc', DIM='c4b090', ACCENT='f0c070', ACCENT_SOFT='e2c08a', ACCENT_DK='6a4416',
    ACCENT_TEXT='24160a', PRICE='f6d27e', GOOD='b5d98a', BAD='f09a80').items()}


def mix(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(3)) + (255,)


def _grain(path):
    g = Image.open(os.path.join(ROOT, path)).convert('RGBA')
    return np.asarray(g)[1::3, 1::3].copy()


GRAIN = _grain('assets/ui/panel_doku/ahsap_damar_paket_3x.png')
GRAIN_L = _grain('assets/ui/panel_doku/ahsap_damar_paket_acik_3x.png')

COAST = [(105, -200), (105, -5), (108, 18), (128, 38), (158, 55), (180, 70), (203, 73), (228, 90), (246, 108), (272, 116),
         (302, 108), (330, 106), (344, 124), (350, 150), (372, 173), (396, 186), (430, 187), (460, 171), (482, 156),
         (512, 150), (542, 156), (575, 150), (625, 154), (900, 150)]
ISLAND = (140, 203, 37, 27)
ISLETS = [(191, 232, 5, 4), (95, 178, 4, 3), (179, 176, 3, 3), (206, 214, 3, 2)]
REG = {'col': (236, 44, 62, 38, 11), 'bat': (432, 140, 54, 34, 12), 'dag': (566, 26, 86, 52, 13)}
RIVER = [(548, 64), (540, 88), (556, 112), (548, 134), (560, 160)]
MK = {'ada': (140, 200), 'col': (236, 50), 'bat': (430, 140), 'dag': (566, 38)}
ROUTE = [[(140, 200), (160, 176), (182, 140), (204, 104), (222, 76), (236, 50)],
         [(236, 50), (270, 70), (310, 84), (350, 98), (390, 118), (430, 140)],
         [(430, 140), (462, 118), (492, 96), (522, 72), (548, 52), (566, 38)]]
TREES = [(150, 12), (176, 36), (300, 36), (322, 58), (346, 30), (374, 64), (400, 44), (300, 92), (470, 70), (500, 116),
         (520, 136), (590, 120), (612, 136), (372, 140), (396, 162), (280, 10), (420, 14), (460, 24)]

STAGES = [
    dict(id='ada', no=1, ad='DÖRT KÖŞE', tur='ADA', durum='bitti', amb='cali_y'),
    dict(id='col', no=2, ad='ÇÖL YARIMADASI', tur='ÇÖL', durum='acik', amb='kaktus_b'),
    dict(id='bat', no=3, ad='SİSLİ BATAKLIK', tur='BATAKLIK', durum='kilit', amb='bat_k'),
    dict(id='dag', no=4, ad='AYAZ ZİRVESİ', tur='DAĞ', durum='kilit', amb='cam_k1'),
]
DURUM = {'bitti': ('TAMAMLANDI', HT['GOOD']), 'acik': ('AÇIK', HT['ACCENT']), 'kilit': ('KİLİTLİ', HT['DIM'])}
SECILI = 'col'
BOSS = 'Boss: 5. ve 10. kademe'
ZAFER = '10 kademe, son boss düşünce zafer'


def pad_op(m, out, fn):
    p = np.pad(m, 1, constant_values=out)
    return fn(p)


def g4(m, out=False):
    return pad_op(m, out, lambda p: p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])


def g8(m, out=False):
    return pad_op(m, out, lambda p: p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
                  | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:])


def e4(m, out=False):
    return pad_op(m, out, lambda p: p[1:-1, 1:-1] & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])


def sh(m, dy, dx):
    H, W = m.shape
    o = np.zeros_like(m)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = m[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def dist(m, n):
    d = np.full(m.shape, 999, np.int16)
    d[m] = 0
    cur = m.copy()
    for i in range(1, n + 1):
        cur = g8(cur) if i % 2 == 0 else g4(cur)
        d[cur & (d == 999)] = i
    return d


def spline(pts, n=12):
    P = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (np.array(P[j], float) for j in (i - 1, i, i + 1, i + 2))
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(np.array(P[-2], float))
    return np.array(out)


def wobble(pts, amp, seed, waves=((9, .45), (23, .35), (57, .6))):
    rng = np.random.default_rng(seed)
    t = np.gradient(pts, axis=0)
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    n /= np.maximum(1e-6, np.linalg.norm(n, axis=1, keepdims=True))
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    d = sum(a * np.sin(2 * np.pi * s / L + rng.uniform(0, 6.28)) for L, a in waves)
    return pts + n * (d * amp)[:, None]


def blob(cx, cy, rx, ry, seed, amp=0.16, n=160):
    rng = np.random.default_rng(seed)
    th = np.linspace(0, 2 * np.pi, n, endpoint=False)
    r = 1 + sum(amp * rng.uniform(.4, 1) / k ** 0.6 * np.sin(k * th + rng.uniform(0, 6.28)) for k in range(2, 7))
    return np.stack([cx + rx * r * np.cos(th), cy + ry * r * np.sin(th)], 1)


def fillpoly(w, h, pts):
    im = Image.new('L', (w, h), 0)
    ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=255)
    return np.asarray(im) > 0


def smooth_noise(w, h, cells, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((cells[1], cells[0]))
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(im) / 255.0


class Geo:
    def __init__(self, w, h, s, ox, oy, seed=5):
        self.w, self.h, self.s, self.ox, self.oy = w, h, s, ox, oy
        T = self.T
        coast = wobble(spline([T(p) for p in COAST], 14), 1.9, seed)
        self.main = fillpoly(w, h, list(coast) + [T((900, -200))])
        cx, cy, rx, ry = ISLAND
        self.island = fillpoly(w, h, wobble(blob(*T((cx, cy)), rx * s, ry * s, seed + 1, .12), 1.2, seed + 2))
        for i, (cx, cy, rx, ry) in enumerate(ISLETS):
            self.island |= fillpoly(w, h, blob(*T((cx, cy)), rx * s, ry * s, seed + 10 + i, .1, 40))
        self.land = self.main | self.island
        self.reg = {}
        for k, (cx, cy, rx, ry, sd) in REG.items():
            self.reg[k] = fillpoly(w, h, wobble(blob(*T((cx, cy)), rx * s, ry * s, sd, .2), 1.5, sd + 3)) & self.main
        self.reg['ada'] = self.island.copy()
        rv = Image.new('L', (w, h), 0)
        ImageDraw.Draw(rv).line([tuple(p) for p in wobble(spline([T(p) for p in RIVER], 12), 1.2, seed + 7)], fill=255, width=max(1, int(round(1.6 * s))))
        self.river = (np.asarray(rv) > 0) & self.main
        self.sea_d = dist(self.land, 14)
        self.in_d = dist(~self.land, 40)
        self.coast_px = self.land & ~e4(self.land, True)

    def T(self, p):
        return (self.ox + p[0] * self.s, self.oy + p[1] * self.s)

    def Ti(self, p):
        x, y = self.T(p)
        return int(round(x)), int(round(y))

    def route(self, i):
        return spline([self.T(p) for p in ROUTE[i]], 16)


def resample(pts, step=1.0):
    out = [pts[0]]
    acc = 0.0
    for a, b in zip(pts[:-1], pts[1:]):
        seg = np.linalg.norm(b - a)
        t = step - acc
        while t <= seg:
            out.append(a + (b - a) * (t / seg))
            t += step
        acc = seg - (t - step)
    return np.array(out)


def dash(A, pts, col, on=3, off=2, w=1, phase=0):
    for i, p in enumerate(resample(pts)):
        if (i + phase) % (on + off) < on:
            x, y = int(round(p[0])), int(round(p[1]))
            for dx in range(w):
                for dy in range(w):
                    if 0 <= y + dy < A.shape[0] and 0 <= x + dx < A.shape[1]:
                        A[y + dy, x + dx] = col


def dots(A, pts, col, shadow, every=6, size=2):
    for i, p in enumerate(resample(pts)):
        if i % every == 0:
            x, y = int(round(p[0])) - size // 2, int(round(p[1])) - size // 2
            if shadow is not None:
                A[y + 1:y + size + 1, x + 1:x + size + 1] = shadow
            A[y:y + size, x:x + size] = col


def disk(r):
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    return xx * xx + yy * yy <= r * r + r * 0.8


def put(A, mask, x0, y0, col):
    h, w = mask.shape
    sub = A[y0:y0 + h, x0:x0 + w]
    sub[mask[:sub.shape[0], :sub.shape[1]]] = col


def to_img(A):
    return Image.fromarray(A.astype(np.uint8), 'RGBA')


def paste(img, spr, x, y, anchor='cb'):
    w, h = spr.size
    if anchor == 'cb':
        x, y = x - w // 2, y - h
    elif anchor == 'c':
        x, y = x - w // 2, y - h // 2
    img.alpha_composite(spr, (int(x), int(y)))


def alpha_mul(spr, a):
    arr = np.asarray(spr).copy()
    arr[..., 3] = (arr[..., 3] * a).astype(np.uint8)
    return Image.fromarray(arr)


def tint(spr, col, t):
    arr = np.asarray(spr).astype(float).copy()
    lum = arr[..., :3].mean(-1, keepdims=True) / 255.0
    tgt = np.array(col[:3], float)[None, None] * (0.55 + 0.6 * lum)
    arr[..., :3] = arr[..., :3] * (1 - t) + np.clip(tgt, 0, 255) * t
    return Image.fromarray(arr.astype(np.uint8))


def rr_mask(w, h, r):
    m = np.ones((h, w), bool)
    for y in range(r):
        c = r - y
        m[y, :c] = m[y, w - c:] = m[h - 1 - y, :c] = m[h - 1 - y, w - c:] = False
    return m


def pbox(art, x, y, w, h, fill, edge, r=2, grain=0.0, light=False, hi=None, lo=None):
    m = rr_mask(w, h, r)
    inner = e4(m)
    border = m & ~inner
    ring = inner & ~e4(inner)
    hi = hi or mix(fill, (255, 255, 255), .07)
    lo = lo or mix(fill, (0, 0, 0), .35)
    hm = ring & (sh(border, 1, 0) | sh(border, 0, 1))
    lm = ring & (sh(border, -1, 0) | sh(border, 0, -1)) & ~hm
    arr = np.zeros((h, w, 4), np.uint8)
    arr[inner] = fill
    if grain > 0:
        g = GRAIN_L if light else GRAIN
        ty = np.tile(g, (h // 32 + 2, w // 32 + 2, 1))[:h, :w].astype(float)
        a = ty[..., 3:4] / 255.0 * grain
        base = arr[..., :3].astype(float)
        arr[..., :3] = np.where(inner[..., None], base * (1 - a) + ty[..., :3] * a, base).astype(np.uint8)
    arr[border] = edge
    arr[hm] = hi
    arr[lm] = lo
    art.alpha_composite(Image.fromarray(arr), (x, y))


def up(art):
    return art.resize((art.size[0] * S, art.size[1] * S), Image.NEAREST)


_F = {}


def font(sz, num=False):
    k = (sz, num)
    if k not in _F:
        _F[k] = ImageFont.truetype(NUMF if num else FONT, sz)
    return _F[k]


def text(img, x, y, s, sz=32, col=None, anchor='la', shadow=None, num=False):
    d = ImageDraw.Draw(img)
    d.fontmode = '1'
    f = font(sz, num)
    col = col or HT['TEXT']
    if shadow:
        d.text((x + 3, y + 3), s, font=f, fill=shadow, anchor=anchor)
    d.text((x, y), s, font=f, fill=col, anchor=anchor)
    return d.textlength(s, font=f)


def button(art, jobs, x, y, w, h, label, primary=True, sz=48):
    if primary:
        pbox(art, x, y, w, h, HT['ACCENT'], HT['ACCENT_DK'], hi=hx('f8d898'), lo=hx('c89048'))
        jobs.append(((x + w / 2) * S, (y + h / 2) * S, label, sz, HT['ACCENT_TEXT'], 'mm', None))
    else:
        pbox(art, x, y, w, h, HT['WIN_PANEL2'], HT['WIN_LINE'], grain=.35)
        jobs.append(((x + w / 2) * S, (y + h / 2) * S, label, sz, HT['DIM'], 'mm', None))


def medal(A, cx, cy, fill, r=7):
    dk = disk(r)
    put(A, dk, cx - r, cy - r, HT['OUTLINE'])
    di = disk(r - 1)
    put(A, di, cx - r + 1, cy - r + 1, fill)
    hl = di & ~sh(di, 1, 1)
    put(A, hl, cx - r + 1, cy - r + 1, mix(fill, (255, 255, 255), .35))


def flush(scr, jobs):
    for j in jobs:
        x, y, s, sz, col, anchor, shadow = j[:7]
        num = len(j) > 7 and j[7]
        text(scr, int(x), int(y), s, sz, col, anchor, shadow, num)


def stage(k):
    return next(s for s in STAGES if s['id'] == k)


def emblem(name, dark=False):
    sp = SP.spr(name)
    if dark:
        arr = np.asarray(sp).astype(float).copy()
        arr[..., :3] = arr[..., :3] * 0.18 + np.array(HT['WIN_PANEL'][:3]) * 0.5
        sp = Image.fromarray(arr.astype(np.uint8))
    return sp


def fit(sp, mw, mh):
    w, h = sp.size
    if w <= mw and h <= mh:
        return sp
    return sp.crop(((w - min(w, mw)) // 2, max(0, h - mh), (w - min(w, mw)) // 2 + min(w, mw), h))


def proto_a():
    art = Image.new('RGBA', (AW, AH), HT['DEEP'])
    px, py, pw, ph = 46, 12, 548, 290
    g = Geo(pw, ph, 1.0, -58, 24)
    A = np.zeros((ph, pw, 4), np.uint8)
    nz = smooth_noise(pw, ph, (9, 5), 4)
    band = np.digitize(nz, [.38, .66])
    land_t = [hx('e9d5a3'), hx('e4cf9b'), hx('ddc690')]
    sea_t = [hx('c2cfc0'), hx('bccaba'), hx('b5c3b3')]
    for i in range(3):
        A[(band == i) & g.land] = land_t[i]
        A[(band == i) & ~g.land] = sea_t[i]
    for d, c in ((2, '83978c'), (5, '9aab9f'), (9, 'aabaae')):
        A[g.sea_d == d] = hx(c)
    reg_fill = {'col': ('e2bd78', 'c99f5c'), 'bat': ('c2c393', 'a4a878'), 'dag': ('dbd6c6', 'bdb6a2')}
    for k, (f, e) in reg_fill.items():
        st = stage(k)
        m = g.reg[k]
        ff = hx(f) if st['durum'] != 'kilit' else mix(hx(f), land_t[1], .55)
        A[m] = ff
        rim = m & ~e4(m) & ~g.coast_px
        A[rim] = hx(e) if st['durum'] != 'kilit' else mix(hx(e), land_t[1], .5)
    A[g.river] = hx('9aa892')
    A[g.coast_px] = hx('4e3a22')
    A[g.river & e4(g.main, True)] = hx('7c8c78')
    ink = hx('6e5232')
    rng = np.random.default_rng(3)
    ys, xs = np.nonzero(e4(e4(e4(g.reg['col']))))
    for i in rng.choice(len(xs), 14, replace=False):
        x, y = xs[i], ys[i]
        for dx, dy in ((0, 1), (1, 0), (2, 0), (3, 1)):
            A[y + dy, x + dx] = hx('a7783e')
    ys, xs = np.nonzero(e4(e4(e4(g.reg['bat']))))
    for i in rng.choice(len(xs), 16, replace=False):
        x, y = xs[i], ys[i]
        for dx in (0, 2):
            A[y - 2:y + 1, x + dx] = mix(hx('5d6a3a'), land_t[1], .55)
    dash(A, g.route(0), hx('a3391f'), 3, 2, 1)
    dash(A, g.route(1), hx('ad9670'), 2, 3, 1)
    dash(A, g.route(2), hx('ad9670'), 2, 3, 1)
    paper = to_img(A)
    occupied = np.zeros((ph, pw), bool)
    for k in ('col', 'bat', 'dag', 'ada'):
        occupied |= g8(g8(g.reg[k]))
    tree = alpha_mul(tint(SP.raven(32), hx('6e5232'), .85), .8)
    for p in TREES[::2]:
        x, y = g.Ti(p)
        if 0 <= y < ph and 0 <= x < pw and g.main[min(ph - 1, y), x] and not occupied[min(ph - 1, y), x]:
            paste(paper, tree, x, y + 6)
    for p in ((130, 205), (152, 198)):
        x, y = g.Ti(p)
        paste(paper, tree, x, y + 6)
    tree = None
    mtn = [SP.raven(30), SP.raven(29), SP.raven(30), SP.raven(28), SP.raven(30), SP.raven(27)]
    for i, p in enumerate(((540, 20), (566, 12), (594, 22), (552, 44), (584, 46), (612, 30))):
        x, y = g.Ti(p)
        sp = alpha_mul(tint(mtn[i], hx('6e5232'), .85), .55)
        paste(paper, sp, x, y + 8)
    for p in ((416, 132), (446, 148)):
        x, y = g.Ti(p)
        paste(paper, alpha_mul(tint(SP.raven(46), hx('6e5232'), .85), .5), x, y + 8)
    for k in ('ada', 'col', 'bat', 'dag'):
        x, y = g.Ti(MK[k])
        st = stage(k)
        if st['durum'] == 'bitti':
            paste(paper, SP.raven(41), x + 4, y + 2)
        elif st['durum'] == 'acik':
            ring = disk(11) & ~np.pad(disk(10), 1)
            put(A2 := np.asarray(paper).copy(), ring, x - 11, y - 11, hx('a3391f'))
            paper = to_img(A2)
            paste(paper, SP.raven(43), x + 4, y + 2)
        else:
            paste(paper, alpha_mul(tint(SP.raven(13), hx('a3391f'), .7), .85), x, y + 8)
    art.alpha_composite(paper, (px, py))
    pm = np.zeros((AH, AW), bool)
    pm[py:py + ph, px:px + pw] = True
    Aa = np.asarray(art).copy()
    edge = pm & ~e4(pm)
    burn = pm & ~e4(e4(e4(pm))) & ~edge
    Aa[burn] = (Aa[burn].astype(float) * 0.88).astype(np.uint8)
    Aa[edge] = hx('7a5a32')
    art = to_img(Aa)
    for rx in (30, 594):
        cols = ['OUTLINE', 'RIM_LO', 'RIM', 'RIM_HI', 'RIM_HI', 'RIM', 'RIM', 'RIM', 'RIM_LO', 'RIM_LO', 'PLANK_LO', 'RIM_LO', 'RIM_LO', 'WIN_LINE', 'WIN_PANEL', 'OUTLINE']
        Ar = np.asarray(art).copy()
        for i, c in enumerate(cols):
            Ar[6:308, rx + i] = HT[c]
        for yy in (2, 304):
            Ar[yy:yy + 6, rx + 2:rx + 14] = HT['ACCENT_DK']
            Ar[yy + 1:yy + 5, rx + 3:rx + 13] = HT['ACCENT']
            Ar[yy + 1, rx + 4:rx + 9] = HT['PRICE']
        art = to_img(Ar)
    jobs = []
    for k, off, anc in (('ada', (0, 30), 'mt'), ('col', (20, -26), 'lm'), ('bat', (0, 26), 'mt'), ('dag', (-30, 32), 'rm')):
        x, y = g.T(MK[k])
        st = stage(k)
        col = hx('a3391f') if k == SECILI else (hx('3b2a17') if st['durum'] != 'kilit' else hx('9b8763'))
        jobs.append(((px + x + off[0]) * S, (py + y + off[1]) * S, '%d. %s' % (st['no'], st['ad']), 32, col, anc, None))
    jobs.append(((px + 470) * S, (py + 262) * S, 'DÜNYA HARİTASI', 48, hx('3b2a17'), 'mm', None))
    button(art, jobs, 12, 318, 92, 34, 'GERİ', False, 32)
    button(art, jobs, 486, 316, 142, 38, 'YOLA ÇIK', True)
    st = stage(SECILI)
    jobs.append((120 * S, 318 * S, '%d. %s' % (st['no'], st['ad']), 48, HT['ACCENT'], 'la', HT['DEEP']))
    jobs.append((120 * S, 338 * S, 'AÇIK   ' + BOSS, 32, HT['DIM'], 'la', None))
    scr = up(art)
    flush(scr, jobs)
    return scr


def b_map(w, h):
    g = Geo(w, h, 0.78, -58, 96)
    A = np.zeros((h, w, 4), np.uint8)
    sea = hx('4f7491')
    A[~g.land] = sea
    A[(g.sea_d <= 6) & ~g.land] = mix(sea, hx('9cc3d0'), .25)
    A[(g.sea_d <= 3) & ~g.land] = mix(sea, hx('9cc3d0'), .45)
    A[g.sea_d == 1] = hx('cfe2e2')
    for yy in range(6, h, 22):
        for xx in range((yy // 22 % 2) * 14 + 4, w, 28):
            if g.sea_d[yy, xx] > 9 and g.sea_d[yy, min(w - 1, xx + 4)] > 9:
                A[yy, xx:xx + 2] = mix(sea, hx('ffffff'), .25)
                A[yy - 1, xx + 2:xx + 4] = mix(sea, hx('ffffff'), .25)
    grass = hx('679a52')
    A[g.land] = grass
    fz = smooth_noise(w, h, (12, 9), 8) > .62
    A[g.land & fz & (g.in_d > 4)] = hx('5a8c48')
    A[g.land & (g.in_d <= 2)] = hx('e2cf95')
    A[g.coast_px] = hx('2f4a2c')
    cols = {'col': ('da9a62', 'b77a44'), 'bat': ('6a6432', '4f4a24'), 'dag': ('827d71', '5e5a50')}
    for k, (f, e) in cols.items():
        m = g.reg[k] & (g.in_d > 2)
        A[m] = hx(f)
        A[m & ~e4(m) & (g.in_d > 3)] = hx(e)
    snow = e4(e4(e4(e4(g.reg['dag']))))
    A[snow] = hx('dfe7ec')
    A[snow & ~e4(snow)] = hx('abbbc4')
    rng = np.random.default_rng(11)
    ys, xs = np.nonzero(e4(e4(e4(g.reg['col']))))
    for i in rng.choice(len(xs), 12, replace=False):
        x, y = xs[i], ys[i]
        A[y, x:x + 3] = hx('c4844f')
        A[y - 1, x + 1] = hx('eab27a')
    pools = e4(e4(g.reg['bat'])) & (smooth_noise(w, h, (16, 12), 21) > .63)
    A[pools] = hx('3f5f58')
    A[pools & ~e4(pools)] = hx('789246')
    A[g.river] = mix(sea, hx('9cc3d0'), .25)
    img = to_img(A)
    occupied = np.zeros((h, w), bool)
    for k in ('col', 'bat', 'dag', 'ada'):
        occupied |= g8(g8(g.reg[k]))
    for p in TREES[::2] + [(200, -30), (262, -50), (330, -22), (396, -44), (470, -16), (540, -62), (610, -36), (150, -60)]:
        x, y = g.Ti(p)
        if 0 <= y < h and 0 <= x < w and g.main[y, x] and not occupied[y, x]:
            paste(img, SP.raven(32), x, y + 6)
    for nm, p in (('kaktus_k1', (196, 42)), ('kaktus_k2', (282, 74))):
        x, y = g.Ti(p)
        paste(img, SP.spr(nm), x, y + 6)
    for p in ((122, 208),):
        x, y = g.Ti(p)
        paste(img, SP.spr('cali_y'), x, y + 4)
    for i, p in enumerate(((548, 30), (574, 18), (600, 30), (560, 52), (592, 54))):
        x, y = g.Ti(p)
        paste(img, SP.raven(30 if i % 2 == 0 else 29), x, y + 8)
    for p in ((412, 138), (452, 150), (440, 124)):
        x, y = g.Ti(p)
        paste(img, SP.raven(46), x, y + 6)
    A = np.asarray(img).copy()
    for k in ('bat', 'dag'):
        m = g8(g8(g8(g.reg[k])))
        lum = A[..., :3].astype(float).mean(-1, keepdims=True)
        dk = (lum * np.array([.95, .97, 1.0]) * .78 + np.array(HT['DEEP'][:3]) * .2)
        A[..., :3] = np.where(m[..., None], dk, A[..., :3]).astype(np.uint8)
    dots(A, g.route(0), HT['ACCENT'], HT['OUTLINE'])
    dots(A, g.route(1), hx('c4b090'), HT['OUTLINE'])
    dots(A, g.route(2), hx('7d705e'), HT['OUTLINE'])
    for k in ('ada', 'col', 'bat', 'dag'):
        x, y = g.Ti(MK[k])
        st = stage(k)
        f = {'bitti': HT['GOOD'], 'acik': HT['ACCENT'], 'kilit': HT['PANEL']}[st['durum']]
        medal(A, x, y, f)
        if k == SECILI:
            for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                cx, cy = x + sx * 12, y + sy * 12
                A[cy, min(cx, cx - sx * 4):max(cx, cx - sx * 4) + 1] = HT['ACCENT']
                A[min(cy, cy - sy * 4):max(cy, cy - sy * 4) + 1, cx] = HT['ACCENT']
    img = to_img(A)
    for k in ('bat', 'dag'):
        x, y = g.Ti(MK[k])
        paste(img, SP.raven(72), x + 12, y + 4)
    return img, g


def proto_b():
    art = Image.new('RGBA', (AW, AH), HT['DEEP'])
    jobs = []
    pbox(art, 8, 8, 422, 344, HT['WIN_PANEL'], HT['WIN_LINE'], grain=1)
    pbox(art, 14, 14, 410, 332, HT['WIN_INSET'], HT['OUTLINE'])
    mp, g = b_map(406, 328)
    art.alpha_composite(mp, (16, 16))
    for k in ('ada', 'col', 'bat', 'dag'):
        x, y = g.T(MK[k])
        st = stage(k)
        off = {'ada': (0, 22, 'mt'), 'col': (0, -12, 'mb'), 'bat': (0, 12, 'mt'), 'dag': (-14, 18, 'rm')}[k]
        col = HT['TEXT'] if st['durum'] != 'kilit' else HT['DIM']
        jobs.append(((16 + x + off[0]) * S, (16 + y + off[1]) * S, st['ad'], 32, col, off[2], HT['DEEP']))
        jobs.append(((16 + x) * S + 1, (16 + y) * S, str(st['no']), 27, HT['ACCENT_TEXT'], 'mm', None, True))
    pbox(art, 436, 8, 196, 344, HT['WIN_PANEL'], HT['WIN_LINE'], grain=1)
    jobs.append((446 * S, 16 * S, 'BÖLGELER', 48, HT['ACCENT'], 'la', HT['DEEP']))
    A = np.asarray(art).copy()
    for i in range(3):
        y0 = 40 + i * 58 + 50
        A[y0:y0 + 8, 469] = HT['RIM']
    art = to_img(A)
    for i, st in enumerate(STAGES):
        y = 40 + i * 58
        sel = st['id'] == SECILI
        kil = st['durum'] == 'kilit'
        fill = HT['WIN_PANEL3'] if sel else (HT['WIN_INSET'] if kil else HT['WIN_PANEL2'])
        pbox(art, 444, y, 180, 50, fill, HT['ACCENT'] if sel else HT['WIN_LINE'], grain=.35, light=kil)
        pbox(art, 448, y + 4, 42, 42, HT['WIN_INSET'], HT['OUTLINE'])
        sp = fit(emblem(st['amb'], kil), 38, 38)
        paste(art, sp, 469, y + 44)
        if kil:
            paste(art, SP.raven(72), 484, y + 48)
        if st['durum'] == 'bitti':
            paste(art, SP.raven(41), 486, y + 22)
        jobs.append((496 * S, (y + 6) * S, '%d. %s' % (st['no'], st['ad']), 32, HT['TEXT'] if not kil else HT['DIM'], 'la', None))
        d, c = DURUM[st['durum']]
        jobs.append((496 * S, (y + 22) * S, d, 32, c, 'la', None))
        if kil:
            jobs.append((496 * S, (y + 35) * S, 'Önce %d. bölgeyi bitir' % (st['no'] - 1), 32, hx('8f7c60'), 'la', None))
    jobs.append((446 * S, 276 * S, BOSS, 32, HT['DIM'], 'la', None))
    button(art, jobs, 444, 300, 124, 44, 'YOLA ÇIK', True)
    button(art, jobs, 572, 300, 52, 44, 'GERİ', False, 32)
    scr = up(art)
    flush(scr, jobs)
    return scr


def proto_c():
    art = Image.new('RGBA', (AW, AH), HT['PLANK'])
    A = np.asarray(art).copy()
    rng = np.random.default_rng(2)
    pl = [HT['PLANK'], HT['PLANK_HI'], HT['PLANK_LO'], HT['PLANK_HI'], HT['PLANK_LO']]
    for i, y in enumerate(range(0, AH, 20)):
        A[y:y + 20] = pl[i % len(pl)]
        A[y] = HT['OUTLINE']
        A[y + 1] = mix(pl[i % len(pl)], (255, 255, 255), .06)
        for jx in rng.choice(np.arange(40, AW - 40), 2, replace=False):
            A[y:y + 20, jx] = HT['OUTLINE']
    gt = np.tile(GRAIN, (AH // 32 + 2, AW // 32 + 2, 1))[:AH, :AW].astype(float)
    a = gt[..., 3:4] / 255.0
    A[..., :3] = (A[..., :3] * (1 - a) + gt[..., :3] * a).astype(np.uint8)
    art = to_img(A)
    px, py, pw, ph = 44, 10, 552, 250
    sh_ = Image.new('RGBA', (pw, ph), (20, 14, 9, 150))
    art.alpha_composite(sh_, (px + 4, py + 4))
    g = Geo(pw, ph, 0.95, -66, 18)
    M = np.zeros((ph, pw, 4), np.uint8)
    land, sea = hx('ead8a4'), hx('b7cfc6')
    M[g.land] = land
    M[~g.land] = sea
    M[(g.sea_d <= 4) & ~g.land] = hx('c6dacd')
    M[g.sea_d == 6] = hx('9fbab2')
    for gx in range(24, pw, 48):
        col = np.where(g.land[:, gx][:, None], np.array(hx('d6c08a'))[None], np.array(hx('a6c1b8'))[None])
        M[:, gx] = col
    for gy in range(20, ph, 48):
        col = np.where(g.land[gy, :][:, None], np.array(hx('d6c08a'))[None], np.array(hx('a6c1b8'))[None])
        M[gy, :] = col
    reg = {'col': 'e8b56c', 'bat': 'a3b06c', 'dag': 'cdc6b6', 'ada': 'b9cf84'}
    for k, f in reg.items():
        m = g.reg[k]
        kil = stage(k)['durum'] == 'kilit'
        M[m] = mix(hx(f), land, .62) if kil else hx(f)
        M[m & ~e4(m) & ~g.coast_px] = mix(mix(hx(f), hx('5a4028'), .3), land, .55 if kil else 0)
    M[g.river] = hx('8fb3ad')
    M[g.coast_px] = hx('5a4028')
    pm = np.ones((ph, pw), bool)
    edge = pm & ~e4(pm)
    M[edge] = hx('8a6a3e')
    M[e4(pm) & ~e4(e4(pm))] = hx('f3e6c0')
    img = to_img(M)
    for i, p in enumerate(((540, 18), (566, 10), (594, 20), (554, 42), (586, 44))):
        x, y = g.Ti(p)
        paste(img, alpha_mul(SP.raven(30 if i % 2 == 0 else 29), .45), x, y + 8)
    for p in TREES[1::2]:
        x, y = g.Ti(p)
        if 0 <= y < ph and 0 <= x < pw and g.main[y, x]:
            if not any(g8(g8(g.reg[k]))[y, x] for k in ('col', 'bat', 'dag')):
                paste(img, SP.raven(32), x, y + 6)
    paste(img, SP.raven(22), *g.Ti((160, 214)))
    for k, p in (('bat', (452, 130)), ('dag', (590, 24))):
        x, y = g.Ti(p)
        paste(img, SP.raven(13), x, y + 8)
    M = np.asarray(img).copy()
    pins = {k: g.Ti(MK[k]) for k in MK}

    def string(a, b, col, dashed=False):
        pa, pb = np.array(pins[a], float), np.array(pins[b], float)
        mid = (pa + pb) / 2 + np.array([0, 8])
        t = np.linspace(0, 1, 60)[:, None]
        pts = (1 - t) ** 2 * pa + 2 * (1 - t) * t * mid + t * t * pb
        if dashed:
            dash(M, pts, col, 3, 3)
        else:
            dash(M, pts, col, 1, 0)
    string('ada', 'col', hx('b23a2a'))
    string('col', 'bat', hx('9a8a70'), True)
    string('bat', 'dag', hx('9a8a70'), True)
    for k, (x, y) in pins.items():
        kil = stage(k)['durum'] == 'kilit'
        M[y + 1:y + 4, x + 1] = (20, 14, 9, 200)
        hd = disk(3)
        put(M, hd, x - 3, y - 6, hx('4a2a1a') if not kil else hx('3a3a3a'))
        put(M, disk(2), x - 2, y - 5, hx('c8432f') if not kil else hx('8a8a8a'))
        M[y - 5, x - 1] = hx('f0a090') if not kil else hx('c8c8c8')
    img = to_img(M)
    art.alpha_composite(img, (px, py))
    jobs = []
    for k, off, anc in (('ada', (0, 22), 'mt'), ('col', (10, -12), 'lm'), ('bat', (0, 12), 'mt'), ('dag', (-12, 20), 'rm')):
        x, y = g.T(MK[k])
        st = stage(k)
        col = hx('b23a2a') if k == SECILI else (hx('3b2a17') if st['durum'] != 'kilit' else hx('9b8763'))
        jobs.append(((px + x + off[0]) * S, (py + y + off[1]) * S, st['ad'], 32, col, anc, None))
    for i, st in enumerate(STAGES):
        sel = st['id'] == SECILI
        kil = st['durum'] == 'kilit'
        x, y = 16 + i * 124, 274 - (6 if sel else 0)
        fill = HT['WIN_PANEL3'] if sel else (HT['WIN_INSET'] if kil else HT['WIN_PANEL2'])
        art.alpha_composite(Image.new('RGBA', (116, 78), (20, 14, 9, 140)), (x + 3, y + 3))
        pbox(art, x, y, 116, 78, fill, HT['ACCENT'] if sel else HT['WIN_LINE'], grain=.35, light=kil)
        pbox(art, x + 5, y + 5, 42, 42, HT['WIN_INSET'], HT['OUTLINE'])
        paste(art, fit(emblem(st['amb'], kil), 38, 38), x + 26, y + 45)
        if kil:
            paste(art, SP.raven(72), x + 40, y + 49)
        if st['durum'] == 'bitti':
            paste(art, SP.raven(41), x + 42, y + 22)
        jobs.append(((x + 52) * S, (y + 6) * S, '%d. %s' % (st['no'], st['tur']), 32, HT['TEXT'] if not kil else HT['DIM'], 'la', None))
        d, c = DURUM[st['durum']]
        jobs.append(((x + 52) * S, (y + 22) * S, d, 32, c, 'la', None))
        jobs.append(((x + 6) * S, (y + 53) * S, st['ad'], 32, HT['DIM'] if not kil else hx('8f7c60'), 'la', None))
    button(art, jobs, 516, 268, 116, 44, 'YOLA ÇIK', True)
    button(art, jobs, 516, 318, 116, 34, 'GERİ', False, 32)
    scr = up(art)
    flush(scr, jobs)
    return scr


def clouds():
    sheet = os.path.join('assets', 'map', 'kis_ada_bulut.png')
    wins = [(41, 20, 244, 106), (291, 19, 458, 85), (182, 82, 351, 137), (65, 117, 189, 176), (34, 176, 144, 223), (368, 90, 472, 134)]
    return [SP.cut(sheet, w) for w in wins]


def proto_d():
    w, h = AW, AH
    g = Geo(w, h, 1.06, -70, 34)
    A = np.zeros((h, w, 4), np.uint8)
    sea = [hx('1e3a4a'), hx('26495a'), hx('30596a'), hx('6f95a0')]
    A[...] = sea[0]
    A[(g.sea_d <= 8)] = sea[1]
    A[(g.sea_d <= 4)] = sea[2]
    A[g.sea_d == 1] = sea[3]
    Hh = np.minimum(g.in_d, 30).astype(float) * 0.9 + smooth_noise(w, h, (20, 12), 31) * 14
    dd = dist(~g.reg['dag'], 40)
    Hh += np.where(g.reg['dag'], dd * 2.2, 0)
    pal = {
        'grass': ['3e5a34', '4a6a3c', '567a44', '64884c', '6f9455'],
        'col': ['a06e40', 'b47e4a', 'c58e56', 'd49e62', 'dcab70'],
        'bat': ['3d3f22', '4a4b28', '55562e', '606234', '6a6c3a'],
        'dag': ['5a5650', '6e6a62', '858077', 'a9b0b4', 'c9d1d6'],
    }
    from PIL import ImageFilter
    Hh = np.asarray(Image.fromarray(np.clip(Hh * 2, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))) / 2.0
    band = np.clip((Hh / 9).astype(int), 0, 4)
    shade = Hh - sh(Hh, 2, 2)
    band = np.clip(band + (shade < -1.2) * 1 - (shade > 1.2) * 1, 0, 4)
    terr = np.full((h, w), 'grass', object)
    for k in ('col', 'bat', 'dag'):
        terr[g.reg[k]] = k
    for k, cs in pal.items():
        for i, c in enumerate(cs):
            A[g.land & (terr == k) & (band == i)] = hx(c)
    A[g.land & (g.in_d <= 1) & (terr == 'grass')] = hx('8f8a62')
    A[g.river] = sea[2]
    A[g.coast_px] = hx('17262a')
    img = to_img(A)
    for p in TREES:
        x, y = g.Ti(p)
        if 0 <= y < h and 0 <= x < w and g.main[y, x] and not any(g8(g8(g.reg[k]))[y, x] for k in ('col', 'bat', 'dag')):
            paste(img, tint(SP.raven(32), hx('2c4a2c'), .45), x, y + 6)
    paste(img, SP.raven(22), *g.Ti((140, 206)))
    A = np.asarray(img).copy()
    dash(A, g.route(0), hx('efe2bf'), 3, 2, 2)
    dash(A, g.route(1), hx('8f8a7a'), 2, 3, 2)
    dash(A, g.route(2), hx('8f8a7a'), 2, 3, 2)
    for k in ('ada', 'col'):
        x, y = g.Ti(MK[k])
        st = stage(k)
        medal(A, x, y, HT['GOOD'] if st['durum'] == 'bitti' else HT['ACCENT'])
        if k == SECILI:
            for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                cx, cy = x + sx * 13, y + sy * 13
                A[cy, min(cx, cx - sx * 5):max(cx, cx - sx * 5) + 1] = HT['ACCENT']
                A[min(cy, cy - sy * 5):max(cy, cy - sy * 5) + 1, cx] = HT['ACCENT']
    img = to_img(A)
    cl = clouds()
    place = [(3, 'bat', (-44, 6)), (2, 'bat', (2, -8)), (4, 'bat', (40, 12)), (5, 'bat', (6, 24)),
             (3, 'dag', (-70, 14)), (0, 'dag', (-6, -14)), (1, 'dag', (70, -30)), (2, 'dag', (24, 40)), (5, 'dag', (96, 34))]
    for ci, k, (dx, dy) in place:
        x, y = g.Ti(REG[k][:2])
        paste(img, cl[ci], x + dx, y + dy, 'c')
    for k in ('bat', 'dag'):
        x, y = g.Ti(MK[k])
        A = np.asarray(img).copy()
        medal(A, x, y + 4, HT['PANEL'])
        img = to_img(A)
        paste(img, SP.raven(72), x + 14, y + 12)
    art = img
    jobs = []
    pbox(art, 226, 8, 188, 28, HT['WIN_PANEL'], HT['WIN_LINE'], grain=1)
    jobs.append((320 * S, 22 * S, 'DÜNYA HARİTASI', 48, HT['ACCENT'], 'mm', HT['DEEP']))
    mx, my = g.Ti(MK[SECILI])
    bx, by, bw, bh = mx + 26, my - 22, 186, 102
    pbox(art, bx, by, bw, bh, HT['WIN_PANEL'], HT['WIN_LINE'], grain=1)
    Aa = np.asarray(art).copy()
    for i in range(6):
        Aa[my - 5 + i:my + 6 - i, bx - 6 + i] = HT['WIN_LINE'] if i == 0 else HT['WIN_PANEL']
        Aa[my - 5 + i, bx - 6 + i] = HT['WIN_LINE']
        Aa[my + 5 - i, bx - 6 + i] = HT['WIN_LINE']
    art = to_img(Aa)
    st = stage(SECILI)
    jobs.append(((bx + 8) * S, (by + 6) * S, '%d. %s' % (st['no'], st['ad']), 48, HT['ACCENT'], 'la', HT['DEEP']))
    jobs.append(((bx + 8) * S, (by + 26) * S, 'AÇIK', 32, HT['GOOD'], 'la', None))
    jobs.append(((bx + 8) * S, (by + 38) * S, BOSS, 32, HT['DIM'], 'la', None))
    jobs.append(((bx + 8) * S, (by + 50) * S, ZAFER, 32, HT['DIM'], 'la', None))
    button(art, jobs, bx + 8, by + 66, bw - 16, 28, 'YOLA ÇIK', True)
    pbox(art, 150, 314, 340, 40, HT['WIN_PANEL'], HT['WIN_LINE'], grain=1)
    Aa = np.asarray(art).copy()
    xs = [176 + i * 88 for i in range(4)]
    for i in range(3):
        Aa[326:328, xs[i] + 8:xs[i + 1] - 8] = HT['ACCENT'] if i == 0 else HT['RIM']
    for i, s in enumerate(STAGES):
        f = {'bitti': HT['GOOD'], 'acik': HT['ACCENT'], 'kilit': HT['PANEL']}[s['durum']]
        medal(Aa, xs[i], 327, f)
    art = to_img(Aa)
    for i, s in enumerate(STAGES):
        jobs.append((xs[i] * S + 1, 327 * S, str(s['no']), 27, HT['ACCENT_TEXT'], 'mm', None, True))
        jobs.append((xs[i] * S, 336 * S, s['tur'], 32, HT['TEXT'] if s['durum'] != 'kilit' else HT['DIM'], 'mt', None))
    for k in ('ada', 'col', 'bat', 'dag'):
        x, y = g.Ti(MK[k])
        yy = y + (4 if stage(k)['durum'] == 'kilit' else 0)
        jobs.append((x * S + 1, yy * S, str(stage(k)['no']), 27, HT['ACCENT_TEXT'], 'mm', None, True))
    x, y = g.T(MK['ada'])
    jobs.append((x * S, (y + 14) * S, 'DÖRT KÖŞE', 32, HT['TEXT'], 'mt', HT['DEEP']))
    button(art, jobs, 10, 318, 84, 34, 'GERİ', False, 32)
    scr = up(art)
    flush(scr, jobs)
    return scr


def main():
    os.makedirs(OUT, exist_ok=True)
    adlar = [('A', 'parsomen_tomar', proto_a), ('B', 'renkli_bolge', proto_b), ('C', 'masadaki_harita', proto_c), ('D', 'sisli_kesif', proto_d)]
    tiles = []
    for k, ad, fn in adlar:
        im = fn().convert('RGB')
        im.save(os.path.join(OUT, '%s_%s.png' % (k, ad)))
        tiles.append((k, ad, im))
        print(k, ad, im.size)
    oz = Image.new('RGB', (1920, 1080 + 80), HT['DEEP'][:3])
    for i, (k, ad, im) in enumerate(tiles):
        x, y = (i % 2) * 960, (i // 2) * 580
        oz.paste(im.resize((960, 540), Image.LANCZOS), (x, y + 40))
        text(oz, x + 12, y + 4, '%s - %s' % (k, {'A': 'Parşömen Tomar', 'B': 'Renkli Bölge', 'C': 'Masadaki Harita', 'D': 'Sisli Keşif'}[k]), 32, HT['ACCENT'])
    oz.save(os.path.join(OUT, 'ozet.png'))


if __name__ == '__main__':
    main()
