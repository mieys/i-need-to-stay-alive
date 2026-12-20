# Shaman Q "Yuvarlanan Taş" kareleri. Yeni doku / renk ÇİZMEZ: taşın 6 yüzü orman setinin kendi kayalarından
# (harita/orman tileset/PNG/Objects_separated/Beige_stone_ground1/3/4.png) kesilen piksellerle kaplanır, renkler o kayaların paleti.
#   python tools/gen_shaman_kaya.py [önizleme.png]
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "harita", "orman tileset", "PNG", "Objects_separated")
OUT = os.path.join(ROOT, "assets", "shaman", "kaya")
SIZES = [24, 26, 28, 31, 34, 37, 40, 44]  # scripts/shaman_boulder.gd SIZES ile aynı
FRAMES = 16
AXES = [(1, 0), (1, 1), (0, 1), (-1, 1)]  # yuvarlanma yönleri; karşı yön = kareler tersten
RAMP = ["463f27", "6e5b4b", "7a6651", "8b7458", "a48c66", "c2ad74"]
MOSS = ["463f27", "717253", "717253", "787a52", "899359", "899359"]
LINE = "46332a"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


TONE = {rgb(h): (i, 0) for i, h in enumerate(RAMP)}
TONE.update({rgb("717253"): (2, 1), rgb("787a52"): (3, 1), rgb("899359"): (4, 1), rgb(LINE): (0, 0)})


def patch(name, box):
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    im = im.crop(im.getbbox()).crop(box)
    a = np.array(im)
    t = np.zeros(a.shape[:2]); m = np.zeros(a.shape[:2], int)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            t[y, x], m[y, x] = TONE.get(tuple(int(v) for v in a[y, x, :3]), (1, 0))
    return t, m


A = patch("Beige_stone_ground3", (9, 6, 25, 20))
B = patch("Beige_stone_ground1", (7, 4, 21, 15))
C = patch("Beige_stone_ground4", (6, 2, 17, 12))
def dry(f):
    return f[0], np.zeros_like(f[1])


# yosun yalnız iki yüzde (kaynakta da taşın küçük bir kısmı)
FACES = [dry(A), B, dry(C), dry(tuple(v[:, ::-1] for v in A)), dry(tuple(v[::-1] for v in B)), tuple(v[::-1, ::-1] for v in C)]
BUMPS = np.array([[.9, .2, .4], [-.5, .8, .3], [.1, -.7, .7], [-.8, -.4, -.4], [.4, .5, -.8], [-.2, .9, -.4], [.6, -.8, -.1], [-.6, .1, .8]])
BUMPS = BUMPS / np.linalg.norm(BUMPS, axis=1)[:, None]
LIGHT = np.array([.45, -.75, .55]); LIGHT /= np.linalg.norm(LIGHT)


def rot(axis, ang):
    x, y, z = axis; c, s = np.cos(ang), np.sin(ang); C1 = 1 - c
    return np.array([[c + x * x * C1, x * y * C1 - z * s, x * z * C1 + y * s],
                     [y * x * C1 + z * s, c + y * y * C1, y * z * C1 - x * s],
                     [z * x * C1 - y * s, z * y * C1 + x * s, c + z * z * C1]])


def shape_r(o):
    # köşeli kaya silüeti: birkaç düzlemle tıraşlanmış küre
    d = o @ BUMPS.T
    return np.minimum(1.0, (0.84 / np.maximum(d, 0.5)).min(axis=-1))


def frame(size, axis2, k):
    n = np.array([axis2[0], axis2[1]], float); n /= np.linalg.norm(n)
    R = rot((-n[1], n[0], 0.0), 2 * np.pi * k / FRAMES)  # üst yüz gidiş yönüne doğru akar
    cell = size + 4
    g = (np.arange(cell) + .5 - cell / 2) / (size / 2)
    X, Y = np.meshgrid(g, g)
    img = np.zeros((cell, cell, 4), np.uint8)
    hit = np.zeros((cell, cell), bool); O = np.zeros((cell, cell, 3)); P = np.zeros((cell, cell, 3))
    for z in np.linspace(1, 0, 40):
        p = np.stack([X, Y, np.full_like(X, z)], -1)
        l = np.linalg.norm(p, axis=-1) + 1e-6
        o = (p / l[..., None]) @ R  # R^T p
        new = (l <= shape_r(o)) & ~hit
        O[new] = o[new]; P[new] = (p / l[..., None])[new]; hit |= new
    facet = np.argmax(O @ BUMPS.T, axis=-1)
    normal = BUMPS[facet] @ R.T
    shade = 0.55 * (normal @ LIGHT) + 0.45 * (P @ LIGHT)
    ab = np.abs(O); f = np.argmax(ab, axis=-1)
    for y, x in zip(*np.nonzero(hit)):
        i = f[y, x]; o = O[y, x]; sgn = o[i] > 0
        u, v = [o[j] / ab[y, x, i] for j in range(3) if j != i]
        t, m = FACES[i + (0 if sgn else 3)]
        ty = min(t.shape[0] - 1, int((v + 1) / 2 * t.shape[0])); tx = min(t.shape[1] - 1, int((u + 1) / 2 * t.shape[1]))
        lv = int(np.clip(round(2.25 + 2.5 * shade[y, x] + 0.55 * (t[ty, tx] - 2.6)), 1, 5))
        img[y, x] = (*rgb((MOSS if m[ty, tx] else RAMP)[lv]), 255)
    pad = np.pad(hit, 1)
    inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    img[hit & ~inner] = (*rgb(LINE), 255)
    return Image.fromarray(img)


def main():
    os.makedirs(OUT, exist_ok=True)
    H = sum((s + 4) * len(AXES) for s in SIZES); W = (SIZES[-1] + 4) * FRAMES
    atlas = Image.new("RGBA", (W, H)); y = 0
    for s in SIZES:
        for ax in AXES:
            for k in range(FRAMES):
                atlas.paste(frame(s, ax, k), (k * (s + 4), y))
            y += s + 4
    atlas.save(os.path.join(OUT, "kaya_sheet.png"))
    print(atlas.size)
    if len(sys.argv) > 1:
        Z = 5; pv = Image.new("RGB", (1500, 900), (86, 120, 70)); yy = 5
        for s, ax in [(24, 0), (28, 0), (28, 1), (28, 2), (44, 0)]:
            for k in range(0, 8):
                im = frame(s, AXES[ax], k * 2); im = im.resize((im.width * Z, im.height * Z), 0)
                pv.paste(im, (5 + k * (im.width + 6), yy), im)
            yy += (s + 4) * Z + 4
        src = Image.open(os.path.join(SRC, "Beige_stone_ground3.png")).convert("RGBA"); src = src.resize((src.width * Z, src.height * Z), 0)
        pv.paste(src, (1320, 5), src)
        pv.save(sys.argv[1])


if __name__ == "__main__":
    main()
