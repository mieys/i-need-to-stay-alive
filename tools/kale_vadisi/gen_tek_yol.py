# TEK YOLLU KALE VADİSİ (kullanıcı 2026-12-20 "kur"): ortada tek düz büyük yol, üstte Uçan Şeytan ormanı, altta geçilmez orman. Oyundaki harita BUDUR;
# gen_kale_vadisi.py eski iki koridorlu harita. Kullanım: python tools/kale_vadisi/gen_tek_yol.py [--write] -> tek_yol/onizleme_2.png ; --write: tmx + meta + minimap + sis
# KALE VADİSİ: Kale Kuşatması modunun tek parça kara haritası (kullanıcı çizimi 2026-12-19, cizim.jpg; LoL Twisted Treeline esini).
# Sol mavi = ev, sağ mavi = yaratık kalesi, turuncu = silah standları, kırmızı = düşman kuleleri, mor = Uçan Şeytan ini, kahverengi = engeller,
# yeşil = geçilmez sisli orman. Çizimde 5 px = 1 hücre (OX / OY kaydırma). Karolar, ev, kale, kıyı kuralları tools/dort_kose üreteçlerinden gelir;
# eski iki adalı harita (harita/iki_ada.tmx) ve üreteci olduğu gibi durur.
import hashlib
import math
import os
import random
import re
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dort_kose'))
if '--iki-ada' not in sys.argv:
    sys.argv.append('--iki-ada')
_norm = os.path.normpath


def _yeni_yol(p):
    """'Harita içerikleri' klasörü Masaüstü'ne taşınmış; .tsx dosyaları eski yeri gösteriyor"""
    q = _norm(p)
    i = q.find(os.sep + 'Harita içerikleri' + os.sep)
    return q if i < 0 or os.path.exists(q) else os.path.join(os.path.dirname(os.path.dirname(ROOT)), q[i + 1:])


os.path.normpath = _yeni_yol
import gen_dort_kose as G  # noqa: E402
import us_suru as U  # noqa: E402
import cit as C  # noqa: E402
import karanlik as KR  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, 'tools', 'col_ev'))
import gen_col_ev as CE  # noqa: E402

T = 16
HID = 'kale_vadisi'
OUT = os.path.join(HERE, 'tek_yol')
TMX = os.path.join(ROOT, 'harita', HID + '.tmx')
MD5 = os.path.join(HERE, 'son_yazim.md5')
META = os.path.join(ROOT, 'scripts', HID + '_meta.gd')
MINIMAP = os.path.join(ROOT, 'assets', 'ui', 'minimap_%s.png' % HID)
SIS = os.path.join(ROOT, 'assets', 'map', HID + '_sinir_karartma.png')
LEKE = os.path.join(ROOT, 'assets', 'map', HID + '_lanet.png')
SEED = 20261219
S, OX, OY = 5, 31, -37          ## çizim pikseli / hücre, kaydırma
W, H = 266, 142
PLAY = (32, 20, 202, 102)       ## oyun alanı (x, y, en, boy)
SIS_PX, SIS_RENK, SIS_MAX, SIS_ADIM = 4, (176, 192, 190), 0.62, 7.0

## açıklığın sınırı (çizim px), saat yönünde; x > 815 kısmını kale suru çizer
SINIR = [(37, 86), (37, 78), (37, 68), (37, 58), (42, 51), (52, 47), (66, 46), (78, 47), (84, 43), (87, 35), (94, 28), (106, 24), (120, 23), (133, 23), (146, 23),
         (160, 24), (171, 28), (177, 35), (180, 43), (184, 46), (190, 46), (190, 97), (184, 97), (172, 95), (152, 96), (133, 94), (112, 96), (92, 94), (74, 97), (56, 98), (44, 94)]
PLATO = {1: 'batı sırt', 2: 'doğu sırt', 3: 'ev arkası', 4: 'güney doğu'}
KORU = {10: 'a', 11: 'b', 12: 'c', 13: 'd', 14: 'e', 15: 'f', 16: 'g', 17: 'h', 18: 'i', 19: 'j', 20: 'k', 21: 'l', 22: 'm', 23: 'n', 24: 'o', 25: 'p', 26: 'r', 27: 's', 28: 't'}
KAYA_ASILI = 2                  ## plato tepesinin altına sarkan kaya yüzü (çizimdeki engel boyuna dahil)

EV_SOL, EV_TABAN = 62, 64       ## evin sol sütunu, en alt satırı (kapı sütunu 66)
EV_GID = 47000                  ## dış ev = çöl yarımadasının evi (kullanıcı 2026-12-20; iç ev aynı)
G.load_house_hamam = lambda: CE.load_house_col(EV_GID)
STANDLAR = []
KULELER = []
## yol kuleleri (kullanıcı 2026-12-20, ayak px): solda 4 bizim, sağda 2 düşman
## kullanıcı 2026-12-20: kuleler yolun ortasında, kardeşler ve rünler yok
BIZIM_KULELER = [(1392, 1180), (1776, 1180)]
YOL_KULELERI = [(2256, 1180), (2584, 1180), (2912, 1180)]
## ÜRETİM KAMPI (kullanıcı 2026-12-20), px (x orta, y ayak): işçi çadırları, asker üretici, kaynak deposu, satış arabası
KAPI = (37, 71, 74)             ## soldaki dik çitte orman kapısı: çit sütunu, üst / alt satır sınırı
CADIRLAR = [(680, 1010), (784, 962), (888, 1010)]
URETICI, DEPO, ARABA = (726, 1412), (884, 1412), (1010, 1420)
KAMP_IZ = {'cadir': (4, 2), 'uretici': (7, 4), 'depo': (5, 2), 'araba': (4, 2)}   ## taban (hücre: en, boy)
PATIKA = [(56, 73), (50, 72.6), (44, 72.8), (37, 72.5), (32, 72), (27, 73), (20, 72.4), (12, 73)]     ## kapıdan ormana işçi yolu
ISCI_AGAC = [(34, 67), (30, 66), (26, 67), (22, 66), (18, 67), (14, 66)]          ## işçilerin kestiği ağaçlar (gövde hücresi)
## rün kaldırımları (kullanıcı 2026-12-19): ad, merkez hücre, yarı en / boy (hücre, pay dahil)
RUNLER = []
BOSS = (133, 33, 11, 6.5)
YOL = [(48, 72.5), (80, 72.3), (110, 72.7), (140, 72.2), (170, 72.4), (190, 71.5)]
INE = [(123, 70), (123, 60), (124.5, 51), (130, 43), (132, 38)]
## orman yolları (hücre): kale kapısı -> ev yanı; engellerin ortasından geçer
## kale suru: yatay ad -> (x0, x1, y0), dikey (x, üst, alt)
YATAY = {'n1': (187, 209, 36), 'n2': (209, 221, 42), 'n3': (221, 229, 50), 's3': (221, 229, 90), 's2': (209, 221, 98), 's1': (187, 209, 104),
         'h2': (187, 210, 58), 'h3': (187, 194, 80)}
DIKEYLER = [(209, 'n1', 'n2'), (221, 'n2', 'n3'), (229, 'n3', 's3'), (221, 's3', 's2'), (209, 's2', 's1'), (187, 'n1', 'h2'), (187, 'h3', 's1')]
MAZGAL = [('n1', (191, 198, 204)), ('n2', (213, 217)), ('n3', (225,)), ('s3', (225,)), ('s2', (213, 217)), ('s1', (191, 198, 204)), ('h3', (190,))]
KALE = (191, 55)
AVLU = (199, 70)                ## taş zeminin dolum başlangıcı
KAPILAR = [(187, 61, 81)]          ## taş zeminin batı sınırı: kapı sütunu, satır aralığı


