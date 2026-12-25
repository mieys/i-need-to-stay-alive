"""Çöl Yarımadası / Sisli Bataklık / Ayaz Zirvesi çitleri 8 yönlü: üretecin 4 yönlü çit hücreleri -> yatay / dikey / 45 derece uzun parçalar
(yarım hücrelik ızgara, direk aralığı 8 px; çizim tools/kale_vadisi/cit.py). TMX'i YERİNDE değiştirir, başka hiçbir yerleşim kaymaz:
çit katmanları + engel hücreleri (yeni çizgiye göre) + çite değen yer süsleri + minimap'in çit pikselleri.
Üreteç --write sonunda kendisi çağırır. Elle: python tools/cit8/cit8.py <col_ada|bataklik_ada|kis_ada>  (yalnız 4 yönlü TMX'te çalışır)
Katman: "Çit/Çit" = geçilmez çit hücreleri, "Çit/Çit taşan" = direklerin komşu hücreye taşan pikselleri (yürünür olabilir)."""
import hashlib
import heapq
import math
import os
import re
import sys
from collections import Counter, deque

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'kale_vadisi'))
import cit as K  # noqa: E402

T = 16
AYAK = 6                 ## çizginin hücre merkezinden direk ayağına: eski çit karosuyla aynı satır
YON = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]


def yollar(cells):
    """hücre kümesi -> sıralı 4-komşu yollar [(hücreler, kapalı mı)]"""
    cells = set(cells)

    def kom(c):
        return [q for q in ((c[0] + 1, c[1]), (c[0], c[1] + 1), (c[0] - 1, c[1]), (c[0], c[1] - 1)) if q in cells]
    assert all(len(kom(c)) <= 2 for c in cells), 'çit çatallı'
    kalan, out = set(cells), []
    while kalan:
        uc = sorted(c for c in kalan if len(kom(c)) < 2)
        bas = uc[0] if uc else min(kalan, key=lambda c: (c[1], c[0]))
        yol, c = [bas], bas
        kalan.discard(bas)
        while True:
            n = [q for q in kom(c) if q in kalan]
            if not n:
                break
            c = n[0]
            kalan.discard(c)
            yol.append(c)
        out.append((yol, not uc))
    return out


def yumusat(p, kapali, r):
    n = len(p)
    out = []
    for i in range(n):
        k = r if kapali else min(r, i, n - 1 - i)
        q = [(p[(i + j) % n], k + 1 - abs(j)) for j in range(-k, k + 1)]
        w = sum(b for _, b in q)
        out.append((sum(a[0] * b for a, b in q) / w, sum(a[1] * b for a, b in q) / w))
    return out


def cizgi(yol, kapali, izin, donus=2.5, pay=1.3, r=6):
    """yarım hücre ızgarasında en ucuz 8 yönlü yol: yumuşatılmış eğriden sapma + köşe cezası. Dönüş: (x, y) hücre biriminde (merkez = tam sayı)"""
    if kapali:                                          ## başlangıç en uzun düz parçanın ortası
        n = len(yol)

        def duz(i):
            k = 0
            while k < n and yol[(i + k) % n][1] == yol[i][1] and yol[(i - k) % n][1] == yol[i][1]:
                k += 1
            return k
        s = max(range(n), key=duz)
        yol = yol[s:] + yol[:s]
    eg = yumusat(yol, kapali, r)
    if kapali:
        yol, eg = yol + [yol[0]], eg + [eg[0]]
    n = len(yol)
    bas, son = (yol[0][0] * 2, yol[0][1] * 2), (yol[-1][0] * 2, yol[-1][1] * 2)

    def uzak(x, y, i):
        en = 1e9
        for j in range(max(0, i - 1), min(n - 1, i + 1)):
            (ax, ay), (bx, by) = eg[j], eg[j + 1]
            L = (bx - ax) ** 2 + (by - ay) ** 2 or 1.0
            t = min(1.0, max(0.0, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / L))
            en = min(en, math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)))
        return en

    def ileri(x, y, i):
        return min(range(max(0, i - 1), min(n, i + 4)), key=lambda j: (math.hypot(x - eg[j][0], y - eg[j][1]), -j))
    q = [(0.0, 0, bas, None, 0)]
    en, once, say = {(bas, None, 0): 0.0}, {}, 0
    while q:
        m, _, p, d, i = heapq.heappop(q)
        k = (p, d, i)
        if m > en.get(k, 1e18):
            continue
        if p == son and i >= n - 2:
            out = [p]
            while k in once:
                k = once[k]
                out.append(k[0])
            return [(x / 2, y / 2) for x, y in out[::-1]]
        for nd, (dx, dy) in enumerate(YON):
            f = 0 if d is None else min((d - nd) % 8, (nd - d) % 8)
            if f > 2:
                continue
            a = (p[0] + dx, p[1] + dy)
            x, y = a[0] / 2, a[1] / 2
            if dy == 0 and a[1] % 2 or dx == 0 and a[0] % 2 or not izin(a):   ## düz parça hücre ortasından geçer
                continue
            j = ileri(x, y, i)
            u = uzak(x, y, j)
            if u > pay:
                continue
            L = math.hypot(dx, dy) / 2
            c = m + L * (.05 + 4 * u * u) + (0, donus, donus * 4)[f]
            b = (a, nd, j)
            if c < en.get(b, 1e18):
                en[b] = c
                once[b] = k
                say += 1
                heapq.heappush(q, (c, say, a, nd, j))
    raise AssertionError('çit yolu bulunamadı')


