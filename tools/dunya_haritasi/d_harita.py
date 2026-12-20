"""DÜNYA HARİTASI "D Sisli Keşif" dokuları (madde 1068). ÇİZİM YOK: harita yalnızca kullanıcının verdiği overworld paketinin
parçalarıyla dizilir (tools/dunya_haritasi/paket/: arazi.png 16 px karo + nesneler, daglar.png, su.png animasyonlu su).
Kullanıcı 2026-12-08: kodla çizilen kara "yapay zeka ürünü" -> reddedildi; bulutlar kis_ada_bulut.png (Clouds.png paketi), anahtar Raven paketi.
Kullanıcı 2026-12-08 (2): "çölün her tarafı yemyeşil ... direk çöl ile başlasa", bataklık ve kar "kendi geniş bölgesi" -> anakara
BİYOM KUŞAKLARINA bölünür: batı = çöl (kıyısı kum adası karoları), güney çıkıntısı = bataklık (gölcükler + koyu orman + derin su
gölgesi), doğu = kar (kıyısı kar adası karoları), arada çimen kuşağı; geçiş = paketin kum/kar-çimen kenar karoları + sınırda tek köşelik
kum / çimen / kar lekeleri.

Köşe ızgarası (Wang 2 köşe; her köşe su / çimen / kum / kar) + paketin 3x3 blok + 4 iç köşe karoları.
Su + kum + çimen buluşan kıyı karosu: çimen kıyı karosu, çimen pikselleri kum-çimen karosuyla değiştirilir (kıyı çizgisi + köpük kalır).
Çıktı assets/ui/dunya_haritasi/ (1 sanat px = 3 ekran px):
  d_kara.png        640x360 kara + derin su gölgesi (su saydam; altında dunya_su.gdshader)
  d_su_mesafe.png / d_su_akis.png  su_doku.py: oyundaki su shader'ı (dunya_su.gdshader) için kıyı uzaklığı + akış
  d_bulut_<id>.png  640x360 kilitli biyomun bulut örtüsü (bütün kuşağı örter)
  d_anahtar.png     kilit simgesi (Raven 72)
  python -I tools/dunya_haritasi/d_harita.py        -> out/d_kontrol.png (örnek durum x3), out/d_kara_acik.png
"""
import os
import sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'proto_20261208', 'harita_secim'))
sys.path.insert(0, HERE)
import proto as P  # noqa: E402

PAKET = os.path.join(HERE, 'paket')
DST = os.path.join(P.ROOT, 'assets', 'ui', 'dunya_haritasi')
OUT = os.path.join(HERE, 'out')
W, H = 640, 360
TS = 16
COLS, ROWS = W // TS, (H + TS - 1) // TS
GEO = (1.06, -70, 34)
IDS = {'ada': 'dort_kose', 'col': 'col_ada', 'bat': 'bataklik_ada', 'dag': 'kis_ada'}
SU, CIMEN, KUM, KAR = 0, 1, 2, 3
DESERT_X, DESERT_PH = 240, 2.2
SNOW_X, SNOW_PH = 466, 0.5

BLOCK = {(0, 0, 0, 1): (0, 0), (0, 0, 1, 1): (1, 0), (0, 0, 1, 0): (2, 0), (0, 1, 0, 1): (0, 1), (1, 1, 1, 1): (1, 1),
         (1, 0, 1, 0): (2, 1), (0, 1, 0, 0): (0, 2), (1, 1, 0, 0): (1, 2), (1, 0, 0, 0): (2, 2)}
INNER_A = {(0, 1, 1, 1): (0, 3), (1, 0, 1, 1): (1, 3), (1, 1, 0, 1): (0, 4), (1, 1, 1, 0): (1, 4)}
INNER_F = {(0, 1, 1, 1): (1, 3), (1, 0, 1, 1): (2, 3), (1, 1, 0, 1): (1, 4), (1, 1, 1, 0): (2, 4)}
SETS = {
    'cimen': ((0, 0), INNER_A, False),
    'kum_ada': ((3, 0), INNER_A, False),
    'kar_ada': ((6, 0), INNER_A, False),
    'kum': ((9, 0), INNER_A, True),
    'kar': ((12, 0), INNER_A, True),
    'derin1': ((9, 5), INNER_A, False),
    'orman': ((0, 10), INNER_F, False),
    'koyu_orman': ((3, 10), INNER_F, False),
    'karli_orman': ((6, 10), INNER_F, False),
}
ISLAND_SET = {CIMEN: 'cimen', KUM: 'kum_ada', KAR: 'kar_ada'}
EDGE_SET = {KUM: 'kum', KAR: 'kar'}
OBJ = {
    'koy': (1, 254, 27, 274), 'tepe': (98, 253, 140, 284), 'kaya_dag': (147, 249, 189, 284), 'kumul': (160, 296, 214, 315),
    'kule': (146, 294, 157, 329), 'kale': (103, 297, 132, 328), 'magara_kum': (81, 259, 96, 268), 'magara_kar': (81, 276, 96, 285),
}
DAG = {'gri': (7, 15, 90, 83), 'karli': (103, 15, 186, 84)}

