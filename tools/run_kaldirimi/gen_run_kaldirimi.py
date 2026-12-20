"""RÜN KALDIRIMLARI (Kale Vadisi) - kullanıcının attığı yuvarlak kaya kaldırımı (kaynak.png, 3,848 px = 1 sanat px, 107 px geniş) oyun boyunda
yeniden çizilir: yan = 160 px, orta = 212 px (1 sanat px = 1 dünya px, şişirme yok). Palet kaynaktan; çimen tonu haritadan.
Çıktı assets/map/run_kaldirimi/:
  <ad>_tas.png   kaldırım + taşa oyulmuş (sönük) rün
  <ad>_run.png   shader verisi: R = rün çizgisi, G = hale, B = dolma sırası (dış halka saat yönü, orta işaret aşağıdan yukarı)
ad: sol, orta, sag. Kaldırımın üst elipsi (yarıçaplar) + merkez kayması scripts/rune_pad.gd SHAPES'te; değişirse orayı da güncelle (bu betik yazdırır).
Kullanım: python -I tools/run_kaldirimi/gen_run_kaldirimi.py ; sonra Godot --headless --path . --import"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageFilter

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CIK = os.path.join(KOK, 'assets', 'map', 'run_kaldirimi')
ONZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')

DIS = (30, 32, 47)
UST = [(70, 81, 103), (76, 88, 111), (83, 96, 120)]
CATLAK = (62, 72, 92)
KENAR = [(86, 101, 123), (103, 121, 145), (118, 138, 162)]
YAN = [(56, 62, 88), (62, 70, 95), (69, 80, 105)]
DERZ = (48, 54, 77)
BASAMAK = [(112, 131, 155), (79, 93, 117)]
OYMA, OYMA_ISIK = (44, 51, 68), (97, 112, 137)
CIMEN = [(70, 116, 62), (92, 148, 74), (140, 184, 84)]

GLIF = {
    'f': ['#...#', '#..#.', '###.#', '#..#.', '###..', '#....', '#....', '#....'],
    'u': ['##...', '#.#..', '#..#.', '#...#', '#...#', '#...#', '#...#', '#...#'],
    't': ['#....', '##...', '#.#..', '#..#.', '#.#..', '##...', '#....', '#....'],
    'a': ['#....', '##...', '#.#..', '##.#.', '#.#..', '#..#.', '#....', '#....'],
    'r': ['###..', '#..#.', '#..#.', '###..', '##...', '#.#..', '#..#.', '#...#'],
    'k': ['...#.', '..#..', '.#...', '#....', '#....', '.#...', '..#..', '...#.'],
    'x': ['#...#', '#...#', '.#.#.', '..#..', '..#..', '.#.#.', '#...#', '#...#'],
    'h': ['#...#', '#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#'],
    'n': ['..#..', '.#.#.', '#...#', '#...#', '#...#', '.#.#.', '..#..', '.....'],
    'd': ['#...#', '##.##', '#.#.#', '#.#.#', '#.#.#', '##.##', '#...#', '#...#'],
    'l': ['#....', '##...', '#.#..', '#..#.', '#....', '#....', '#....', '#....'],
    'm': ['#...#', '##.##', '#.#.#', '##.##', '#...#', '#...#', '#...#', '#...#'],
}
## orta işaretler: birim karede (-1..1, y aşağı) çizgi listesi
ISARET = {
    'sol': [[(0, -1), (0, 1)], [(0, -1), (.62, -.45), (0, .05), (-.62, -.45), (0, -1)], [(-.7, .45), (0, 1), (.7, .45)]],
    'sag': [[(0, -1), (.6, 0), (0, 1), (-.6, 0), (0, -1)], [(-1, 0), (-.6, 0)], [(.6, 0), (1, 0)], [(0, -.35), (.22, 0), (0, .35), (-.22, 0), (0, -.35)]],
    'orta': [[(0, -1), (0, 1)], [(0, -1), (.5, -.5), (0, 0), (-.5, -.5), (0, -1)], [(0, 1), (.5, .5), (0, 0), (-.5, .5), (0, 1)],
             [(-.95, 0), (-.5, -.5)], [(-.95, 0), (-.5, .5)], [(.95, 0), (.5, -.5)], [(.95, 0), (.5, .5)]],
}
PAD = {
    'sol': dict(a=80, b=36, duvar=9, harf='furkxhlm', tohum=5, isaret=(15, 12), yildiz=0),
    'sag': dict(a=80, b=36, duvar=9, harf='adntrxmk', tohum=8, isaret=(19, 12), yildiz=0),
    'orta': dict(a=106, b=48, duvar=12, harf='fuatrkxhndlm', tohum=3, isaret=(15, 13), yildiz=8),
}


def cizgi(maske, p, q, kal):
    """kalınlığı kal px olan çizgi; maske: float alan (en yakın uzaklık <= kal/2)"""
    h, w = maske.shape
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = q[0] - p[0], q[1] - p[1]
    n = max(dx * dx + dy * dy, 1e-6)
    t = np.clip(((xx - p[0]) * dx + (yy - p[1]) * dy) / n, 0, 1)
    maske |= np.hypot(xx - p[0] - t * dx, yy - p[1] - t * dy) <= kal / 2


def halka(maske, cx, cy, a, b, kal):
    h, w = maske.shape
    yy, xx = np.mgrid[0:h, 0:w]
    ux, uy = (xx - cx) / a, (yy - cy) / b
    r = np.hypot(ux, uy) + 1e-9
    ## elipse dik uzaklık yaklaşığı
    g = np.hypot(ux / a, uy / b) / r
    maske |= np.abs(r - 1) / np.maximum(g, 1e-9) <= kal / 2


def yap(ad, p):
    r = random.Random(p['tohum'])
    a, b, dv = p['a'], p['b'], p['duvar']
    m = 7
    W, H = 2 * a + 2 * m, 2 * b + dv + m + 12
    cx, cy = W / 2 - .5, m - 3 + b
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    ux, uy = (xx - cx) / a, (yy - cy) / b
    ru = np.hypot(ux, uy)
    ust = ru <= 1
    govde = ust.copy()
    for d in range(1, dv + 1):
        govde |= np.vstack([np.zeros((d, W), bool), ust[:-d]])
    im = np.zeros((H, W, 4), np.uint8)

    def boya(mk, c):
        im[mk] = (*c, 255)

    ## yan yüz: solda koyu, sağda açık; taş derzleri
    yan = govde & ~ust
    for i, c in enumerate(YAN):
        boya(yan & (ux >= (-2, -.42, .3)[i]), c)
    n = int(2 * a / 13)
    for i in range(n):
        ang = math.pi * (i + .5 + r.uniform(-.22, .22)) / n
        x = int(round(cx + math.cos(ang) * a * .985))
        boya(yan & (xx == x), DERZ)
    ## üst: halka taşları + iç döşeme (çok sönük), kenar ışığı
    tohum = []
    while len(tohum) < int(a * b / 85):
        t, q = r.uniform(0, math.tau), math.sqrt(r.uniform(0, 1)) * .84
        c = (math.cos(t) * q, math.sin(t) * q)
        if all(math.hypot(c[0] - e[0], c[1] - e[1]) > .15 for e in tohum):
            tohum.append(c)
        elif r.random() < .02:
            break
    D = np.stack([np.hypot(ux - s[0], uy - s[1]) for s in tohum])
    ic = ru < .85
    sahip = D.argmin(0)
    th = np.degrees(np.arctan2(uy, ux)) % 360
    nd = 26 if a > 90 else 20
    kes = sorted((360 * (k + r.uniform(-.2, .2)) / nd) % 360 for k in range(nd))
    sahip = np.where(ic, sahip, 1000 + np.searchsorted(kes, th) % nd)
    ton = {}
    for s in np.unique(sahip[ust]):
        ton[int(s)] = r.choice((0, 0, 1, 1, 1))
    for s, k in ton.items():
        boya(ust & (sahip == s), UST[k])
    sag_isik = ust & ~ic & (ux > .25) & (uy > -.45)
    boya(sag_isik, UST[2])
    cat = np.zeros((H, W), bool)
    cat[:, 1:] |= sahip[:, 1:] != sahip[:, :-1]
    cat[1:, :] |= sahip[1:, :] != sahip[:-1, :]
    boya(cat & ust, CATLAK)
    kenar = ust & ~np.vstack([ust[1:], np.zeros((1, W), bool)]) | ust & (uy > 0) & ~np.vstack([ust[2:], np.zeros((2, W), bool)])
    for i, c in enumerate(KENAR):
        boya(kenar & (ux >= (-2, -.45, .35)[i]), c)
    ## basamak
    bw = 14 if a > 90 else 10
    by0, by1 = int(cy + b) - 1, int(cy + b + dv) + 3
    bas = (np.abs(xx - cx) < bw) & (yy >= by0) & (yy <= by1)
    for y in range(by0, by1 + 1):
        boya(bas & (yy == y), BASAMAK[0] if (y - by0) % 3 == 0 else BASAMAK[1])
    govde |= bas
    ## dış çizgi
    g = np.pad(govde, 1)
    kom = g[2:, 1:-1] | g[:-2, 1:-1] | g[1:-1, 2:] | g[1:-1, :-2]
    boya(kom & ~govde, DIS)
    for dx in (-1, 1):
        boya((xx == np.floor(cx + .5 + dx * bw) - (dx > 0)) & (yy >= by0 + 2) & (yy <= by1), DIS)
    dolu = im[..., 3] > 0
    ## çimen saçağı (yalnız ön yarı, taşın dışında + üstüne taşan birkaç uç)
    for x in range(m - 4, W - m + 4):
        u = (x - cx) / (a + 1.5)
        if abs(u) >= 1:
            continue
        y = cy + dv + math.sqrt(1 - u * u) * b + 1
        if abs(x - cx) < bw + 1:
            y = by1 + 1
        uz = r.choice((2, 3, 3, 4, 4, 5, 6))
        for k in range(-1, uz):
            q = int(round(y)) + k
            if 0 <= q < H and not dolu[q, x]:
                im[q, x] = (*CIMEN[0 if k >= uz - 1 else 1], 255)
        if r.random() < .2 and abs(x - cx) > bw + 3:
            for k in range(r.choice((3, 4, 5))):
                q, xk = int(round(y)) - k, x + (k // 2 if u > 0 else -(k // 2))
                if 0 <= q < H and 0 <= xk < W:
                    im[q, xk] = (*CIMEN[2], 255)

    ## RÜN
    L = np.zeros((H, W), bool)
    halka(L, cx, cy, a * .86, b * .86, 2.0)
    halka(L, cx, cy, a * .50, b * .56, 1.5)
    nh = len(p['harf'])
    for i, hr in enumerate(p['harf']):
        t = math.tau * (i + .5) / nh - math.pi / 2
        gx, gy = cx + math.cos(t) * a * .69, cy + math.sin(t) * b * .69
        for j, s in enumerate(GLIF[hr]):
            for k, c in enumerate(s):
                if c == '#':
                    X = int(round(gx - 2.5)) + k
                    L[int(round(gy - 3.5)) + j, X] = True
    if p['yildiz']:
        for of in (0, math.pi / 4):          ## sekiz köşe: iki kare (altı köşeli yıldız bilerek yok)
            k = [(cx + math.cos(of - math.pi / 2 + math.tau * i / 4) * a * .50, cy + math.sin(of - math.pi / 2 + math.tau * i / 4) * b * .56) for i in range(4)]
            for i in range(4):
                cizgi(L, k[i], k[(i + 1) % 4], 1.3)
    orta = np.zeros((H, W), bool)
    sx, sy = p['isaret']
    if p['yildiz']:
        oy = (ru < .25)
        L &= ~oy
    for yol in ISARET[ad]:
        for q, s in zip(yol, yol[1:]):
            cizgi(orta, (cx + q[0] * sx, cy + q[1] * sy), (cx + s[0] * sx, cy + s[1] * sy), 1.9)
    tam = L | orta
    alt = np.vstack([np.zeros((1, W), bool), tam[:-1]]) & ~tam & ust
    im[alt] = (*OYMA_ISIK, 255)
    im[tam] = (*OYMA, 255)
    sira = ((np.arctan2(ux, -uy) / math.tau) % 1.0)
    os_ = np.clip((cy + sy - yy) / (2 * sy), 0, 1)
    ob = np.asarray(Image.fromarray((orta * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0
    sira = np.where(ob, os_, sira)
    hale = sum(np.asarray(Image.fromarray((tam * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(s))).astype(float) * k for s, k in ((1.2, .8), (3.2, 1.1)))
    hale = np.clip(hale, 0, 255) * (govde | dolu)
    run = np.zeros((H, W, 4), np.uint8)
    run[..., 0] = tam * 255
    run[..., 1] = hale
    run[..., 2] = np.clip(sira * 255, 0, 255)
    run[..., 3] = 255
    Image.fromarray(im).save(os.path.join(CIK, ad + '_tas.png'))
    Image.fromarray(run).save(os.path.join(CIK, ad + '_run.png'))
    print('"%s": {"half": Vector2(%d, %d), "size": Vector2i(%d, %d), "center": Vector2(%g, %g)}' % (ad, a, b, W, H, cx + .5, cy + .5))
    return im, run


def onizle(im, run, renk, oran, guc=1.0):
    o = im[..., :3].astype(float)
    yan = (run[..., 2] / 255. <= oran)
    c = np.array(renk, float)
    k = (run[..., 1] / 255. * .85 * guc * yan)[..., None]
    o = o + c * k * .75
    yan &= oran > 0
    l = (run[..., 0] > 0) & yan
    o[l] = (c * .55 + 255 * .45)
    sl = (run[..., 0] > 0) & ~yan
    o[sl] = o[sl] * .7 + c * .3
    return Image.fromarray(np.dstack([np.clip(o, 0, 255).astype(np.uint8), im[..., 3]]))


if __name__ == '__main__':
    os.makedirs(CIK, exist_ok=True)
    os.makedirs(ONZ, exist_ok=True)
    s = {ad: yap(ad, p) for ad, p in PAD.items()}
    zemin = Image.open(os.path.join(KOK, 'tools', 'kale_vadisi', 'out', 'tam.png')).convert('RGBA').crop((103 * 16, 66 * 16, 103 * 16 + 620, 66 * 16 + 300))
    MAVI, ALTIN = (70, 190, 255), (255, 176, 60)
    for (ad, renk, oran), (x, y) in zip([('sol', MAVI, 0), ('orta', ALTIN, .62), ('sag', MAVI, 1), ('sol', MAVI, .4), ('orta', ALTIN, 1)], [(5, 10), (190, 4), (430, 10), (5, 170), (190, 150)]):
        zemin.alpha_composite(onizle(*s[ad], renk, oran), (x, y))
    zemin.convert('RGB').resize((zemin.width * 2, zemin.height * 2), 0).save(os.path.join(ONZ, 'onizleme.png'))
