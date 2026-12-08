# PROTOTİP (kullanıcı 2026-12-03: "duvarı ve kumdan kaleleri falan boşverip sınırları çitlerle kapatsak arka tarafını da hafif kalabalık
# rasgele çöl malzemeleriyle doldursak nasıl olur? bide öyle yapar mısın"). Oyuna / TMX'e YAZMAZ.
#  - anakara: sık kaya sütunu / büyük kaya ("kumdan kale") yerine HAFİF KALABALIK karışık çöl malzemesi (ölü ağaç, kaya, kaktüs, agav,
#    kafatası, kırık sütun, kemik) - üretecin kendi nesne yerleştirmesiyle (C.place_obj), gerçek karo çizimi C.render
#  - sınır: ana evin setindeki ahşap çit (harita/Ev/Tiled_files/exterior.png, 11..13 x 2..4) yarımada-anakara sınırında, düz parçalar +
#    basamakta dikey bağlantı (köşe karoları); deniz kıyısında çit yok
#  - yarımadada kaya sütunu / tek kaya yok; kum perdesi çitin arkasından başlar
# Çıktı: tools/col_ada/out/proto/cit_*.png
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402

C = G.C
OUT = os.path.join(HERE, 'out', 'proto')
FENCE = Image.open(os.path.join(ROOT, 'harita', 'Ev', 'Tiled_files', 'exterior.png')).convert('RGBA')
T = 16
rng = random.Random(9381)

## çit karoları (exterior.png hücreleri): yatay, dikey, köşeler, uçlar
F_H, F_V = (12, 2), (11, 3)
F_TL, F_TR, F_BL, F_BR = (11, 2), (13, 2), (11, 4), (13, 4)
TOL, MIN_RUN, MAX_RUN = 1, 2, 20
SPACING = int(os.environ.get('CIT_ARALIK', '3'))  ## arka malzeme kök aralığı (hücre) - küçük = kalabalık

MIX = [  ## (ağırlık, anahtarlar)
    (30, C.DEAD_BIG_S + C.DEAD_SMALL_S),
    (22, ['kaya_orta', 'kaya_kucuk', 'kaya_kucuk', 'kaya_buyuk']),
    (24, C.CACTI + C.BARREL + C.AGAVE_S),
    (10, ['kafatasi_k_s', 'kafatasi_o_s', 'dev_kafatasi_s']),
    (8, ['kirik_sutun_1', 'kirik_sutun_2', 'kirik_sutun_3', 'kirik_sutun_4']),
    (6, ['kemik_parca_1_s', 'kemik_parca_3_s', 'kemik_parca_5_s', 'kemik_parca_7_s', 'kemik_parca_9_s', 'kemik_parca_11_s']),
]


def pick():
    r = rng.uniform(0, sum(w for w, _ in MIX))
    for w, keys in MIX:
        r -= w
        if r <= 0:
            return rng.choice(keys)
    return rng.choice(MIX[0][1])


