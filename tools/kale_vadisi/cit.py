# Kale Vadisi orman sınırı: 8 yönlü ahşap çit (ana evin çit karosunun kendi direği / rayı) + birbirine değmeyen orman dizilişi.
# gen_kale_vadisi.py kullanır; çit resmi 16 px karolara bölünüp kendi tileset'ine (harita/Kale/Kale çit.png + .tsx) yazılır.
import math
import os

import numpy as np
from PIL import Image, ImageDraw

T = 16
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = Image.open(os.path.join(ROOT, 'harita', 'Ev', 'Tiled_files', 'exterior.png')).convert('RGBA').crop((193, 32, 200, 48))
DIREK = SRC.copy()
for _y in (6, 7, 8):                               ## ray satırları: direğin kendi gövdesi
    DIREK.paste(SRC.crop((0, 4, 7, 5)), (0, _y))
KOYU, MAVI = (64, 65, 85, 255), (114, 148, 184, 255)
MESALE_ARA = 208                                   ## px
CIT_GID = 46000
CIT_PNG, CIT_TSX = os.path.join('Kale', 'Kale çit.png'), os.path.join('Kale', 'Kale çit.tsx')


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


def mesale_yerleri(d, kapi, pay=40):
    """direk dizisi boyunca eşit aralık; kapı ağzının iki yanında birer tane, ona yakın olanlar düşer"""
    u = [0.0]
    for a, b in zip(d, d[1:]):
        u.append(u[-1] + math.dist(a, b))
    n = round(u[-1] / MESALE_ARA)
    out = []
    for k in range(n):
        h = (k + .5) * u[-1] / n
        p = d[min(range(len(u)), key=lambda i: abs(u[i] - h))]
        if not (abs(p[0] - kapi[0]) < 60 and kapi[1] - MESALE_ARA * .45 < p[1] < kapi[2] + MESALE_ARA * .45):
            out.append(p)
    return out + [(kapi[0], kapi[1] - 8), (kapi[0], kapi[2] + 50)]


