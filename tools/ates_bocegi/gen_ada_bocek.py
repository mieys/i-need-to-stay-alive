"""ADA (Dört Köşe) gündüz kelebek noktaları + gece ateş böceği alanlarını üretir (madde 1122): harita/dort_kose.tmx'ten okur (yalnız okur).

    python -I tools/ates_bocegi/gen_ada_bocek.py            -> yalnız özet + önizleme (bu klasöre onizleme_ada.png)
    python -I tools/ates_bocegi/gen_ada_bocek.py --write    -> scripts/dort_kose_bocek_meta.gd'yi YENİDEN YAZAR

Kelebek: "Çiçekler 1" çiçek kümelerinin bir kısmı (konma noktaları = kümenin çiçek hücreleri) + birkaç açık çayır noktası.
Ateş böceği: su kıyısındaki çayır + ağaç / çalı kenarı + birkaç çiçek kümesi. Harita yeniden üretilince (gen_dort_kose.py --write) tekrar çalıştır.
Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (1 hücre = 16 px; ates_bocegi_fx / kelebek_fx global dönüşümle çevirir).
"""
import os
import random
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HARITA_ID = 'iki_ada' if '--iki-ada' in sys.argv else 'kale_vadisi' if '--kale-vadisi' in sys.argv else 'dort_kose'
TMX = os.path.join(ROOT, 'harita', HARITA_ID + '.tmx')
META_IN = os.path.join(ROOT, 'scripts', HARITA_ID + '_meta.gd')
MINIMAP = os.path.join(ROOT, 'assets', 'ui', 'minimap_%s.png' % HARITA_ID)  # 1 piksel = 1 hücre (gen_dort_kose.py yazar)
OUT = os.path.join(ROOT, 'scripts', HARITA_ID + '_bocek_meta.gd')
CELL = 16

SU = ('Su', 'Su altı')
EV = ('Ev', 'Ev Çatı 1', 'Ev ayrıntı', 'ev kapı', 'Köprü alt', 'Köprü üst')
YESIL = ('Ağaç 0', 'Saklanma Çalılığı', 'Animasyonsuz çalılar', 'Çalılar')
CICEK = 'Çiçekler 1'

KUME_BAG = 2  # çiçek hücreleri bu kadar hücre yakınsa aynı küme
KELEBEK_ORAN = 0.6  # çiçek kümelerinin bu kadarına kelebek
KELEBEK_ARALIK = 7  # kelebek noktaları arası en az (hücre)
CAYIR_EN_COK = 6
CAYIR_ARALIK = 12
KIYI_EN_COK = 12
KIYI_ARALIK = 13
AGAC_EN_COK = 8
AGAC_ARALIK = 14
CICEK_BOCEK_EN_COK = 5
BOCEK_ARALIK = 10


def layers():
    root = ET.parse(TMX).getroot()
    w, h = int(root.get('width')), int(root.get('height'))
    out = {}
    for lay in root.iter('layer'):
        vals = [int(v) & 0x1FFFFFFF for v in lay.find('data').text.replace('\n', '').split(',') if v.strip() != '']
        out[lay.get('name')] = vals
    return w, h, out


def play_cells():
    src = open(META_IN, encoding='utf-8').read()
    m = re.search(r'PLAY_CELLS := Rect2i\((\d+), (\d+), (\d+), (\d+)\)', src)
    x, y, pw, ph = (int(v) for v in m.groups())
    return x, y, x + pw, y + ph


