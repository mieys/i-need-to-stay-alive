import colorsys, os
from PIL import Image
K = os.path.expanduser('~/Desktop/Harita içerikleri')
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parca')
FW, FH = 160, 112
GOLD = {(138, 107, 53), (153, 123, 55)}


def water(p):
    r, g, b, a = p
    return a > 0 and b > r + 14 and b > g


def split(f):
    f = f.copy()
    px = f.load()
    wat = Image.new('RGBA', f.size)
    w = wat.load()
    for x in range(FW):
        for y in range(FH):
            if px[x, y][3] and (x < 32 or x > 137):
                px[x, y] = (0, 0, 0, 0)
            elif water(px[x, y]):
                w[x, y] = px[x, y]
                px[x, y] = (0, 0, 0, 0)
    front = Image.new('RGBA', f.size)
    fr = front.load()
    for x in range(FW):
        ys = [y for y in range(FH) if px[x, y][3]]
        if not ys:
            continue
        y = ys[-1]
        seen = False
        while y > 0 and px[x, y][3]:
            gold = px[x, y][:3] in GOLD
            if seen and not gold:
                break
            seen = seen or gold
            y -= 1
        if seen and ys[-1] - y < 26:
            for k in range(y + 1, ys[-1] + 1):
                fr[x, k] = px[x, k]
    return f, front, wat


def ghost(i):
    i = i.copy()
    p = i.load()
    for x in range(i.width):
        for y in range(i.height):
            r, g, b, a = p[x, y]
            if a:
                lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255
                h, s = 0.47, 0.62 - 0.35 * lum
                v = min(1.0, 0.16 + lum * 1.05)
                q = colorsys.hsv_to_rgb(h, s, v)
                p[x, y] = (int(q[0] * 255), int(q[1] * 255), int(q[2] * 255), a)
    return i


def strip(frames, name):
    s = Image.new('RGBA', (frames[0].width * len(frames), frames[0].height))
    for n, f in enumerate(frames):
        s.paste(f, (n * f.width, 0))
    s.save(os.path.join(O, name + '.png'))
    ghost(s).save(os.path.join(O, name + '_h.png'))
    return s


b = Image.open(K + '/yalı/Tiled_foles/Boat2.png').convert('RGBA')
parts = [split(b.crop((c * FW, r * FH, c * FW + FW, r * FH + FH))) for r in range(3) for c in range(4)]
a = strip([p[0] for p in parts], 'govde')
f = strip([p[1] for p in parts], 'on')
w = strip([p[2] for p in parts], 'su')
c = Image.open(K + '/Zindan Esyalari Assetleri/Tiled_files/Cannon_restricted_size.png').convert('RGBA')
d = strip([c.crop((256 + 16 * i, 0, 272 + 16 * i, 28)) for i in range(12)], 'top_asagi')
u = strip([c.crop((256 + 16 * i, 352, 272 + 16 * i, 384)) for i in range(12)], 'top_yukari')
r = strip([c.crop((0, 32 * i, 32, 32 * i + 32)) for i in range(12)], 'top_sag')
g = c.crop((38, 98, 54, 110))
g = g.crop(g.getbbox())
g.save(os.path.join(O, 'gulle.png'))
print('gulle', g.size)
z = Image.new('RGBA', (FW * 4, FH * 3 + 40), (110, 150, 80, 255))
for n, i in enumerate([a, f, w]):
    q = i.crop((0, 0, FW * 4, FH))
    z.alpha_composite(q, (0, n * FH))
y = FH * 3 + 4
z.alpha_composite(d, (0, y)); z.alpha_composite(u, (200, y)); z.alpha_composite(r.crop((0, 0, 192, 32)), (400, y)); z.alpha_composite(g, (620, y))
z.resize((z.width * 2, z.height * 2), 0).save(os.path.join(O, '..', 'out', 'parca.png'))
v = Image.open(K + '/yalı/Tiled_foles/water_detilazation_v2.png').convert('RGBA')
for n, box in enumerate([(405, 84, 485, 110), (280, 130, 390, 158)]):
    q = v.crop(box)
    q = q.crop(q.getbbox())
    q.save(os.path.join(O, 'iz%d.png' % n)); ghost(q).save(os.path.join(O, 'iz%d_h.png' % n))
    print('iz', q.size)
ghost(g).save(os.path.join(O, 'gulle_h.png'))