def karola(im, W, H, yaz):
    """çit resmi -> hücre gid dizisi; aynı karolar bir kez"""
    a = np.array(im)
    g = np.zeros((H, W), np.int64)
    ids, parca = {}, []
    for y in range(H):
        for x in range(W):
            c = a[y * T:(y + 1) * T, x * T:(x + 1) * T]
            if not c[..., 3].any():
                continue
            k = c.tobytes()
            if k not in ids:
                ids[k] = len(parca)
                parca.append(c)
            g[y, x] = CIT_GID + ids[k]
    sut = 16
    sat = (len(parca) + sut - 1) // sut
    atlas = np.zeros((sat * T, sut * T, 4), np.uint8)
    for i, c in enumerate(parca):
        atlas[i // sut * T:(i // sut + 1) * T, i % sut * T:(i % sut + 1) * T] = c
    if yaz:
        Image.fromarray(atlas).save(os.path.join(ROOT, 'harita', CIT_PNG))
        open(os.path.join(ROOT, 'harita', CIT_TSX), 'w', encoding='utf-8', newline='\n').write(
            '<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Kale çit" tilewidth="16" tileheight="16" '
            'tilecount="%d" columns="%d">\n <image source="Kale çit.png" width="%d" height="%d"/>\n</tileset>\n' % (sat * sut, sut, sut * T, sat * T))
    return g, len(parca)


class Istif:
    """ağaç yığma: görünen pikselleri birbirine / yasak alana değmeyen yerleşim"""

    def __init__(self, G, W, H):
        self.G, self.W, self.H = G, W, H
        self.kes = {}
        self.ts = None
        self.yerler = []

    def maske(self, st):
        k = id(st)
        if k not in self.kes:
            G = self.G
            if self.ts is None:
                root = G.ET.Element('map')
                for fg, src in G.TILESETS:
                    G.ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
                self.ts = G.tmxlib.Tilesets(root)
            c = G.stamp_cells(st, 0, 0)
            x0, y0 = min(a for a, _, _ in c), min(b for _, b, _ in c)
            x1, y1 = max(a for a, _, _ in c) + 1, max(b for _, b, _ in c) + 1
            im = Image.new('RGBA', ((x1 - x0) * T, (y1 - y0) * T), (0, 0, 0, 0))
            for a, b, g in c:
                t = self.ts.tile(g)
                if t is not None:
                    im.alpha_composite(t, ((a - x0) * T, (b - y0) * T))
            self.kes[k] = (x0, y0, np.array(im)[..., 3] > 140, st)
        return self.kes[k]

    def sigdir(self, m, katman, st, x, y, pay, dolu):
        x0, y0, mk, _ = self.maske(st)
        px, py = (x + x0) * T, (y + y0) * T
        h, w = mk.shape
        if px < 0 or py < 0 or px + w > self.W * T or py + h > self.H * T or (dolu[py:py + h, px:px + w] & mk).sum() > pay:
            return False
        c = self.G.stamp_cells(st, x, y)
        for k in katman:
            if not any(m.g[k][b, a] for a, b, _ in c):
                break
        else:
            return False
        for a, b, g in c:
            m.g[k][b, a] = self.boya(g, x, y)
        if self.kayit is not None:
            self.kayit.append((st, x, y, k))
        dolu[py:py + h, px:px + w] |= mk
        return True

    kayit = None            ## liste verilirse konan her ağaç yazılır: (kalıp, x, y, katman)

    def boya(self, g, x, y):
        return g

    def orman(self, m, katman, alan, r, agac, cali, dolu, pay=0):
        buyuk = sorted(agac, key=lambda s: -self.maske(s)[2].sum())
        n = len(buyuk)
        hucre = [(int(y), int(x)) for y, x in zip(*np.nonzero(alan))]
        r.shuffle(hucre)
        say = 0
        for a, b, dene, oran in ((0, n * 6 // 10, 3, .35), (0, n, 5, 1.0), (n // 2, n, 6, 1.0)):
            for y, x in hucre:
                if r.random() > oran:
                    continue
                for _ in range(dene):
                    if self.sigdir(m, katman, r.choice(buyuk[a:b]), x, y, pay, dolu):
                        say += 1
                        break
        return say, sum(self.sigdir(m, katman, r.choice(cali), x, y, pay, dolu) for y, x in hucre)

    def koru(self, m, katman, alan, r, trees, shrubs, kenar_dolu):
        """engel kümesi: 60 rastgele dizilişten alanı en çok kapatan; kalan boşluk çalı"""
        buyuk = sorted(trees, key=lambda s: -self.maske(s)[2].sum())
        hucre = [(int(y), int(x)) for y, x in zip(*np.nonzero(alan))]
        ys, xs = [y for y, _ in hucre], [x for _, x in hucre]
        oy, ox = (min(ys) - 6) * T, (min(xs) - 5) * T
        by, bx = (max(ys) + 3) * T - oy, (max(xs) + 6) * T - ox
        ic = np.kron(alan[oy // T:(oy + by) // T, ox // T:(ox + bx) // T].astype(np.uint8), np.ones((T, T), np.uint8)) > 0
        on = kenar_dolu[oy:oy + by, ox:ox + bx]
        en = None
        for d in range(60):
            dolu = on.copy()
            yer = []
            liste = hucre[:]
            if d % 3 == 0:
                liste.sort(key=lambda q: (q[0] + r.random() * 2, q[1]))
            elif d % 3 == 1:
                liste.sort(key=lambda q: (q[1] + r.random() * 2, q[0]))
            else:
                r.shuffle(liste)
            for havuz, dene, pay in ((buyuk[:len(buyuk) * 7 // 10], 3, 0), (buyuk, 5, 0), (shrubs, 4, 0)):
                for y, x in liste:
                    for _ in range(dene):
                        st = r.choice(havuz)
                        x0, y0, mk, _ = self.maske(st)
                        px, py = (x + x0) * T - ox, (y + y0) * T - oy
                        h, w = mk.shape
                        if px < 0 or py < 0 or px + w > bx or py + h > by or (dolu[py:py + h, px:px + w] & mk).sum() > pay:
                            continue
                        dolu[py:py + h, px:px + w] |= mk
                        yer.append((st, x, y))
                        break
            puan = int((dolu & ic).sum())
            if en is None or puan > en[0]:
                en = (puan, yer)
        for st, x, y in sorted(en[1], key=lambda q: q[2]):
            assert self.sigdir(m, katman, st, x, y, 10 ** 6, kenar_dolu), 'koru katmanı yetmedi'
        return len(en[1]), round(en[0] / float(ic.sum()), 2)
