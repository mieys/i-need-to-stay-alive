# ÖNİZLEME (oyuna yazmaz): üst üste binmeyen orman + orman sınırında 8 yönlü ahşap çit + meşale.
# Kullanım: python tools/kale_vadisi/cit_proto/proto.py A   (A = 8 yön, B = eğriyi her açıda izleyen)
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
MOD = sys.argv[1]
import gen_kale_vadisi as K  # noqa: E402
G = K.G
T, W, H = K.T, K.W, K.H
OUT = os.path.join(HERE, 'out')
UST_SON, ALT_SON = (192, 31.5), (192, 114.5)      ## çitin sura dayandığı noktalar
MESALE_ARA = 208                                   ## px

SRC = Image.open(os.path.join(K.ROOT, 'harita', 'Ev', 'Tiled_files', 'exterior.png')).convert('RGBA').crop((193, 32, 200, 48))
DIREK = SRC.copy()
for _y in (6, 7, 8):                               ## ray satırları: direğin kendi gövdesi
    DIREK.paste(SRC.crop((0, 4, 7, 5)), (0, _y))
KOYU, MAVI = (64, 65, 85, 255), (114, 148, 184, 255)


def sinir():
    """orman sınırı: sol açıklığın eğrisi, iki ucu sura bağlı (hücre)"""
    p = K.yumusak(K.SINIR, 3)
    p = [q for q in p if q[0] < 187]
    i = max(range(len(p)), key=lambda k: math.dist(p[k], p[(k + 1) % len(p)]))
    p = p[i + 1:] + p[:i + 1]
    if p[0][1] < p[-1][1]:
        p = p[::-1]
    return [ALT_SON] + p + [UST_SON]               ## güneydoğudan batı üzerinden kuzeydoğuya


def ornekle(p, adim):
    out, kalan = [p[0]], adim
    for a, b in zip(p, p[1:]):
        d = math.dist(a, b)
        t = kalan
        while t <= d:
            out.append((a[0] + (b[0] - a[0]) * t / d, a[1] + (b[1] - a[1]) * t / d))
            t += adim
        kalan = t - d
    return out