def place_band_mix(m):
    """kapalı anakaraya karışık çöl malzemesi: sınırdan 3 hücre geride başlar (çitin önüne taşmasın), kök aralığı SPACING"""
    n = 0
    roots = set()
    near_open = C.cheb_dist(~m.forest, 4) <= 3
    ys, xs = np.nonzero(m.forest & m.c_land & ~near_open)
    order = list(zip(xs.tolist(), ys.tolist()))
    rng.shuffle(order)
    for (x, y) in order:
        if any((x + dx, y + dy) in roots for dx in range(-SPACING, SPACING + 1) for dy in range(-SPACING + 1, SPACING)):
            continue
        key = pick()
        if not C.root_ok(m, key, x, y, 'land', avoid_forest=False, rows=1):
            continue
        if C.place_obj(m, key, x, y, 'nesne', cover_bases=True) is not None:
            roots.add((x, y))
            n += 1
    ## yer süsü: tümsek + kemik
    for _ in range(int(m.forest.sum()) // 40):
        y, x = rng.randrange(m.forest.shape[0]), rng.randrange(m.forest.shape[1])
        if m.forest[y, x] and not near_open[y, x]:
            C.place_flat(m, rng.choice(C.MOUNDS + C.BONES_S), x, y, 'sand')
    return n


def ftile(t):
    return FENCE.crop((t[0] * T, t[1] * T, t[0] * T + T, t[1] * T + T))


def main():
    os.makedirs(OUT, exist_ok=True)
    cap = {}
    orig_k = G.sinir_karartma

    def spy(closed, light):
        cap['closed'] = closed
        return orig_k(closed, light)
    G.sinir_karartma = spy
    orig_band = C.place_band_rocks
    C.place_band_rocks = place_band_mix
    G.SUTUN_YER, G.ADET['kaya'] = 0, 0
    orig_trees = G.collect_trees_ada

    def trees_off_fence(m):
        ## üretecin anakara ölü ağaçları çit çizgisine binmesin: sınırdan 3 hücre içindekiler atılır
        near_open = C.cheb_dist(~m.forest, 4) <= 3
        return [t for t in orig_trees(m) if not (m.forest[t[2], t[1]] and near_open[t[2], t[1]])]
    G.collect_trees_ada = trees_off_fence
    m, imgs, hl, hs, spawn, blocked, reach, _k = G.build()
    G.collect_trees_ada = orig_trees
    C.place_band_rocks = orig_band
    G.sinir_karartma = orig_k
    img = C.render(m, imgs).convert('RGBA')
    G.render_house(img, hl, hs)
    closed = cap['closed']
    H, W = closed.shape
    ## sınır sütunları: kapalı bloğun (kuzeyden) en güney hücresinin altı yürünür kara
    south = np.full(W, -1)
    for x in range(W):
        if not closed[0, x]:
            continue
        y = 0
        while y + 1 < H and closed[y + 1, x]:
            y += 1
        if y + 1 < H and reach[y + 1, x]:
            south[x] = y
    runs = []
    x = 0
    while x < W:
        if south[x] < 0:
            x += 1
            continue
        lo = hi = south[x]
        x1 = x
        while x1 + 1 < W and south[x1 + 1] >= 0 and x1 + 1 - x < MAX_RUN and max(hi, south[x1 + 1]) - min(lo, south[x1 + 1]) <= TOL:
            x1 += 1
            lo, hi = min(lo, south[x1]), max(hi, south[x1])
        if runs and (x1 - x + 1 < MIN_RUN) and runs[-1][1] == x - 1:
            px0, _, pb = runs.pop()
            runs.append((px0, x1, max(pb, hi)))
        else:
            runs.append((x, x1, hi))
        x = x1 + 1
    fence = set()
    for x0, x1, b in runs:
        for c in range(x0, x1 + 1):
            fence.add((c, b))
    for (a0, a1, ab), (b0, b1, bb) in zip(runs, runs[1:]):
        if b0 != a1 + 1 or ab == bb:
            continue
        col, ylo, yhi = (b0, ab, bb) if bb > ab else (a1, bb, ab)
        for y in range(ylo, yhi + 1):
            fence.add((col, y))
    behind = np.zeros((H, W), bool)
    for x0, x1, b in runs:
        behind[:b, x0:x1 + 1] = True
    behind |= closed & (south < 0)[None, :]
    for (c, y) in fence:
        behind[y, c] = False
    ## çit karoları (yukarıdan aşağı, soldan sağa)
    for (c, y) in sorted(fence, key=lambda p: (p[1], p[0])):
        n, s, w, e = (c, y - 1) in fence, (c, y + 1) in fence, (c - 1, y) in fence, (c + 1, y) in fence
        if e and s and not w:
            t = F_TL
        elif w and s and not e:
            t = F_TR
        elif e and n and not w:
            t = F_BL
        elif w and n and not e:
            t = F_BR
        elif (n or s) and not (e or w):
            t = F_V
        elif e and not w:
            t = F_TL if not n else F_BL
        elif w and not e:
            t = F_TR if not n else F_BR
        else:
            t = F_H
        img.alpha_composite(ftile(t), (c * T, y * T))
    print('çit hücresi %d, düz parça %d' % (len(fence), len(runs)))
    kar = G.sinir_karartma(behind, ~behind)
    hz = img.copy()
    hz.alpha_composite(kar.resize(hz.size, Image.BILINEAR))
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)

    def crop(im, cx, cy, label, scale=1):
        hw, hh = 480 // scale, 270 // scale
        c = im.crop((cx - hw, cy - hh, cx + hw, cy + hh)).convert('RGB')
        if scale != 1:
            c = c.resize((960, 540), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 14 + 13 * len(label), 34), fill=(0, 0, 0))
        d.text((8, 5), label, font=font, fill=(255, 255, 255))
        return c
    sheet = Image.new('RGB', (1928, 1088), (255, 255, 255))
    sheet.paste(crop(hz, 78 * 16 + 8, 40 * 16, 'ÇİT + ARKA MALZEME (perdeli)'), (0, 0))
    sheet.paste(crop(img, 78 * 16 + 8, 40 * 16, 'ÇİT + ARKA MALZEME (perdesiz)'), (968, 0))
    sheet.paste(crop(hz, 62 * 16, 44 * 16, 'yakın, oyun kamerası (perdeli)', 2), (0, 548))
    sheet.paste(crop(img, 62 * 16, 44 * 16, 'yakın, oyun kamerası (perdesiz)', 2), (968, 548))
    sheet.save(os.path.join(OUT, 'cit_karsilastirma.png'))
    hz.convert('RGB').resize((hz.width // 4, hz.height // 4), Image.BOX).save(os.path.join(OUT, 'cit_tam_4.png'))
    print('yazıldı', OUT)


if __name__ == '__main__':
    main()
