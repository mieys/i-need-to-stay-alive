# ÜS SURU (kullanıcı 2026-12-18: "düşman adasının duvarlarının kale duvarlarıyla kaplı olmasını ve zeminlerinin de taşla kaplı olmasını istiyorum,
# kenarlarda yer bırak ki doğal ada görüntüsü bozulmasın ... kalenin arkasına yürünemiyordu").
# Üs adasının içine, kıyıdan en az MIN_PAY hücre içeride basamaklı kale suru örülür (Hapishane paketinin sur kiti, "Kale sur.tsx"), içi tuğla zeminle
# döşenir, kale surun içine taşınır (arkasında yürünür koridor). Üs adasındaki plato duvarları kalkar. gen_dort_kose.py --iki-ada en sonda çağırır:
# önceki adımların rastgele sırası ve haritanın geri kalanı aynen kalır.
#
# GEOMETRİ: yatay sur = 5 satır (y0 arka mazgal [üst yarısı saydam], y0+1 yürüyüş yolu, y0+2 ön mazgal, y0+3 yüz, y0+4 taban); dikey sur = 1 sütun yürüyüş
# yolu + komşu sütunlara 4 px taşan kenar. ÇARPIŞMA hücresi karakterin GÖVDE MERKEZİNE bakar, ayak ~13 px aşağıda: tabanı B pikselinde biten duvarın
# son engel satırı B/16 - 2'dir (bir satır daha konursa önünde görünmez duvar, eksik konursa karakter duvarın içinde durur).
# DERİNLİK: hücre -> taban (dünya px) dikdörtgen listesi meta KALE_TABANLARI'na yazılır (scripts/depth_occluders.gd okur).
import random

import numpy as np

T = 16
SUR = 43000                      ## Kale sur.tsx firstgid (21 sütun)
KATMAN, UST = 'Kale duvar', 'Kale duvar üst'
ZEMIN = 'Zemin Taş'
MIN_PAY = 3                      ## sur hücresinin kıyıya en az uzaklığı (kıyı hücresi = 1)
GID_DUZ = [[SUR + r * 21 + c for c in (12, 13, 14)] for r in (25, 26, 27)]
GID_ESKI = [[SUR + r * 21 + c for c in range(12)] for r in range(22, 28)]
SACIK = [SUR + r * 21 + c for r in (25, 26, 27) for c in range(15, 21)]
YOL_CATLAK = [SUR + r * 21 + c for r in (18, 19) for c in (14, 15, 16, 17)]
YOL = SUR + 22
DIKEY = [(SUR + r * 21 + 11, SUR + r * 21 + 12, SUR + r * 21 + 13) for r in (18, 19, 20)]

## yatay surlar: ad -> (x0, x1, y0); dikey surlar: (x, üst yatay, alt yatay). Köşeler aynı hücrede birleşir.
YATAY = {'kuzey_bati': (131, 157, 54), 'kuzey_dogu': (157, 164, 59), 'dogu_orta': (156, 164, 67), 'guney_dogu': (143, 156, 76),
         'guney_bati': (131, 143, 83), 'kapi_kuzey': (129, 131, 64), 'kapi_guney': (129, 131, 77)}  ## kapı burçları dışa taşar: içe taşınca kalenin sol yanında 1 hücre kalıyordu
DIKEYLER = [(131, 'kuzey_bati', 'kapi_kuzey'), (131, 'kapi_guney', 'guney_bati'), (157, 'kuzey_bati', 'kuzey_dogu'), (164, 'kuzey_dogu', 'dogu_orta'),
            (156, 'dogu_orta', 'guney_dogu'), (143, 'guney_dogu', 'guney_bati')]