def sekiz_yon(p, ara=8):
    """eğri -> yalnız 8 yönlü uzun düz parçalar: her durakta 1 hücre oynama payı, parça = düz + çapraz (sıra serbest);
    en az sapma + en az ve en yumuşak köşe (Viterbi)"""
    durak = ornekle(p, ara)
    if math.dist(durak[-1], p[-1]) < ara * .5:
        durak.pop()
    durak.append(p[-1])
    sik = np.array(ornekle(p, .5))
    aday = []
    for i, (x, y) in enumerate(durak):
        u = 0 if i in (0, len(durak) - 1) else 1
        aday.append([(round(x) + a, round(y) + b) for a in range(-u, u + 1) for b in range(-u, u + 1)])

    def yon(a, b):
        return int(round(math.atan2(b[1] - a[1], b[0] - a[0]) / (math.pi / 4))) % 8

    def parcalar(a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        k = min(abs(dx), abs(dy))
        c = (int(math.copysign(k, dx)), int(math.copysign(k, dy)))
        out = []
        for orta in ((a[0] + c[0], a[1] + c[1]), (b[0] - c[0], b[1] - c[1])):
            q = [a] + ([orta] if orta not in (a, b) else []) + [b]
            if q not in out:
                out.append(q)
        return out

    def sapma(q):
        s = 0.0
        for a, b in zip(q, q[1:]):
            for t in (.25, .5, .75, 1.0):
                n = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                s += float(((sik - n) ** 2).sum(1).min())
        return s

    def kose(d, e):
        f = min((d - e) % 8, (e - d) % 8)
        return (0, 3.0, 30, 200, 400)[f]
    tab = {(aday[0][0], None): (0.0, [aday[0][0]])}
    for sonraki in aday[1:]:
        yeni = {}
        for b in sonraki:
            for (a, d0), (m, yol) in tab.items():
                if a == b:
                    continue
                for q in parcalar(a, b):
                    yd = [yon(u, v) for u, v in zip(q, q[1:])]
                    c = m + sapma(q) + (kose(d0, yd[0]) if d0 is not None else 0) + sum(kose(u, v) for u, v in zip(yd, yd[1:]))
                    k = (b, yd[-1])
                    if k not in yeni or c < yeni[k][0]:
                        yeni[k] = (c, yol + q[1:])
        tab = yeni
    return min(tab.values(), key=lambda t: t[0])[1]


def direkler(p):
    """px noktaları: direk aralığı büyük eksende 8 px (asıl çit karosundaki aralık)"""
    out = [(p[0][0] * T, p[0][1] * T)]
    for a, b in zip(p, p[1:]):
        ax, ay, bx, by = (v * T for v in (*a, *b))
        while True:
            x, y = out[-1]
            if max(abs(bx - x), abs(by - y)) < 8 or (bx - x) * (bx - ax) + (by - y) * (by - ay) <= 0:
                break
            m = max(abs(bx - x), abs(by - y))
            out.append((x + (bx - x) * 8 / m, y + (by - y) * 8 / m))
    return [(round(x), round(y)) for x, y in out]


def cit_ciz(tuval, d):
    """d: ayak noktaları. Direkler arkadan öne, sonra ray: yatay / çaprazda direğin ortasından geçen mavi ray, dikeyde iki yan ray (asıl karo)"""
    sira = sorted(range(len(d)), key=lambda i: d[i][1])
    for i in sira:
        x, y = d[i]
        tuval.alpha_composite(DIREK, (x - 3, y - 14))
    px = tuval.load()
    koyu, mavi = set(), set()
    for (x0, y0), (x1, y1) in zip(d, d[1:]):
        dx, dy = x1 - x0, y1 - y0
        if abs(dx) <= 2:
            n = abs(dy)
            for t in range(n + 1):
                xx, yy = x0 + round(dx * t / max(n, 1)), y0 + (t if dy > 0 else -t) - 7
                koyu |= {(xx - 3, yy), (xx + 3, yy)}
            continue
        n = max(abs(dx), abs(dy))
        for t in range(n + 1):
            xx, yy = x0 + round(dx * t / n), y0 + round(dy * t / n) - 7
            mavi.add((xx, yy))
            koyu |= {(xx, yy - 1), (xx, yy + 1)}
            if abs(dy) > abs(dx) * .6:
                mavi.add((xx, yy - 1))
                koyu.add((xx, yy - 2))
    for q in koyu - mavi:
        px[q] = KOYU
    for q in mavi:
        px[q] = MAVI


CIT = sinir()
YOL = sekiz_yon(CIT) if MOD == 'A' else CIT
DIREKLER = direkler(YOL)
CIT_IM = Image.new('RGBA', (W * T, H * T), (0, 0, 0, 0))
cit_ciz(CIT_IM, DIREKLER)

## meşaleler: çit boyunca eşit aralık, çitin iç yüzünde
_u = [0.0]
for _a, _b in zip(DIREKLER, DIREKLER[1:]):
    _u.append(_u[-1] + math.dist(_a, _b))
_n = round(_u[-1] / MESALE_ARA)
MESALE = []
for _k in range(_n):
    _h = (_k + .5) * _u[-1] / _n
    MESALE.append(DIREKLER[min(range(len(_u)), key=lambda i: abs(_u[i] - _h))])

## açıklık: çitin içi (kale tarafı asıl kuralla)
_ic = [(x, y) for x, y in YOL]
_asil_cokgen = K.cokgen
_ilk = [True]


def cokgen(p):
    if _ilk[0]:
        _ilk[0] = False
        return _asil_cokgen(_ic + [(205, 31.5), (205, 114.5)])
    return _asil_cokgen(p)


K.cokgen = cokgen

_im = Image.new('L', (W * T, H * T), 0)
ImageDraw.Draw(_im).polygon([(x * T, y * T) for x, y in _ic], fill=255)
YASAK = np.array(_im) > 0
_c = np.array(CIT_IM)[..., 3] > 0
for _dy in range(-2, 3):
    for _dx in range(-2, 3):
        YASAK |= np.roll(_c, (_dy, _dx), (0, 1))
for _x, _y in MESALE:                              ## alevin arkası boş kalsın
    YASAK[_y - 46:_y, _x - 9:_x + 10] = True

_ts = None
_kes = {}


def maske(st):
    global _ts
    k = id(st)
    if k not in _kes:
        if _ts is None:
            root = G.ET.Element('map')
            for fg, src in G.TILESETS:
                G.ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
            _ts = G.tmxlib.Tilesets(root)
        c = G.stamp_cells(st, 0, 0)
        x0, y0 = min(a for a, _, _ in c), min(b for _, b, _ in c)
        x1, y1 = max(a for a, _, _ in c) + 1, max(b for _, b, _ in c) + 1
        im = Image.new('RGBA', ((x1 - x0) * T, (y1 - y0) * T), (0, 0, 0, 0))
        for a, b, g in c:
            t = _ts.tile(g)
            if t is not None:
                im.alpha_composite(t, ((a - x0) * T, (b - y0) * T))
        _kes[k] = (x0, y0, np.array(im)[..., 3] > 140, st)
    return _kes[k]


DOLU = YASAK.copy()


DOLU_IC = np.zeros_like(YASAK)


def sigdir(m, katman, st, x, y, pay, dolu=None):
    """ağacı ancak görünen pikselleri başka hiçbir ağaca / çite değmiyorsa koyar"""
    x0, y0, mk, _ = maske(st)
    px, py = (x + x0) * T, (y + y0) * T
    h, w = mk.shape
    if px < 0 or py < 0 or px + w > W * T or py + h > H * T:
        return False
    dolu = DOLU if dolu is None else dolu
    if (dolu[py:py + h, px:px + w] & mk).sum() > pay:
        return False
    c = G.stamp_cells(st, x, y)
    for k in katman:
        if not any(m.g[k][b, a] for a, b, _ in c):
            break
    else:
        return False
    for a, b, g in c:
        m.g[k][b, a] = g
    dolu[py:py + h, px:px + w] |= mk
    return True


def doldur(m, katman, alan, r, agac, cali, pay=10, dolu=None):
    buyuk = sorted(agac, key=lambda s: -maske(s)[2].sum())
    n = len(buyuk)
    hucre = [(int(y), int(x)) for y, x in zip(*np.nonzero(alan))]
    r.shuffle(hucre)
    say = [0, 0, 0]
    for _tur, (a, b, dene, oran) in enumerate(((0, n * 6 // 10, 3, .35), (0, n, 5, 1.0), (n // 2, n, 6, 1.0))):
        for y, x in hucre:
            if r.random() > oran:
                continue
            for _ in range(dene):
                if sigdir(m, katman, r.choice(buyuk[a:b]), x, y, pay, dolu):
                    say[_tur] += 1
                    break
    k = 0
    for y, x in hucre:
        if cali and sigdir(m, katman, r.choice(cali), x, y, 4, dolu):
            k += 1
    return say, k


def orman(m, dis, r):
    for x, y in DIREKLER:
        m.occ[y // T - 3:y // T + 3, x // T - 2:x // T + 3] = True
    trees, shrubs, _ = G.load_stamps()
    return doldur(m, K.ORMAN_KATMAN, dis, r, trees, shrubs)


def koru(m, alan, r):
    """engel kümesi: 60 rastgele dizilişten alanı en çok kapatan; ağaçlar birbirine değmez, kalan boşluk çalı"""
    trees, shrubs, _ = G.load_stamps()
    buyuk = sorted(trees, key=lambda s: -maske(s)[2].sum())
    hucre = [(int(y), int(x)) for y, x in zip(*np.nonzero(alan))]
    ys, xs = [y for y, _ in hucre], [x for _, x in hucre]
    oy, ox = (min(ys) - 6) * T, (min(xs) - 5) * T
    boy = ((max(ys) + 3) * T - oy, (max(xs) + 6) * T - ox)
    ic = np.kron(alan[oy // T:(oy + boy[0]) // T, ox // T:(ox + boy[1]) // T].astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    en = None
    for d in range(60):
        dolu = np.zeros(boy, bool)
        yer = []
        liste = hucre[:]
        if d % 3 == 0:
            liste.sort(key=lambda q: (q[0] + r.random() * 2, q[1]))
        elif d % 3 == 1:
            liste.sort(key=lambda q: (q[1] + r.random() * 2, q[0]))
        else:
            r.shuffle(liste)
        for havuz, dene, pay in ((buyuk[:len(buyuk) * 7 // 10], 3, 8), (buyuk, 5, 8), (shrubs, 4, 4)):
            for y, x in liste:
                for _ in range(dene):
                    st = r.choice(havuz)
                    x0, y0, mk, _ = maske(st)
                    px, py = (x + x0) * T - ox, (y + y0) * T - oy
                    h, w = mk.shape
                    if px < 0 or py < 0 or px + w > boy[1] or py + h > boy[0] or (dolu[py:py + h, px:px + w] & mk).sum() > pay:
                        continue
                    dolu[py:py + h, px:px + w] |= mk
                    yer.append((st, x, y))
                    break
        puan = (dolu & ic).sum()
        if en is None or puan > en[0]:
            en = (puan, yer)
    for st, x, y in sorted(en[1], key=lambda q: q[2]):
        sigdir(m, K.KORU_KATMAN + ['Animasyonsuz çalılar'], st, x, y, 10 ** 6, DOLU_IC)
    for y, x in zip(*np.nonzero(alan)):
        if alan[y + 1, x]:
            m.g['Orman parçaları'][y, x] = G.WALL_INVIS
    return len(en[1]), 'kapalı %.2f' % (en[0] / ic.sum())


K.orman, K.koru = orman, koru

_render = G.render
GOVDE = Image.open(os.path.join(K.ROOT, 'assets', 'ui', 'ana_menu', 'mesale_govde.png')).convert('RGBA')
ALEV = Image.open(os.path.join(K.ROOT, 'assets', 'ui', 'ana_menu', 'mesale_alev.png')).convert('RGBA')
AYAK = GOVDE.getbbox()[3]


def render(m):
    c = _render(m)
    c.alpha_composite(CIT_IM)
    return c


G.render = render


def isik(boy, renk, guc):
    yy, xx = np.mgrid[0:boy, 0:boy]
    d = np.clip(1 - np.hypot(xx - boy / 2, (yy - boy / 2)) / (boy / 2), 0, 1)
    return (d * d * (3 - 2 * d))[..., None] * np.array(renk) * guc


def mesaleler(im, gece):
    """im: sisli harita. Yumuşak sıcak ışık (ekleme) + gövde + alev"""
    a = np.array(im.convert('RGB')).astype(float)
    if gece:
        a = a * np.array((.36, .42, .62))
    b = 220 if gece else 120
    for x, y in MESALE:
        l = isik(b, (255, 128, 44), .42 if gece else .09)
        x0, y0 = x - b // 2, y - 26 - b // 2
        ya, yb, xa, xb = max(0, y0), min(a.shape[0], y0 + b), max(0, x0), min(a.shape[1], x0 + b)
        bol = l[ya - y0:yb - y0, xa - x0:xb - x0]
        a[ya:yb, xa:xb] = a[ya:yb, xa:xb] * (1 + bol / 110) + bol * .35
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA')
    for i, (x, y) in enumerate(sorted(MESALE, key=lambda q: q[1])):
        im.alpha_composite(GOVDE, (x - 5, y + 2 - AYAK))
        k = (0, 5, 0, 4)[i % 4]
        im.alpha_composite(ALEV.crop((k * 10, 0, k * 10 + 10, 56)), (x - 5, y + 2 - AYAK))
    return im


K.OUT = os.path.join(OUT, MOD)
os.makedirs(K.OUT, exist_ok=True)
sys.argv = [a for a in sys.argv if a != '--write']
K.main()
tam = Image.open(os.path.join(K.OUT, 'tam.png')).convert('RGBA')
for ad, g in (('gunduz', False), ('gece', True)):
    mesaleler(tam, g).convert('RGB').save(os.path.join(OUT, '%s_%s.png' % (MOD, ad)))
print(MOD, 'direk', len(DIREKLER), 'meşale', len(MESALE), 'köşe', len(YOL))
