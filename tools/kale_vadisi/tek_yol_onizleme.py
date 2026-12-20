# ÖNİZLEME: tek_yol/tam.png üstüne kamp, kuleler, askerler ve etiketler (oyuna yazmaz) -> tek_yol/harita.png, harita_etiketli.png, yakin.png
import os

from PIL import Image, ImageDraw, ImageFont

import cit as C
import gen_tek_yol as K

P = lambda *a: Image.open(os.path.join(C.ROOT, 'assets', *a)).convert('RGBA')
O, T = K.OUT, 16
KIRP = (30 * T, 14 * T, 236 * T, 112 * T)


def kare(im, w, h, c, r, olcek=1.0):
    g = im.crop((c * w, r * h, c * w + w, r * h + h))
    b = g.getbbox()
    g = g.crop(b)
    return g if olcek == 1.0 else g.resize((round(g.width * olcek), round(g.height * olcek)), 0)


def main():
    im = Image.open(os.path.join(O, 'tam.png')).convert('RGBA')
    k = lambda ad: P('map', 'kale_kampi', ad + '.png')
    is_ = []
    ekle = lambda g, x, y: is_.append((y, g, int(x), int(y)))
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
    kul = lambda ad: P('kule', ad + '.png').crop((0, 0, 70, 128))
    for x, y in K.BIZIM_KULELER:
        ekle(kul('bizim_1'), x, y)
    for liste, ad in ((K.YOL_KULELERI, 'dusman_yol'), ([(x * T, (y + 1) * T) for x, y in K.KULELER], 'dusman_kale')):
        for x, y in liste:
            g = kul(ad)
            g.alpha_composite(P('kule', 'top.png'), (20, 128 - (67 if ad == 'dusman_yol' else 58)))
            g.alpha_composite(kul(ad + '_on'))
            ekle(g, x, y)
    asker = P('npc', 'mantar_asker', 'walk.png')
    for i, (x, y) in enumerate([(2010, 1110), (1980, 1150), (2015, 1190), (1965, 1225), (1920, 1120), (1910, 1195)]):
        ekle(kare(asker, 64, 64, i % 4, 2, 0.903), x, y)
    sey = P('enemies', 'demon', 'demon_fly.png')
    ekle(kare(sey, *SEYTAN_KARE, 0, 0, SEYTAN_OLCEK), 133 * T, 36 * T)
    for _, g, x, y in sorted(is_, key=lambda q: q[0]):
        im.alpha_composite(g, (x - g.width // 2, y - g.height))
    kx, ky = K.KAPI[0] * T, (K.KAPI[1] + K.KAPI[2]) * T // 2
    im.alpha_composite(k('kapi_acik'), (kx - 35, ky - 40))
    h = im.crop(KIRP)
    h = h.resize((h.width // 2, h.height // 2), Image.BOX)
    h.convert('RGB').save(os.path.join(O, 'harita.png'))
    f = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 19)
    dr = ImageDraw.Draw(h)
    for ad, x, y, renk in ETIKET:
        w = dr.textlength(ad, f)
        a, b = (x * T - KIRP[0]) / 2 - w / 2, (y * T - KIRP[1]) / 2
        dr.rounded_rectangle((a - 7, b - 2, a + w + 7, b + 26), 5, fill=(30, 22, 20), outline=renk, width=2)
        dr.text((a, b - 1), ad, font=f, fill='white')
    h.convert('RGB').save(os.path.join(O, 'harita_etiketli.png'))
    im.crop((104 * T, 50 * T, 166 * T, 84 * T)).resize((62 * 24, 34 * 24), Image.BICUBIC).convert('RGB').save(os.path.join(O, 'yakin.png'))


SEYTAN_KARE, SEYTAN_OLCEK = (80, 80), 1.5
MAVI, KIRMIZI, MOR, SARI = (110, 180, 255), (240, 90, 80), (190, 120, 240), (240, 200, 90)
ETIKET = [('Evin ve kamp', 66, 49, MAVI), ('Bizim kule', 87, 74.5, MAVI), ('Bizim kule', 111, 74.5, MAVI), ('1. kule', 141, 74.5, KIRMIZI), ('2. kule', 161.5, 74.5, KIRMIZI),
          ('3. kule', 182, 74.5, KIRMIZI), ('4. Kale', 199, 68, KIRMIZI), ('Uçan Şeytan', 133, 37.5, MOR), ('Sandıklar', 107, 39.5, SARI), ('Sandıklar', 159, 38.5, SARI),
          ('Geçilmez orman', 110, 102, (150, 200, 150))]
if __name__ == '__main__':
    main()