def hx(px):
    return px / S + OX


def hy(py):
    return py / S + OY


def yumusak(pts, n=3, kapali=True, hucre=False):
    p = list(pts) if hucre else [(hx(a), hy(b)) for a, b in pts]
    for _ in range(n):
        q = [] if kapali else [p[0]]
        for i in range(len(p) if kapali else len(p) - 1):
            a, b = p[i], p[(i + 1) % len(p)]
            q += [(a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75)]
        p = q if kapali else q + [p[-1]]
    return p


def cokgen(p):
    im = Image.new('L', (W * 4, H * 4), 0)
    ImageDraw.Draw(im).polygon([(x * 4, y * 4) for x, y in p], fill=255)
    return np.array(im).reshape(H, 4, W, 4).mean(axis=(1, 3)) > 127


def cizim_engelleri():
    e = lambda cx, cy, rx, ry: [(cx + rx * math.cos(k * math.pi / 12), cy + ry * math.sin(k * math.pi / 12)) for k in range(24)]
    c = {1: [[(91, 52), (97, 50), (106, 52), (112, 50), (117, 51), (117, 55), (112, 58), (104, 57), (95, 58), (91, 56)]],
         2: [[(136, 52), (142, 50), (151, 51), (160, 52), (169, 50), (174, 52), (174, 57), (166, 58), (157, 57), (148, 58), (140, 57), (136, 55)]],
         3: [e(80, 55, 4.5, 4)], 4: [e(140, 88, 7, 3.2)],
         10: [e(115.5, 45, 3.6, 2.4)], 11: [e(149, 42, 4, 3.4)], 12: [e(93, 41, 3, 4)], 13: [e(166, 43.5, 5, 2.6)], 14: [e(151, 29, 4.5, 2.4)], 15: [e(171, 34.5, 2.6, 3.6)],
         16: [e(117, 28.5, 3.2, 2)], 17: [e(120, 89, 5, 3)], 18: [e(78, 88, 4, 3)], 19: [e(88, 47, 2.6, 2.6)],
         20: [e(107, 46.5, 3.4, 2.2)], 21: [e(158, 46, 3.6, 2.2)], 22: [e(141, 47, 2.6, 2)], 23: [e(164, 28, 3, 1.8)], 24: [e(99, 29.5, 2.4, 1.8)], 25: [e(156, 40.5, 2.6, 1.8)],
         26: [e(99, 88, 4.4, 2.8)], 27: [e(163, 88, 4, 2.6)], 28: [e(104, 33, 3, 1.8)]}
    return {k: np.any([cokgen(p) for p in v], axis=0) for k, v in c.items()}


def ac(m, k=3):
    """k x k yapı elemanıyla açma: plato karosunun çizemeyeceği ince dilleri siler"""
    er = np.zeros_like(m)
    for y in range(H - k + 1):
        for x in range(W - k + 1):
            er[y, x] = m[y:y + k, x:x + k].all()
    out = np.zeros_like(m)
    for y, x in zip(*np.nonzero(er)):
        out[y:y + k, x:x + k] = True
    return out


def kapa(m, k=2):
    pad = G._dilate8
    a = m
    for _ in range(k):
        a = pad(a)
    for _ in range(k):
        a = ~pad(~a)
    return a


BOYA = [lambda g, x, y: g]      ## ağaç karosu -> lanetli kopyası (main doldurur)


def koy(m, katman, st, cx, by, yasak, dolu):
    h = G.stamp_cells(st, cx, by)
    if any(not (0 <= x < W and 0 <= y < H) or yasak[y, x] or dolu[y, x] for x, y, _ in h):
        return None
    for x, y, g in h:
        m.g[katman][y, x] = BOYA[0](g, cx, by)
        dolu[y, x] = True
    return [(x, y) for x, y, _ in h]


def koru(m, ist, alan, r, dolu):
    """ağaç kümesi engeli: ağaçlar birbirine değmez, boşluk çalı; alanın alt satırı yürünür kalır (engel hücresi gövde merkezine bakar)"""
    trees, shrubs, _ = G.load_stamps()
    say = ist.koru(m, KORU_KATMAN + ['Animasyonsuz çalılar'], alan, r, trees, shrubs, dolu)
    w = m.g['Orman parçaları']
    for y, x in zip(*np.nonzero(alan)):
        if alan[y + 1, x] and not w[y, x]:
            w[y, x] = G.WALL_INVIS
    return say


ORMAN_KATMAN = ['Dış orman %d' % k for k in range(1, 5)]
TEPE = 'Dış orman tepe'
KORU_KATMAN = ['Ağaç 0', 'Ağaç 1', 'Ağaç 2']
BRUSH = [(84, 61.5, 4, 2.4), (112, 61.8, 4.4, 2), (148, 61.8, 4.4, 2), (110, 84, 4, 2), (152, 85, 4, 2.2), (158, 35, 4, 2.6), (95, 33, 3, 2.4), (145, 47, 3.4, 2), (54, 91, 4, 2.4)]


def sur_dibi(m, ist, duvar, dis, trees, shrubs, dolu):
    """sura değen dış orman ağaçları sökülür, boşluk sura değmeyenlerle dolar (kendi rastgelesi: haritanın kalanı aynı)"""
    sur_px = KR.buyut(np.kron(duvar.astype(np.uint8), np.ones((T, T), np.uint8)) > 0, 3)
    sok = 0
    for st, x, y, k in ist.kayit:
        x0, y0, mk, _ = ist.maske(st)
        s = np.s_[(y + y0) * T:(y + y0) * T + mk.shape[0], (x + x0) * T:(x + x0) * T + mk.shape[1]]
        if (sur_px[s] & mk).any():
            for a, b, _ in G.stamp_cells(st, x, y):
                m.g[k][b, a] = 0
            sok += 1
        else:
            dolu[s] |= mk
    dolu |= sur_px
    yan = duvar.copy()
    for _ in range(8):
        yan = G._dilate8(yan)
    return sok, ist.orman(m, ORMAN_KATMAN, dis & yan, random.Random(SEED + 7), trees, shrubs, dolu)