PLACE = [
    ('koy', (78, 236)),
    ('kumul', (96, 34)), ('kumul', (186, 56)), ('kumul', (142, 92)), ('kumul', (212, 128)), ('kaya_dag', (214, 30)),
    ('magara_kum', (118, 66)),
    ('tepe', (268, 40)), ('tepe', (304, 80)), ('tepe', (432, 50)), ('kale', (360, 62)),
    ('kule', (342, 196)),
    ('dag:gri', (500, 52)), ('dag:karli', (560, 64)), ('dag:karli', (628, 54)), ('dag:karli', (596, 122)),
    ('magara_kar', (552, 150)),
]
CLOUD_SEED = {'col': 11, 'bat': 12, 'dag': 13}

_ARAZI = None
SU_KARE = 32
SU_KARE_SAYISI = 15


def arazi():
    global _ARAZI
    if _ARAZI is None:
        _ARAZI = Image.open(os.path.join(PAKET, 'arazi.png')).convert('RGBA')
    return _ARAZI


def tile(cx, cy):
    return arazi().crop((cx * TS, cy * TS, cx * TS + TS, cy * TS + TS))


def obj(name):
    if name.startswith('dag:'):
        return Image.open(os.path.join(PAKET, 'daglar.png')).convert('RGBA').crop(DAG[name[4:]])
    return arazi().crop(OBJ[name])


def geo():
    return P.Geo(W, H, *GEO)