def direkler(p):
    return [(round(x * T + T / 2), round(y * T + T / 2) + AYAK) for x, y in p]


## ice: çizgi yalnız açıklığa doğru kayabilir (dışarısı ağaç gövdesi); değilse iki yana (çöl), ama kilit karolu yola giremez (konvoy + taş şerit)
HARITA = {
    'col_ada': dict(ts='col/Çöl çit.tsx', yeni='col/Çöl çit 8.tsx', png='c_cit8.png', ad='Çöl çit 8', ice=False, duvar='Orman parçaları',
                    temiz=('Leke', 'Kum süsleri', 'Filiz', 'Çiçekler 1', 'Çalılar', 'Çalılar1'), md5='tools/col_ada/son_yazim.md5'),
    'bataklik_ada': dict(ts='bataklik/Bataklık çit.tsx', yeni='bataklik/Bataklık çit 8.tsx', png='b_cit8.png', ad='Bataklık çit 8', ice=True,
                         duvar='Sis ormanı', temiz=('Leke', 'Saklanma Çalılığı', 'Orman parçaları 3', 'Çiçekler 1', 'Çalılar', 'Çalılar1',
                                                    'Animasyonsuz çalılar'), md5='tools/bataklik_ada/son_yazim.md5'),
    'kis_ada': dict(ts='kis/Kış çit.tsx', yeni='kis/Kış çit 8.tsx', png='k_cit8.png', ad='Kış çit 8', ice=True, duvar='Sis ormanı',
                    temiz=('Leke', 'Kar süsleri', 'Çiçekler 1', 'Çalılar', 'Çalılar1', 'Animasyonsuz çalılar'), md5='tools/kis_ada/son_yazim.md5'),
}
TASAN = 'Çit taşan'
GID = 0x1FFFFFFF
SUS_EN = 12              ## çite değen süs öbeği bu kadar hücreden küçükse tümüyle silinir (yarım kalmasın)
KOM4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def oku(metin):
    """katman adı -> (id, grid)"""
    out = {}
    for m in re.finditer(r'<layer id="(\d+)" name="([^"]*)" width="(\d+)" height="(\d+)">\s*<data encoding="csv">(.*?)</data>', metin, re.S):
        W, H = int(m[3]), int(m[4])
        out[m[2]] = (int(m[1]), np.array([int(v) for v in m[5].split(',')], np.int64).reshape(H, W))
    return out


def csv(g):
    return '\n' + ',\n'.join(','.join(map(str, r)) for r in g.tolist()) + '\n'