def sok_ortulen(m, katmanlar_, ortu, esik=0):
    """örtülen (px maskesi) çiçek / ot / çalı öbeğini bütünüyle kaldırır"""
    n = 0
    hucre = ortu.reshape(H, T, W, T).sum(axis=(1, 3)) > esik
    for k in katmanlar_:
        g = m.g[k]
        yigin = [(int(y), int(x)) for y, x in zip(*np.nonzero((g != 0) & hucre))]
        while yigin:
            y, x = yigin.pop()
            if not (0 <= y < H and 0 <= x < W) or not g[y, x]:
                continue
            g[y, x] = 0
            n += 1
            if k != 'Çiçekler 1':
                yigin += [(y + a, x + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]
    return n


def calilik(m, engel, r):
    ok = (m.g['Zemin Çimen'] == G.GRASS) & ~engel
    for k in ('Animasyonsuz çalılar', 'Ağaç 0', 'Ağaç 1', 'Ağaç 2', 'Orman parçaları', 'Orman parçaları 2', TEPE):
        ok &= m.g[k] == 0
    yy, xx = np.mgrid[0:H, 0:W]
    n = 0
    tum = np.zeros((H, W), bool)
    for cx, cy, rx, ry in BRUSH:
        b = ok & (((xx + .5 - cx) / rx) ** 2 + ((yy + .5 - cy) / ry) ** 2 <= 1.0)
        for _ in range(3):
            for y, x in zip(*np.nonzero(b)):
                if int(b[y - 1, x]) + int(b[y + 1, x]) + int(b[y, x - 1]) + int(b[y, x + 1]) <= 1:
                    b[y, x] = False
        if b.sum() >= G.BRUSH_MIN:
            tum |= b
            n += 1
    lay = m.g[G.BRUSH_LAYER]
    var = {}
    for y, x in zip(*np.nonzero(tum)):
        mask = sum(b for b, (dx, dy) in ((1, (0, -1)), (2, (0, 1)), (4, (-1, 0)), (8, (1, 0))) if not tum[y + dy, x + dx])
        v = r.choice([q for q in range(4) if q not in (var.get((x - 1, y)), var.get((x, y - 1)))])
        var[(x, y)] = v
        lay[y, x] = G.BRUSH_FIRSTGID + v * 16 + mask
        for k in ('Çiçekler 1', 'Orman parçaları 3', 'Çalılar'):
            m.g[k][y, x] = 0
    return n, int(tum.sum())


def sur(m, r):
    U.YATAY, U.DIKEYLER, U.MAZGAL = YATAY, DIKEYLER, MAZGAL
    duvar = np.zeros((H, W), bool)
    engel = np.zeros((H, W), bool)
    taban = []
    for x0, x1, y0 in YATAY.values():
        duvar[y0:y0 + 5, x0 - 1:x1 + 2] = True
        engel[y0 + 1:y0 + 4, x0:x1 + 1] = True
        taban.append((x0 - 1, y0, x1 - x0 + 3, 5, (y0 + 5) * T - 6))
    for x, a, b in DIKEYLER:
        ya, yb = YATAY[a][2] + 5, YATAY[b][2]
        duvar[ya:yb, x - 1:x + 2] = True
        engel[YATAY[a][2] + 1:yb + 4, x] = True
        if yb > ya:
            taban.append((x - 1, ya, 3, yb - ya, (yb + 5) * T - 6))
    kapi = duvar.copy()
    for x, y0, y1 in KAPILAR:
        kapi[y0:y1 + 1, x] = True
    ic = np.zeros((H, W), bool)
    st = [AVLU]
    while st:
        x, y = st.pop()
        if ic[y, x] or kapi[y, x]:
            continue
        ic[y, x] = True
        assert 180 < x < 235 and 20 < y < 120, 'surda delik var: %d,%d' % (x, y)
        st += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return duvar, engel, taban, ic


def sur_ciz(m, r, engel, taban, ic, duvar):
    ox, oy = KALE
    order, cells = G.load_castle()
    for name in order:
        for dx, dy, gid in cells[name]:
            if (name == 'Kale kule' and dx in U.KALE_UCLARI) or (name, dx, dy) in U.KALE_COP:
                continue
            m.g[name][oy + dy, ox + dx] = gid
    G.KALE_AT = KALE
    yukari = {k: set() for k in YATAY}
    asagi = {k: set() for k in YATAY}
    for x, a, b in DIKEYLER:
        asagi[a].add(x)
        yukari[b].add(x)
    for ad in YATAY:
        U._yatay(m, r, ad, yukari[ad], asagi[ad])
    for x, a, b in DIKEYLER:
        U._dikey(m, x, YATAY[a][2] + 5, YATAY[b][2])
    for ad, xs in MAZGAL:
        y = YATAY[ad][2] + 3
        for x in xs:
            for dy in (0, 1):
                for dx in (0, 1):
                    m.g[U.UST][y + dy, x + dx] = U.SUR + (7 + dy) * 21 + 10 + dx
    asinmis = np.zeros((H, W), bool)
    yy, xx = np.mgrid[0:H, 0:W]
    zemin = ic | duvar
    hucre = list(zip(*np.nonzero(ic)))
    for _ in range(26):
        cy, cx = r.choice(hucre)
        asinmis |= ((xx - cx) / r.uniform(2.0, 4.5)) ** 2 + ((yy - cy) / r.uniform(1.4, 3.0)) ** 2 <= 1.0
    z = m.g[U.ZEMIN]
    icbant = ic | (duvar & G._dilate8(ic))
    for y, x in zip(*np.nonzero(icbant)):
        z[y, x] = U.GID_ESKI[y % 6][x % 12] if asinmis[y, x] else U.GID_DUZ[y % 3][x % 3]
    ## avluda taşı sökülmüş çimenli köşeler (kenarı seyrelen taş)
    for cx, cy, rx, ry in BAHCE:
        d = ((xx + .5 - cx) / rx) ** 2 + ((yy + .5 - cy) / ry) ** 2
        for y, x in zip(*np.nonzero((d <= 1.0) & ic)):
            z[y, x] = r.choice(U.SACIK) if d[y, x] > 0.55 and r.random() < 0.8 else 0
    ## kapı önü: taşlar toprağa doğru seyrelir
    for x, y0, y1 in KAPILAR:
        for d in range(0, 7):
            for y in range(y0, y1 + 1):
                if not z[y, x - d] and r.random() < 0.95 - 0.14 * d:
                    z[y, x - d] = r.choice(U.SACIK)
    engel[oy + 4:oy + 7, ox + G.KALE_SOL + 1:ox + G.KALE_SAG] = True
    engel[oy + 7:oy + 9, ox + 2:ox + 12] = True
    engel[oy + 9, ox + 4:ox + 10] = True
    w = m.g['Orman parçaları']
    w[engel & (w == 0)] = G.WALL_INVIS
    m.occ |= zemin
    gen = G.KALE_SAG - G.KALE_SOL + 1
    return [(ox + 4, oy, 6, 12, (oy + 11) * T - 4), (ox + 2, oy, 10, 12, (oy + 9) * T + 4), (ox + G.KALE_SOL, oy, gen, 12, (oy + 8) * T - 6)] + taban


def ulasilan(bos):
    gor = np.zeros_like(bos)
    st = [(G.SPAWN[0], G.SPAWN[1] + 1)]
    while st:
        x, y = st.pop()
        if not (0 <= x < W and 0 <= y < H) or gor[y, x] or not bos[y, x]:
            continue
        gor[y, x] = True
        st += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return gor


def sis_dokusu(acik):
    R = SIS_PX
    big = np.kron(acik.astype(np.uint8), np.ones((R, R), np.uint8)) > 0
    lim = int(math.ceil(SIS_ADIM * R))
    d2 = np.full(big.shape, lim * lim + 1, np.int32)
    hh, ww = big.shape
    for dy in range(-lim, lim + 1):
        for dx in range(-lim, lim + 1):
            q = dx * dx + dy * dy
            if q > lim * lim:
                continue
            src = big[max(0, dy):hh + min(0, dy), max(0, dx):ww + min(0, dx)]
            dst = d2[max(0, -dy):hh + min(0, -dy), max(0, -dx):ww + min(0, -dx)]
            np.minimum(dst, np.where(src, q, dst), out=dst)
    t = np.clip(np.sqrt(d2) / float(lim), 0.0, 1.0)
    a = SIS_MAX * t * t * (3.0 - 2.0 * t)
    rgba = np.zeros(a.shape + (4,), np.uint8)
    rgba[..., :3] = SIS_RENK
    rgba[..., 3] = np.round(a * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')


def sinir():
    """orman sınırı eğrisi, iki ucu sura dayanır (güneydoğudan batı üzerinden kuzeydoğuya)"""
    p = [q for q in yumusak(SINIR, 3, True, True) if q[0] < 181]
    i = max(range(len(p)), key=lambda k: math.dist(p[k], p[(k + 1) % len(p)]))
    p = p[i + 1:] + p[:i + 1]
    if p[0][1] < p[-1][1]:
        p = p[::-1]
    return [(186, 97)] + p + [(186, 46)]


def kamp_kutulari():
    """kampın taban hücreleri (x0, y0, x1, y1 dahil)"""
    out = []
    for tur, liste in (('cadir', CADIRLAR), ('uretici', [URETICI]), ('depo', [DEPO]), ('araba', [ARABA])):
        en, boy = KAMP_IZ[tur]
        for x, y in liste:
            x0, y1 = round(x / T - en / 2), (y - 1) // T
            out.append((x0, y1 - boy + 1, x0 + en - 1, y1))
    return out


def katmanlar():
    out = []
    for grp, ad in G.LAYERS:
        if grp in ('Su', 'Köprü'):
            continue
        out.append((grp, ad))
        if ad == 'Orman parçaları':
            out.append((grp, SIS_ORMANI))   ## yalnız oyuncuya engel (terrain_collision.gd FOREST_PLAYER_ONLY_LAYER)
        if ad == 'Orman parçaları 2':
            out.append((grp, TEPE))         ## tepenin çimeni oyunda z 2 (forest_canopy.gd): üstündeki ağaçlar ayrı katman
        if ad == 'Orman parçaları 3':
            out += [('Orman parçaları', k) for k in ORMAN_KATMAN] + [('Çit', 'Çit')]
        if ad == 'Ağaç 0':
            out += [(grp, 'Ağaç 1'), (grp, 'Ağaç 2')]
    return out


def vec(x, y):
    return 'Vector2(%d, %d)' % (round(x), round(y))


def vec(x, y):
    return 'Vector2(%d, %d)' % (round(x), round(y))


def meta_yaz(path, taban, kutular, agaclar, mesale, isci):
    a0, b0, a1, b1 = DOGUS_ALAN
    sx, sy = G.SPAWN
    yol = lambda pts: '[%s]' % ', '.join(vec(x * T, y * T) for x, y in pts)
    cx, cy = BOSS[0], BOSS[1]
    satir = ['extends RefCounted', '', '',
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % PLAY,
             'const SPAWN := %s' % vec(sx * T + 8, sy * T + 8),
             'const YARATIK_USSU := Rect2(%d, %d, %d, %d)' % (a0 * T, b0 * T, (a1 - a0 + 1) * T, (b1 - b0 + 1) * T),
             'const KALE := Rect2(%d, %d, %d, %d)' % (2992, 992, 136, 192),       ## yalnız eski kuşatma (legacy_siege) çekirdeğinin yeri; çizimi yok
             'const DOGU_ORMANI := Rect2(%d, %d, %d, %d)' % (188 * T, ORMAN_DOGU[1] * T, (ORMAN_DOGU[0] - 188) * T, (ORMAN_DOGU[2] - ORMAN_DOGU[1]) * T),
             'const SILAH_STANDLARI: Array[Vector2] = [%s]' % ', '.join(vec((x + 1) * T, (y + 1) * T) for x, y in STANDLAR),
             'const RUN_KALDIRIMLARI: Array = [%s]' % ', '.join('["%s", %s]' % (ad, vec(x * T, y * T)) for ad, x, y, _, _ in RUNLER),
             'const KULELER: Array[Vector2] = [%s]' % ', '.join([vec(x * T, (y + 1) * T) for x, y in KULELER] + [vec(*q) for q in YOL_KULELERI]),
             'const BIZIM_KULELER: Array[Vector2] = [%s]' % ', '.join(vec(*q) for q in BIZIM_KULELER),
             'const MESALELER: Array[Vector2] = [%s]' % ', '.join(vec(*q) for q in mesale),
             'const KAMP := {"cadirlar": [%s], "uretici": %s, "depo": %s, "araba": %s, "kapi": %s, "patika": [%s], "agaclar": [%s]}' % (
                 ', '.join(vec(*q) for q in CADIRLAR), vec(*URETICI), vec(*DEPO), vec(*ARABA), vec(KAPI[0] * T, (KAPI[1] + KAPI[2]) * T // 2),
                 ', '.join(vec(x * T, y * T) for x, y in PATIKA), ', '.join(vec(*q) for q in isci)),
             'const KALE_TABANLARI: Array = [%s]' % ', '.join('[Rect2i(%d, %d, %d, %d), %d]' % t for t in taban),
             'const YOLLAR: Array = [%s, %s]' % (yol(UST_YOL), yol(ALT_YOL)),
             'const ORMAN_KAMPLARI: Array[Vector2] = []',
             'const ORMAN_AGACLARI: Array = [%s]' % ', '.join('[Vector2(%g, %g), [%s]]' % (x, y, ', '.join('Vector2i(%d, %d)' % c for c in h)) for x, y, h in agaclar),
             'const ORMAN_KUTULARI: Array[Vector2] = [%s]' % ', '.join(vec(x * T + 8, y * T + 12) for x, y in kutular),
             'const ORMAN_BOSS_ALANLARI: Array[Vector2] = [%s]' % vec(cx * T, cy * T),
             'const BOSS_INI: Array[Vector2] = [%s]' % ', '.join(vec(x * T, y * T) for x, y in IN)] + KR.oyuna_yaz()
    open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(satir) + '\n')


BAHCE = []                      ## avludaki ağaçlı çimen köşeler kalktı (kullanıcı 2026-12-20)
DOGUS = (4, 14, 12, 18)         ## yaratık doğuş hücreleri, KALE'ye göre (x0, y0, x1, y1 dahil): kapının önü
KUTULAR = [(155, 36), (161, 33), (163, 38), (157, 32), (96, 47), (106, 38), (110, 36), (84, 92), (126, 84), (151, 90), (176, 61), (114, 33)]
TEK_AGAC = 60
## DOĞU ORMANI (kullanıcı 2026-12-23: "kaleyi ve duvarlarını kaldır, yaratıklar sağdan ormandan rastgele çıksın"): açıklığın doğu kenarı ağaçlık.
## Yaratık içinden yürür, oyuncu giremez ("Sis ormanı" katmanı). USTTE / ALTTA = ağaçlığın satır sınırı, DOGUS_SUTUN = doğuş sütunları.
ORMAN_DOGU = (203, 47, 96)
DOGUS_ALAN = (191, 51, 200, 92)
SIS_ORMANI = 'Sis ormanı'
## yaratıkların yürüyüşü: aynı yolun üst ve alt şeridi (kuleler ortada durur)
UST_YOL = [(183, 69.4), (170, 68.8), (140, 68.6), (110, 69), (90, 68.8), (78, 69.5)]
ALT_YOL = [(183, 76.4), (170, 76.4), (140, 76.4), (110, 76.6), (90, 76.2), (78, 74)]
IN = [(BOSS[0] + 14 * math.cos(k * math.pi / 6), BOSS[1] + 1 + 9.5 * math.sin(k * math.pi / 6)) for k in range(12)]



def setler():
    """KR.setler'in yazmayan hali: Lanetli karo takımları zaten var"""
    kay, ilk = [], 48000
    for fg, src in list(G.TILESETS):
        if src in G.STAMP_SETS:
            n = int(re.search(r'tilecount="(\d+)"', open(os.path.join(ROOT, 'harita', src), encoding='utf-8').read()).group(1))
            kay.append((fg, fg + n, ilk - fg))
            G.TILESETS.append((ilk, 'Kale/Lanetli %d.tsx' % len(kay)))
            ilk += n + 100
    return kay


def lanet(W_, H_, k=1):
    yy, xx = np.mgrid[0:H_ * k, 0:W_ * k] / float(k)
    return np.zeros_like(xx)          ## kullanıcı 2026-12-23: sağ taraf mor değil, her yer aynı renk


KR.lanet = lanet
KR.MOR = False
KR.YER = [
    ('alevli', 177.5, 63), ('alevli', 177.5, 84), ('kafa_cubuk', 172, 64.8), ('kafa_cubuk', 172, 80.8), ('kafa_sirik', 167, 64.8), ('kafa_sirik', 167, 80.8),
    ('kafa_cubuk', 161, 64.8), ('kafa_cubuk', 161, 80.8), ('carpi', 169.5, 63), ('carpi', 169.5, 83.4),
    ('put', 221, 71), ('alevli', 215.5, 70), ('alevli', 226.5, 70), ('lahit_kirik', 215, 75.5), ('lahit_bos', 217.6, 79.6), ('lahit_dolu', 221, 81.4),
    ('lahit_bos', 224.4, 79.6), ('lahit_dolu', 226, 75.5), ('disk', 221, 75.4), ('kafa_yigin', 218.9, 71.6), ('kafa_yigin', 223.4, 71.4), ('iskelet3', 213.4, 78.4), ('kafa', 219, 76),
    ('lahit_kapak', 225.5, 60), ('lahit_kapali', 222, 60), ('lahit_kapali', 218.6, 60), ('lahit_dolu', 222, 65), ('lahit_kapali', 225.5, 65), ('lahit_yan', 217, 52), ('rahip', 213.6, 51), ('iskelet1', 218.8, 64),
    ('lahit_yan', 204, 47), ('lahit_yan', 198, 47), ('rahip', 201, 46), ('rahip', 194, 46), ('iskelet2', 196, 52),
    ('kizil_cadir', 224, 88), ('kizil_ortu', 214.6, 95), ('sandik2', 218.4, 94.6), ('sandik1', 225.4, 83.6), ('balta', 219.6, 89.2), ('kalkan', 218.6, 87.6), ('boynuzlu_kafa', 211.6, 94), ('sancak', 218.6, 93), ('kilic', 219.6, 92.4),
    ('kizil_cadir', 200, 98), ('sandik2', 205, 98), ('kafa_yigin', 193, 98),
    ('zincir1', 199.5, 40.9), ('duvar_alev', 205, 40.6), ('duvar_alev', 194, 40.6), ('duvar_alev', 211.2, 46.6), ('zincir3', 215, 46.9), ('duvar_alev', 219, 46.6), ('duvar_alev', 223, 54.6), ('zincir1', 227, 54.9),
    ('zincir2', 208, 62.9), ('duvar_alev', 206, 62.6), ('sancak', 194, 68.4), ('sancak', 203.6, 68.4), ('iskelet2', 207.4, 84), ('kafa_yigin', 200, 90), ('iskelet1', 203, 87), ('disk', 206, 76),
    ('sovalye', 178, 60), ('iskelet1', 175.6, 59), ('kilic', 173, 61.6), ('kalkan', 179, 57), ('migfer', 176, 57), ('iskelet3', 168, 61), ('iskelet2', 178.6, 54), ('balta', 174, 55),
    ('dev_iskelet', 178, 92), ('kilic', 171.6, 92), ('iskelet3', 170, 84.6), ('migfer', 183, 88), ('kafa', 181, 85),
    ('asili_kucuk', 173, 86), ('calik2', 172.6, 60), ('calik1', 166, 61), ('kuru2', 157, 92), ('calik2', 168, 91.6), ('calik2', 154, 81.4),
    ('kedi_totem', 120.6, 39), ('dev_kafa', 145.4, 39), ('boynuz2', 127, 42), ('boynuz1', 139.6, 42), ('kuyruk', 121.6, 41), ('kafa_yigin', 142, 41.6), ('iskelet2', 130, 40.6), ('kazan', 146, 36), ('kafa', 137, 40.8), ('asili', 143, 28), ('kuru2', 122, 28.4),
    ('harabe1', 130, 91), ('harabe2', 112, 89), ('kirik_heykel', 97, 37), ('tas_bilge', 116, 37), ('tas_el', 100, 45), ('heykel_yilan', 88, 88),
    ('kutuk2', 74.6, 58), ('mantar1', 72, 52), ('tomruk', 48, 53), ('mantar3', 44, 81), ('kutuk1', 70, 94), ('mantar2', 48.6, 93), ('mantar4', 92, 64), ('tomruk', 126, 62),
]


KR.YER = [q for q in KR.YER if q[1] < 184]      ## kale avlusunun nesneleri kaleyle birlikte kalktı


def dogu_kenar(yy):
    """açıklığın doğu kenarı (sütun): düz çizgi değil, ağaçlık girintili çıkıntılı"""
    return 186.6 + 1.5 * np.sin(yy / 4.3 + 0.6) + 0.9 * np.sin(yy / 1.9)


def citsiz_yasak(cit_im):
    """ağaçlığın ağaçları çite binmesin (px)"""
    return KR.buyut(np.array(cit_im)[..., 3] > 0, 3).astype(np.uint8)


def dogu_ormani(m, ist, bant, toprak, dolu):
    """yaratıkların içinden çıktığı ağaçlık: derinlik sıralı ağaçlar, gövdeler arasında en az iki hücre geçit; yolun ağzı açık"""
    r = random.Random(SEED + 11)
    trees, shrubs, _ = G.load_stamps()
    yer = []
    yol = G._dilate8(toprak)
    hucre = [(int(y), int(x)) for y, x in zip(*np.nonzero(bant & ~yol))]
    r.shuffle(hucre)
    for y, x in hucre:
        if any(abs(x - a) < 5 and abs(y - b) < 4 for b, a in yer):
            continue
        st = r.choice(trees)
        if any(yol[min(b, H - 1), a] for a, b, _ in G.stamp_cells(st, x, y) if b >= y - 1):
            continue
        if ist.sigdir(m, KORU_KATMAN, st, x, y, 260, dolu):
            yer.append((y, x))
    return len(yer)


def main():
    os.makedirs(OUT, exist_ok=True)
    G.W, G.H = W, H
    G.PX0, G.PY0, G.PW, G.PH = PLAY
    G.LAYERS[:] = katmanlar()
    if not any(g == C.CIT_GID for g, _ in G.TILESETS):
        G.TILESETS.append((C.CIT_GID, C.CIT_TSX.replace(os.sep, '/')))
        G.TILESETS.append((EV_GID, CE.EXT_TSX))
    r = random.Random(SEED)
    G.rng = random.Random(SEED + 1)
    m = G.Map()
    m.land = np.ones((H, W), bool)
    m.coast = np.zeros((H, W), bool)
    G.FOREST_ALL = np.zeros((H, W), bool)
    for k in ('Su ayrıntılar 2', 'Su ayrıntılar 3'):
        m.g[k] = np.zeros((H, W), np.int64)
    m.g['Zemin Çimen'][:] = G.GRASS

    eski_duvar, _, _, eski_ic = sur(m, r)       ## yalnız batıdaki ağaç dizilişi aynı kalsın diye (rastgele sıra)
    duvar, ic, taban = np.zeros((H, W), bool), np.zeros((H, W), bool), []
    cit_yol = C.sekiz_yon(sinir())
    direk = C.direkler(cit_yol)
    kx0, ky0, ky1 = KAPI
    agiz = lambda p: abs(p[0] - kx0 * T) < 8 and ky0 * T < p[1] < ky1 * T
    assert sum(agiz(p) for p in direk) >= 4, 'kapı dik çitin üstünde değil'
    cit_im = Image.new('RGBA', (W * T, H * T), (0, 0, 0, 0))
    kes = [i for i, p in enumerate(direk) if agiz(p)]
    C.cit_ciz(cit_im, direk[:kes[0]])
    C.cit_ciz(cit_im, direk[kes[-1] + 1:])
    mesale = C.mesale_yerleri(direk, (kx0 * T, ky0 * T, ky1 * T))
    yy, xx = np.mgrid[0:H, 0:W]
    genis = cokgen(cit_yol + [(200, 46), (200, 97)])
    eski = (genis & (xx < 188)) | eski_ic | eski_duvar
    G.tidy(eski)
    ox1, oy0, oy1 = ORMAN_DOGU
    acik = genis & (xx < dogu_kenar(yy))
    G.tidy(acik)
    bant = ~acik & (xx >= 180) & (xx < ox1 + 1.4 * np.sin(yy / 3.7)) & (yy >= oy0) & (yy < oy1) & (genis | (xx >= 187))
    dis = ~acik & ~bant

    ## engeller
    parca = cizim_engelleri()
    P = np.zeros((H, W), bool)
    for k in PLATO:
        q = kapa(parca[k], 1)
        ust = q.copy()
        for d in range(1, KAYA_ASILI + 1):      ## sarkan kaya yüzü çizimin içinde kalsın
            ust &= np.vstack([q[d:], np.zeros((d, W), bool)])
        P |= ac(ust, 3)
    P = ac(G.tidy(P), 3)
    G.build_plateaus(m, {}, P)
    korular = {k: ac(kapa(parca[k], 1), 2) for k in KORU}

    ## ev
    ev = G.load_house_hamam()
    hc = [c for q in ev.values() for c in q]
    G.HAMAM_AT = (EV_SOL, EV_TABAN - max(y for _, y in hc))
    kapi = sorted({x for x, _ in ev['ev kapı']})
    kx = EV_SOL + kapi[(len(kapi) - 1) // 2]
    x0, x1 = EV_SOL, EV_SOL + max(x for x, _ in hc)
    y0 = G.HAMAM_AT[1]
    G.HOUSE_BOX = (x0, y0, x1, EV_TABAN)
    G.SPAWN = (kx, EV_TABAN + 2)
    m.occ[y0 - 1:EV_TABAN + 2, x0 - 1:x1 + 2] = True

    ## toprak: yollar + ev önü + boss ini + orta düzlük
    toprak = np.zeros((H, W), bool)
    for yol, kal in ((yumusak(YOL, 2, False, True), 6.2), (yumusak(INE, 2, False, True), 2.3)):
        for a, b in zip(yol, yol[1:]):
            G._thick_line(toprak, a, b, kal)
    yy, xx = np.mgrid[0:H, 0:W]
    for cx, cy, rx, ry in [BOSS, (kx + .5, EV_TABAN + 2.5, 5, 2.6), ]:
        toprak |= ((xx + .5 - cx) / rx) ** 2 + ((yy + .5 - cy) / ry) ** 2 <= 1.0
    koru_tum = np.zeros((H, W), bool)
    for a in korular.values():
        koru_tum |= a
    kapali = G._dilate8(m.P | m.R | koru_tum) | G._dilate8(dis)
    toprak &= ~kapali
    toprak &= (xx < 183) | (np.abs(yy + .5 - 72.0) < 6.2 * np.clip(1.0 - (xx - 183) / 17.0, 0, 1))      ## yol ağaçlıkta daralıp biter
    toprak = ac(toprak, 3)
    patika = np.zeros((H, W), bool)
    pat = yumusak(PATIKA, 2, False, True)
    for a, b in zip(pat, pat[1:]):
        G._thick_line(patika, a, b, 2.1)
    toprak = ac(toprak | patika, 3)
    G.FORCE_DIRT = toprak
    G.DIRT_PATCHES = 0
    print('toprak', G.carve_dirt(m))

    ## ağaçlar
    ist = C.Istif(G, W, H)
    ist.boya = BOYA[0]
    trees, shrubs, rocks = G.load_stamps()
    im = Image.new('L', (W * T, H * T), 0)
    ImageDraw.Draw(im).polygon([(x * T, y * T) for x, y in cit_yol], fill=255)
    dolu = np.array(im) > 0
    c_ = np.array(cit_im)[..., 3] > 0
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            dolu |= np.roll(c_, (dy, dx), (0, 1))
    for x, y in mesale:                     ## alevin arkası boş kalsın
        dolu[y - 46:y, x - 9:x + 10] = True
    dolu |= np.kron(G._dilate8(m.dirt_zone & dis).astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    ic_dolu = np.zeros_like(dolu)
    isci = []
    orta = [t for t in trees if 900 < ist.maske(t)[2].sum() < 1700] or trees
    for x, y in ISCI_AGAC:
        st = next((t for t in r.sample(orta, len(orta)) if ist.sigdir(m, ORMAN_KATMAN, t, x, y, 400, dolu)), None)
        assert st is not None, ('işçi ağacı sığmadı', x, y)
        dolu[(y + 1) * T:71 * T, x * T - 12:x * T + 28] = True      ## ağaçla yol arası boş
        isci.append(((x - st['w'] // 2 + st['w'] / 2.0) * T, (y + 1) * T - 4))
    dolu |= np.kron(bant.astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    print('dış orman', ist.orman(m, ORMAN_KATMAN, ~eski, r, trees, shrubs, dolu))
    print('kalenin yerine orman', ist.orman(m, ORMAN_KATMAN, dis & eski, random.Random(SEED + 7), trees, shrubs, dolu))
    dogu_dolu = citsiz_yasak(cit_im) > 0
    print('doğu ormanı ağacı', dogu_ormani(m, ist, bant, m.dirt_zone, dogu_dolu))
    for x, y in direk:
        m.occ[y // T - 3:y // T + 3, x // T - 2:x // T + 3] = True
    for k, a in korular.items():
        print(KORU[k], koru(m, ist, a, r, ic_dolu))
        m.occ |= G._dilate8(a)
    kutular = kamp_kutulari()
    kamp = np.zeros((H, W), bool)           ## kampın çevresi: tek ağaç / çalı / süs yok
    for a0, b0, a1, b1 in kutular:
        kamp[b0 - 5:b1 + 2, a0 - 1:a1 + 2] = True
    m.occ |= kamp
    ## tepelerin üstüne seyrek ağaç / çalı (yalnız gövdesi plato içinde kalan)
    trees, shrubs, rocks = G.load_stamps()
    ic_p = m.P & ~G._dilate8(~m.P)
    tepe = [(int(y), int(x)) for y, x in zip(*np.nonzero(ic_p))]
    r.shuffle(tepe)
    dolu = np.zeros((H, W), bool)
    konan = []
    for y, x in tepe:
        if any(math.hypot(x - a, (y - b) * 1.4) < 5.5 for a, b in konan):
            continue
        if koy(m, TEPE, r.choice(trees if r.random() < .75 else shrubs), x, y, ~G._dilate(m.P, 2), dolu):
            konan.append((x, y))
    print('tepe ağacı', len(konan))
    ## dışı kapat
    w = m.g['Orman parçaları']
    for y, x in zip(*np.nonzero(dis)):
        if not w[y, x]:
            w[y, x] = G.WALL_INVIS
    m.g[SIS_ORMANI][bant] = G.WALL_INVIS
    ## güney çiti: ayak gövde merkezinin ~13 px altında; çit hücresi + üstündeki satır kapalı (çitin üstüne basılmasın)
    citli = np.array(cit_im)[..., 3].reshape(H, T, W, T).any(axis=(1, 3))
    for y, x in zip(*np.nonzero(citli & acik)):
        if y + 2 < H and (dis[y + 1, x] or dis[y + 2, x]):
            for q in (y, y - 1):
                if not w[q, x]:
                    w[q, x] = G.WALL_INVIS
    for a0, b0, a1, b1 in kutular:
        w[b0:b1 + 1, a0:a1 + 1] = np.where(w[b0:b1 + 1, a0:a1 + 1] == 0, G.WALL_INVIS, w[b0:b1 + 1, a0:a1 + 1])
    ## açıklıkta kırılabilir tek ağaçlar
    uz = G.cheb_dist(acik & ~(m.P | m.R) & ~koru_tum & ~duvar & ~ic, 8)
    aday = [(int(y), int(x)) for y, x in zip(*np.nonzero((uz >= 2) & ~m.dirt_zone)) if x < 180]
    r.shuffle(aday)
    agaclar = []
    yakin = [(sx_, sy_) for sx_, sy_ in STANDLAR + KUTULAR] + [G.SPAWN, (BOSS[0], BOSS[1])]
    for y, x in aday:
        if len(agaclar) >= TEK_AGAC:
            break
        if any(abs(x - a) < c + 3 and -d - 2 < y - b < d + 6 for _, a, b, c, d in RUNLER):
            continue
        if any(math.hypot(x - a, y - b) < (4.0 if y < 50 else 12) for a, b in [(q[3], q[4]) for q in agaclar]) or any(math.hypot(x - a, y - b) < 6 for a, b in yakin):
            continue
        if x0 - 4 <= x <= x1 + 4 and y0 - 4 <= y <= EV_TABAN + 6 or ((x - BOSS[0]) / 15.0) ** 2 + ((y - BOSS[1]) / 10.0) ** 2 < 1 or abs(x - 125) < 6 and 42 < y < 66:
            continue
        st = r.choice(trees)
        h = koy(m, 'Ağaç 0', st, x, y, m.occ, m.g['Ağaç 0'] != 0)
        if h:
            agaclar.append(((x - st['w'] // 2 + st['w'] / 2.0) * T, (y + 1) * T - 4, h, x, y))
            for a, b in h:
                m.occ[b, a] = True
    G.build_ground(m)
    ## süs yalnız açıklıkta
    gecici = m.g['Zemin Çimen'].copy()
    m.g['Zemin Çimen'][dis] = 0
    print('süs', G.place_sus(m))
    m.g['Zemin Çimen'][:] = gecici
    G.swap_house(m)
    yer = np.zeros((H, W), bool)
    for x, y in STANDLAR:
        yer[y - 2:y + 2, x - 1:x + 3] = True
    for x, y in KULELER:
        yer[y - 7:y + 1, x - 3:x + 3] = True
    for x, y in KUTULAR:
        yer[y - 1:y + 2, x - 1:x + 2] = True
    for x, y in BIZIM_KULELER + YOL_KULELERI:
        yer[y // T - 6:y // T + 2, x // T - 2:x // T + 3] = True
        assert not w[y // T, x // T], ('kule engelin içinde', x, y)
    yer |= kamp
    for k in ('Çiçekler 1', 'Çalılar', 'Orman parçaları 3'):
        m.g[k][dis | citli] = 0
    for _, cx, cy, rx, ry in RUNLER:
        yer |= ((xx + .5 - cx) / rx) ** 2 + ((yy + .5 - cy) / ry) ** 2 <= 1.0
        assert not (w[int(cy - ry):int(cy + ry) + 1, int(cx - rx):int(cx + rx) + 1]).any(), ('rün', cx, cy, np.argwhere(w[int(cy - ry):int(cy + ry) + 1, int(cx - rx):int(cx + rx) + 1])[:3] + (int(cy - ry), int(cx - rx)))
    U._sus_sil(m, (yer | duvar | ic) & acik)
    trees, shrubs, rocks = G.load_stamps()
    dolu = duvar | ~ic
    for cx, cy, rx, ry in BAHCE:
        for k, (dx, dy) in enumerate(((0, 0), (-rx * .55, 1), (rx * .55, 1))):
            koy(m, 'Ağaç 0', r.choice((trees, shrubs, rocks)[k]), int(cx + dx), int(cy + dy), np.zeros((H, W), bool), dolu)
    print('çalılık', calilik(m, dis | yer, r))

    ## denetim: standlar, kutular, kuleler yürünür zeminde
    for ad, liste in (('stand', STANDLAR), ('kutu', KUTULAR), ('kule', KULELER)):
        for x, y in liste:
            assert not w[y, x], (ad, x, y, 'engelin içinde')
    ## KARANLIK MAKYAJ: lanetli yerde çiçek yok; hikâye nesneleri en yakın boş yere oturur
    yy_, xx_ = np.mgrid[0:H, 0:W]
    for k in ('Çiçekler 1', 'Çalılar', 'Orman parçaları 3'):
        m.g[k][bant & ((xx_ * 7 + yy_ * 13) % 5 > 1 if k != 'Çiçekler 1' else True)] = 0
    YERDE = {'Zemin Toprak', 'Zemin Çimen', U.ZEMIN, 'Orman parçaları', 'Orman parçaları 2'}
    SUS = {'Çiçekler 1', 'Çalılar', 'Orman parçaları 3', 'Kale zemin'}
    sakla = {k: m.g[k].copy() for _, k in G.LAYERS}

    def yalniz(kosul, zemin):
        for k in sakla:
            m.g[k][:] = sakla[k] if kosul(k) else 0
        im_ = G.render(m, zemin)
        for k in sakla:
            m.g[k][:] = sakla[k]
        return im_
    full = yalniz(lambda k: k in YERDE, (0, 0, 0, 255))
    tepe_al = np.array(yalniz(lambda k: k == 'Orman parçaları 2', (0, 0, 0, 0)))[..., 3]
    BITKI = set(ORMAN_KATMAN + KORU_KATMAN + [TEPE, 'Animasyonsuz çalılar', 'Saklanma Çalılığı'])
    bitki = np.array(yalniz(lambda k: k in BITKI, (0, 0, 0, 0)))[..., 3] > 90
    cit_px = np.array(cit_im)[..., 3] > 0
    dolu = np.array(yalniz(lambda k: k not in YERDE and k not in SUS and k not in BITKI, (0, 0, 0, 0)))[..., 3] > 90
    dis_orman = np.array(yalniz(lambda k: k in ORMAN_KATMAN, (0, 0, 0, 0)))[..., 3] > 90
    dolu |= KR.buyut(bitki & ~dis_orman, KR.ARALIK) | dis_orman | cit_px      ## dış orman çitin arkasında
    bitki |= cit_px
    dolu |= np.kron((yer | m.P | ((w != 0) & (w != G.WALL_INVIS))).astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    dolu |= np.kron(bant.astype(np.uint8), np.ones((T, T), np.uint8)) > 0
    once = ulasilan(acik & (w == 0))
    print('kayan', KR.yerlestir(dolu, m.dirt_zone, (w != 0) | duvar, 28))
    for ad, x, y in KR.YER:
        for a, b in KR.taban(ad, x, y):
            if not w[b, a]:
                w[b, a] = G.WALL_INVIS
    sakla['Orman parçaları'][:] = w
    ## nesnelerin ve ağaçların altında kalan ot / çiçek kalkar
    alt = np.array(yalniz(lambda k: k in BITKI and k != 'Saklanma Çalılığı', (0, 0, 0, 0)))[..., 3] > 90
    cali_px = np.array(yalniz(lambda k: k == 'Animasyonsuz çalılar', (0, 0, 0, 0)))[..., 3] > 90
    agac_px = np.array(yalniz(lambda k: k in KORU_KATMAN + [TEPE], (0, 0, 0, 0)))[..., 3] > 90
    print('ağacın altındaki taş / çalı', sok_ortulen(m, ('Animasyonsuz çalılar',), cali_px & agac_px, 12))
    for ad, px, py, mk in KR.ortu(3):
        alt[py:py + mk.shape[0], px:px + mk.shape[1]] |= mk
    print('örtülen süs', sok_ortulen(m, ('Çiçekler 1', 'Çalılar', 'Orman parçaları 3'), alt))
    for k in sakla:
        sakla[k][:] = m.g[k]
    ## denetim: hiçbir nesne ağaca / çalıya / çite değmez, dış orman sura binmez, sandıklar ağaçsız
    for ad, px, py, mk in KR.ortu():
        assert not (bitki[py:py + mk.shape[0], px:px + mk.shape[1]] & mk).any(), ('nesne bitkiye biniyor', ad, px // T, py // T)
    sur_px = np.array(yalniz(lambda k: k in ('Kale duvar', 'Kale duvar üst'), (0, 0, 0, 0)))[..., 3] > 90
    print('sura binen orman pikseli', int((dis_orman & sur_px).sum()))
    for x, y in KUTULAR:
        n_ = int(bitki[y * T - 14:y * T + 18, x * T - 8:x * T + 24].sum())
        assert not n_, ('sandık ağaca biniyor', x, y, n_)
    ## denetim: nesneler hiçbir yeri kapatmadı; yaratıklar iki kapıdan da eve varır (2 hücre enli gövdeyle)
    bos = acik & (w == 0)
    son = ulasilan(bos)
    assert not (once & bos & ~son).any(), ('kapanan yer', int((once & bos & ~son).sum()))
    gen = ~G._dilate8(~bos)
    ulas = ulasilan((acik | bant) & (w == 0))
    a0, b0, a1, b1 = DOGUS_ALAN
    kopuk = bant[b0:b1 + 1, a0:a1 + 1] & (w[b0:b1 + 1, a0:a1 + 1] == 0) & ~ulas[b0:b1 + 1, a0:a1 + 1]
    assert bant[b0:b1 + 1, a0:a1 + 1].all() and not kopuk.any(), ('doğuş alanı ağaçlığın dışına taşıyor / kopuk', int(kopuk.sum()))
    assert ulasilan(gen)[BOSS[1], BOSS[0]], 'in yolu dar'
    assert (once & ~bos).sum() > 30, 'nesnelerin gövdesi kayboldu'
    print('nesne', len(KR.YER), 'kapalı hücre', int((once & ~bos).sum()))
    KR.nesne_boya(W, H)
    KR.ciz(full, True)
    full.alpha_composite(yalniz(lambda k: k not in YERDE, (0, 0, 0, 0)))
    KR.ciz(full, False)
    sis = KR.sis_boya(sis_dokusu(acik | (bant & (np.abs(yy + .5 - 72.0) < 5) & (xx < 191)) | (G._dilate8(patika) & (np.mgrid[0:H, 0:W][1] > 26))), W, H)
    full.alpha_composite(cit_im)
    sisli = full.copy()
    sisli.alpha_composite(sis.resize(full.size, Image.BILINEAR))
    for ad, x, y, _, _ in RUNLER:
        s_ = Image.open(os.path.join(ROOT, 'assets', 'map', 'run_kaldirimi', ad + '_tas.png'))
        sisli.alpha_composite(s_, (x * T - s_.width // 2, y * T - (40 if ad != 'orta' else 52)))
    if '--isaret' in sys.argv:
        d = ImageDraw.Draw(sisli)
        for renk, liste in (('orange', STANDLAR), ('red', KULELER), ('purple', [BOSS[:2]]), ('yellow', KUTULAR), ('blue', [G.SPAWN])):
            for x, y in liste:
                d.ellipse([x * T - 20, y * T - 20, x * T + 28, y * T + 28], outline=renk, width=6)
        ax, ay, bx, by = DOGUS_ALAN
        d.rectangle([ax * T, ay * T, (bx + 1) * T, (by + 1) * T], outline='red', width=4)
        for y, x in zip(*np.nonzero(w == G.WALL_INVIS)):
            if acik[y, x]:
                d.rectangle([int(x) * T, int(y) * T, int(x) * T + 15, int(y) * T + 15], outline=(255, 0, 0, 255))
    px, py, pw, ph = PLAY
    sisli.save(os.path.join(OUT, 'tam.png'))
    sisli.crop(((px - 6) * T, (py - 6) * T, (px + pw + 6) * T, (py + ph + 6) * T)).convert('RGB').resize(((pw + 12) * T // 2, (ph + 12) * T // 2), Image.BOX).save(os.path.join(OUT, 'onizleme_2.png'))
    if '--write' in sys.argv:
        if os.path.exists(TMX) and os.path.exists(MD5) and '--force' not in sys.argv:
            assert hashlib.md5(open(TMX, 'rb').read()).hexdigest() == open(MD5).read().strip(), 'tmx Tiled\'da değişmiş; bilerek ezmek için --force'
        m.g['Çit'][:], adet = C.karola(cit_im, W, H, True)
        print('çit karosu', adet)
        G.write_tmx(m, TMX)
        G.minimap(m, sisli).save(MINIMAP)
        sis.save(SIS)
        meta_yaz(META, taban, KUTULAR, [q[:3] for q in agaclar], mesale, isci)
        open(MD5, 'w').write(hashlib.md5(open(TMX, 'rb').read()).hexdigest())
        print('yazıldı', TMX)
    print('yürünür', int((acik & (w == 0)).sum()), 'doğuş', G.SPAWN, 'ev', G.HOUSE_BOX, 'ağaç', len(agaclar))


if __name__ == '__main__':
    main()
