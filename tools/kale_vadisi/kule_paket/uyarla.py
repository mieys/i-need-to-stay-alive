"""Craftpix 'free archer towers' kulelerini oyunun paletine / taş işçiliğine uyarlar. ÖNİZLEME: assets'e yazmaz.
python uyarla.py <paket.zip>  ->  out/bizim_<1-7>.png, out/dusman_<1-7>.png (yatay şerit, kare 70x130)
"""
import io, os, sys, zipfile
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, 'out')
FW, FH = 70, 130
H = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
DIRT, OUTL = H('eb9661'), H('0c0f2a')
S_HI, S_BASE, S_MID, S_DARK = H('bbc3d0'), H('96a9c1'), H('6c81a1'), H('405273')
W_HI, W_BASE, BROWN, HOLE = H('d07753'), H('b55945'), H('734c44'), H('3d3333')
G_MID, G_DARK, G_LINE, G_HI = H('819447'), H('44702d'), H('2f4d2f'), H('a6b04f')
GOLD, GOLD_HI, TAN = H('de9f47'), H('fdd179'), H('a57855')
STONES = (S_HI, S_BASE, S_MID, S_DARK)
ROOF_ROWS = {4: (49, 73), 7: (29, 70)}

## rampalar koyudan açığa; düşman taşı = assets/kule/kule.png renkleri
TAKIM = {
    'dusman': dict(
        tas=['212230', '2d3244', '394158', '465168', '4d5970', '57657c', '687b92', '7087a2'],
        kumas=['2a0c1a', '551228', '871c32', 'b42c3a', 'd4483f'], cati=['17131f', '231c2f', '31273f', '413450', '544463'],
        krem='b9a68f'),
    'bizim': dict(
        tas=['2c2624', '3f3733', '544a43', '6b5f55', '786b5f', '867869', '9c8d7a', 'b2a28b'],
        kumas=['0f2b2b', '13413c', '1b5f4c', '217a4c', '37974f'], cati=['25130f', '3a1b15', '54261c', '6d3323', '87452c'],
        krem='d6cdb8'),
}
AHSAP = [H(c) for c in ('2a1813', '43261b', '5d3623', '74472d', '8d5b39', 'a8734a')]
ZEMIN = [H(c) for c in ('1d1411', '30211a', '3c2a20', '463226', '523b2d')]
ALTIN = [H(c) for c in ('6b4420', '98662c', 'bf8a3c', 'dcb062')]
GOLGE = (40, 34, 40, 80)


def hsh(*a):
    h = 2166136261
    for v in a:
        h = ((h ^ (v & 0xffff)) * 16777619) & 0xffffffff
        h ^= h >> 13
    return h


