"""ADA (Dört Köşe): kökünde çimen olmayan ağaçlar + çimensiz çalı / kaya (madde 1540).

BÜYÜTME YOK (kullanıcı: 1.5 kat "kalitesi düşmüş, fazla büyümüş"): çizimler özgün boyda; orta boy ağaç yerine aynı türün büyük çizimi,
küçük ağaç yerine orta boyu konur (küçükler "Animasyonsuz çalılar"dan "Ağaç 0"a geçer: gövde çarpışması + sallanma).
Girdi HEAD'deki eski yerleşim değil: eski TMX metni --kaynak ile verilir (ağaçlar işlenmemiş hali).

Kaynak: "Harita içerikleri/sadece ağaç/Trees_source.png" (aynı ağaçların çimensiz halleri; repo dışında, kırpıkları agac/kaynak.png'de).
Koyu çam, küçük ağaçlar, çalılar ve kayalarda çimensiz hal yok: kendi karelerinden dıştaki çimen pikselleri silinir (agac/cimen_sil.py).
Kök noktası dünyada AYNI yerde kalır; yalnız "Ağaç 0" ve "Animasyonsuz çalılar" değişir.

    python tools/dort_kose/agac_cali.py [--write] [--kaynak eski.tmx]
Sonra: --import, bake_dort_kose.gd, tools/ates_bocegi/gen_ada_bocek.py --write.
"""
import hashlib
import os
import re
import sys

import numpy as np
from PIL import Image

import cimen_patika as C
import gen_dort_kose as G
from agac.cimen_sil import cimen_sil

FIRSTGID = 46100
AD = 'Ada ağaç ve çalı'
KATMAN = ('Ağaç 0', 'Animasyonsuz çalılar')
SUTUN = 32
OT = [(86, 140, 77), (83, 136, 77), (106, 158, 79), (135, 183, 88), (58, 107, 66), (91, 146, 82), (150, 197, 95), (186, 211, 98), (75, 122, 76)]
SETLER = {7655: ('Objects.png', 32), 9748: ('köy insalar/Tiled_files/sade ağaç ve taş.png', 17)}
KAYNAK = os.path.join(G.HERE, 'agac', 'kaynak.png')
CAM_L, CAM_M, YAY_L, YAY_M = ('t', 0, 0, 64, 80), ('t', 0, 80, 48, 144), ('t', 64, 0, 128, 80), ('t', 48, 80, 108, 144)
KOYU_L, KOYU_M, BEYAZ_M, SARI_M = ('o', 0, 0, 78, 80), ('o', 16, 80, 78, 144), ('o', 240, 76, 304, 142), ('o', 350, 78, 401, 142)
DEGIS = {(9748, 9, 0): CAM_L, (7655, 9, 0): YAY_L, (7655, 5, 5): CAM_L, (9748, 8, 5): CAM_L, (7655, 8, 5): YAY_L, (9748, 4, 5): YAY_L,
         (7655, 1, 5): KOYU_L, (7655, 10, 9): YAY_M, (7655, 12, 6): KOYU_M, (7655, 13, 1): BEYAZ_M, (7655, 14, 9): SARI_M}
ADACIK = {(112, 54): YAY_M, (129, 37): CAM_M, (89, 70): CAM_M}
KAYDIR = {(58, 75): 2, (112, 54): 1}
FIDAN = [(9748, 'fidan küçük', (169, 176, 183, 191)), (9748, 'fidan', (87, 152, 122, 186))]