def degen(p):
    """çizginin içinden geçtiği hücreler (hücre içinde >= 0,3 hücre boyu; sınırdan sürtme sayılmaz)"""
    c = Counter()
    for (ax, ay), (bx, by) in zip(p, p[1:]):
        L = math.dist((ax, ay), (bx, by))
        for k in range(20):
            t = (k + .5) / 20
            x, y = ax + (bx - ax) * t + .5, ay + (by - ay) * t + .5
            if .02 < x % 1 < .98 and .02 < y % 1 < .98:
                c[(math.floor(x), math.floor(y))] += L / 20
    return {q for q, v in c.items() if v >= .3}


def ciz(parcalar, W, H):
    """[ayak dizileri] -> dünya resmi; direk dibindeki piksellerin alfası 255 - (dibe uzaklık 1..6): bataklik_cit.gdshader yosun tutamı"""
    P = 32
    im = Image.new('RGBA', (W * T + 2 * P, H * T + 2 * P), (0, 0, 0, 0))
    hep = []
    for d in parcalar:
        d = [(x + P, y + P) for x, y in d]
        K.cit_ciz(im, d)
        hep += d
    a = np.array(im)
    dolu = a[..., 3] > 0
    a[..., 3] = np.where(dolu, 255, 0)
    for x, y in hep:
        for xx in range(x - 3, x + 4):
            alt = y + 1
            while alt > y - 4 and not dolu[alt, xx]:
                alt -= 1
            if not dolu[alt, xx] or dolu[alt + 1, xx]:
                continue
            for k in range(1, 7):
                if dolu[alt + 1 - k, xx]:
                    a[alt + 1 - k, xx, 3] = 255 - k
    return a[P:-P, P:-P]


def obek(g, c):
    gor, q = {c}, deque([c])
    while q:
        x, y = q.popleft()
        for dx, dy in KOM4:
            n = (x + dx, y + dy)
            if n not in gor and 0 <= n[0] < g.shape[1] and 0 <= n[1] < g.shape[0] and g[n[1], n[0]]:
                gor.add(n)
                q.append(n)
    return gor


