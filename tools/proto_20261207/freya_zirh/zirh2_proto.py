"""Freya pasifi Pembe Zırh, 2. tur: ince, saydam, AYRI parçalar (kask, göğüslük, kolluk, bacaklık).

Kullanıcı (2026-12-07): "kristal plaka pelerini zırhla kaplamasın, çok kaba ve her yeri kaplıyor; daha zarif, vücudun bazı
yerlerini kaplayan kolluk / bacaklık / kask / göğüslük tarzı ayrı ayrı parçalarda ince saydam zırh."

Pelerin / ten pikseli hiç boyanmaz: sayfadaki renkler sınıflara ayrılır (HAIR / CAPE / BODY / SKIN / LEG), her parça yalnız izinli
sınıfa ve boş piksele düşer. Kask şablon (baş tepesine çapalı), göğüslük şablon + BODY maskesi, kolluk el kümesinden, bacaklık
LEG + çizme renginden bulunur. Sahne / çubuk / ışık / zaman çizelgesi 1. turun betiğinden (zirh_proto.py).
Çıktı: out/zirh2_karsilastirma.webp (hareketli, gündüz + gece), out/zirh2_ozet.png (yönler + çatlak)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, 'out')
os.makedirs(OUT, exist_ok=True)
SHEETS = os.path.join(PROJECT, 'assets', 'characters', 'pembe', 'sheets')


def sheet(name):
    return Image.open(os.path.join(SHEETS, name + '.png')).convert('RGBA')


def _source_sheet():
    """1. turun okuduğu kaynak sayfa masaüstünden taşındı: oyun sayfalarından aynı dizilim (8 sütun, 48 px, 6x)."""
    out = Image.new('RGBA', (8 * 48, 24 * 48))
    idle, walk = sheet('idle'), sheet('walk')
    for d, row in ((0, 0), (1, 3), (2, 1), (3, 2)):
        for c in range(4):
            i = d * 4 + c
            out.paste(idle.crop((c * 48, row * 48, c * 48 + 48, row * 48 + 48)), ((i % 8) * 48, (i // 8) * 48))
        for c in range(6):
            i = 16 + d * 6 + c
            out.paste(walk.crop((c * 48, row * 48, c * 48 + 48, row * 48 + 48)), ((i % 8) * 48, (i // 8) * 48))
    return out.resize((out.width * 6, out.height * 6), Image.NEAREST)


_open = Image.open


def _patched(fp, *a, **k):
    if isinstance(fp, str) and fp.endswith('yeni karakter.png') and not os.path.exists(fp):
        return _source_sheet()
    return _open(fp, *a, **k)


Image.open = _patched
sys.path.insert(0, os.path.join(PROJECT, 'tools', 'proto_20261205', 'yeni_karakter_p'))
import zirh_proto as Z  # noqa: E402

Q, GG = Z.Q, Z.GG

## ---------------------------------------------------------------- renk sınıfları

HAIR, CAPE, BODY, SKIN, LEG, OTHER = 1, 2, 3, 4, 5, 6
CLASS = {HAIR: '833700 a54e0a 622700 d37005', CAPE: 'c13856 952452 711848 e26095',
         BODY: '671b38 87363d b15d5d d67d85 4d441e 7a6c37', SKIN: 'fcc7c7 f6ddd6 d39595 834545 fff0f7',
         LEG: '5f4d51 8f7a77 aa9d99'}
LUT = {int(h, 16): c for c, s in CLASS.items() for h in s.split()}


def classes(a8):
    key = (a8[:, :, 0].astype(np.int32) << 16) | (a8[:, :, 1].astype(np.int32) << 8) | a8[:, :, 2]
    out = np.zeros(key.shape, np.int8)
    for v in np.unique(key):
        out[key == v] = LUT.get(int(v), OTHER)
    out[a8[:, :, 3] < 128] = 0
    return out


## ---------------------------------------------------------------- şablonlar
## o parlak kenar, + saydam yüz, - gölgeli yüz, # koyu kenar, * beyaz ışık, x taş. Sütun 0 = x 14, satır 0 = y 4 (baş tepesi y 8).

HELM = {
    'down': """
