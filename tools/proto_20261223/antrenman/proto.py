import json, os, random, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'antrenman'))
import gen_antrenman as G
D = G.D
PACK = 'C:/Users/perva/Desktop/Harita içerikleri/'
_real = os.path.exists
_open = Image.open
def _fix(p):
    s = str(p).replace('\\', '/')
    k = '/Harita içerikleri/'
    return PACK + s.split(k, 1)[1] if not _real(p) and k in s else p
os.path.exists = lambda p: _real(_fix(p))
Image.open = lambda p, *a, **k: _open(_fix(p) if isinstance(p, str) else p, *a, **k)

T = 16
OUT = os.path.join(HERE, 'out')
SRC = {
    'ext': os.path.join(ROOT, 'harita/Ev/Tiled_files/exterior.png'),
    'sur': os.path.join(ROOT, 'harita/Kale/Walls_street.png'),
    'pazar': PACK + 'Pazar Meydani Assetleri/Tiled_files/Objects.png',
    'bsi': PACK + 'blacksmith/PNG/House_interior_objects.png',
    'bse': PACK + 'blacksmith/PNG/House_exterior.png',
    'kamp': PACK + 'kamp alanı/PNG/Tents_n_objects.png',
}
IMG = {k: Image.open(v).convert('RGBA') for k, v in SRC.items()}
P = {
    'raf': ('pazar', 284, 96, 354, 136),
    'zirh1': ('pazar', 370, 11, 388, 40),
    'zirh2': ('pazar', 388, 11, 408, 40),
    'zirh_koyu': ('pazar', 367, 53, 392, 84),
    'flama': ('pazar', 446, 92, 470, 137),
    'fici_kasa': ('pazar', 424, 5, 476, 55),
    'kasa': ('pazar', 291, 0, 347, 40),
    'ficilar': ('pazar', 421, 297, 462, 333),
    'cadir': ('pazar', 159, 32, 269, 145),
    'raf_kucuk': ('bsi', 432, 93, 468, 127),
    'bank': ('bsi', 496, 133, 545, 158),
    'bileme': ('bsi', 532, 99, 556, 123),
    'masa': ('bse', 85, 164, 135, 192),
    'flama_as': ('bse', 406, 218, 421, 252),
}


def crop(key):
    s, x0, y0, x1, y1 = P[key]
    im = IMG[s].crop((x0, y0, x1, y1))
    bb = im.getchannel('A').getbbox()
    return im.crop(bb)


class Scene:
    def __init__(self):
        self.items = []

    def put(self, im, cx, by, front=False):
        self.items.append((im, int(round(cx - im.width / 2)), int(by - im.height), front))

    def prop(self, key, cx, by, front=False):
        self.put(crop(key), cx, by, front)

    def tile(self, col, row, x, y, front=False, src='ext'):
        self.items.append((IMG[src].crop((col * T, row * T, col * T + T, row * T + T)), x * T, y * T, front))

    def hfence(self, x0, x1, y, left='cap', right='cap', front=False):
        for x in range(x0, x1 + 1):
            c = (12, 2)
            if x == x0:
                c = {'cap': (15, 1), 'TL': (11, 2), 'BL': (11, 4)}[left]
            elif x == x1:
                c = {'cap': (14, 1), 'TR': (13, 2), 'BR': (13, 4)}[right]
            self.tile(c[0], c[1], x, y, front)

    def vfence(self, x, y0, y1, side):
        for y in range(y0, y1 + 1):
            self.tile(11 if side == 'L' else 13, 3, x, y)


def ground(arena, trees, shrubs, rocks, action):
    G.setup_module()
    D.TILESETS[:] = TS
    D.LAYERS[:] = LY
    D.SUS_YOGUNLUK = SUS
    G.ARENA, G.TREE_SPOTS, G.SHRUB_SPOTS, G.ROCK_SPOTS, G.ACTION = arena, trees, shrubs, rocks, action
    D.DIRT_PATCHES = 1
    m = G.new_map()
    D.FORCE_DIRT = arena(G) if callable(arena) else G.arena_mask()
    D.carve_dirt(m)
    x0, y0, w, h = action
    m.occ[y0:y0 + h, x0:x0 + w] = True
    print(G.place_objects(m))
    D.build_ground(m)
    D.place_sus(m)
    return m


def yard(x0, y0, x1, y1, seed):
    def f(_g):
        r = random.Random(seed)
        d = np.zeros((G.H, G.W), bool)
        d[y0:y1 + 1, x0:x1 + 1] = True
        for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
            d[cy, cx] = False
        for x in range(x0 + 2, x1 - 1, 5):
            k = r.randint(0, 2)
            d[y0, x:x + k] = False
        for x in range(x0 + 3, x1 - 1, 6):
            k = r.randint(0, 2)
            d[y1, x:x + k] = False
        return d
    return f


def design_a():
    trees = [(6, 12), (33, 12), (14, 7), (21, 7), (28, 7), (7, 18), (33, 19), (4, 7), (36, 6), (12, 22), (28, 22)]
    m = ground(yard(11, 9, 28, 15, 3), trees, [(17, 6), (25, 6), (32, 14), (7, 14)], [(31, 18), (9, 20)], (9, 8, 22, 10))
    s = Scene()
    s.hfence(10, 29, 8, 'TL', 'TR')
    s.vfence(10, 9, 15, 'L')
    s.vfence(29, 9, 10, 'R')
    s.vfence(29, 14, 15, 'R')
    s.hfence(10, 29, 16, 'BL', 'BR', True)
    s.prop('raf', 218, 170)
    s.prop('flama', 266, 166)
    s.prop('flama', 332, 166)
    s.prop('zirh1', 422, 186)
    s.prop('zirh2', 442, 186)
    s.prop('bileme', 196, 252)
    return m, s