def main():
    write = '--write' in sys.argv
    w, h, L = layers()
    x0, y0, x1, y1 = play_cells()

    bos = [0] * (w * h)

    def has(names, x, y):
        if not (0 <= x < w and 0 <= y < h):
            return False
        return any(L.get(n, bos)[y * w + x] for n in names)

    def near(names, x, y, d):
        return any(has(names, xx, yy) for yy in range(y - d, y + d + 1) for xx in range(x - d, x + d + 1))

    from PIL import Image
    mm = Image.open(MINIMAP).convert('RGB')

    ## ANA ADA = doğuş hücresinden su olmayan bağlı bölge (denizdeki küçük kayalıklar dışarıda)
    def kara(x, y):
        if HARITA_ID == 'kale_vadisi' and (x >= 168 or has(('Orman parçaları', 'Zemin Taş'), x, y)):  ## sisli orman + engeller + kale avlusu dışarıda
            return False
        r, g, b = mm.getpixel((x, y))
        return not (b > g and b > r + 25) and not has(SU, x, y)
    sx, sy = (int(v) // CELL for v in re.search(r'SPAWN := Vector2\(([\d.]+), ([\d.]+)\)', open(META_IN, encoding='utf-8').read()).groups())
    ada, st = {(sx, sy)}, [(sx, sy)]
    while st:
        cx, cy = st.pop()
        for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in ada and kara(nx, ny):
                ada.add((nx, ny))
                st.append((nx, ny))

    def cayir(x, y):
        if (x, y) not in ada:
            return False
        ## zemin çimeni minimap renginden (Zemin Toprak katmanı her yeri kaplıyor, çimen ayrımı orada yok)
        if not (x0 + 2 <= x < x1 - 2 and y0 + 2 <= y < y1 - 2) or has(SU, x, y) or near(EV, x, y, 1):
            return False
        r, g, b = mm.getpixel((x, y))
        return g > 140 and g > r + 30 and g > b + 40

    rng = random.Random(1075)
    flowers = [(x, y) for y in range(h) for x in range(w) if has((CICEK,), x, y) and (x, y) in ada]
    ## küme: KUME_BAG hücre içindeki çiçekler birleşir
    left = set(flowers)
    kumeler = []
    while left:
        s = left.pop()
        k, st = [s], [s]
        while st:
            cx, cy = st.pop()
            for o in list(left):
                if abs(o[0] - cx) <= KUME_BAG and abs(o[1] - cy) <= KUME_BAG:
                    left.remove(o)
                    k.append(o)
                    st.append(o)
        kumeler.append(sorted(k))
    kumeler.sort()
    rng.shuffle(kumeler)

    def far(p, chosen, gap):
        return all((p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2 >= gap * gap for c in chosen)

    kelebek = []  # (cx, cy, r, konmalar[(x, y)], adet)
    kel_merk = []
    hedef = round(len(kumeler) * KELEBEK_ORAN)
    for k in kumeler:
        if len(kelebek) >= hedef:
            break
        cx = sum(c[0] for c in k) / len(k) + 0.5
        cy = sum(c[1] for c in k) / len(k) + 0.5
        if not far((cx, cy), kel_merk, KELEBEK_ARALIK):
            continue
        kel_merk.append((cx, cy))
        kon = [((c[0] + rng.uniform(0.3, 0.7)) * CELL, (c[1] + rng.uniform(0.25, 0.6)) * CELL) for c in rng.sample(k, min(4, len(k)))]
        adet = 2 if (len(k) >= 3 and rng.random() < 0.45) else 1
        kelebek.append((cx * CELL, cy * CELL, rng.uniform(22.0, 34.0), kon, adet))
    acik = [(x, y) for y in range(y0, y1) for x in range(x0, x1)
            if cayir(x, y) and not near(SU, x, y, 3) and not near((CICEK,), x, y, 3) and not near(YESIL, x, y, 1)]
    rng.shuffle(acik)
    n_cayir = 0
    for (x, y) in acik:
        if n_cayir >= CAYIR_EN_COK:
            break
        p = (x + 0.5, y + 0.5)
        if not far(p, kel_merk, CAYIR_ARALIK):
            continue
        kel_merk.append(p)
        kelebek.append((p[0] * CELL, p[1] * CELL, rng.uniform(30.0, 42.0), [], 1))
        n_cayir += 1

    bocek = []  # (x, y, r) dünya
    boc_merk = []

    def pick(cands, gap, limit, rad):
        n = 0
        for (x, y) in cands:
            if n >= limit:
                break
            p = (x + 0.5, y + 0.5)
            if not far(p, boc_merk, max(gap, BOCEK_ARALIK)):
                continue
            boc_merk.append(p)
            bocek.append((round((x + rng.uniform(0.2, 0.8)) * CELL, 1), round((y + rng.uniform(0.2, 0.8)) * CELL, 1), round(rad(), 1)))
            n += 1
        return n

    kiyi = [(x, y) for y in range(y0, y1) for x in range(x0, x1) if cayir(x, y) and near(SU, x, y, 1)]
    agac = [(x, y) for y in range(y0, y1) for x in range(x0, x1)
            if cayir(x, y) and near(YESIL, x, y, 2) and not has(YESIL, x, y) and not near(SU, x, y, 2)]
    cic = [(int(k[0]), int(k[1])) for k in kel_merk[:len(kel_merk) - n_cayir]]
    for c in (kiyi, agac):
        rng.shuffle(c)
    nk = pick(kiyi, KIYI_ARALIK, KIYI_EN_COK, lambda: rng.uniform(60.0, 80.0))
    na = pick(agac, AGAC_ARALIK, AGAC_EN_COK, lambda: rng.uniform(52.0, 70.0))
    nc = pick(cic, BOCEK_ARALIK, CICEK_BOCEK_EN_COK, lambda: rng.uniform(46.0, 60.0))
    bocek.sort(key=lambda z: (z[1], z[0]))
    kelebek.sort(key=lambda z: (z[1], z[0]))
    print('cicek %d hucre, %d kume | kelebek noktasi %d (cicek %d, cayir %d), kelebek %d | ates bocegi alani %d (kiyi %d, agac %d, cicek %d)' % (
        len(flowers), len(kumeler), len(kelebek), len(kelebek) - n_cayir, n_cayir, sum(k[4] for k in kelebek), len(bocek), nk, na, nc))

    try:
        from PIL import Image
        S = 4
        im = Image.new('RGB', (w * S, h * S), (60, 120, 60))
        px = im.load()
        for y in range(h):
            for x in range(w):
                c = None
                if has(SU, x, y):
                    c = (50, 90, 160)
                elif has(EV, x, y):
                    c = (120, 80, 50)
                elif has(YESIL, x, y):
                    c = (30, 80, 40)
                elif has((CICEK,), x, y):
                    c = (230, 150, 200)
                elif not cayir(x, y):
                    c = (150, 120, 80)
                if c:
                    for dy in range(S):
                        for dx in range(S):
                            px[x * S + dx, y * S + dy] = c

        def dot(wx, wy, col, r):
            cx, cy = int(wx / CELL * S), int(wy / CELL * S)
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if 0 <= cx + dx < w * S and 0 <= cy + dy < h * S:
                        px[cx + dx, cy + dy] = col
        for (x, y, _r) in bocek:
            dot(x, y, (255, 240, 90), 3)
        for (x, y, _r, kon, _a) in kelebek:
            dot(x, y, (255, 255, 255), 2)
            for (kx, ky) in kon:
                dot(kx, ky, (255, 90, 60), 0)
        im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'onizleme_%s.png' % ('ada' if HARITA_ID == 'dort_kose' else HARITA_ID)))
    except ImportError:
        pass

    if not write:
        return
    lines = [
        'extends RefCounted',
        '',
        '## ADA (Dört Köşe) kelebek + ateş böceği alanları - tools/ates_bocegi/gen_ada_bocek.py --write ÜRETİR (elle düzenleme; üreteç ezer).',
        '## Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (madde 1122).',
        '',
        '## [merkez, yarıçap] - su kıyısı, ağaç / çalı kenarı, çiçek kümeleri; gece (ates_bocegi_fx.gd)',
        'const FIREFLY_ZONES := [',
    ]
    for (x, y, r) in bocek:
        lines.append('\t[Vector2(%.1f, %.1f), %.1f],' % (x, y, r))
    lines += [
        ']',
        '',
        '## [merkez, gezinme yarıçapı, konma noktaları (çiçek; boşsa konmaz), kelebek sayısı] - gündüz (kelebek_fx.gd)',
        'const BUTTERFLY_SPOTS := [',
    ]
    for (x, y, r, kon, adet) in kelebek:
        k = ', '.join('Vector2(%.1f, %.1f)' % kp for kp in kon)
        lines.append('\t[Vector2(%.1f, %.1f), %.1f, [%s], %d],' % (x, y, r, k, adet))
    lines.append(']')
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print('yazildi', OUT)


if __name__ == '__main__':
    main()