def uygula(kid, tmx, minimap=None):
    A = HARITA[kid]
    s = open(tmx, encoding='utf-8').read()
    assert TASAN not in s, 'TMX zaten 8 yönlü'
    kat = oku(s)
    m = re.search(r'<tileset firstgid="(\d+)" source="%s"/>' % re.escape(A['ts']), s)
    g0 = int(m[1])
    F_g, D_g = kat['Çit'][1], kat[A['duvar']][1]
    H, W = F_g.shape
    F = {(int(x), int(y)) for y, x in zip(*np.nonzero(F_g))}
    kapi = sorted((int(x), int(y)) for y, x in zip(*np.nonzero(kat['Kapı'][1]))) if 'Kapı' in kat else []
    engel = Counter(D_g[D_g > 0].tolist()).most_common(1)[0][0]
    sulu = (kat['Su'][1] > 0) | (kat['Su ayrıntılar 2'][1] > 0) if 'Su' in kat else np.zeros((H, W), bool)
    kapali = (D_g == engel) | (kat['Orman parçaları'][1] == engel)

    def uygun(c):
        if c in F:
            return True
        if not (0 <= c[0] < W and 0 <= c[1] < H) or sulu[c[1], c[0]]:
            return False
        return not kapali[c[1], c[0]] if A['ice'] else D_g[c[1], c[0]] in (0, engel)

    def izin(a):
        xs = (a[0] // 2,) if a[0] % 2 == 0 else (a[0] // 2, a[0] // 2 + 1)
        ys = (a[1] // 2,) if a[1] % 2 == 0 else (a[1] // 2, a[1] // 2 + 1)
        return all(uygun((x, y)) for x in xs for y in ys)
    cizgiler = []
    for yol, kap in yollar(F):
        if yol[0][1] > yol[-1][1] and not kap:
            yol = yol[::-1]
        kes = [0] + [i for i, c in enumerate(yol) if c in kapi and 0 < i < len(yol) - 1] + [len(yol) - 1]
        for i, j in zip(kes, kes[1:]):
            cizgiler.append(cizgi(yol if kap else yol[i:j + 1], kap, izin))
        for c in (cizgiler[k] for k in range(len(cizgiler) - len(kes) + 1, len(cizgiler))):
            if c[0][1] == 0 and not kap:                          ## haritanın üst kenarına dek
                c[:0] = [(c[0][0], -1.0), (c[0][0], -.5)]
    L = {c for c in set().union(*(degen(p) for p in cizgiler)) if 0 <= c[1] < H}
    L |= {c for c in F if c in kapi}
    resim = ciz([direkler(p) for p in cizgiler], W, H)
    kresim = ciz([direkler([(kapi[0][0] + k / 2, kapi[0][1]) for k in range((len(kapi) - 1) * 2 + 1)])], W, H) if kapi else None

    ## engel: açıklığın çizgiye giren / arkasında kalan hücresi kapanır, çizginin önünde kalan eski çit hücresi açılır
    acik = ~kapali
    for x, y in F:
        acik[y, x] = False
    yakin = {(x + dx, y + dy) for x, y in F | L for dx in range(-2, 3) for dy in range(-2, 3) if 0 <= x + dx < W and 0 <= y + dy < H}
    kapanan, acilan = set(), set()
    for c in yakin:
        if acik[c[1], c[0]] and not sulu[c[1], c[0]]:
            if c in L:
                kapanan.add(c)
                continue
            gor, q = {c}, deque([c])                             ## çizgi ile eski çit arasında kalan cep
            while q and len(gor) < 40:
                x, y = q.popleft()
                for dx, dy in KOM4:
                    n = (x + dx, y + dy)
                    if n not in gor and n not in L and 0 <= n[0] < W and 0 <= n[1] < H and acik[n[1], n[0]]:
                        gor.add(n)
                        q.append(n)
            if len(gor) < 12 and any((x + dx, y + dy) in L for x, y in gor for dx, dy in KOM4):
                kapanan.add(c)
    for c in F - L:
        gor, q = {c}, deque([c])
        while q:
            x, y = q.popleft()
            if (x, y) not in F:
                if acik[y, x]:
                    acilan.add(c)
                break
            for dx, dy in KOM4:
                n = (x + dx, y + dy)
                if n not in gor and n not in L and 0 <= n[0] < W and 0 <= n[1] < H:
                    gor.add(n)
                    q.append(n)
    kilit = 0
    if kapi:                                                      ## zafere dek kapalı yol karosu
        kx, ky = kapi[len(kapi) // 2]
        kilit = int(D_g[ky, kx])
        assert kilit and kilit != engel
        for x, y in list(F - L - acilan):                         ## yol hücreleri kilit karolu: açık sayılmaz, komşusundan bulunur
            if any(0 <= y + dy < H and D_g[y + dy, x + dx] == kilit for dx, dy in KOM4):
                acilan.add((x, y))
    for x, y in kapanan:
        D_g[y, x] = engel
    for x, y in acilan:
        D_g[y, x] = kilit if kapi and y < kapi[0][1] else 0
    for x, y in L:
        assert D_g[y, x] or kat['Orman parçaları'][1][y, x], ('engelsiz çit', x, y)

    ## süsler
    silinen = 0
    dolu = {(int(x), int(y)) for y, x in zip(*np.nonzero(resim[..., 3].reshape(H, T, W, T).any(axis=(1, 3))))}
    for ad in A['temiz']:
        if ad not in kat:
            continue
        g = kat[ad][1]
        for c in dolu:
            if g[c[1], c[0]]:
                o = obek(g, c)
                for x, y in (o if len(o) <= SUS_EN else [c]):
                    g[y, x] = 0
                    silinen += 1

    ## karo seti
    ids, parca = {}, []

    def karo(res):
        g = np.zeros((H, W), np.int64)
        for y, x in zip(*np.nonzero(res[..., 3].reshape(H, T, W, T).any(axis=(1, 3)))):
            t = res[y * T:(y + 1) * T, x * T:(x + 1) * T]
            k = t.tobytes()
            if k not in ids:
                ids[k] = len(parca)
                parca.append(t)
            g[y, x] = g0 + ids[k]
        return g
    tum = karo(resim)
    if kapi:
        kat['Kapı'][1][:] = karo(kresim)
    Lm = np.zeros((H, W), bool)
    for x, y in L:
        Lm[y, x] = True
    F_g[:] = np.where(Lm, tum, 0)
    tasan = np.where(Lm, 0, tum)
    sut, sat = 16, (len(parca) + 15) // 16
    atlas = np.zeros((sat * T, sut * T, 4), np.uint8)
    for i, t in enumerate(parca):
        atlas[i // sut * T:(i // sut + 1) * T, i % sut * T:(i % sut + 1) * T] = t
    klasor = os.path.join(ROOT, 'harita', os.path.dirname(A['yeni']))
    Image.fromarray(atlas).save(os.path.join(klasor, A['png']))
    open(os.path.join(ROOT, 'harita', A['yeni']), 'w', encoding='utf-8', newline='\n').write(
        '<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="%s" tilewidth="16" tileheight="16" '
        'tilecount="%d" columns="%d">\n <image source="%s" width="%d" height="%d"/>\n</tileset>\n' % (A['ad'], sat * sut, sut, A['png'], sut * T, sat * T))

    ## çit seti yerinde büyür: sonraki setlerin firstgid'i ve karoları kayar
    kay = sat * sut - 8
    for ad, (_, g) in kat.items():
        if ad not in ('Çit', 'Kapı'):
            g[(g & GID) >= g0 + 8] += kay                          ## üst 3 bit aynalama bayrağı: karşılaştırmaya girmez
    s = re.sub(r'<tileset firstgid="(\d+)"', lambda q: '<tileset firstgid="%d"' % (int(q[1]) + (kay if int(q[1]) > g0 else 0)), s)
    s = s.replace('source="%s"' % A['ts'], 'source="%s"' % A['yeni'])

    def yaz(q):
        return q[1] + csv(kat[q[2]][1]) + '</data>'
    s = re.sub(r'(<layer id="\d+" name="([^"]*)"[^>]*>\s*<data encoding="csv">).*?</data>', yaz, s, flags=re.S)
    lid = max(int(v) for v in re.findall(r'<(?:layer|group|objectgroup) id="(\d+)"', s)) + 1
    q = re.search(r'<layer id="\d+" name="Çit".*?</layer>\n', s, re.S)
    s = s[:q.end()] + '  <layer id="%d" name="%s" width="%d" height="%d">\n   <data encoding="csv">%s</data>\n  </layer>\n' % (
        lid, TASAN, W, H, csv(tasan)) + s[q.end():]
    s = re.sub(r'nextlayerid="\d+"', 'nextlayerid="%d"' % (lid + 1), s)
    open(tmx, 'w', encoding='utf-8', newline='\n').write(s)

    if minimap and os.path.exists(minimap):
        im = Image.open(minimap)
        px = np.array(im.convert('RGB'))
        assert px.shape[:2] == (H, W), 'minimap boyu'
        esk = px.copy()
        renk = np.median(np.array([esk[y, x] for x, y in F]), axis=0)
        for x, y in F - L:                                        ## eski çit pikseli: çitsiz komşuların ortası
            n = [esk[y + b, x + a] for a in range(-2, 3) for b in range(-2, 3)
                 if 0 <= x + a < W and 0 <= y + b < H and (x + a, y + b) not in F | L | set(kapi)
                 and bool(kapali[y + b, x + a]) != ((x, y) in acilan)]
            if n:
                px[y, x] = np.median(np.array(n), axis=0)
        for x, y in L - F:
            px[y, x] = renk
        Image.fromarray(px).convert(im.mode).save(minimap)
    print('8 yönlü çit %s: %d -> %d hücre, taşan %d, %d ayrı karo, kapanan %d, açılan %d, silinen süs hücresi %d' % (
        kid, len(F), len(L), int((tasan > 0).sum()), len(parca), len(kapanan), len(acilan), silinen))
    return cizgiler, resim


if __name__ == '__main__':
    kid = sys.argv[1]
    tmx = os.path.join(ROOT, 'harita', kid + '.tmx')
    md5 = os.path.join(ROOT, HARITA[kid]['md5'])
    assert hashlib.md5(open(tmx, 'rb').read()).hexdigest() == open(md5).read().strip(), 'TMX son yazımdan sonra değişmiş (Tiled?)'
    uygula(kid, tmx, os.path.join(ROOT, 'assets', 'ui', 'minimap_%s.png' % kid))
    open(md5, 'w').write(hashlib.md5(open(tmx, 'rb').read()).hexdigest())
