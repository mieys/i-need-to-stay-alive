import os, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont
K = os.path.join(os.environ['LOCALAPPDATA'], 'Temp', 'damian_kan_surusu_kare')
D = os.path.dirname(os.path.abspath(__file__))
O = os.path.join(D, 'out')
os.makedirs(O, exist_ok=True)
F = [os.path.join(r, f) for r, _, fs in os.walk(os.path.join(D, '..', '..', '..', 'assets')) for f in fs if f.lower() == 'm5x7.ttf'][0]
f32 = ImageFont.truetype(F, 32)
AD = {'bekle': '', 'acilis': 'AÇILIŞ', 'suru': 'SÜRÜ BÜYÜYOR', 'toplan': 'TOPLANMA', 'final': 'KAN ZİYAFETİ', 'bitis': 'KAN GERİ DÖNER', 'son': ''}
tag = [l.split(';') for l in open(K + '/yeni.txt', encoding='utf-8').read().split('\n')]

def im(v, n, w, h, s):
    i = Image.open(f'{K}/{v}_{n:04d}.jpg').convert('RGB')
    W, H = i.size
    i = i.crop((int((W - w * 2) / 2), int((H - h * 2) / 2), int((W + w * 2) / 2), int((H + h * 2) / 2)))
    return i if s == 2 else i.resize((int(w * s), int(h * s)), Image.LANCZOS)

def yaz(i, x, y, t):
    d = ImageDraw.Draw(i)
    d.text((x, y), t, font=f32, fill=(255, 240, 220), stroke_width=2, stroke_fill=(30, 12, 16))

def buyuk(n):
    i = im('yeni', n, 320, 250, 2)
    yaz(i, 14, 8, AD[tag[n][1]])
    if tag[n][1] in ('suru', 'toplan', 'final'):
        yaz(i, 14, 38, f'{tag[n][2]} yarasa')
    return i

def yan(n):
    c = Image.new('RGB', (968, 440), (20, 12, 16))
    for x, v, t in ((0, 'eski', 'ŞİMDİKİ'), (488, 'yeni', 'KAN SÜRÜSÜ')):
        c.paste(im(v, n, 240, 220, 2), (x, 0))
        yaz(c, x + 12, 6, t)
    return c

def kaydet(ad, fn, kareler, sure):
    with ThreadPoolExecutor(6) as p:
        ims = list(p.map(fn, kareler))
    m = Image.new('RGB', (ims[0].width, ims[0].height * 4))
    for a in range(4):
        m.paste(ims[len(ims) * (2 * a + 1) // 8], (0, a * ims[0].height))
    pal = m.quantize(112)
    q = [i.quantize(palette=pal, dither=0) for i in ims]
    q[0].save(f'{O}/{ad}.gif', save_all=True, append_images=q[1:], duration=sure, loop=0)
    print(ad, len(q), os.path.getsize(f'{O}/{ad}.gif') // 1024, 'KB')

N = len(tag)
globals_ = {'buyuk': ('kan_surusu', buyuk), 'yan': ('eski_yeni', yan)}
ad, fn = globals_[sys.argv[1]]
kaydet(ad, fn, list(range(6, N, 2)), 67)
