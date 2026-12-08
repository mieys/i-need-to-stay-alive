"""Freya pasifi Pembe Zırh "C Valkür" zırh sayfaları (madde 1037). Yeniden koşulabilir:

    python tools/gen_pembe_zirh.py            -> assets/characters/pembe/armor/<sayfa>.png
    python tools/gen_pembe_zirh.py --bak x.png -> bütün karelerin gözle kontrol sayfası

Karakter sayfalarıyla AYNI dizilim (aynı bölge = aynı kare). Pikselin anlamı (shaders/pembe_zirh.gdshader okur):
    R = parça x 40 (1 kask, 2 göğüslük, 3-4 kolluk, 5 bacaklık)
    G = simge x 20 (1 kenar, 2 yüz, 3 gölgeli yüz, 4 koyu kenar, 5 beyaz ışık, 6 taş) + 10 (gövdenin dışında, boş pikselde)
    B = çatlak evresi x 100 (1: zırh %50 altı, 2: %25 altı)
    A = parça içinde alttan üste sıra (oluşurken açılma)
Pelerine, tene ve yüze hiç piksel düşmez. Yere düşme / ölüm (zırh silinir) ve R kristal formu (kendisi kristal) pişirilmez.
"""
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
SHEETS = os.path.join(ROOT, 'assets', 'characters', 'pembe', 'sheets')
OUT = os.path.join(ROOT, 'assets', 'characters', 'pembe', 'armor')
TRES = os.path.join(ROOT, 'assets', 'characters', 'pembe_frames.tres')
SKIP = {'downed.png', 'death.png', 'rin.png', 'rform.png'}

HAIR, CAPE, BODY, SKIN, LEG, OTHER = 1, 2, 3, 4, 5, 6
CLASS = {HAIR: '833700 a54e0a 622700 d37005', CAPE: 'c13856 952452 711848 e26095',
         BODY: '671b38 87363d b15d5d d67d85 4d441e 7a6c37', SKIN: 'fcc7c7 f6ddd6 d39595 834545 fff0f7',
         LEG: '5f4d51 8f7a77 aa9d99'}
LUT = {int(h, 16): c for c, s in CLASS.items() for h in s.split()}
BRIGHT = {0xd67d85: 3, 0xb15d5d: 2, 0x87363d: 1}
SYMBOL = {'o': 1, '+': 2, '-': 3, '#': 4, '*': 5, 'x': 6}
CRACKS = {1: [[(0.78, 0.05), (0.62, 0.3), (0.7, 0.45)], [(0.12, 0.2), (0.2, 0.75)]],
          2: [[(0.35, 0.0), (0.52, 0.4), (0.38, 0.7), (0.55, 1.0)]],
          3: [[(0.5, 0.0), (0.2, 0.5), (0.6, 0.95)]],
          4: [[(0.5, 0.0), (0.8, 0.5), (0.4, 0.95)]],
          5: [[(0.25, 0.0), (0.42, 0.5), (0.28, 1.0)], [(0.8, 0.15), (0.64, 0.7)]]}
STAGE = {1: 1, 2: 1, 3: 2, 4: 2, 5: 2}

