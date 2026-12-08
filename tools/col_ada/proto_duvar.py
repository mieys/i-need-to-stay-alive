# PROTOTİP (kullanıcı 2026-12-03: "engelleri tuhaf rasgele kumdan kaleye benzeyen şeyler yerine büyük dev çıkılamaz duvarlardan yapsak nasıl
# görünürdü? bunu bi dener misin"): üretecin gerçek karo çizimi (C.render) üzerine Kayalık setinin ("Harita içerikleri/Kayalik Tileset",
# Ground_moss.png) plato + uçurum karoları PIL ile boyanır. Oyuna / TMX'e YAZMAZ.
#  - anakara = bej kaya platosu; güney kenarında 3 sıra yüksek uçurum yüzü (3'lü sütun grupları, gruplar arasında basamak)
#  - yarımadadaki kaya sütunu kümeleri + tek kayalar ("kumdan kale") yerine 3 küçük mesa (kendi kenarlı plato bloğu)
#  - kum perdesi uçurumun ÜSTÜNDEN başlar (yüz açık kalır)
# Çıktı: tools/col_ada/out/proto/duvar_*.png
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
KIT = Image.open(os.path.normpath(os.path.join(ROOT, '..', 'Harita içerikleri', 'Kayalik Tileset', 'Tiled_files', 'Ground_moss.png'))).convert('RGBA')
T = 16
rng = random.Random(938)


def tile(tx, ty):
    return KIT.crop((tx * T, ty * T, tx * T + T, ty * T + T))


## plato tepesi (blok 1..3 x 1..2) + yüksek yüz (1..3 x 5..7) + kısa yüz (1..3 x 3..4) + çatlaklı dolgu (5..6 x 1..3 / 5..7)
TOP = {'TL': (1, 1), 'T': (2, 1), 'TR': (3, 1), 'L': (1, 2), 'F': (2, 2), 'R': (3, 2)}
## yüksek yüz: üst dudak (5) + orta kaya (6) ORTA_TEKRAR kez + taban (7) -> "dev duvar"
ORTA_TEKRAR = int(os.environ.get('ORTA_TEKRAR', '3'))
FACE_TALL = [[(1, 5), (2, 5), (3, 5)]] + [[(1, 6), (2, 6), (3, 6)]] * ORTA_TEKRAR + [[(1, 7), (2, 7), (3, 7)]]
FH = len(FACE_TALL)
TOL = 2          ## komşu sütunların tabanı bu kadar farklıysa aynı düz parçaya birleşir (duvar en fazla TOL hücre öne çıkar)
MIN_RUN = 3
MAX_RUN = 16
FACE_SHORT = [[(1, 3), (2, 3), (3, 3)], [(1, 4), (2, 4), (3, 4)]]
CRACKS = [[(5, 1), (6, 1)], [(5, 2), (6, 2)], [(5, 3), (6, 3)]], [[(5, 5), (6, 5)], [(5, 6), (6, 6)], [(5, 7), (6, 7)]]


def run_build():
    cap = {}
    orig = G.sinir_karartma

    def spy(closed, light):
        cap['closed'], cap['light'] = closed, light
        return orig(closed, light)
    G.sinir_karartma = spy
    ## yarımadanın "kumdan kale" engelleri yok (mesalar PIL ile)
    G.SUTUN_YER = 0
    G.ADET['kaya'] = 0
    res = G.build()
    G.sinir_karartma = orig
    return res, cap


