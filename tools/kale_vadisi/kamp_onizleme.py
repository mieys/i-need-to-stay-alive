# ÖNİZLEME (oyuna yazmaz): out/tam.png üstüne kamp, kapı, kule, meşale, işçi koyar -> out/kamp_yakin.png, out/kamp_harita.png
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import cit as C
import gen_kale_vadisi as K

R = C.ROOT
P = lambda *a: Image.open(os.path.join(R, 'assets', *a)).convert('RGBA')
O = K.OUT
T = 16


def main():
    im = Image.open(os.path.join(O, 'tam.png')).convert('RGBA')
    k = lambda ad: P('map', 'kale_kampi', ad + '.png')
    is_, kb, ks, top = [], P('kule', 'kule_bizim.png'), P('kule', 'kule.png'), P('kule', 'top.png')
    ekle = lambda g, x, y: is_.append((y, g, int(x), int(y)))      # x orta, y ayak
    for x, y in K.CADIRLAR:
        ekle(k('cadir'), x, y)
    ekle(k('uretici'), *K.URETICI)
    ekle(k('depo_sandik'), K.DEPO[0] - 20, K.DEPO[1])
    ekle(k('odun'), K.DEPO[0] + 20, K.DEPO[1] - 4)
    ekle(k('araba'), *K.ARABA)
    gov, alev = P('ui', 'ana_menu', 'mesale_govde.png'), P('ui', 'ana_menu', 'mesale_alev.png')
    d = C.direkler(C.sekiz_yon(K.sinir()))
    ayak = gov.getbbox()[3]
    for i, (x, y) in enumerate(C.mesale_yerleri(d, (K.KAPI[0] * T, K.KAPI[1] * T, K.KAPI[2] * T))):
        g = gov.copy()
        g.alpha_composite(alev.crop(((i * 2 % 6) * 10, 0, (i * 2 % 6) * 10 + 10, 56)))
        is_.append((y, g.crop((0, 0, 10, ayak)), int(x), int(y) + 2))
    for x, y in K.BIZIM_KULELER + K.YOL_KULELERI:
        b = (x, y) in K.BIZIM_KULELER
        g = (kb if b else ks).copy()
        t = top.transpose(Image.FLIP_LEFT_RIGHT) if b else top
        g.alpha_composite(t, (10, 10))
        is_.append((y, g, x, y - 93 + g.height))
    for s, kare, x, y in (('erkek', 0, 600, 1166), ('kadin', 2, 690, 1160), ('erkek', 4, 480, 1164)):
        sh = Image.open(r'C:/Users/perva/Desktop/isciler/%s isci.png' % s).convert('RGBA')
        f = sh.crop((kare * 288, 0, kare * 288 + 288, 288)).resize((48, 48), 0)
        is_.append((y, f, x, y + 12))
    for _, g, x, y in sorted(is_, key=lambda q: q[0]):
        im.alpha_composite(g, (x - g.width // 2, y - g.height))
    kx, ky = K.KAPI[0] * T, (K.KAPI[1] + K.KAPI[2]) * T // 2
    im.alpha_composite(k('kapi_acik'), (kx - 35, ky - 40))
    f = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 22)
    ox, oy, en, boy = 330, 830, 800, 720
    s = im.crop((ox, oy, ox + en, oy + boy)).resize((en * 2, boy * 2), 0)
    dr = ImageDraw.Draw(s)
    for ad, x, y in (('ORMAN KAPISI', kx + 20, ky + 44), ('İŞÇİ ÇADIRLARI', 772, 1104), ('KAYNAK DEPOSU', K.DEPO[0], K.DEPO[1] + 6),
                     ('ASKER ÜRETİCİ', K.URETICI[0], K.URETICI[1] + 6), ('SATIŞ ARABASI', K.ARABA[0] + 20, K.ARABA[1] + 6)):
        w = dr.textlength(ad, f)
        a, b = (x - ox) * 2 - w / 2, (y - oy) * 2
        a = max(4, a)
        dr.rectangle((a - 6, b, a + w + 6, b + 30), fill=(40, 28, 22))
        dr.text((a, b), ad, font=f, fill='white')
    s.convert('RGB').save(os.path.join(O, 'kamp_yakin.png'))
    px, py, pw, ph = K.PLAY
    im.crop(((px - 6) * T, (py - 6) * T, (px + pw + 6) * T, (py + ph + 6) * T)).convert('RGB').resize(((pw + 12) * T // 2, (ph + 12) * T // 2), Image.BOX).save(os.path.join(O, 'kamp_harita.png'))


main()
