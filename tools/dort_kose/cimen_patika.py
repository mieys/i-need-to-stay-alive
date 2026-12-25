"""ADA (Dört Köşe): yumuşak üst çimen katmanı ("Yer/Zemin Çimen 2") + patikalar (madde 1540).

Yerleşim cimen_patika.json'da (onaylanan prototipin hücre dökümü): "cimen" = [x, y, eski, yeni] Zemin Çimen karosu (-1 = toprak),
"ust" = [x, y, karo] üst çimen. Karolar harita/Ada üst çimen.png = Ground_grass.png'nin çizgisiz saçaklı takımı (ilk 3 satır), alt
kenarındaki kahverengi pikseller setin kendi koyu yeşiline çevrilmiş. Ton: bake_dort_kose.gd UST_CIMEN_TON.

    python tools/dort_kose/cimen_patika.py            -> yalnız denetim + önizleme (out/patika_*.png)
    python tools/dort_kose/cimen_patika.py --write    -> TMX + mini harita + md5 (md5 kapısı: TMX Tiled'da değiştiyse durur)
Sonra: --import, bake_dort_kose.gd, tools/ates_bocegi/gen_ada_bocek.py --write.
"""
import hashlib
import json
import os
import re
import sys

import numpy as np
from PIL import Image

import gen_dort_kose as G

FIRSTGID = 46000
TSX = 'Ada üst çimen.tsx'
PNG = 'Ada üst çimen.png'
UST = 'Zemin Çimen 2'
SUS = ('Orman parçaları 3', 'Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar')
KAHVE, KOYU, ORTA, YESIL = (110, 91, 75), (75, 122, 76), (91, 146, 82), (100, 157, 80)