def main():
    os.makedirs(OUT, exist_ok=True)
    (m, imgs, house_layers, hsets, spawn, blocked, reach, _kar), cap = run_build()
    full = C.render(m, imgs).convert('RGBA')
    G.render_house(full, house_layers, hsets)
    H, W = cap['closed'].shape
    closed = cap['closed'].copy()
    ## kapalı bölgenin her sütunda en güney hücresi (altında açık / deniz) -> 3'lü gruplar, grup tabanı = en güneydeki
    south = np.full(W, -1)
    for x in range(W):
        ys = np.nonzero(closed[:, x])[0]
        if len(ys):
            ## yalnız üstten bitişik blok (kuzey kenardan aşağı)
            y = 0
            while y + 1 < H and closed[y + 1, x]:
                y += 1
            south[x] = y if closed[0, x] else -1
    plateau = np.zeros((H, W), bool)
    face = {}
    ## düz parçalar: açgözlü, taban farkı <= TOL, uzunluk MIN_RUN..MAX_RUN; kısa parça öncekine katılır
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
    for x0, x1, b in runs:
        for c in range(x0, x1 + 1):
            plateau[:b + 1, c] = True
        for k in range(FH):
            for c in range(x0, x1 + 1):
                i = c - x0
                face[(c, b - FH + 1 + k)] = FACE_TALL[k][0 if i == 0 else (2 if c == x1 else 1)]
    print('düz parça', len(runs), 'ort uzunluk %.1f' % (sum(r[1] - r[0] + 1 for r in runs) / max(1, len(runs))))
    top = plateau.copy()
    for (c, y) in face:
        top[y, c] = False
    ## tepe: bej dolgu + seyrek çatlak
    img = full
    for y, x in zip(*np.nonzero(top)):
        img.alpha_composite(tile(*TOP['F']), (x * T, y * T))
    for _ in range(int(top.sum()) // 90):
        ys, xs = np.nonzero(top)
        i = rng.randrange(len(ys))
        x0, y0 = xs[i], ys[i]
        if all(0 <= y0 + r < H and 0 <= x0 + c < W and top[y0 + r, x0 + c] for r in range(3) for c in range(2)):
            st = rng.choice(CRACKS)
            for r in range(3):
                for c in range(2):
                    img.alpha_composite(tile(*st[r][c]), ((x0 + c) * T, (y0 + r) * T))
    for (x, y), tt in sorted(face.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        img.alpha_composite(tile(*tt), (x * T, y * T))
    print('yüz yüksekliği %d karo' % FH)
    ## yarımadaya 3 mesa: ulaşılır alanın derininde, evden / doğuştan / birbirinden uzak
    deep = C.cheb_dist(~(reach & ~plateau), 8) >= 5
    hb_x, hb_y = 77, 68
    sites = []
    cand = list(zip(*np.nonzero(deep)))
    rng.shuffle(cand)
    for y, x in cand:
        if abs(x - hb_x) < 12 and abs(y - hb_y) < 10 or abs(x - spawn[0]) < 8 and abs(y - spawn[1]) < 8:
            continue
        if all(abs(x - sx) + abs(y - sy) >= 22 for sx, sy in sites):
            sites.append((x, y))
        if len(sites) >= 3:
            break
    mesas = []
    for (sx, sy) in sites:
        w, hgt = rng.choice([(4, 1), (5, 1), (6, 2)])
        x0, y0 = sx - w // 2, sy - (hgt + 4) // 2
        for r in range(hgt):
            for c in range(w):
                key = ('T' if r == 0 else ('F' if r < hgt else 'F'))
                if r == 0:
                    key = 'TL' if c == 0 else ('TR' if c == w - 1 else 'T')
                else:
                    key = 'L' if c == 0 else ('R' if c == w - 1 else 'F')
                img.alpha_composite(tile(*TOP[key]), ((x0 + c) * T, (y0 + r) * T))
        mface = [FACE_TALL[0], FACE_TALL[1], FACE_TALL[1], FACE_TALL[-1]]  ## mesa yüzü 4 karo (dudak + 2 kaya + taban)
        for k in range(len(mface)):
            for c in range(w):
                tt = mface[k][0 if c == 0 else (2 if c == w - 1 else 1)]
                img.alpha_composite(tile(*tt), ((x0 + c) * T, (y0 + hgt + k) * T))
        mesas.append((x0, y0, w, hgt + len(mface)))
    ## kum perdesi: uçurum tepesinden (yüz + yarımada aydınlık)
    light = ~top
    kar = G.sinir_karartma(top & cap['closed'] | top, light)
    hz = img.copy()
    hz.alpha_composite(kar.resize(hz.size, Image.BILINEAR))
    ## eskisi (aynı tohum, değiştirilmemiş üreteç) - karşılaştırma için
    G.SUTUN_YER, G.ADET['kaya'] = 4, 3
    (m2, imgs2, hl2, hs2, sp2, bl2, re2, kar2) = G.build()
    old = C.render(m2, imgs2).convert('RGBA')
    G.render_house(old, hl2, hs2)
    old.alpha_composite(kar2.resize(old.size, Image.BILINEAR))
    ## kırpıntılar: oyun kamerası boyu (960x540 dünya px) - sınır + yarımada ortası
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)

    def crop(im, cx, cy, label):
        c = im.crop((cx - 480, cy - 270, cx + 480, cy + 270)).convert('RGB')
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 14 + 13 * len(label), 34), fill=(0, 0, 0))
        d.text((8, 5), label, font=font, fill=(255, 255, 255))
        return c
    views = [(78 * 16 + 8, 40 * 16), (78 * 16, 60 * 16)]
    rows = []
    for vx, vy in views:
        a = crop(old, vx, vy, 'ŞİMDİ')
        b = crop(hz, vx, vy, 'DUVAR PROTOTİPİ')
        row = Image.new('RGB', (1928, 540), (255, 255, 255))
        row.paste(a, (0, 0))
        row.paste(b, (968, 0))
        rows.append(row)
    sheet = Image.new('RGB', (1928, 1088), (255, 255, 255))
    sheet.paste(rows[0], (0, 0))
    sheet.paste(rows[1], (0, 548))
    sheet.save(os.path.join(OUT, 'duvar_karsilastirma.png'))
    hz.convert('RGB').resize((hz.width // 4, hz.height // 4), Image.BOX).save(os.path.join(OUT, 'duvar_tam_4.png'))
    yx, yy = 78 * 16 + 8, 42 * 16
    hz.crop((yx - 240, yy - 135, yx + 240, yy + 135)).convert('RGB').resize((960, 540), Image.NEAREST).save(os.path.join(OUT, 'duvar_yakin_2x.png'))
    old.convert('RGB').resize((old.width // 4, old.height // 4), Image.BOX).save(os.path.join(OUT, 'simdi_tam_4.png'))
    print('mesalar', mesas, 'yazıldı', OUT)


if __name__ == '__main__':
    main()