def wall_row(s, x0, x1, top):
    src = IMG['sur']
    face = src.crop((48, 144, 80, 208))
    mid = src.crop((52, 144, 76, 208))
    x = x0
    s.items.append((src.crop((48, 144, 52, 208)), x, top, False))
    x += 4
    while x < x1 - 4:
        s.items.append((mid, x, top, False))
        x += 24
    s.items.append((src.crop((76, 144, 80, 208)), x, top, False))
    return x + 4


def design_b():
    trees = [(6, 13), (34, 13), (5, 19), (35, 19), (12, 23), (28, 23)]
    m = ground(yard(10, 9, 29, 15, 5), trees, [(8, 17), (32, 17)], [(31, 20), (8, 21)], (8, 5, 24, 12))
    s = Scene()
    r = random.Random(11)
    for y in range(11, 15):
        for x in range(12, 28):
            if r.random() < 0.3:
                a, b = 240 + 16 * r.randrange(6), 400 + 16 * r.randrange(3)
                s.items.append((IMG['sur'].crop((a, b, a + 16, b + 16)), x * 16, y * 16, False))
    wall_row(s, 44, 600, 90)
    for x in (270, 334, 130, 500):
        s.prop('flama_as', x, 147)
    s.prop('raf', 218, 176)
    s.prop('zirh1', 420, 186)
    s.prop('zirh2', 440, 186)
    s.prop('kasa', 200, 262)
    s.hfence(24, 28, 16, 'cap', 'cap', True)
    return m, s


def design_c():
    arena = [(20.0, 13.0, 9.0, 2.9), (14.0, 12.8, 3.6, 2.2), (26.0, 13.0, 3.6, 2.4)]
    trees = [(6, 12), (33, 12), (20, 7), (26, 7), (7, 18), (33, 18), (4, 8), (36, 7), (12, 22), (28, 22)]
    m = ground(arena, trees, [(21, 8), (31, 15), (9, 15)], [(30, 18), (10, 19)], (9, 8, 22, 9))
    s = Scene()
    s.prop('cadir', 214, 186)
    s.prop('masa', 214, 190)
    s.prop('raf', 318, 166)
    s.prop('zirh2', 414, 180)
    s.prop('ficilar', 446, 186)
    s.hfence(11, 14, 16, 'cap', 'cap', True)
    s.hfence(23, 28, 16, 'cap', 'cap', True)
    return m, s


def plain(x0, y0, x1, y1):
    def f(_g):
        d = np.zeros((G.H, G.W), bool)
        d[y0:y1 + 1, x0:x1 + 1] = True
        for cx, cy in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
            d[cy, cx] = False
        return d
    return f


def simple(mask):
    G.setup_module()
    D.TILESETS[:] = TS
    D.LAYERS[:] = LY
    D.DIRT_PATCHES = 0
    m = G.new_map()
    D.FORCE_DIRT = mask(G)
    D.carve_dirt(m)
    m.occ[:, :] = True
    D.build_ground(m)
    return m


def soften(im, k=0.45, to=(108, 88, 62)):
    a = np.array(im).astype(float)
    a[..., :3] = a[..., :3] * (1 - k) + np.array(to) * k
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def design_d():
    return simple(plain(11, 10, 28, 15)), Scene()


def design_e():
    m, s = simple(plain(11, 10, 28, 15)), Scene()
    s.hfence(11, 28, 9)
    s.items = [(soften(i), x, y, f) for i, x, y, f in s.items]
    return m, s


def design_f():
    return simple(plain(2, 2, 37, 21)), Scene()


TS, LY = list(D.TILESETS), list(D.LAYERS)
SUS = tuple(D.SUS_YOGUNLUK)
VIEW = (172, 131, 469, 269)
for name, fn in (('a', design_a), ('b', design_b), ('c', design_c), ('d', design_d), ('e', design_e), ('f', design_f)):
    if len(sys.argv) > 1 and name not in sys.argv[1]:
        continue
    m, s = fn()
    full = D.render(m)
    back = Image.new('RGBA', full.size, (0, 0, 0, 0))
    front = Image.new('RGBA', full.size, (0, 0, 0, 0))
    for im, x, y, f in s.items:
        (front if f else back).alpha_composite(im, (x, y))
    back.save(f'{OUT}/{name}_arka.png')
    front.save(f'{OUT}/{name}_on.png')
    full.alpha_composite(back)
    full.alpha_composite(front)
    v = full.crop(VIEW)
    v.resize((v.width * 2, v.height * 2), 0).save(f'{OUT}/{name}_karo.png')
    cells = {f'{g}/{n}': [int(q) for q in m.g[n].flatten()] for g, n in LY if g == 'Yer' or m.g[n].any() or n in ('Orman parçaları 3', 'Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar', 'Ağaç 0')}
    json.dump({'w': G.W, 'h': G.H, 'tilesets': [[a, b] for a, b in TS], 'cells': cells}, open(f'{OUT}/{name}.json', 'w', encoding='utf8'))