def karo_seti():
    im = Image.open(os.path.join(G.HDIR, 'orman tileset', 'PNG', 'Ground_grass.png')).convert('RGBA').crop((0, 0, 304, 48))
    a = np.array(im)
    tut = np.zeros((48, 304), bool)
    for i in (0, 1, 2, 19, 20, 21, 22, 23, 26, 27, 38, 39, 40, 41, 42, 45, 46):
        tut[i // 19 * 16:i // 19 * 16 + 16, i % 19 * 16:i % 19 * 16 + 16] = True
    a[~tut] = 0
    # saçağın koyu tonları açılır (kullanıcı: göz yoruyor); parlaklık 0.51 = cimen_desen'in nötr gölge yeşili, 0.48 mavimsi çıkar
    for r in (KAHVE, KOYU, ORTA):
        a[(a[..., :3] == r).all(-1) & (a[..., 3] > 0), :3] = YESIL
    Image.fromarray(a, 'RGBA').save(os.path.join(G.HDIR, PNG))
    with open(os.path.join(G.HDIR, TSX), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Ada üst çimen" tilewidth="16" '
                'tileheight="16" tilecount="57" columns="19">\n <image source="%s" width="304" height="48"/>\n</tileset>\n' % PNG)


def oku(metin):
    g = {}
    G.W, G.H = (int(v) for v in re.search(r'<map [^>]*?width="(\d+)" height="(\d+)"', metin).groups())
    for ad, veri in re.findall(r'<layer id="\d+" name="([^"]+)"[^>]*>\s*<data encoding="csv">\n(.*?)</data>', metin, re.S):
        g[ad] = np.array([int(t) for t in veri.replace('\n', '').split(',')]).reshape(G.H, G.W)
    return g


class Harita:
    def __init__(self, g):
        self.g = g


def isle(g):
    d = json.load(open(os.path.join(G.HERE, 'cimen_patika.json'), encoding='utf-8'))
    cim = g['Zemin Çimen']
    toprak = []
    for x, y, eski, yeni in d['cimen']:
        assert cim[y, x] == eski + 1, 'harita prototipten farklı: (%d,%d) %d != %d' % (x, y, cim[y, x], eski + 1)
        cim[y, x] = yeni + 1
        if yeni == -1:
            toprak.append((x, y))
    ust = np.zeros_like(cim)
    for x, y, k in d['ust']:
        assert cim[y, x] == G.GRASS and g['Orman parçaları'][y, x] == 0, 'üst çimen düz çimende değil: (%d,%d)' % (x, y)
        ust[y, x] = FIRSTGID + k
    g[UST] = ust
    silinen = {}
    acik = (cim == 0) & (g['Su'] == 0)
    for ad in SUS:
        l = g[ad]
        yigin = [(x, y) for x, y in toprak if l[y, x]]
        n = 0
        while yigin:
            x, y = yigin.pop()
            if not l[y, x]:
                continue
            l[y, x] = 0
            n += 1
            yigin += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        silinen[ad] = n
    return {'toprak yeni': len(toprak), 'toprak toplam': int(acik.sum()), 'üst çimen': len(d['ust']), 'silinen süs': silinen}


def yaz_metin(metin, g, once):
    for ad, a in g.items():
        if ad == UST or (a == once[ad]).all():
            continue
        csv = ',\n'.join(','.join(str(int(v)) for v in row) for row in a)
        metin, n = re.subn(r'(<layer id="\d+" name="%s"[^>]*>\s*<data encoding="csv">\n).*?(\n</data>)' % re.escape(ad),
                           lambda m: m.group(1) + csv + m.group(2), metin, flags=re.S)
        assert n == 1, ad
    lid = int(re.search(r'nextlayerid="(\d+)"', metin).group(1))
    metin = metin.replace('nextlayerid="%d"' % lid, 'nextlayerid="%d"' % (lid + 1), 1)
    i = metin.index(' <group ')
    metin = metin[:i] + ' <tileset firstgid="%d" source="%s"/>\n' % (FIRSTGID, TSX) + metin[i:]
    csv = ',\n'.join(','.join(str(int(v)) for v in row) for row in g[UST])
    i = metin.index('</layer>\n', metin.index('name="Zemin Çimen"')) + len('</layer>\n')
    return metin[:i] + '  <layer id="%d" name="%s" width="%d" height="%d">\n   <data encoding="csv">\n%s\n</data>\n  </layer>\n' % (
        lid, UST, G.W, G.H, csv) + metin[i:]


def mini(g):
    tam = G.render(Harita(g))
    return tam, G.minimap(Harita(g), tam)


def uygula(yol, yaz):
    metin = open(yol, encoding='utf-8').read()
    if 'name="%s"' % UST in metin:
        print('zaten işlenmiş:', yol)
        return
    g = oku(metin)
    once = {k: v.copy() for k, v in g.items()}
    G.LAYERS[:] = [x for x in G.LAYERS if x[1] in g]
    if '--denetle' in sys.argv:
        _, eski = mini(g)
        print('mini harita yöntemi aynı:', np.array_equal(np.array(eski), np.array(Image.open(G.MINIMAP_PATH).convert('RGB'))))
    karo_seti()
    print(isle(g))
    G.TILESETS.append((FIRSTGID, TSX))
    G.LAYERS.insert(G.LAYERS.index(('Yer', 'Zemin Çimen')) + 1, ('Yer', UST))
    tam, mm = mini(g)
    a = np.array(mm).astype(np.float32)
    a[g[UST] != 0] *= 0.9
    mm = Image.fromarray(a.astype(np.uint8), 'RGB')
    os.makedirs(G.OUT_DIR, exist_ok=True)
    tam.save(os.path.join(G.OUT_DIR, 'patika_tam.png'))
    mm.save(os.path.join(G.OUT_DIR, 'patika_mini.png'))
    if yaz:
        with open(yol, 'w', encoding='utf-8', newline='\n') as f:
            f.write(yaz_metin(metin, g, once))
        mm.save(G.MINIMAP_PATH)
        print('yazıldı:', yol)


if __name__ == '__main__':
    now = hashlib.md5(open(G.TMX_PATH, 'rb').read()).hexdigest()
    if now != open(G.MD5_PATH).read().strip():
        print('DURDU: harita/dort_kose.tmx son yazımdan sonra değişmiş (Tiled?)')
        sys.exit(2)
    uygula(G.TMX_PATH, '--write' in sys.argv)
    if '--write' in sys.argv:
        open(G.MD5_PATH, 'w').write(hashlib.md5(open(G.TMX_PATH, 'rb').read()).hexdigest())
