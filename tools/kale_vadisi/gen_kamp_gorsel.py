# Üretim kampı görselleri: eldeki paketlerden (Pazar Meydanı, kamp alanı, blacksmith) kesim -> assets/map/kale_kampi/*.png; bizim kule = kule.png'nin
# yalnız tonu değişmiş hâli; kapı kanatları çitin kendi direği / rayı. Kullanım: python tools/kale_vadisi/gen_kamp_gorsel.py
import colorsys
import os

import numpy as np
from PIL import Image

import cit as C

R = C.ROOT
D = os.path.dirname(R)
H = os.path.join(D, 'Harita içerikleri')
OUT = os.path.join(R, 'assets', 'map', 'kale_kampi')


def kes(yol, kutu, yay=2):
    """kutudaki en büyük parça (yay px'e kadar kopukluk aynı parça sayılır), tam kırpılmış"""
    im = Image.open(yol).convert('RGBA').crop(kutu)
    a = np.array(im)
    dolu = a[..., 3] > 0
    g = dolu.copy()
    for _ in range(yay):
        g = g | np.roll(g, 1, 0) | np.roll(g, -1, 0) | np.roll(g, 1, 1) | np.roll(g, -1, 1)
    lab = np.zeros(g.shape, int)
    n, en = 0, (0, 0)
    for y, x in zip(*np.nonzero(g)):
        if lab[y, x]:
            continue
        n += 1
        st, say = [(y, x)], 0
        lab[y, x] = n
        while st:
            cy, cx = st.pop()
            say += dolu[cy, cx]
            for yy, xx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= yy < g.shape[0] and 0 <= xx < g.shape[1] and g[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    st.append((yy, xx))
        en = max(en, (say, n))
    a[lab != en[1]] = 0
    o = Image.fromarray(a)
    return o.crop(o.getbbox())


def ton(im, h_, doy):
    o = im.copy()
    p = o.load()
    for y in range(o.height):
        for x in range(o.width):
            r, g, b, a = p[x, y]
            if a:
                l0 = .299 * r + .587 * g + .114 * b
                _, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                q = [c * 255 for c in colorsys.hsv_to_rgb(h_, min(1, s * doy), v)]
                l1 = .299 * q[0] + .587 * q[1] + .114 * q[2]
                p[x, y] = tuple(min(255, round(c * l0 / max(l1, 1))) for c in q) + (a,)
    return o


def kapi():
    """dik çit kapısı (48 px ağız): kapalı = iki dik kanat, açık = kanatlar batıya (ormana) yatık"""
    en, boy = 40, 80
    kapali, acik = (Image.new('RGBA', (en, boy), (0, 0, 0, 0)) for _ in range(2))
    x = en - 5
    C.cit_ciz(kapali, [(x, 16 + 8 * i) for i in range(7)])
    C.cit_ciz(acik, [(x - 24 + 8 * i, 16) for i in range(4)])
    C.cit_ciz(acik, [(x - 24 + 8 * i, 64) for i in range(4)])
    return kapali, acik


def main():
    os.makedirs(OUT, exist_ok=True)
    pz = os.path.join(H, 'Pazar Meydani Assetleri', 'Tiled_files', 'Objects.png')
    ka = os.path.join(H, 'kamp alanı', 'Tiled_files', 'Tents_n_objects.png')
    bs = os.path.join(H, 'blacksmith', 'PNG', 'House_exterior.png')
    cik = {'cadir': kes(ka, (8, 558, 92, 650)), 'uretici': kes(pz, (8, 0, 146, 142), 5), 'araba': kes(pz, (0, 518, 78, 576)),
           'depo_sandik': kes(pz, (376, 250, 424, 312)), 'odun': kes(bs, (298, 280, 336, 320))}
    cik['kapi_kapali'], cik['kapi_acik'] = kapi()
    cik['kaynak_ikon'] = Image.open(os.path.join(D, 'Ekstralar icon', 'craftpix-679811-materials-for-crafting-pixel-art-icons', 'PNG', 'Background', 'Icon37.png')).convert('RGBA')
    ik = np.array(cik['kaynak_ikon'])
    zemin = ik[0, 0, :3].astype(int)
    st = [(y, x) for y in range(32) for x in (0, 31)] + [(y, x) for x in range(32) for y in (0, 31)]
    gor = set(st)
    while st:
        y, x = st.pop()
        if np.abs(ik[y, x, :3].astype(int) - zemin).sum() > 24:
            continue
        ik[y, x] = 0
        for q in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= q[0] < 32 and 0 <= q[1] < 32 and q not in gor:
                gor.add(q)
                st.append(q)
    cik['kaynak_ikon'] = Image.fromarray(ik)
    lg = np.array(Image.open(os.path.join(R, 'assets', 'map', 'kamp', 'logs_0.png')).convert('RGBA'))   # omuzda taşınan kısa kütük
    lg[lg[..., 3] < 200] = 0
    lg = Image.fromarray(lg)
    lg = lg.crop(lg.getbbox())
    kisa = Image.new('RGBA', (20, lg.height))
    kisa.paste(lg.crop((0, 0, 10, lg.height)), (0, 0))
    kisa.paste(lg.crop((lg.width - 10, 0, lg.width, lg.height)), (10, 0))
    cik['kutuk'] = kisa.crop(kisa.getbbox())
    for ad, im in cik.items():
        im.save(os.path.join(OUT, ad + '.png'))
        print(ad, im.size)
    ton(Image.open(os.path.join(R, 'assets', 'kule', 'kule.png')).convert('RGBA'), .085, 1.25).save(os.path.join(R, 'assets', 'kule', 'kule_bizim.png'))


if __name__ == '__main__':
    main()