def bilesen(a):
    gor, cik = set(), []
    for y, x in zip(*np.nonzero(a)):
        v = int(a[y, x])
        fg = 9748 if 9748 <= v < 9748 + 238 else 7655 if 7655 <= v < 8711 else 0
        assert fg, 'beklenmeyen karo %d (%d,%d)' % (v, x, y)
        if (x, y) in gor:
            continue
        w = SETLER[fg][1]
        yigin, c = [(x, y)], []
        gor.add((x, y))
        while yigin:
            p, q = yigin.pop()
            c.append((int(p), int(q), int(a[q, p]) - fg))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (p + dx, q + dy) not in gor and a[q + dy, p + dx] and a[q + dy, p + dx] == a[q, p] + dx + dy * w:
                    gor.add((p + dx, q + dy))
                    yigin.append((p + dx, q + dy))
        sx, sy = min(k % w for _, _, k in c), min(k // w for _, _, k in c)
        cik.append({'key': (fg, sx, sy), 'w': max(k % w for _, _, k in c) - sx + 1, 'h': max(k // w for _, _, k in c) - sy + 1,
                    'x': min(p for p, _, _ in c), 'y': min(q for _, q, _ in c), 'cells': c})
    return cik


def kok(im):
    a = np.array(im)
    alt = int(np.nonzero((a[..., 3] > 127).any(1))[0].max())
    xs = np.nonzero(a[max(0, alt - 5):alt + 1, :, 3].max(0) > 127)[0]
    return (int(xs.min()) + int(xs.max()) + 1) / 2, alt + 1


def tek_govde(im):
    """yalnız en büyük bitişik parça + alt uçta sarkan 1-2 piksellik satırlar atılır"""
    a = np.array(im)
    dolu = a[..., 3] > 127
    et = np.zeros(dolu.shape, int)
    boy = {}
    for y, x in zip(*np.nonzero(dolu)):
        if et[y, x]:
            continue
        n = len(boy) + 1
        et[y, x], yigin, say = n, [(y, x)], 0
        while yigin:
            q, p = yigin.pop()
            say += 1
            for j in range(max(0, q - 1), min(a.shape[0], q + 2)):
                for i in range(max(0, p - 1), min(a.shape[1], p + 2)):
                    if dolu[j, i] and not et[j, i]:
                        et[j, i] = n
                        yigin.append((j, i))
        boy[n] = say
    a[et != max(boy, key=boy.get)] = 0
    alt = int(np.nonzero((a[..., 3] > 0).any(1))[0].max())
    while (a[alt, :, 3] > 0).sum() < 3:
        a[alt] = 0
        alt -= 1
    return Image.fromarray(a, 'RGBA')


def damga(b):
    fg, sx, sy = b['key']
    im = Image.open(os.path.join(G.HDIR, SETLER[fg][0])).convert('RGBA').crop((sx * 16, sy * 16, (sx + b['w']) * 16, (sy + b['h']) * 16))
    tut = np.zeros((b['h'] * 16, b['w'] * 16), bool)
    for x, y, _ in b['cells']:
        tut[(y - b['y']) * 16:(y - b['y'] + 1) * 16, (x - b['x']) * 16:(x - b['x'] + 1) * 16] = True
    a = np.array(im)
    a[~tut] = 0
    eski = cimen_sil(Image.fromarray(a, 'RGBA'), OT)
    ex, ey = kok(eski)
    if b['key'] not in DEGIS:
        return eski, 0, 0
    kim, *kutu = b['resim']
    if kim == 't':
        yeni = Image.open(KAYNAK).convert('RGBA').crop(kutu)
    else:
        yeni = cimen_sil(Image.open(os.path.join(G.HDIR, 'Objects.png')).convert('RGBA').crop(kutu), OT)
    yeni = tek_govde(yeni)
    yeni = yeni.crop(yeni.getbbox())
    nx, ny = kok(yeni)
    px, py = round(ex - nx), round(ey - ny)
    cx, cy = px // 16, py // 16
    w = -(-(px - cx * 16 + yeni.width) // 16)
    h = -(-(py - cy * 16 + yeni.height) // 16)
    tuval = Image.new('RGBA', (w * 16, h * 16))
    tuval.paste(yeni, (px - cx * 16, py - cy * 16))
    return tuval, cx, cy


def kur(g):
    if not os.path.exists(KAYNAK):
        Image.open(os.path.join(G.HERE, '..', '..', '..', '..', 'Harita içerikleri', 'sadece ağaç', 'Trees_source.png')).convert('RGBA').crop((0, 0, 128, 144)).save(KAYNAK)
    yer, damgalar = [], {}
    for ad in KATMAN:
        for b in bilesen(g[ad]):
            b['katman'] = ad
            b['kay'] = KAYDIR.get((b['x'], b['y']), 0) if ad == 'Ağaç 0' else 0
            b['resim'] = ADACIK.get((b['x'], b['y']), DEGIS.get(b['key']))
            if b['resim']:
                b['katman'] = 'Ağaç 0'
            yer.append(b)
            k = (b['key'], b['w'], b['h'], b['resim'])
            if k not in damgalar:
                damgalar[k] = damga(b)
            b['d'] = k
    ek = [(ad, cimen_sil(Image.open(os.path.join(G.HDIR, SETLER[fg][0])).convert('RGBA').crop(r), OT)) for fg, ad, r in FIDAN]
    sira = sorted([(k, v[0]) for k, v in damgalar.items()], key=lambda t: -t[1].height) + ek
    x = y = yuk = 0
    konum, parca = {}, []
    for k, im in sira:
        w, h = -(-im.width // 16), -(-im.height // 16)
        if x + w > SUTUN:
            x, y, yuk = 0, y + yuk + 1, 0
        konum[k] = (x, y)
        parca.append((im, x, y))
        x += w + 1
        yuk = max(yuk, h)
    atlas = Image.new('RGBA', (SUTUN * 16, (y + yuk) * 16))
    for im, px, py in parca:
        atlas.paste(im, (px * 16, py * 16))
    for ad in KATMAN:
        g[ad][:] = 0
    al = np.array(atlas)[..., 3]
    for b in sorted(yer, key=lambda b: b['y'] + b['h']):
        im, cx, cy = damgalar[b['d']]
        ax, ay = konum[b['d']]
        for j in range(im.height // 16):
            for i in range(im.width // 16):
                if not al[(ay + j) * 16:(ay + j + 1) * 16, (ax + i) * 16:(ax + i + 1) * 16].any():
                    continue
                X, Y = b['x'] + b['kay'] + cx + i, b['y'] + cy + j
                if g[b['katman']][Y, X]:
                    print('ÇAKIŞMA', b['katman'], b['key'], (X, Y))
                g[b['katman']][Y, X] = FIRSTGID + (ay + j) * SUTUN + ax + i
        if b['katman'] == 'Ağaç 0':
            print(b['key'], 'eski', (b['x'], b['y'], b['w'], b['h']), 'yeni', (b['x'] + b['kay'] + cx, b['y'] + cy, im.width // 16, im.height // 16))
    for ad, im in ek:
        print(ad, 'atlas', konum[ad][0] * 16, konum[ad][1] * 16, im.size, im.getbbox())
    return atlas


def main():
    yaz = '--write' in sys.argv
    if hashlib.md5(open(G.TMX_PATH, 'rb').read()).hexdigest() != open(G.MD5_PATH).read().strip():
        print('DURDU: harita/dort_kose.tmx son yazımdan sonra değişmiş (Tiled?)')
        sys.exit(2)
    kay = sys.argv[sys.argv.index('--kaynak') + 1] if '--kaynak' in sys.argv else G.TMX_PATH
    metin = open(kay, encoding='utf-8').read()
    if AD in metin:
        print('zaten işlenmiş')
        return
    g = C.oku(metin)
    G.LAYERS[:] = [x for x in G.LAYERS if x[1] in g]
    G.TILESETS.append((C.FIRSTGID, C.TSX))
    G.LAYERS.insert(G.LAYERS.index(('Yer', 'Zemin Çimen')) + 1, ('Yer', C.UST))
    _, m0 = C.mini(g)
    atlas = kur(g)
    os.makedirs(G.OUT_DIR, exist_ok=True)
    atlas.save(os.path.join(G.OUT_DIR, 'agac_atlas.png'))
    png = os.path.join(G.HDIR, AD + '.png')
    if yaz or not os.path.exists(png):
        atlas.save(png)
        with open(os.path.join(G.HDIR, AD + '.tsx'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="%s" tilewidth="16" tileheight="16" '
                    'tilecount="%d" columns="%d">\n <image source="%s.png" width="%d" height="%d"/>\n</tileset>\n' % (
                        AD, atlas.width * atlas.height // 256, SUTUN, AD, atlas.width, atlas.height))
    G.TILESETS.append((FIRSTGID, AD + '.tsx'))
    tam, m1 = C.mini(g)
    tam.save(os.path.join(G.OUT_DIR, 'agac_tam.png'))
    a0, a1 = np.array(m0).astype(int), np.array(m1).astype(int)
    mm = np.array(Image.open(G.MINIMAP_PATH).convert('RGB'))
    fark = (a0 != a1).any(-1)
    mm[fark] = a1[fark]
    print('mini harita değişen piksel', int(fark.sum()))
    Image.fromarray(mm, 'RGB').save(os.path.join(G.OUT_DIR, 'agac_mini.png'))
    if not yaz:
        return
    for ad in KATMAN:
        csv = ',\n'.join(','.join(str(int(v)) for v in row) for row in g[ad])
        metin, n = re.subn(r'(<layer id="\d+" name="%s"[^>]*>\s*<data encoding="csv">\n).*?(\n</data>)' % re.escape(ad),
                           lambda m: m.group(1) + csv + m.group(2), metin, flags=re.S)
        assert n == 1, ad
    i = metin.index(' <group ')
    metin = metin[:i] + ' <tileset firstgid="%d" source="%s.tsx"/>\n' % (FIRSTGID, AD) + metin[i:]
    with open(G.TMX_PATH, 'w', encoding='utf-8', newline='\n') as f:
        f.write(metin)
    Image.fromarray(mm, 'RGB').save(G.MINIMAP_PATH)
    open(G.MD5_PATH, 'w').write(hashlib.md5(open(G.TMX_PATH, 'rb').read()).hexdigest())
    print('yazıldı')


if __name__ == '__main__':
    main()