.......oooooo.......
......o*++---#......
.....o*+++----#.....
....o*++++-----#....
....o+++++-----#....
....o+++++-----#....
...oooo++++--oooo...
...o+..ooo#oo..-#...
...o+....xx....-#...
...o+..........-#...
...o+..........-#...
...oo..........##...
....o..........#....
""",
    'left': """
........ooooo.......
......o*++---#......
.....o*+++----#.....
....o*++++-----#....
....o+++++-----#....
....o+++++-----#....
....xooo++------#...
........oooo--oo#...
.........o+-oo......
.........o+-#.......
.........o+-#.......
.........o+#........
..........o#........
""",
    'up': """
.......oooooo.......
......o*++---#......
.....o*+++----#.....
....o*++++-----#....
....o+++++-----#....
....o+++++-----#....
...o++++++------#...
...ooo++++----ooo...
......ooo+-ooo......
.........oo.........
""",
}
WING = {        ## Valkür: kubbe yok; taşlı alın bandı + şakaktan yana / geriye açılan küçük kanat. Sütun 0 = x 10
    'down': """
............................
...o....................o...
...oo..................oo...
...o*o................o*o...
....o+o..............o+o....
...oo++o............o++oo...
....oo+ooo........ooo+oo....
......oo..ooo##ooo..oo......
.............xx.............
""",
    'left': """
............................
............................
...................ooo......
................ooo*+o......
...............o*++ooo......
..............o+++++o.......
..............o++oooo.......
........xoo...o+++o.........
..........oooo*oo...........
..............o.............
""",
    'up': """
............................
...o....................o...
...oo..................oo...
...o*o................o*o...
....o+o..............o+o....
...oo++o............o++oo...
....oo+oo..........oo+oo....
......oo.ooo....ooo.oo......
............oooo............
""",
}
CHEST = {      ## satır 0 = y 26, sütun 0 = x 18
    'down': """
...oo++oo.
...o*+--#.
...o++--#.
....o+-#..
...oo+-##.
""",
    'left': """