## surun içi (döşenen alan), sütun aralığı -> satır aralığı (dahil)
ICERI = [(131, 142, 55, 83), (143, 155, 55, 76), (156, 156, 55, 76), (157, 163, 60, 67)]
KALE_YENI = (137, 51)           ## kullanıcı 2026-12-18 "merkez yukarısındaki duvarla bir olsun": kale kanatları (şablon satır 3..7) = kuzey surunun 5 satırı
KALE_UCLARI = (-1, 0, 1, 13, 14, 15)  ## şablonun bağımsız sur ucu kuleleri: kanat artık kesintisiz sura bağlandığı için çizilmez
KALE_COP = {('Kale sur', 0, 8), ('Kale zemin', 0, 8), ('Kale zemin', 13, 8), ('Kale sur', 13, 7)}  ## paketin çimen kırıntısı karoları (taş zeminde yeşil leke)
KULE_SURLARI = ('kapi_kuzey', 'kapi_guney')  ## kullanıcı 2026-12-18 "kuleler duvarlarla bitişik olsun": top kulesi kapı burcunun batı ucu
KULE_PAY = (-18, 2)             ## burcun sol üst hücresinden x, taban satırının altından y (px): 50 px'lik kule burç ucuna 11 px biner
KAPI_YOLU = (126, 130, 70, 76)   ## kapı önü: toprağın üstüne seyrelen taşlar
MAZGAL = [('kuzey_bati', (134, 154)), ('kuzey_dogu', (160,)), ('dogu_orta', (159,)), ('guney_dogu', (147, 151)), ('guney_bati', (134, 138))]
KATMAN_SUS = ('Orman parçaları 3', 'Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar', 'Ağaç 0')


def _sus_sil(m, alan):
    """alana değen süs parçalarını BÜTÜN olarak siler (yarım ağaç kalmasın)"""
    n = 0
    h, w = alan.shape
    for name in KATMAN_SUS:
        g = m.g[name]
        stack = [(int(x), int(y)) for y, x in zip(*np.nonzero(alan & (g != 0)))]
        while stack:
            x, y = stack.pop()
            if not (0 <= x < w and 0 <= y < h) or not g[y, x]:
                continue
            g[y, x] = 0
            n += 1
            stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return n