WING = {        ## sütun 0 = baş ortası - 13,5; satır 0 = baş tepesi - 1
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
CHEST = {       ## sütun 0 = baş ortası - 5,5; satır 0 = baş tepesi + 18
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


def classes(a8):
    key = (a8[:, :, 0].astype(np.int32) << 16) | (a8[:, :, 1].astype(np.int32) << 8) | a8[:, :, 2]
    out = np.zeros(key.shape, np.int8)
    for v in np.unique(key):
        out[key == v] = LUT.get(int(v), OTHER)
    out[a8[:, :, 3] < 128] = 0
    return out, key


def comps(m):
    H, W = m.shape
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
                    if 0 <= ny < H and 0 <= nx < W and m[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        st.append((ny, nx))
        out.append(np.array(pts))
    return out


class Frame:
    def __init__(self, a8, dirn):
        self.C, self.key = classes(a8)
        self.H, self.W = self.C.shape
        self.S = np.full(self.C.shape, '.', '<U1')
        self.lab = np.zeros(self.C.shape, np.int8)
        self.dirn = dirn
        self.ok = self._build()

    def put(self, part, y, x, ch):
        if 0 <= y < self.H and 0 <= x < self.W:
            self.S[y, x] = ch
            self.lab[y, x] = part

    def cls(self, y, x):
        return int(self.C[y, x]) if 0 <= y < self.H and 0 <= x < self.W else 0

    def stamp(self, part, txt, x0, y0, ok, flip_c):
        for r, row in enumerate(txt.strip('\n').split('\n')):
            for c, ch in enumerate(row):
                if ch == '.':
                    continue
                x, y = x0 + c, y0 + r
                if flip_c is not None:
                    x = int(round(2 * flip_c - x))
                if 0 <= x < self.W and 0 <= y < self.H and ok[y, x]:
                    self.put(part, y, x, ch)

    def bracer(self, part, p):
        c = p[p[:, 0] == p[:, 0].min()][:, 1].mean()
        y = int(p[:, 0].min()) - 1
        for r, pair in enumerate((('o', 'o'), ('o', '-'), ('*', '-'))):
            best = None
            for x in range(int(c) - 3, int(c) + 4):
                if self.cls(y - r, x) != BODY or self.cls(y - r, x + 1) != BODY:
                    continue
                if self.lab[y - r, x] or self.lab[y - r, x + 1]:
                    continue
                b = BRIGHT.get(int(self.key[y - r, x]), 0) + BRIGHT.get(int(self.key[y - r, x + 1]), 0)
                sc = b - 2.5 * abs(x + 0.5 - c)
                if best is None or sc > best[0]:
                    best = (sc, x)
            if best is None or abs(best[1] + 0.5 - c) > 1.6:
                return
            self.put(part, y - r, best[1], pair[0])
            self.put(part, y - r, best[1] + 1, pair[1])
            c = best[1] + 0.5

    def greaves(self, feet):
        C, key = self.C, self.key
        core = ((key == 0x8f7a77) | (key == 0xaa9d99)) & (C == LEG)
        legs = [p for p in comps(core) if len(p) >= 2]
        for p in legs:
            y0, y1, x0, x1 = p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()
            for y in range(y0, y1 + 1):
                xs = sorted(p[p[:, 0] == y][:, 1])
                if not xs:
                    continue
                if self.cls(y, xs[0] - 1) == LEG and xs[-1] - xs[0] < 2:
                    xs = [xs[0] - 1] + xs
                for i, x in enumerate(xs):
                    self.put(5, y, x, 'o' if i == 0 else ('-' if i == len(xs) - 1 else '+'))
            for y, e in ((y1 + 1, ('o', '-')), (y1 + 2, ('#', '#'))):
                for x in range(x0, x1 + 1):
                    if self.cls(y, x) == BODY and y < feet:
                        self.put(5, y, x, e[0] if x == x0 else e[1])
            kx = (x0 + x1) // 2
            if self.cls(y0 - 1, kx) in (SKIN, BODY):
                self.put(5, y0 - 1, kx, '*')
        if legs:
            return
        for y in (feet - 2, feet - 1, feet - 3):
            xs = [x for x in range(1, self.W - 1) if self.cls(y, x) == BODY and int(key[y, x]) in (0xb15d5d, 0x87363d)]
            for x in xs:
                self.put(5, y, x, 'o' if x - 1 not in xs else '-')
            if xs:
                break

    def _build(self):
        C, key = self.C, self.key
        if not (C == HAIR).any():
            return False
        base = 'left' if self.dirn == 'right' else self.dirn
        Y, X = np.mgrid[0:self.H, 0:self.W]
        top = int(np.nonzero(C == HAIR)[0].min())
        row = X[(C == HAIR) & (Y >= top + 3) & (Y <= top + 4)]
        cx = (int(row.min()) + int(row.max())) / 2.0
        flip = cx if self.dirn == 'right' else None
        feet = int(np.nonzero(C)[0].max())
        self.top, self.cx, self.feet = top, cx, feet
        self.greaves(feet)
        core = np.isin(key, [0xfcc7c7, 0xf6ddd6, 0xd39595]) & (C == SKIN) & (Y >= top + 20) & (Y <= top + 25)
        hands = [p for p in comps(core) if len(p) >= 3]
        for i, p in enumerate(sorted(hands, key=lambda p: p[:, 1].mean())[:2]):
            self.bracer(3 + i, p)
        if CHEST[base]:
            self.stamp(2, CHEST[base], int(round(cx - 5.5)), top + 18, (C == BODY) & (self.lab == 0), flip)
        ok = (C == HAIR) | (C == 0) | ((C == SKIN) & (Y <= top + 7))
        self.stamp(1, WING[base], int(round(cx - 13.5)), top - 1, ok, flip)
        assert not ((self.lab > 0) & (C == CAPE)).any()
        return True

    def cracks(self):
        out = np.zeros(self.C.shape, np.uint8)
        for p, polys in CRACKS.items():
            m = self.lab == p
            if not m.any():
                continue
            ys, xs = np.nonzero(m)
            x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
            for poly in polys:
                pts = [(x0 + u * (x1 - x0), y0 + v * (y1 - y0)) for u, v in poly]
                for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                    n = int(max(abs(bx - ax), abs(by - ay), 1) * 2)
                    for i in range(n + 1):
                        x, y = int(round(ax + (bx - ax) * i / n)), int(round(ay + (by - ay) * i / n))
                        if m[y, x] and self.S[y, x] != 'x':
                            out[y, x] = STAGE[p]
        return out

    def encode(self):
        out = np.zeros((self.H, self.W, 4), np.uint8)
        if not self.ok:
            return out
        cr = self.cracks()
        for p in range(1, 6):
            m = self.lab == p
            if not m.any():
                continue
            ys = np.nonzero(m)[0]
            y0, y1 = ys.min(), ys.max()
            for y, x in zip(*np.nonzero(m)):
                rel = (y1 + 1 - y) / (y1 - y0 + 1)
                out[y, x] = (p * 40, SYMBOL[str(self.S[y, x])] * 20 + (10 if self.C[y, x] == 0 else 0), int(cr[y, x]) * 100,
                             max(1, int(round(rel * 255))))
        return out


def clips():
    s = open(TRES, encoding='utf-8').read()
    ext = {i: p.split('/')[-1] for p, i in
           re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="res://([^"]+)"[^\]]*id="([^"]+)"', s)}
    sub = {m[1]: (ext[m[2]], tuple(int(float(v)) for v in m[3].split(','))) for m in re.finditer(
        r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("([^"]+)"\)\nregion = Rect2\(([^)]+)\)',
        s.replace('\r\n', '\n'))}
    out = {}
    for m in re.finditer(r'\{"frames": \[(.*?)\],"loop": (\w+),"name": &"(\w+)"', s):
        for ref in re.findall(r'SubResource\("([^"]+)"\)', m[1]):
            sh, reg = sub[ref]
            if sh not in SKIP:
                out[(sh, reg)] = m[3].rsplit('_', 1)[1]
    return out


## kontrol sayfası: shader'daki renklerle aynı
INK = {1: ((255, 168, 220), 0.92), 2: ((255, 150, 212), 0.55), 3: ((228, 92, 172), 0.50), 4: ((186, 46, 132), 0.72),
       5: ((255, 244, 251), 0.90), 6: ((255, 60, 168), 1.0)}


def preview(path, baked, sheets, only):
    S = 5
    keys = [k for k in baked if not only or k[0][:-4] in only]
    cols = 12
    cw, ch = 30, 40
    im = Image.new('RGB', (cols * cw * S, -(-len(keys) // cols) * ch * S), (95, 150, 85))
    for n, (sh, reg) in enumerate(keys):
        x, y, w, h = reg
        a = np.asarray(sheets[sh].crop((x, y, x + w, y + h))).astype(np.float32)
        e = baked[(sh, reg)].encode()
        rgb, al = a[:, :, :3].copy(), a[:, :, 3] / 255.0
        bg = np.full(rgb.shape, (95, 150, 85), np.float32)
        res = bg + (rgb - bg) * al[:, :, None]
        for yy, xx in zip(*np.nonzero(e[:, :, 0])):
            g = int(e[yy, xx, 1])
            c, o = INK[g // 20]
            o = min(1.0, o + (0.3 if g % 20 else 0.0))
            res[yy, xx] += (np.array(c, np.float32) - res[yy, xx]) * o
        ys = np.nonzero(al)[0]
        cy = int(ys.max()) + 2 if len(ys) else h
        crop = Image.fromarray(res.astype(np.uint8)).crop((9, cy - ch, 9 + cw, cy)).resize((cw * S, ch * S), Image.NEAREST)
        im.paste(crop, ((n % cols) * cw * S, (n // cols) * ch * S))
    im.save(path)
    print(path, im.size, len(keys))


def main():
    cl = clips()
    sheets = {sh: Image.open(os.path.join(SHEETS, sh)).convert('RGBA') for sh, _ in cl}
    baked = {}
    for (sh, reg), dirn in cl.items():
        x, y, w, h = reg
        baked[(sh, reg)] = Frame(np.asarray(sheets[sh].crop((x, y, x + w, y + h))), dirn)
    if '--bak' in sys.argv:
        i = sys.argv.index('--bak')
        preview(sys.argv[i + 1], baked, sheets, sys.argv[i + 2:])
        return
    os.makedirs(OUT, exist_ok=True)
    for sh, im in sheets.items():
        out = np.zeros((im.height, im.width, 4), np.uint8)
        for (s2, reg), f in baked.items():
            if s2 == sh:
                x, y, w, h = reg
                out[y:y + h, x:x + w] = f.encode()
        Image.fromarray(out, 'RGBA').save(os.path.join(OUT, sh))
    print('sayfa:', len(sheets), 'kare:', len(baked), 'boş:', [k for k, f in baked.items() if not f.ok])


if __name__ == '__main__':
    main()