..oo......
..*+-.....
..o+-.....
...o-.....
..oo#.....
""",
    'up': '',
}
NAMES = {0: 'down', 1: 'up', 2: 'left', 3: 'right'}


def stamp(S, lab, part, txt, x0, y0, ok, flip_c=None):
    for r, row in enumerate(txt.strip('\n').split('\n')):
        for c, ch in enumerate(row):
            if ch == '.':
                continue
            x, y = x0 + c, y0 + r
            if flip_c is not None:
                x = int(round(2 * flip_c - x))
            if 0 <= x < 48 and 0 <= y < 48 and ok[y, x]:
                S[y, x] = ch
                lab[y, x] = part


def comps(m):
    seen = np.zeros(m.shape, bool)
    out = []
    for y, x in zip(*np.nonzero(m)):
        if seen[y, x]:
            continue
        st, pts = [(y, x)], []
        seen[y, x] = True
        while st:
            cy, cx = st.pop()
            pts.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < 48 and 0 <= nx < 48 and m[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        st.append((ny, nx))
        out.append(np.array(pts))
    return out


BRIGHT = {0xd67d85: 3, 0xb15d5d: 2, 0x87363d: 1}


def put(S, lab, part, y, x, ch):
    S[y, x] = ch
    lab[y, x] = part


def bracer(S, lab, part, p, key, C):
    """Bilekten dirseğe 3 satır, 2 px: elin üstünden yukarı, kolun açık piksellerini izler."""
    c = p[p[:, 0] == p[:, 0].min()][:, 1].mean()
    y = int(p[:, 0].min()) - 1
    for r, pair in enumerate((('o', 'o'), ('o', '-'), ('*', '-'))):
        best = None
        for x in range(int(c) - 3, int(c) + 4):
            if C[y - r, x] != BODY or C[y - r, x + 1] != BODY or lab[y - r, x] == 2 or lab[y - r, x + 1] == 2:
                continue
            b = BRIGHT.get(int(key[y - r, x]), 0) + BRIGHT.get(int(key[y - r, x + 1]), 0)
            sc = b - 2.5 * abs(x + 0.5 - c)
            if best is None or sc > best[0]:
                best = (sc, x)
        if best is None or abs(best[1] + 0.5 - c) > 1.6:
            return
        put(S, lab, part, y - r, best[1], pair[0])
        put(S, lab, part, y - r, best[1] + 1, pair[1])
        c = best[1] + 0.5


def greaves(S, lab, key, C, feet):
    """Her bacak ayrı: çorabın açık pikselleri (q, v) + dış hattı + altındaki çizme boğazı; diz ucunda tek parlak piksel."""
    core = (key == 0x8f7a77) | (key == 0xaa9d99)
    core &= C == LEG
    legs = [p for p in comps(core) if len(p) >= 2]
    for p in legs:
        y0, y1, x0, x1 = p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()
        for y in range(y0, y1 + 1):
            xs = sorted(p[p[:, 0] == y][:, 1])
            if not xs:
                continue
            if C[y, xs[0] - 1] == LEG and xs[-1] - xs[0] < 2:
                xs = [xs[0] - 1] + xs
            for i, x in enumerate(xs):
                put(S, lab, 5, y, x, 'o' if i == 0 else ('-' if i == len(xs) - 1 else '+'))
        for y, e in ((y1 + 1, ('o', '-')), (y1 + 2, ('#', '#'))):
            for x in range(x0, x1 + 1):
                if C[y, x] == BODY and y < feet:
                    put(S, lab, 5, y, x, e[0] if x == x0 else e[1])
        kx = (x0 + x1) // 2
        if C[y0 - 1, kx] in (SKIN, BODY):
            put(S, lab, 5, y0 - 1, kx, '*')
    if not legs:
        for y in (feet - 2, feet - 1, feet - 3):
            xs = [x for x in range(1, 47) if C[y, x] == BODY and int(key[y, x]) in (0xb15d5d, 0x87363d)]
            for x in xs:
                put(S, lab, 5, y, x, 'o' if x - 1 not in xs else '-')
            if xs:
                break


_CACHE = {}


def build(style, fr, dirn):
    key = (style, fr.tobytes(), dirn)
    if key in _CACHE:
        return _CACHE[key]
    a8 = np.asarray(fr)
    C = classes(a8)
    S = np.full((48, 48), '.', '<U1')
    lab = np.zeros((48, 48), np.int8)
    name = NAMES[dirn]
    base = 'left' if name == 'right' else name
    Y, X = np.mgrid[0:48, 0:48]
    ys, xs = np.nonzero(C == HAIR)
    top = int(ys.min())
    row = X[(C > 0) & (Y >= top + 3) & (Y <= top + 4)]
    cx = (int(row.min()) + int(row.max())) / 2.0
    flip = cx if name == 'right' else None
    sx = int(round(cx - 23.5))
    feet = int(np.nonzero(C)[0].max())
    rgb = (a8[:, :, 0].astype(np.int32) << 16) | (a8[:, :, 1].astype(np.int32) << 8) | a8[:, :, 2]
    greaves(S, lab, rgb, C, feet)
    core = np.isin(rgb, [0xfcc7c7, 0xf6ddd6, 0xd39595]) & (C == SKIN) & (Y >= top + 20) & (Y <= top + 25)
    hands = [p for p in comps(core) if len(p) >= 3]
    for i, p in enumerate(sorted(hands, key=lambda p: p[:, 1].mean())[:2]):
        bracer(S, lab, 3 + i, p, rgb, C)
    stamp(S, lab, 2, CHEST[base], 18 + sx, top + 18, (C == BODY) & (lab == 0), flip)
    ok = (C == HAIR) | (C == 0) | ((C == SKIN) & (Y <= top + 7))
    if style == 'C':
        stamp(S, lab, 1, WING[base], 10 + sx, top - 1, ok, flip)
    else:
        stamp(S, lab, 1, HELM[base], 14 + sx, top - 1, ok, flip)
    _CACHE[key] = (C, S, lab)
    return _CACHE[key]


## ---------------------------------------------------------------- boyama

EDGE, FACE = np.array((255, 168, 220), np.float32), np.array((255, 150, 212), np.float32)
SHADE, DEEP = np.array((228, 92, 172), np.float32), np.array((186, 46, 132), np.float32)
WHITE, GEM = np.array((255, 244, 251), np.float32), np.array((255, 60, 168), np.float32)
INK = {     ## simge -> (renk, örtücülük)
    'A': {'o': (EDGE, 0.88), '+': (FACE, 0.40), '-': (SHADE, 0.40), '#': (DEEP, 0.72), '*': (WHITE, 0.85), 'x': (GEM, 1.0)},
    'B': {'o': (EDGE, 0.85), '+': (FACE, 0.14), '-': (FACE, 0.10), '#': (SHADE, 0.80), '*': (EDGE, 0.45), 'x': (GEM, 1.0)},
    'C': {'o': (EDGE, 0.92), '+': (FACE, 0.55), '-': (SHADE, 0.50), '#': (DEEP, 0.72), '*': (WHITE, 0.90), 'x': (GEM, 1.0)},
}
AIR = 0.30      ## boş pikselde (gövdenin dışında) ek örtücülük: cam çimeni gösterince griye dönüyordu
STYLES = [('A', 'A İnce Cam'), ('B', 'B Kristal Hat'), ('C', 'C Valkür')]


def armored_sprite(style, fr, dirn, t, st):
    C, S, lab = build(style, fr, dirn)
    a = np.asarray(fr).astype(np.float32)
    Y, X = np.mgrid[0:48, 0:48]
    vis = np.zeros((48, 48), bool)
    lead = np.zeros((48, 48), bool)
    for p in range(1, 6):
        k = st['reveal'].get(p, 0.0)
        m = lab == p
        if k <= 0 or not m.any():
            continue
        y0, y1 = Y[m].min(), Y[m].max()
        cut = y1 + 1 - k * (y1 - y0 + 1)
        mv = m & (Y >= cut)
        vis |= mv
        if k < 1:
            lead |= mv & (Y < math.floor(cut) + 1)
    if not vis.any():
        return fr, vis, lab
    out = a.copy()
    col = np.zeros((48, 48, 3), np.float32)
    al = np.zeros((48, 48), np.float32)
    for ch, (c, o) in INK[style].items():
        m = vis & (S == ch)
        col[m], al[m] = c, o
    air = vis & (C == 0)
    al[air] = np.minimum(1.0, al[air] + AIR)
    if st['shine'] is not None:
        sh = vis & (np.abs((X + Y) - st['shine']) < 1.5)
        col[sh] += (WHITE - col[sh]) * 0.7
        al[sh] = np.minimum(1.0, al[sh] + 0.3)
    for s in (1, 2):
        if st['crack'] < s:
            continue
        for p in Z.STAGE_PIECES[s]:
            m = (lab == p) & vis
            if not m.any():
                continue
            ys, xs = np.nonzero(m)
            x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
            for poly in Z.CRACKS[p]:
                pts = [(int(round(x0 + u * (x1 - x0))), int(round(y0 + v * (y1 - y0)))) for u, v in poly]
                for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                    for x, y in Z.line_px(ax, ay, bx, by):
                        if m[y, x]:
                            col[y, x], al[y, x] = DEEP * 0.6, (0.95 if p == 1 else 0.0)
    col[lead], al[lead] = WHITE, 1.0
    if st['flash'] > 0:
        col[vis] += (255 - col[vis]) * 0.8 * st['flash']
        al[vis] = np.minimum(1.0, al[vis] + 0.35 * st['flash'])
    base_a = a[:, :, 3] / 255.0
    ao = al + base_a * (1 - al)
    mix = (col * al[:, :, None] + a[:, :, :3] * (base_a * (1 - al))[:, :, None]) / np.maximum(ao, 1e-4)[:, :, None]
    out[vis, :3] = mix[vis]
    out[vis, 3] = (ao * 255)[vis]
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), 'RGBA'), vis, lab


## ---------------------------------------------------------------- sahne ayarı (1. tur betiğine)

Z.armored_sprite = armored_sprite
Z.STYLES = STYLES
Z.LOOP = 8.0
Z.SEGS = [(0.0, 1.5, Q.DOWN, False), (1.5, 2.4, Q.DOWN, True), (2.4, 3.5, Q.RIGHT, True), (3.5, 4.4, Q.UP, True),
          (4.4, Z.LOOP, Q.DOWN, False)]
Z.HITS = [5.0, 5.5, 6.0, 6.5]
Z.T_BREAK = Z.HITS[-1]
Z.T_SHIELD_HIT = 7.2


def still(style, idx, dirn, crack=0, armor=True):
    fr = Q.frame(idx)
    if not armor:
        return fr
    st = {'reveal': {p: 1.0 for p in range(1, 6)}, 'flash': 0.0, 'crack': crack, 'shine': None}
    return armored_sprite(style, fr, dirn, 0.0, st)[0]


ROWS = [('önden', 0, 0, 0), ('yandan', 12, 3, 0), ('arkadan', 4, 1, 0), ('yürürken', 17, 0, 0), ('yürürken', 35, 3, 0),
        ('çatlak', 0, 0, 2)]


def summary(path, S=6, rows=ROWS):
    cols = [(None, 'zırhsız')] + STYLES
    w, h = 30, 38
    bg = Z.Q.BG.crop((150, 330, 150 + w, 330 + h)).convert('RGBA')
    im = Image.new('RGB', (90 + len(cols) * (w * S + 6), 34 + len(rows) * (h * S + 6)), (24, 20, 26))
    for ci, (sid, nm) in enumerate(cols):
        Q.label(im, nm, 90 + ci * (w * S + 6) + 4, 2, 32)
        for ri, (_, idx, d, cr) in enumerate(rows):
            c = bg.copy()
            c.alpha_composite(still(sid, idx, d, cr, sid is not None).crop((9, 4, 9 + w, 4 + h)))
            im.paste(c.resize((w * S, h * S), Image.NEAREST).convert('RGB'), (90 + ci * (w * S + 6), 34 + ri * (h * S + 6)))
    for ri, r in enumerate(rows):
        Q.label(im, r[0], 6, 34 + ri * (h * S + 6) + h * S // 2 - 8, 16)
    im.save(path)


def animate(path):
    PWS, PHS = Z.PW * Z.S, Z.PH * Z.S
    HEAD = 30
    frames = []
    n = int(Z.LOOP / Z.DT)
    for fi in range(n):
        t = fi * Z.DT
        out = Image.new('RGB', (3 * PWS + 12, HEAD + 2 * PHS + 6), (24, 20, 26))
        for ci, (sid, name) in enumerate(STYLES):
            Q.label(out, name, ci * (PWS + 6) + 8, 2, 32)
            for ri, night in enumerate((False, True)):
                im = Z.panel(sid, t, night)
                Q.label(im, 'gece' if night else 'gündüz', 6, 4, 16)
                out.paste(im, (ci * (PWS + 6), HEAD + ri * (PHS + 6)))
        frames.append(out)
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=int(Z.DT * 1000), loop=0, lossless=True)
    return frames


if __name__ == '__main__':
    summary(os.path.join(OUT, 'zirh2_ozet.png'))
    if '--ozet' not in sys.argv:
        animate(os.path.join(OUT, 'zirh2_karsilastirma.webp'))
    print('tamam')