def bilesen(px, pts):
    """4-komşu bileşenler (yalnız aynı kümede)"""
    left, out = set(pts), []
    while left:
        st = [left.pop()]; c = []
        while st:
            x, y = st.pop(); c.append((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in left: left.remove(q); st.append(q)
        out.append(c)
    return out


def kare(im, lvl, takim):
    t = {k: [H(c) for c in v] if isinstance(v, list) else H(v) for k, v in TAKIM[takim].items()}
    L = im.load()
    src = {(x, y): L[x, y][:3] for y in range(FH) for x in range(FW) if L[x, y][3]}
    ## toprak diski: açık ton + ona bağlı koyu ton silinir
    golge, YON = set(), ((1, 0), (-1, 0), (0, 1), (0, -1))
    dirt = {p for p, c in src.items() if c == DIRT}
    for c in bilesen(src, [p for p, v in src.items() if v == W_HI]):
        if any((x + dx, y + dy) in dirt for x, y in c for dx, dy in YON):
            golge.update(c)
        ## destek çaprazlarının arası: yalnız dış hatla çevrili koyu toprak = BOŞLUK (arkası görünür)
        elif lvl <= 3 and all(src.get((x + dx, y + dy)) in (OUTL, W_HI) for x, y in c for dx, dy in YON):
            golge.update(c)
    for p in dirt | golge: src.pop(p, None)
    ## kuleden kopuk çakıllar gider
    parts = sorted(bilesen(src, src), key=len, reverse=True)
    for c in parts[1:]:
        if len(c) < 60:
            for p in c: src.pop(p)
    if lvl <= 3:      ## ahşap kulede yana yapışık çakıllar
        od = [x for (x, y), c in src.items() if c == W_BASE]; dip = max(y for _, y in src)
        for p in [q for q in src if q[1] < dip - 16 and not min(od) - 1 <= q[0] <= max(od) + 1]: src.pop(p)
        if lvl == 2:
            for p in [q for q in src if (q[0] >= 53 and 101 <= q[1] < dip - 16) or (q[0] == 52 and 101 <= q[1] <= 104)]: src.pop(p)
    ana = set(src)
    r0, r1 = ROOF_ROWS.get(lvl, (0, -1))
    ## malzeme
    mat = {}
    for p, c in src.items():
        x, y = p
        if c == OUTL: m = 'hat'
        elif c in STONES: m = 'tas'
        elif c in (W_HI, W_BASE, TAN): m = 'ahsap'
        elif c == BROWN: m = 'zemin'
        elif c == HOLE: m = 'delik'
        elif c in (GOLD, GOLD_HI): m = 'altin'
        elif c in (G_MID, G_DARK, G_LINE) and r0 <= y <= r1: m = 'cati'
        else: m = 'kumas'
        mat[p] = m
    ## bayrak: direğe bağlı en üst kumaş + açık sarı
    tops = [p for p, m in mat.items() if m in ('kumas', 'altin') and src[p] in (G_HI, GOLD_HI)]
    bayrak = set()
    if lvl >= 4:
        for c in bilesen(src, tops):
            if len(c) > 30 and min(y for _, y in c) < min(y for (x, y), m in mat.items() if m in ('tas', 'cati')) + 2: bayrak.update(c)
    out = {}
    g = lambda q: mat.get(q)
    ## --- taş
    yuz = [p for p, c in src.items() if c in (S_BASE, S_HI)]
    tug = {}
    for c in bilesen(src, yuz):
        x0, y0 = min(p[0] for p in c), min(p[1] for p in c)
        ton = (0, 0, 0, 1, -1, 0)[hsh(x0, y0, 7) % 6] if len(c) < 130 else 0
        for p in c: tug[p] = (ton, x0, y0)
    xs = [p[0] for p in ana if mat[p] != 'hat'] or [0]
    sag = max(xs); alt = max(p[1] for p in ana)
    for p, m in mat.items():
        x, y = p; c = src[p]
        if m == 'tas':
            if c == S_DARK: i = 1
            elif c == S_MID: i = 2
            else:
                i = 4 + tug[p][0]
                yk = lambda q: src.get(q) in (S_BASE, S_HI)
                if not yk((x, y - 1)): i += 1
                elif not yk((x, y + 1)): i -= 1
                if not yk((x - 1, y)) and i < 5: i += 1
                if not yk((x + 1, y)) and i > 3: i -= 1
                ## taş yüzünde 3 px'lik yatay kırık izleri (düz boya yerine)
                if yk((x, y - 1)) and yk((x, y + 1)) and hsh((x + (y // 2 % 2) * 2) // 3, y // 2, 3) % 5 == 0 and (y % 2): i -= 1
                if c == S_HI: i = max(i + 2, 6)
                i = max(3, min(7, i))
            ## sancak / çıkma altı gölge, sağ kenar ve dip karartması
            if g((x, y - 1)) in ('kumas', 'altin', 'zemin', 'ahsap') or g((x - 1, y)) in ('kumas', 'altin'): i -= 1
            if g((x, y - 1)) == 'cati' or g((x, y - 2)) == 'cati': i -= 2
            if x >= sag - 1: i -= 1
            if y >= alt - 2: i -= 1
            out[p] = t['tas'][max(1, i)]
        elif m == 'ahsap':
            hr = vr = 0
            for s in (1, -1):
                q = x + s
                while g((q, y)) == 'ahsap': hr += 1; q += s
                q = y + s
                while g((x, q)) == 'ahsap': vr += 1; q += s
            i = 4 if c == W_HI else 3
            yatay = hr > vr
            if yatay:
                if g((x, y - 1)) != 'ahsap': i = 5 if c == W_HI else 4
                if g((x, y + 1)) != 'ahsap': i = 2
                if hsh(x // 5, y, 11) % 4 == 0 and g((x, y - 1)) == 'ahsap': i -= 1
            else:
                if g((x - 1, y)) != 'ahsap': i = 4
                if g((x + 1, y)) != 'ahsap': i = 2
                if hsh(x, y // 5, 13) % 4 == 0 and g((x - 1, y)) == 'ahsap': i -= 1
            if g((x, y - 1)) == 'cati': i -= 1
            out[p] = AHSAP[max(1, min(5, i))]
        elif m == 'zemin':
            x0 = x
            while g((x0 - 1, y)) == 'zemin': x0 -= 1
            i = 2 + (hsh(x0 // 2, 5) % 3 == 0)
            if x == x0: i += 1
            if g((x + 1, y)) != 'zemin': i -= 1
            if hsh(x, y // 4, 17) % 6 == 0: i -= 1
            if any(g((x, y - d)) in ('cati', 'tas', 'kumas', 'ahsap') for d in (1, 2, 3)): i -= 1
            out[p] = ZEMIN[max(1, min(4, i))]
        elif m == 'delik':
            tasmi = sum(g(q) == 'tas' for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
            out[p] = t['tas'][0] if tasmi else ZEMIN[0]
        elif m == 'altin' and p not in bayrak:
            i = 2
            if c == GOLD_HI: i = 3
            elif g((x, y + 1)) not in ('altin', 'kumas') or g((x + 1, y)) not in ('altin', 'kumas'): i = 1
            out[p] = ALTIN[i]
        elif m == 'cati':
            on = c == G_MID
            sira, kal = divmod(y, 4)
            kx = (x + (sira % 2) * 2) % 4
            i = 3 if on else 1
            if kal == 3 or (kal == 2 and kx == 0): i -= 1
            elif kal == 0: i += 1 if kx in (1, 2) else 0
            if kal in (1, 2) and kx == 0: i = min(i, 2 if on else 0)
            i += (hsh((x + (sira % 2) * 2) // 4, sira, 23) % 5 == 0) * (-1 if kal else 0)
            if g((x, y + 1)) not in ('cati',): i = 1 if on else 0
            if c == G_LINE and x != 35: i = 0
            out[p] = t['cati'][max(0, min(4, i))]
        elif p in bayrak:
            krem = c == GOLD_HI
            kat = (x * 2 + y) // 5 % 3
            if krem: out[p] = tuple(round(v * (1, .9, .8)[kat]) for v in t['krem'])
            else: out[p] = t['kumas'][4 - (kat == 2) - (kat == 1 and y % 2 == 0 and False)]
        elif m == 'kumas':
            x0 = x
            while g((x0 - 1, y)) == 'kumas': x0 -= 1
            k = (x - x0) % 5
            i = (3, 4, 3, 2, 3)[k] if c != G_DARK else 1
            if c == G_HI: i = 4 if k in (1, 2) else 3
            if any(g((x, y - d)) in ('zemin', 'delik') for d in (1, 2)): i = max(1, i - 1)
            out[p] = t['kumas'][i]
    ## --- dış hat: komşu malzemenin en koyusu
    KOYU = {'tas': t['tas'][0], 'ahsap': AHSAP[0], 'zemin': AHSAP[0], 'cati': t['cati'][0], 'kumas': t['kumas'][0], 'altin': AHSAP[0], 'delik': t['tas'][0]}
    for p, m in mat.items():
        if m != 'hat': continue
        x, y = p; n = {}
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                k = g((x + dx, y + dy))
                if k and k != 'hat': n[k] = n.get(k, 0) + 1
        out[p] = KOYU[max(n, key=n.get)] if n else t['tas'][0]
    ## açıkta kalan kenar (paketin dibi hatsız) -> hat
    for (x, y), m in mat.items():
        if m != 'hat' and (x, y + 1) not in ana and y >= alt - 8: out[(x, y + 1)] = KOYU[m]
    o = Image.new('RGBA', (FW, FH)); O = o.load()
    tx = [x for x, y in out if y >= alt - 10]
    if tx:
        for x in range(min(tx) - 1, max(tx) + 3):
            for y in range(alt - 3, alt + 3):
                if 0 <= x < FW and y < FH and not (y == alt + 2 and (x < min(tx) + 1 or x > max(tx) - 0)): O[x, y] = GOLGE
    for (x, y), c in out.items():
        if 0 <= x < FW and 0 <= y < FH: O[x, y] = c + (255,)
    ## top katmanı: güverte satırları ve topun ÖNÜNDE kalan parça
    gv = [p for p, m in mat.items() if m in ('zemin', 'delik') and (lvl != 7 or p[1] > 68)]
    gv = max(bilesen(src, gv), key=len)
    y0, y1 = min(p[1] for p in gv), max(p[1] for p in gv)
    on = Image.new('RGBA', (FW, FH)); N = on.load()
    for x, y in out:
        if not (0 <= x < FW and 0 <= y < FH): continue
        ust = lvl in (4, 7) and y < y0
        if ust or y > y1 or (lvl in (6, 7) and y > y0 and mat.get((x, y)) == 'tas'): N[x, y] = O[x, y]
    return o, on, (y0, y1)


def main():
    os.makedirs(OUT, exist_ok=True)
    with zipfile.ZipFile(sys.argv[1]) as z:
        for lvl in range(1, 8):
            im = Image.open(io.BytesIO(z.read(f'2 Idle/{lvl}.png'))).convert('RGBA')
            n = im.width // FW
            for tk in TAKIM:
                s = Image.new('RGBA', im.size)
                on = s.copy()
                for f in range(n):
                    a, b, gv = kare(im.crop((f * FW, 0, (f + 1) * FW, FH)), lvl, tk)
                    s.paste(a, (f * FW, 0)); on.paste(b, (f * FW, 0))
                on.save(os.path.join(OUT, f'{tk}_{lvl}_on.png'))
                if tk == 'bizim': print(lvl, 'güverte', gv, 'kare', n)
                s.save(os.path.join(OUT, f'{tk}_{lvl}.png'))


if __name__ == '__main__':
    main()
