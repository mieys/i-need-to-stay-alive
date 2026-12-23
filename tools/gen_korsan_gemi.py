import importlib.util
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = os.path.join(ROOT, 'tools', 'proto_20261222', 'flint_gemi')
spec = importlib.util.spec_from_file_location('parca', os.path.join(P, 'parca.py'))
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
O = os.path.join(ROOT, 'assets', 'fx', 'korsan')
FW, FH = 160, 112


def part(n):
    return Image.open(os.path.join(P, 'parca', n + '.png')).convert('RGBA')


su, govde, on, up, down = (part(n) for n in ['su_h', 'govde_h', 'on_h', 'top_yukari_h', 'top_asagi_h'])
sheet = Image.new('RGBA', (FW * 12, FH))
dry = Image.new('RGBA', (FW * 12, FH))
for i in range(12):
    box = (i * FW, 0, i * FW + FW, FH)
    f = Image.new('RGBA', (FW, FH))
    w = su.crop(box)
    big = w.resize((round(FW * 1.06), round(FH * 1.12)), 0)
    f.alpha_composite(big.crop((4, 7, 4 + FW, 7 + FH)), (0, 0))
    for dy in range(4):
        f.alpha_composite(w.crop((0, 0, FW, FH - dy)), (0, dy))
    f.alpha_composite(w.crop((0, 2, FW, FH)), (0, 0))
    d = Image.new('RGBA', (FW, FH))
    d.alpha_composite(govde.crop(box))
    for x in (70, 106):
        d.alpha_composite(up.crop((0, 0, 16, up.height)), (x - 8, 62 - up.height // 2))
    d.alpha_composite(on.crop(box))
    for x in (74, 106):
        d.alpha_composite(down.crop((0, 0, 16, down.height)), (x - 8, 83 - down.height // 2))
    f.alpha_composite(d)
    sheet.paste(f, (i * FW, 0))
    dry.paste(d, (i * FW, 0))
sheet.save(os.path.join(O, 'gemi_sheet.png'))
dry.crop((0, 0, FW, FH)).save(os.path.join(O, 'gemi_parca.png'))
e = Image.open(os.path.join(ROOT, 'assets', 'fx', 'enchant', 'kb_ates_sheet.png')).convert('RGBA')
m.ghost(e).save(os.path.join(O, 'gemi_patlama_sheet.png'))
a, b = part('iz0_h'), part('iz1_h')
iz = Image.new('RGBA', (max(a.width, b.width), a.height + b.height + 2))
iz.paste(a, (0, 0)); iz.paste(b, (0, a.height + 2))
iz.save(os.path.join(O, 'gemi_iz.png'))
print('iz', a.size, b.size, iz.size)

eski = Image.open(os.path.join(ROOT, 'assets', 'skills', 'korsan_saatli_bomba_icon.png')).convert('RGBA').resize((48, 48), 0)
boom = m.ghost(e).crop((98, 0, 196, 98))
bg = boom.crop((25, 25, 73, 73))
ic = Image.new('RGBA', (48, 48), (18, 52, 56, 255))
ic.alpha_composite(bg)
gx = ic.load()
for x in range(48):
    for y in range(48):
        r, g, b2, al = gx[x, y]
        k = 0.42 + 0.25 * (1 - min(1, ((x - 24) ** 2 + (y - 22) ** 2) ** 0.5 / 26))
        gx[x, y] = (int(r * k), int(g * k), int(b2 * k), 255)
ship = dry.crop((30, 10, 140, 96))
ship = ship.resize((44, round(44 * ship.height / ship.width)), Image.LANCZOS)
sx = ship.load()
mask = Image.new('RGBA', (48, 48))
for x in range(ship.width):
    for y in range(ship.height):
        r, g, b2, al = sx[x, y]
        if al > 110:
            mask.putpixel((x + 2, y + 8), (min(255, int(r * 1.25)), min(255, int(g * 1.25)), min(255, int(b2 * 1.25)), 255))
mk = mask.load()
for x in range(48):
    for y in range(48):
        if mk[x, y][3] == 0 and any(0 <= x + i < 48 and 0 <= y + j < 48 and mk[x + i, y + j][3] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            ic.putpixel((x, y), (8, 26, 30, 255))
ic.alpha_composite(mask)
for k in range(48):
    for q in ((k, 0), (k, 47), (0, k), (47, k)):
        ic.putpixel(q, eski.getpixel(q))
ic.resize((144, 144), 0).save(os.path.join(ROOT, 'assets', 'skills', 'korsan_hayalet_gemi_icon.png'))
