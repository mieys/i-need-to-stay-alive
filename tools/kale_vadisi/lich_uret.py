"""Düşman kulelerinin Kızıl Lich'i: oyundaki Lich 1-3 saldırı + yürüme kareleri, yalnız yeşil-mavi büyü rengi kızıla döner (gölge / kontur aynı).
python -I tools/kale_vadisi/lich_uret.py -> assets/kule/lich_{1,2,3}.png (12 sütun x 4 satır, kare 64; 0-7 saldırı, 8-11 bekleme), assets/fx/lich/ruh_alevi_kizil.png, ruh_alevi_kizil_isabet.png"""
import colorsys, glob, os
from PIL import Image
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
K, SATIR = 64, 4


def boya(im, kural):
    im = im.convert('RGBA'); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0: continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255); n = kural(h * 360, l, s)
            if n: px[x, y] = tuple(int(v * 255) for v in colorsys.hls_to_rgb(n[0] / 360, min(1, n[1]), min(1, n[2]))) + (a,)
    return im


def lich(h, l, s):
    if 110 < h < 200 and s > .25: return 8 + (l > .6) * 22, l * .95, s * 1.1
    if 200 <= h < 260 and s > .15: return 348, l * .95, s * 1.15


def alev(h, l, s):
    if s > .08: return (352 if l < .4 else 8 if l < .62 else 26 if l < .85 else 42), l, max(s, .75)


def sil_golge(im):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] < 200: px[x, y] = (0, 0, 0, 0)
    return im


if __name__ == '__main__':
    for i in (1, 2, 3):
        d = os.path.join(KOK, 'visuals/Yaratıklar/Tüm Yaratıklar/Lich %d/PNG/Lich%d/With_shadow' % (i, i))
        sal = Image.open(glob.glob(d + '/*Attack_with*.png')[0]).convert('RGBA'); bek = glob.glob(d + '/*Idle_with*.png')
        bek = Image.open(bek[0]).convert('RGBA') if bek else sal
        out = Image.new('RGBA', (12 * K, SATIR * K)); out.paste(sal.crop((0, 0, 8 * K, SATIR * K)), (0, 0)); out.paste(bek.crop((0, 0, 4 * K, SATIR * K)), (8 * K, 0))
        boya(sil_golge(out), lich).save(os.path.join(KOK, 'assets/kule/lich_%d.png' % i))
    for a, b in (('ruh_alevi', 'ruh_alevi_kizil'), ('ruh_alevi_isabet', 'ruh_alevi_kizil_isabet')):
        boya(Image.open(os.path.join(KOK, 'assets/fx/lich/%s.png' % a)), alev).save(os.path.join(KOK, 'assets/fx/lich/%s.png' % b))