def corners(mask, thr=0.5):
    c = np.zeros((ROWS + 1, COLS + 1), bool)
    for j in range(ROWS + 1):
        for i in range(COLS + 1):
            x0, y0 = max(0, i * TS - TS // 2), max(0, j * TS - TS // 2)
            win = mask[y0:min(H, j * TS + TS // 2), x0:min(W, i * TS + TS // 2)]
            c[j, i] = win.size > 0 and win.mean() >= thr
    return c


def no_diagonals(c, within=None):
    c = c.copy()
    for _ in range(10):
        changed = False
        for j in range(ROWS):
            for i in range(COLS):
                q = (c[j, i], c[j, i + 1], c[j + 1, i], c[j + 1, i + 1])
                if q in ((True, False, False, True), (False, True, True, False)):
                    blk = np.ones((2, 2), bool) if within is None else within[j:j + 2, i:i + 2]
                    new = c[j:j + 2, i:i + 2] | blk
                    if (new != c[j:j + 2, i:i + 2]).any():
                        c[j:j + 2, i:i + 2] = new
                        changed = True
        if not changed:
            break
    return c


def grow(c):
    p = np.pad(c, 1, constant_values=False)
    out = c.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out |= p[1 + dy:1 + dy + c.shape[0], 1 + dx:1 + dx + c.shape[1]]
    return out


def erode(c):
    return ~grow(~c)


def grove(c, seed, keep=0.6):
    rng = np.random.default_rng(seed)
    c = c & (rng.random(c.shape) < keep)
    for j in range(ROWS):
        for i in range(COLS):
            if c[j:j + 2, i:i + 2].all():
                k = int(rng.integers(0, 4))
                c[j + k // 2, i + k % 2] = False
    return c


def speckle(cand, seed, keep):
    rng = np.random.default_rng(seed)
    out = np.zeros_like(cand)
    ys, xs = np.nonzero(cand)
    for k in rng.permutation(len(ys)):
        y, x = ys[k], xs[k]
        if rng.random() < keep and not out[max(0, y - 1):y + 2, max(0, x - 1):x + 2].any():
            out[y, x] = True
    return out


def piece(set_name, q):
    (ox, oy), inner, opaque = SETS[set_name]
    if q in BLOCK:
        dx, dy = BLOCK[q]
        return tile(ox + dx, oy + dy)
    if q in inner:
        dx, dy = inner[q]
        return tile(ox + dx, oy + dy)
    if opaque:
        return None
    out = Image.new('RGBA', (TS, TS), (0, 0, 0, 0))
    for part in ((q[0], 0, 0, 0), (0, q[1], 0, 0), (0, 0, q[2], 0), (0, 0, 0, q[3])):
        if part in BLOCK:
            dx, dy = BLOCK[part]
            out.alpha_composite(tile(ox + dx, oy + dy))
    return out


def autotile(img, c, set_name):
    for j in range(ROWS):
        for i in range(COLS):
            q = tuple(int(v) for v in (c[j, i], c[j, i + 1], c[j + 1, i], c[j + 1, i + 1]))
            if q == (0, 0, 0, 0):
                continue
            t = piece(set_name, q)
            if t is not None:
                img.alpha_composite(t, (i * TS, j * TS))


def grass_px(t):
    a = np.asarray(t).astype(int)
    return (a[..., 3] == 255) & (a[..., 1] > 115) & (a[..., 1] > a[..., 0] + 25) & (a[..., 2] < 75)


def terrain_tile(c):
    land = tuple(int(v != SU) for v in c)
    kinds = sorted(set(v for v in c if v != SU))
    if not kinds:
        return None
    if len(kinds) == 1:
        return piece(ISLAND_SET[kinds[0]], land)
    biome = KUM if KUM in kinds else KAR
    q = tuple(1 if v == biome else (0 if v == CIMEN else -1) for v in c)
    if SU not in c:
        return piece(EDGE_SET[biome], q)
    base = piece('cimen', land)
    fill = tuple(1 if v == -1 else v for v in q)
    ov = piece(EDGE_SET[biome], fill) or piece(EDGE_SET[biome], (1, 1, 1, 1))
    b = np.asarray(base).copy()
    o = np.asarray(ov)
    m = grass_px(base)
    b[m] = o[m]
    return Image.fromarray(b)


def object_corners():
    m = np.zeros((ROWS + 1, COLS + 1), bool)
    for name, (x, y) in PLACE:
        w, h = obj(name).size
        m[max(0, (y - h) // TS - 1):y // TS + 2, max(0, (x - w // 2) // TS - 1):(x + w // 2) // TS + 2] = True
    return m


def zones(g):
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    land = g.land
    main = g.main
    desert = main & (xx < DESERT_X + 26 * np.sin(yy / 31 + DESERT_PH) + 9 * np.sin(yy / 12 + 2.0))
    snow = main & (xx > SNOW_X + 24 * np.sin(yy / 29 + SNOW_PH) + 9 * np.sin(yy / 11))
    swamp = main & ~desert & ~snow & (xx > 272 + 6 * np.sin(yy / 9)) & (yy > 86 + 9 * np.sin(xx / 15 + 1.2))
    return land, desert, snow, swamp


def classes(g):
    land, desert, snow, swamp = zones(g)
    land_c = no_diagonals(corners(land, 0.45))
    K = np.where(land_c, CIMEN, SU)
    dc = corners(desert, 0.5) & land_c
    sc = corners(snow, 0.5) & land_c
    inner = erode(land_c)
    dc = no_diagonals(dc, land_c) & land_c
    sc = no_diagonals(sc, land_c) & land_c
    K[dc] = KUM
    K[sc] = KAR
    for mask, kind, seed, near, far in ((dc, KUM, 21, 0.55, 0.25), (sc, KAR, 22, 0.55, 0.0)):
        ring1 = grow(mask) & ~mask & inner & (K == CIMEN)
        ring2 = grow(grow(mask)) & ~grow(mask) & inner & (K == CIMEN)
        K[speckle(ring1, seed, near)] = kind
        K[speckle(ring2, seed + 10, far)] = kind
        fixed = no_diagonals(K == kind, land_c) & land_c & (K == CIMEN)
        K[fixed] = kind
    dc = K == KUM
    sc = K == KAR
    oasis = erode(erode(dc)) & ~erode(erode(erode(dc)))
    K[speckle(oasis & ~object_corners(), 23, 0.35)] = CIMEN
    snowless = erode(erode(sc)) & ~erode(erode(erode(sc)))
    K[speckle(snowless, 24, 0.3)] = CIMEN
    wc = corners(swamp, 0.5) & (K == CIMEN) & ~grow(dc | sc)
    lakes = speckle(erode(erode(wc)), 25, 0.5)
    K[lakes] = SU
    return K, wc, dc, sc


def kara(g):
    img = Image.new('RGBA', (COLS * TS, ROWS * TS), (0, 0, 0, 0))
    K, wc, dc, sc = classes(g)
    sea = K == SU
    d = np.where(sea, 99, 0)
    for _ in range(12):
        p = np.pad(d, 1, constant_values=99)
        nb = np.minimum.reduce([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]) + 1
        d = np.where(sea, np.minimum(d, nb), 0)
    autotile(img, no_diagonals(d >= 4), 'derin1')
    for j in range(ROWS):
        for i in range(COLS):
            t = terrain_tile((K[j, i], K[j, i + 1], K[j + 1, i], K[j + 1, i + 1]))
            if t is not None:
                img.alpha_composite(t, (i * TS, j * TS))
    autotile(img, no_diagonals(erode(wc)), 'derin1')
    land = K != SU
    grassy = (K == CIMEN) & erode(land) & ~grow(dc | sc)
    autotile(img, grove(wc & grassy, 31, 0.75), 'koyu_orman')
    north = np.zeros_like(grassy)
    north[:8, :] = True
    autotile(img, grove(grassy & ~grow(wc) & north, 32, 0.45), 'orman')
    autotile(img, grove(erode(sc) & (K == KAR) & ~north, 33, 0.55), 'karli_orman')
    for name, p in PLACE:
        P.paste(img, obj(name), p[0], p[1], 'cb')
    return img.crop((0, 0, W, H)), K, wc, dc, sc


def su_strip():
    return Image.open(os.path.join(PAKET, 'su.png')).convert('RGBA').crop((0, 0, SU_KARE * SU_KARE_SAYISI, SU_KARE))


def water_frame(k=0):
    fr = su_strip().crop((k * SU_KARE, 0, k * SU_KARE + SU_KARE, SU_KARE))
    bg = Image.new('RGBA', (W, H))
    for y in range(0, H, SU_KARE):
        for x in range(0, W, SU_KARE):
            bg.paste(fr, (x, y))
    return bg


def zone_px(cmask):
    big = np.kron(cmask.astype(np.uint8), np.ones((TS, TS), np.uint8))[TS // 2:TS // 2 + H, TS // 2:TS // 2 + W] > 0
    out = np.zeros((H, W), bool)
    out[:big.shape[0], :big.shape[1]] = big
    return out


def cloud_layer(cmask, seed):
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    cl = P.clouds()
    rng = np.random.default_rng(seed)
    m = zone_px(grow(cmask))
    pts = []
    for row, y in enumerate(range(0, H + 24, 24)):
        for x in range((row % 2) * 21, W + 42, 42):
            if m[min(y, H - 1), min(x, W - 1)]:
                pts.append((x + int(rng.integers(-8, 9)), y + int(rng.integers(-6, 7))))
    rng.shuffle(pts)
    for x, y in pts:
        P.paste(img, cl[int(rng.choice([3, 4, 5]))], x, y, 'c')
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    g = geo()
    land, K, wc, dc, sc = kara(g)
    import su_doku
    land = su_doku.derin_basamak(land)
    land.save(os.path.join(DST, 'd_kara.png'))
    su_doku.main()
    clouds = {'col': cloud_layer(dc, CLOUD_SEED['col']), 'bat': cloud_layer(wc, CLOUD_SEED['bat']), 'dag': cloud_layer(sc, CLOUD_SEED['dag'])}
    for k, im in clouds.items():
        im.save(os.path.join(DST, 'd_bulut_%s.png' % IDS[k]))
    P.SP.raven(72).save(os.path.join(DST, 'd_anahtar.png'))
    print('MARKERS', {IDS[k]: g.Ti(P.MK[k]) for k in IDS})
    full = water_frame()
    full.alpha_composite(land)
    P.up(full).convert('RGB').save(os.path.join(OUT, 'd_kara_acik.png'))
    full.alpha_composite(clouds['bat'])
    full.alpha_composite(clouds['dag'])
    P.up(full).convert('RGB').save(os.path.join(OUT, 'd_kontrol.png'))


if __name__ == '__main__':
    main()
