"""DÜNYA HARİTASI "D Sisli Keşif" dokuları (madde 1068). ÇİZİM YOK: harita yalnızca kullanıcının verdiği overworld paketinin
parçalarıyla dizilir (tools/dunya_haritasi/paket/: arazi.png 16 px karo + nesneler, daglar.png, su.png 10 kare animasyonlu su).
Kullanıcı 2026-12-08: kodla çizilen kara "yapay zeka ürünü" -> reddedildi; bulutlar kis_ada_bulut.png (Clouds.png paketi), anahtar Raven paketi.

Kıyı / kum / kar / orman / derin su: köşe ızgarası (Wang 2 köşe) + paketin 3x3 blok + 4 iç köşe karoları.
Çıktı assets/ui/dunya_haritasi/ (1 sanat px = 3 ekran px):
  d_kara.png        640x360 kara + derin su gölgesi (su saydam; altında d_su.png oyunda kayar)
  d_su.png          paketin su animasyonu (15 x 32x32; paketteki açıklama satırı kırpılır)
  d_bulut_<id>.png  640x360 kilitli bölgenin bulut örtüsü
  d_anahtar.png     kilit simgesi (Raven 72)
  python -I tools/dunya_haritasi/d_harita.py        -> out/d_kontrol.png (örnek durum x3), out/d_kara_acik.png
"""
import os
import sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'proto_20261208', 'harita_secim'))
import proto as P  # noqa: E402

PAKET = os.path.join(HERE, 'paket')
DST = os.path.join(P.ROOT, 'assets', 'ui', 'dunya_haritasi')
OUT = os.path.join(HERE, 'out')
W, H = 640, 360
TS = 16
COLS, ROWS = W // TS, (H + TS - 1) // TS
GEO = (1.06, -70, 34)
IDS = {'ada': 'dort_kose', 'col': 'col_ada', 'bat': 'bataklik_ada', 'dag': 'kis_ada'}

BLOCK = {(0, 0, 0, 1): (0, 0), (0, 0, 1, 1): (1, 0), (0, 0, 1, 0): (2, 0), (0, 1, 0, 1): (0, 1), (1, 1, 1, 1): (1, 1),
         (1, 0, 1, 0): (2, 1), (0, 1, 0, 0): (0, 2), (1, 1, 0, 0): (1, 2), (1, 0, 0, 0): (2, 2)}
INNER_A = {(0, 1, 1, 1): (0, 3), (1, 0, 1, 1): (1, 3), (1, 1, 0, 1): (0, 4), (1, 1, 1, 0): (1, 4)}
INNER_F = {(0, 1, 1, 1): (1, 3), (1, 0, 1, 1): (2, 3), (1, 1, 0, 1): (1, 4), (1, 1, 1, 0): (2, 4)}
SETS = {
    'cimen': ((0, 0), INNER_A, False),
    'kum': ((9, 0), INNER_A, True),
    'kar': ((12, 0), INNER_A, True),
    'derin1': ((9, 5), INNER_A, False),
    'derin2': ((9, 10), INNER_A, False),
    'orman': ((0, 10), INNER_F, False),
    'koyu_orman': ((3, 10), INNER_F, False),
    'karli_orman': ((6, 10), INNER_F, False),
}
OBJ = {
    'koy': (1, 254, 27, 274), 'tepe': (98, 253, 140, 284), 'kaya_dag': (147, 249, 189, 284), 'kumul': (160, 296, 214, 315),
    'kaktus': (164, 327, 170, 335), 'kule': (146, 294, 157, 329), 'kale': (103, 297, 132, 328),
}
DAG = {'gri': (7, 15, 90, 83), 'karli': (103, 15, 186, 84), 'gri_k': (0, 96, 64, 160), 'karli_k': (96, 96, 160, 160)}

FORESTS = [(150, 6, 30, 20), (352, 14, 50, 20), (522, 128, 22, 12), (612, 112, 36, 18), (300, 96, 18, 10)]
SNOW_FORESTS = [(566, 74, 44, 13)]
PLACE = [
    ('koy', (150, 210)), ('tepe', (300, 60)), ('tepe', (452, 58)), ('tepe', (560, 120)), ('kaya_dag', (306, 24)),
    ('kumul', (226, 40)), ('kumul', (258, 74)),
    ('kule', (452, 124)),
    ('dag:karli', (540, 30)), ('dag:karli', (612, 40)), ('dag:karli_k', (580, 62)), ('dag:gri_k', (500, 18)),
]
CLOUD_PLACE = {
    'col': [(3, (-36, 4)), (1, (8, -10)), (5, (24, 16)), (4, (-8, 22))],
    'bat': [(3, (-44, 6)), (2, (2, -8)), (4, (40, 12)), (5, (6, 24))],
    'dag': [(3, (-70, 14)), (0, (-6, -14)), (1, (70, -30)), (2, (24, 40)), (5, (96, 34))],
}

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