def _plato_sil(m, G, alan):
    """üs adasının plato duvarları + çalılığı; surun güneyinde, çimende kalan çalılık durur (kenar karoları yeniden hesaplanır)"""
    rock, top, br = m.g['Orman parçaları'], m.g['Orman parçaları 2'], m.g[G.BRUSH_LAYER]
    dogu = np.zeros_like(alan)
    dogu[:, 121:] = True
    eski = dogu & (m.P | m.R)
    kalan = {(int(x), int(y)) for y, x in zip(*np.nonzero(dogu & (br != 0) & ~eski & ~alan))}
    eski_br = dogu & (br != 0)
    top[eski] = 0
    rock[eski] = 0
    m.g['Orman parçaları 3'][eski] = 0
    m.P[eski] = False
    m.R[eski] = False
    varyant = {c: (int(br[c[1], c[0]]) - G.BRUSH_FIRSTGID) // 16 for c in kalan}
    br[eski_br] = 0
    for _ in range(2):
        for c in list(kalan):
            if sum((c[0] + d[0], c[1] + d[1]) in kalan for d in G.NB4) <= 1:
                kalan.discard(c)
    for x, y in kalan:
        mask = sum(b for b, d in ((1, (0, -1)), (2, (0, 1)), (4, (-1, 0)), (8, (1, 0))) if (x + d[0], y + d[1]) not in kalan)
        br[y, x] = G.BRUSH_FIRSTGID + varyant[(x, y)] * 16 + mask
    return int(eski.sum()), len(kalan)


def _kale_tasi(m, G):
    """kaleyi (karolar + eski görünmez engel) KALE_YENI'ye taşır"""
    order, cells = G.load_castle()
    ox, oy = G.KALE_AT
    rock = m.g['Orman parçaları']
    for name in order:
        m.g[name][:, :] = 0
    x0, x1 = ox + G.KALE_SOL, ox + G.KALE_SAG
    bolge = rock[:oy + G.KALE_ALT + 1, x0:x1 + 1]
    bolge[(bolge == G.WALL_INVIS) & m.land[:oy + G.KALE_ALT + 1, x0:x1 + 1]] = 0
    nx, ny = KALE_YENI
    for name in order:
        for dx, dy, gid in cells[name]:
            if (name == 'Kale kule' and dx in KALE_UCLARI) or (name, dx, dy) in KALE_COP:
                continue
            m.g[name][ny + dy, nx + dx] = gid
    G.KALE_AT = KALE_YENI


def _yatay(m, r, ad, yukari, asagi):
    x0, x1, y0 = YATAY[ad]
    g, u = m.g[KATMAN], m.g[UST]
    for x in range(x0, x1 + 1):
        yol = r.choice(YOL_CATLAK) if r.random() < 0.3 else YOL
        g[y0, x] = DIKEY[y0 % 3][1] if x in yukari else SUR + 1
        g[y0 + 1, x] = yol
        if x in asagi:
            for k in (2, 3, 4):
                g[y0 + k, x] = DIKEY[(y0 + k) % 3][1]
        else:
            for k in (2, 3, 4):
                g[y0 + k, x] = SUR + k * 21 + 1
    for k in range(5):
        for uc, dx, c, e in ((x0, -1, 0, 0), (x1, 1, 2, 2)):
            serit = (uc in yukari and k < 2) or (uc in asagi and k >= 2)
            u[y0 + k, uc + dx] = DIKEY[(y0 + k) % 3][e] if serit else SUR + k * 21 + c
    for x in asagi:
        for k in (2, 3, 4):
            for dx, e in ((-1, 0), (1, 2)):
                if not u[y0 + k, x + dx]:
                    u[y0 + k, x + dx] = DIKEY[(y0 + k) % 3][e]
    for x in yukari:  ## iç köşe: dikey surun kenar çizgisi yatay surun mazgalına kadar iner (arada zemin görünmesin)
        for dx, e in ((-1, 0), (1, 2)):
            if not u[y0, x + dx]:
                u[y0, x + dx] = DIKEY[y0 % 3][e]


def _dikey(m, x, ya, yb):
    for y in range(ya, yb):
        a, b, c = DIKEY[y % 3]
        m.g[KATMAN][y, x] = b
        for xx, gid in ((x - 1, a), (x + 1, c)):
            if not m.g[UST][y, xx]:
                m.g[UST][y, xx] = gid


def place(m, main, G):
    r = random.Random(G.SEED + 1218)
    h, w = main.shape
    d = G.cheb_dist(m.land, 8)
    duvar = np.zeros((h, w), bool)
    engel = np.zeros((h, w), bool)
    tabanlar = []
    for x0, x1, y0 in YATAY.values():
        duvar[y0:y0 + 5, x0 - 1:x1 + 2] = True
        engel[y0 + 1:y0 + 4, x0:x1 + 1] = True
        tabanlar.append((x0 - 1, y0, x1 - x0 + 3, 5, (y0 + 5) * T - 6))
    for x, a, b in DIKEYLER:
        ya, yb = YATAY[a][2] + 5, YATAY[b][2]
        duvar[ya:yb, x - 1:x + 2] = True
        engel[YATAY[a][2] + 1:yb + 4, x] = True
        if yb > ya:
            tabanlar.append((x - 1, ya, 3, yb - ya, (yb + 5) * T - 6))
    yakin = [(int(x), int(y), int(d[y, x])) for y, x in zip(*np.nonzero(duvar & (d < MIN_PAY)))]
    assert not yakin, ('sur kıyıya fazla yakın', yakin[:8])
    ic = np.zeros((h, w), bool)
    for x0, x1, y0, y1 in ICERI:
        ic[y0:y1 + 1, x0:x1 + 1] = True
    alan = ic | duvar
    ox, oy = KALE_YENI
    assert oy + 3 == YATAY['kuzey_bati'][2], 'kale kanadı kuzey suruyla aynı satırda olmalı'
    alan[oy:oy + 4, ox + 2:ox + 12] = True
    assert d[oy + 3, ox + KALE_UCLARI[0]:ox + 16].min() >= 3, 'kalenin arkasında yürüyecek yer yok'
    kuleler = []
    for ad in KULE_SURLARI:
        x0, _x1, y0 = YATAY[ad]
        kx, ky = x0 * T + KULE_PAY[0], (y0 + 5) * T + KULE_PAY[1]
        kuleler.append((kx, ky))
        alan[(ky - 95) // T:ky // T + 1, (kx - 25) // T:(kx + 25) // T + 1] |= m.land[(ky - 95) // T:ky // T + 1, (kx - 25) // T:(kx + 25) // T + 1]
    G.KULELER_PX = kuleler
    plato = _plato_sil(m, G, alan)
    sus = _sus_sil(m, alan)
    _kale_tasi(m, G)

    yukari = {k: set() for k in YATAY}
    asagi = {k: set() for k in YATAY}
    for x, a, b in DIKEYLER:
        asagi[a].add(x)
        yukari[b].add(x)
    for ad in YATAY:
        _yatay(m, r, ad, yukari[ad], asagi[ad])
    for x, a, b in DIKEYLER:
        _dikey(m, x, YATAY[a][2] + 5, YATAY[b][2])
    for ad, xs in MAZGAL:
        y = YATAY[ad][2] + 3
        for x in xs:
            for dy in (0, 1):
                for dx in (0, 1):
                    m.g[UST][y + dy, x + dx] = SUR + (7 + dy) * 21 + 10 + dx

    ## zemin: sık tuğla + yer yer aşınmış öbekler
    asinmis = np.zeros((h, w), bool)
    yy, xx = np.mgrid[0:h, 0:w]
    hucre = list(zip(*np.nonzero(ic)))
    for _ in range(11):
        cy, cx = r.choice(hucre)
        asinmis |= ((xx - cx) / r.uniform(2.0, 4.0)) ** 2 + ((yy - cy) / r.uniform(1.4, 2.8)) ** 2 <= 1.0
    z = m.g[ZEMIN]
    for y, x in hucre:
        z[y, x] = GID_ESKI[y % 6][x % 12] if asinmis[y, x] else GID_DUZ[y % 3][x % 3]
    x0, x1, y0, y1 = KAPI_YOLU
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            if not z[y, x] and r.random() < 0.25 + 0.7 * (x - x0) / float(x1 - x0):
                z[y, x] = r.choice(SACIK)

    ## çarpışma: kale gövdesi (kanatlar, yan sütunlar, kapı yüzü ayrı) + sur
    engel[oy + 4:oy + 7, ox + G.KALE_SOL + 1:ox + G.KALE_SAG] = True  ## uç sütunlarda yalnız 4 px kenar var
    engel[oy + 7:oy + 9, ox + 2:ox + 12] = True
    engel[oy + 9, ox + 4:ox + 10] = True
    rock = m.g['Orman parçaları']
    rock[engel & (rock == 0)] = G.WALL_INVIS
    m.occ |= alan
    gen = G.KALE_SAG - G.KALE_SOL + 1
    kale = [(ox + 4, oy, 6, 12, (oy + 11) * T - 4), (ox + 2, oy, 10, 12, (oy + 9) * T + 4), (ox + G.KALE_SOL, oy, gen, 12, (oy + 8) * T - 6)]
    return kale + tabanlar, {'sur': int(duvar.sum()), 'zemin': int(ic.sum()), 'engel': int(engel.sum()), 'silinen_plato': plato[0],
                             'kalan_calilik': plato[1], 'silinen_sus': sus, 'kale': KALE_YENI}