def no_diagonals(c):
    c = c.copy()
    for _ in range(8):
        changed = False
        for j in range(ROWS):
            for i in range(COLS):
                q = (c[j, i], c[j, i + 1], c[j + 1, i], c[j + 1, i + 1])
                if q in ((True, False, False, True), (False, True, True, False)):
                    c[j:j + 2, i:i + 2] = True
                    changed = True
        if not changed:
            break
    return c


def erode(c):
    p = np.pad(c, 1, constant_values=False)
    out = c.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out &= p[1 + dy:1 + dy + c.shape[0], 1 + dx:1 + dx + c.shape[1]]
    return out


def grove(c, seed):
    rng = np.random.default_rng(seed)
    c = c & (rng.random(c.shape) < 0.6)
    for j in range(ROWS):
        for i in range(COLS):
            if c[j:j + 2, i:i + 2].all():
                k = int(rng.integers(0, 4))
                c[j + k // 2, i + k % 2] = False
    return c


def autotile(img, c, set_name):
    (ox, oy), inner, opaque = SETS[set_name]
    for j in range(ROWS):
        for i in range(COLS):
            q = tuple(int(v) for v in (c[j, i], c[j, i + 1], c[j + 1, i], c[j + 1, i + 1]))
            if q == (0, 0, 0, 0):
                continue
            pos = (i * TS, j * TS)
            if q in BLOCK:
                dx, dy = BLOCK[q]
                img.alpha_composite(tile(ox + dx, oy + dy), pos)
            elif q in inner:
                dx, dy = inner[q]
                img.alpha_composite(tile(ox + dx, oy + dy), pos)
            elif not opaque:
                for part in ((q[0], 0, 0, 0), (0, q[1], 0, 0), (0, 0, q[2], 0), (0, 0, 0, q[3])):
                    if part in BLOCK:
                        dx, dy = BLOCK[part]
                        img.alpha_composite(tile(ox + dx, oy + dy), pos)


def blob_mask(g, spec):
    cx, cy, rx, ry = spec
    return P.fillpoly(W, H, P.blob(*g.T((cx, cy)), rx * GEO[0], ry * GEO[0], int(cx + cy), .18))


def kara(g):
    img = Image.new('RGBA', (COLS * TS, ROWS * TS), (0, 0, 0, 0))
    land_c = no_diagonals(corners(g.land, 0.45))
    sea = ~land_c
    d = np.where(sea, 99, 0)
    for _ in range(12):
        p = np.pad(d, 1, constant_values=99)
        nb = np.minimum.reduce([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]]) + 1
        d = np.where(sea, np.minimum(d, nb), 0)
    autotile(img, no_diagonals(d >= 4), 'derin1')
    autotile(img, land_c, 'cimen')
    inland = erode(erode(land_c))
    reg = {k: no_diagonals(corners(g.reg[k], 0.4)) & inland for k in ('col', 'bat', 'dag')}
    autotile(img, no_diagonals(reg['col']) & inland, 'kum')
    autotile(img, no_diagonals(reg['dag']) & inland, 'kar')
    autotile(img, reg['bat'], 'koyu_orman')
    busy = reg['col'] | reg['dag'] | reg['bat']
    for spec in FORESTS:
        fc = grove(corners(blob_mask(g, spec), 0.4) & inland & erode(~busy), int(spec[0]))
        autotile(img, fc, 'orman')
    for spec in SNOW_FORESTS:
        fc = grove(corners(blob_mask(g, spec), 0.4) & erode(reg['dag']), int(spec[0]))
        autotile(img, fc, 'karli_orman')
    for name, p in PLACE:
        P.paste(img, obj(name), *g.Ti(p), 'cb')
    return img.crop((0, 0, W, H))


def su_strip():
    return Image.open(os.path.join(PAKET, 'su.png')).convert('RGBA').crop((0, 0, SU_KARE * SU_KARE_SAYISI, SU_KARE))


def water_frame(k=0):
    fr = su_strip().crop((k * SU_KARE, 0, k * SU_KARE + SU_KARE, SU_KARE))
    bg = Image.new('RGBA', (W, H))
    for y in range(0, H, SU_KARE):
        for x in range(0, W, SU_KARE):
            bg.paste(fr, (x, y))
    return bg


def cloud_layer(g, key):
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    cl = P.clouds()
    x, y = g.Ti(P.REG[key][:2])
    for ci, (dx, dy) in CLOUD_PLACE[key]:
        P.paste(img, cl[ci], x + dx, y + dy, 'c')
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    g = geo()
    land = kara(g)
    land.save(os.path.join(DST, 'd_kara.png'))
    su_strip().save(os.path.join(DST, 'd_su.png'))
    clouds = {}
    for k in ('col', 'bat', 'dag'):
        clouds[k] = cloud_layer(g, k)
        clouds[k].save(os.path.join(DST, 'd_bulut_%s.png' % IDS[k]))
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
