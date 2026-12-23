# KALE VADİSİ karanlık makyaj (kullanıcı 2026-12-20): lanetli toprak + lanetli ağaçlar (üsse doğru artar), hikâye nesneleri.
# Nesneler mevcut paketlerden kesilir (yeni çizim yok): YER listesindeki (ad, x, y) ayak noktası, birim HÜCRE.
import math
import os
import re

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
T = 16
H_ = lambda *p: os.path.join(ROOT, *p)
KAYNAK = {'b': H_('harita', 'bataklik', 'b_nesne.png'), 'o': H_('harita', 'orman tileset', 'PNG', 'Objects.png'),
          'k': H_('harita', 'zindan', 'kemik_katakombu', 'kemik_other_objects.png'), 'c': H_('harita', 'zindan', 'kemik_katakombu', 'kemik_coffins.png'),
          't': H_('tools', 'kamp', 'kaynak', 'Tents_n_objects.png'), 'e': H_('harita', 'zindan', 'kizil_lagim', 'et_Interior_objects.png'),
          'd': H_('harita', 'zindan', 'kizil_lagim', 'et_Downstairs_objects.png'), 'h': H_('harita', 'zindan', 'kemik_katakombu', 'kemik_Statue_fire.png'),
          'm': H_('harita', 'zindan', 'kemik_katakombu', 'kemik_torches.png'), 'r': H_('harita', 'zindan', 'kemik_katakombu', 'kemik_scull_bas-relief.png')}
## ad -> (kaynak, kutu, taban hücresi (en, boy) ya da None = üstünden geçilir, düz mü (yerde yatan))
PARCA = {
    'dev_iskelet': ('b', (293, 8, 427, 160), (5, 3), False), 'put': ('b', (450, 771, 525, 880), (3, 1), False),
    'yuzlu_agac': ('b', (320, 779, 432, 880), (3, 2), False), 'kuru1': ('b', (179, 768, 300, 880), (3, 1), False),
    'kuru2': ('b', (592, 896, 672, 976), (2, 1), False), 'asili': ('b', (865, 782, 959, 864), (2, 1), False),
    'asili_kucuk': ('b', (1, 1104, 63, 1168), (2, 1), False), 'kok': ('b', (0, 778, 159, 880), (6, 2), False),
    'calik1': ('b', (64, 1266, 112, 1312), None, False), 'calik2': ('b', (933, 1191, 971, 1232), None, False),
    'carpi': ('b', (406, 906, 473, 976), (2, 1), False), 'kedi_totem': ('b', (788, 911, 844, 976), (2, 1), False),
    'cati': ('b', (611, 1013, 701, 1072), (4, 1), False), 'kazan': ('b', (934, 1018, 1001, 1072), (3, 1), False),
    'boynuz1': ('b', (787, 1104, 828, 1168), (1, 1), False), 'boynuz2': ('b', (848, 1104, 895, 1168), (2, 1), False),
    'dev_kafa': ('b', (976, 1113, 1024, 1168), (2, 1), False), 'kuyruk': ('b', (1, 1195, 46, 1248), None, False),
    'kafa_sirik': ('b', (455, 1273, 472, 1312), None, False), 'kafa_cubuk': ('b', (258, 1380, 269, 1408), None, False),
    'tas_el': ('b', (726, 1108, 762, 1168), (2, 1), False), 'tas_bilge': ('b', (384, 1014, 431, 1088), (2, 1), False),
    'heykel_yilan': ('b', (836, 3, 907, 128), (4, 2), False),
    'kizil_cadir': ('t', (9, 359, 98, 445), (4, 2), False), 'kizil_ortu': ('t', (125, 359, 201, 443), (3, 1), False),
    'migfer': ('t', (95, 408, 112, 426), None, True), 'kalkan': ('t', (386, 594, 410, 613), None, True), 'kilic': ('t', (91, 631, 101, 652), None, True),
    'balta': ('t', (130, 726, 157, 763), None, True), 'boynuzlu_kafa': ('t', (378, 662, 405, 692), None, True),
    'sovalye': ('k', (23, 16, 42, 55), (1, 1), False), 'rahip': ('k', (49, 19, 64, 53), (1, 1), False),
    'zincir1': ('k', (118, 146, 139, 174), None, False), 'zincir2': ('k', (153, 146, 170, 176), None, False), 'zincir3': ('k', (26, 183, 43, 213), None, False),
    'iskelet1': ('k', (80, 192, 112, 208), None, True), 'iskelet2': ('k', (16, 228, 48, 244), None, True), 'iskelet3': ('k', (22, 258, 44, 271), None, True),
    'kafa_yigin': ('k', (100, 276, 122, 297), None, True), 'kafa': ('k', (131, 344, 142, 358), None, True),
    'lahit_kapak': ('c', (7, 6, 32, 61), (2, 2), False), 'lahit_dolu': ('c', (332, 69, 352, 111), (1, 2), False), 'lahit_kirik': ('c', (364, 69, 384, 111), (1, 2), False),
    'lahit_bos': ('c', (300, 69, 320, 111), (1, 2), False), 'lahit_kapali': ('c', (268, 67, 288, 111), (1, 2), False),
    'lahit_yan': ('c', (149, 33, 187, 63), (2, 1), False),
    'sancak': ('e', (149, 15, 172, 62), None, False), 'sandik1': ('d', (0, 8, 22, 34), (1, 1), False), 'sandik2': ('d', (49, 9, 73, 35), (2, 1), False),
    'alevli': ('h', (0, 0, 80, 80), (1, 1), False), 'mangal': ('m', (0, 0, 64, 48), (1, 1), False), 'duvar_alev': ('m', (64, 0, 96, 48), None, False),
    'disk': ('r', (0, 64, 32, 96), None, True),
    'harabe1': ('o', (6, 2, 112, 110), (5, 4), False), 'harabe2': ('o', (660, 2, 735, 76), (3, 3), False), 'kirik_heykel': ('o', (5, 144, 47, 192), (2, 1), False),
    'kutuk1': ('o', (1, 115, 30, 143), None, False), 'kutuk2': ('o', (245, 203, 282, 231), None, False), 'tomruk': ('o', (344, 198, 380, 220), None, True),
    'mantar1': ('o', (451, 226, 475, 252), None, True), 'mantar2': ('o', (485, 228, 510, 249), None, True), 'mantar3': ('o', (581, 228, 604, 253), None, True),
    'mantar4': ('o', (550, 229, 574, 254), None, True),
}
YER = [
    ## 1. KAPILAR: iki yanda alevli bekçi heykeli, yol boyunca kafatası kazıkları (üsse yaklaştıkça sıklaşır)
    ('alevli', 188.5, 36), ('alevli', 190.5, 45.6), ('alevli', 190.5, 101.6), ('alevli', 190.5, 111.2),
    ('kafa_sirik', 187, 41.6), ('kafa_sirik', 184.5, 35.2), ('carpi', 166, 48.4), ('kafa_cubuk', 176.5, 36.4), ('kafa_sirik', 172, 45.8), ('kafa_cubuk', 167.5, 40.6), ('kafa_cubuk', 163, 49.6),
    ('kafa_sirik', 187, 103.4), ('kafa_sirik', 184.5, 111.4), ('carpi', 181.5, 111), ('kafa_cubuk', 174, 110.8), ('kafa_sirik', 169.5, 103.2), ('kafa_cubuk', 163, 110),
    ## 2. DİRİLİŞ AVLUSU: putun çevresinde açılmış lahitler (ölü ordu burada kalkar)
    ('put', 221, 70), ('alevli', 215.5, 69), ('alevli', 226.5, 69), ('lahit_kirik', 215, 74.5), ('lahit_bos', 217.6, 78.6), ('lahit_dolu', 221, 80.4),
    ('lahit_bos', 224.4, 78.6), ('lahit_dolu', 226, 74.5), ('disk', 221, 74.4), ('kafa_yigin', 218.9, 70.6), ('kafa_yigin', 223.4, 70.4), ('iskelet3', 213.4, 77.4), ('kafa', 219, 75), ('kafa', 223.2, 74.6),
    ## 3. MEZARLIK (kuzeydoğu) ve şövalye heykeli
    ('lahit_kapak', 225.5, 56.5), ('lahit_kapali', 222, 56.5), ('lahit_kapali', 218.6, 56.5), ('lahit_dolu', 222, 62), ('lahit_kapali', 225.5, 62), ('lahit_yan', 217, 48.8), ('rahip', 213.6, 46.4),
    ('lahit_yan', 217, 45.6), ('rahip', 219.6, 46.4), ('iskelet1', 218.8, 61), ('kafa', 220.2, 58.4),
    ## 4. KIŞLA (güneydoğu): yırtık çadırlar, sandıklar, silahlar
    ('kizil_cadir', 224, 89.6), ('kizil_ortu', 214.6, 99.4), ('sandik2', 218.4, 98.4), ('sandik1', 225.4, 83.6), ('balta', 219.6, 90.2), ('kalkan', 218.6, 87.6), ('boynuzlu_kafa', 211.6, 97.6), ('sancak', 218.6, 94), ('kilic', 219.6, 92.4),
    ## 5. AVLU duvarları: zincirli tutsaklar, duvar alevleri, kale kapısında sancaklar
    ('zincir1', 199.5, 33.9), ('duvar_alev', 205, 33.6), ('zincir2', 207, 33.9), ('duvar_alev', 211.2, 41.6), ('zincir3', 215, 41.9), ('duvar_alev', 219, 41.6), ('duvar_alev', 223, 51.6), ('zincir1', 227, 51.9),
    ('zincir2', 208, 62.9), ('duvar_alev', 206, 62.6), ('sancak', 194, 68.4), ('sancak', 203.6, 68.4), ('kafa_yigin', 189.4, 64.4), ('iskelet2', 190.4, 77.6), ('kafa', 189, 70), ('kafa_yigin', 200, 92), ('iskelet1', 203, 88), ('lahit_yan', 202, 51.6), ('kafa', 205, 53), ('disk', 198.5, 75.5),
    ## 6. DÜŞEN KUŞATMA: kale önünde kırılmış ordu (kuzeybatı)
    ('sovalye', 183, 52.4), ('iskelet1', 180.6, 54), ('kilic', 182, 55.6), ('kalkan', 179, 56.4), ('migfer', 184.6, 55.4), ('iskelet3', 177.4, 52.8), ('kilic', 176, 55.4), ('iskelet2', 183.6, 59), ('kafa', 180.4, 59.4), ('kalkan', 186, 53.2), ('balta', 178, 60),
    ## 7. DEV İSKELET: kalenin devirdiği koruyucu (güneybatı)
    ('dev_iskelet', 182.5, 96.5), ('kilic', 175, 93.4), ('iskelet3', 174.6, 96.8), ('migfer', 186.2, 94.6), ('kafa', 185.4, 90.4),
    ## 8. LANETLİ AĞAÇLAR
    ('yuzlu_agac', 182.5, 78.6), ('kuru1', 183.5, 67.4), ('asili', 176.5, 84.6), ('kuru2', 178.5, 64.8), ('asili_kucuk', 185.4, 85.4), ('calik1', 178, 72), ('calik2', 185, 72.6), ('calik2', 175.5, 78), ('calik1', 186, 58.6), ('calik2', 170, 57.6), ('calik1', 171, 98.8),
    ('kuru2', 164, 99.4), ('calik2', 163.4, 62.6), ('calik2', 154, 98.6),
    ## 9. UÇAN ŞEYTAN İNİ: kurban yeri
    ('kedi_totem', 123.5, 37), ('dev_kafa', 142.6, 37), ('boynuz2', 127.6, 39.6), ('boynuz1', 138.6, 39.6), ('kuyruk', 123, 40.4), ('kafa_yigin', 141, 39.6), ('iskelet2', 131, 38), ('kazan', 145, 40.5), ('kafa', 135.6, 37.8),
    ## 10. ESKİ USTALAR: rün kaldırımlarının yapımcılarından kalanlar (orta ve batı)
    ('harabe1', 119, 87), ('kirik_heykel', 133, 79.6), ('tas_el', 95.6, 70.4), ('harabe2', 150, 86), ('tas_bilge', 110.8, 77.6), ('heykel_yilan', 90, 91),
    ## 11. EV YAKASI: sakin orman ayrıntıları
    ('kutuk2', 76.5, 56.6), ('mantar1', 78.4, 57.4), ('tomruk', 45.6, 64), ('mantar3', 44, 81), ('kutuk1', 46.6, 86.4), ('mantar2', 48.6, 87.2), ('mantar4', 73, 95.4), ('tomruk', 80.6, 99.6), ('mantar1', 59.4, 35.2), ('kutuk1', 88, 97),
]
LANET_YER, LANET_AVLU, SIS_KARA = (34, 26, 44), (38, 32, 56), (44, 38, 58)


def yumusak(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lanet(W, H, k=1):
    """0..1 lanet alanı (hücre başına k örnek): üsse doğru artar, kenarı dalgalı; in çevresinde küçük leke"""
    yy, xx = np.mgrid[0:H * k, 0:W * k] / float(k)
    d = 5.0 * np.sin(yy / 7.3 + 1.1) + 3.0 * np.sin(yy / 3.1 + xx / 9.0) + 2.5 * np.sin(xx / 4.7 - yy / 5.9)
    t = yumusak(146.0, 190.0, xx + d)
    r = np.hypot((xx - 133) / 17.0, (yy - 30) / 11.0) + 0.06 * d / 5.0
    return np.maximum(t, 0.75 * (1.0 - yumusak(0.55, 1.15, r)))


def renk_payi(t):
    """lanet alanı -> çim / toprak / bitki renginin mora dönme payı: ilk mor ağaçlardan önce başlar, çok yavaş artar"""
    return np.clip(t * 1.12, 0.0, 1.0) ** 0.85


ALAN_PNG = H_('assets', 'map', 'kale_vadisi_lanet_alan.png')


AVLU_PAY = 0.45          ## avlu taşının da solgunlaşma payı


def disari(avlu, duvar, boy=9):
    """0..1: avlunun dışı 1; avluda kapı ağzından içeri doğru boy hücrede AVLU_PAY'e iner (taşın rengi kapıda aniden değişmesin)"""
    u = np.full(avlu.shape, 99.0)
    u[~avlu & ~duvar] = 0.0
    for _ in range(boy + 1):
        q = u.copy()
        q[1:] = np.minimum(q[1:], u[:-1] + 1)
        q[:-1] = np.minimum(q[:-1], u[1:] + 1)
        q[:, 1:] = np.minimum(q[:, 1:], u[:, :-1] + 1)
        q[:, :-1] = np.minimum(q[:, :-1], u[:, 1:] + 1)
        u = np.where(avlu, q, u)
    return np.where(avlu, 1.0 - (1.0 - AVLU_PAY) * yumusak(0.0, float(boy), u), 1.0)


def buyult(a, k):
    return np.array(Image.fromarray(a.astype(np.float32)).resize((a.shape[1] * k, a.shape[0] * k), Image.BILINEAR))


def alan(W, H, dis_pay):
    """oyundaki renk ayarının (harita_renk.gdshaderinc hr_lanet) okuduğu alan: 2 px / hücre"""
    return renk_payi(lanet(W, H, 2)) * np.kron(dis_pay, np.ones((2, 2)))


def boya(im, pay, toprak):
    """hr_lanet'in aynısı (önizleme, mini harita, nesne atlası); pay: 0..1 dizi ya da sayı"""
    a = np.array(im.convert('RGBA')).astype(np.float32) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    L = 0.299 * r + 0.587 * g + 0.114 * b
    ye = yumusak(0.0, 0.05, g - np.maximum(r, b * 0.97))
    to = yumusak(0.02, 0.10, r - b) * (1 - ye) * toprak
    for w, ton, e, k in ((ye * pay, (1.04, 0.87, 1.12), 0.055, 0.72), (to * pay, (1.05, 0.91, 1.07), 0.0, 0.80)):
        for i in range(3):
            a[..., i] = a[..., i] * (1 - w) + ton[i] * (e + k * L) * w
    return Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')


MOR = True          ## False: taş / alev şeridi de mora boyanmaz (gen_tek_yol.py, kullanıcı 2026-12-23)


def tas_boya(im, pay=1.0, gri=False):
    """hr_lanet'in taş kolu (w = 2): sur / kale koyu, soluk, hafif mor; gri=True yalnız renksiz pikseller (heykel taşı; alev / kan / kumaş aynı kalır)"""
    if not MOR:
        return im.convert('RGBA')
    a = np.array(im.convert('RGBA')).astype(np.float32) / 255.0
    L = 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]
    w = np.full(L.shape, 0.75 * pay)
    if gri:
        w *= 1.0 - yumusak(0.16, 0.30, a[..., :3].max(-1) - a[..., :3].min(-1))
    for i, k in enumerate((1.02, 0.90, 1.10)):
        a[..., i] = a[..., i] * (1 - w) + k * L * 0.64 * w
    return Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')


AGAC_NESNE = ('kuru', 'yuzlu_agac', 'asili', 'calik', 'carpi')
TAS_NESNE = ('lahit', 'rahip', 'sovalye', 'zincir')


def lanetli_mi(x, y, t):
    h = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
    return t[min(max(y, 0), t.shape[0] - 1), min(max(x, 0), t.shape[1] - 1)] > 0.27 + 0.60 * (h - math.floor(h))


def lanetli_renk(im):
    """yeşil yapraklar -> soluk mor-gri; parlaklık sırası, dış çizgi ve gövde korunur"""
    a = np.array(im.convert('RGBA')).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    L = (0.3 * r + 0.59 * g + 0.11 * b)
    yes = np.clip((g - np.maximum(r, b) * 0.97) / 14.0, 0.0, 1.0)
    L2 = 14 + L * 0.70
    hedef = np.stack([L2 * 1.02, L2 * 0.86, L2 * 1.10], -1)
    out = a.copy()
    out[..., :3] = a[..., :3] * (1 - yes[..., None]) + hedef * yes[..., None]
    out[..., :3] = np.where(yes[..., None] < 0.5, out[..., :3] * 0.86, out[..., :3])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGBA')


def setler(G, ilk=48000):
    """ağaç karo takımlarının lanetli kopyaları (harita/Kale/Lanetli *.png/.tsx); eski gid -> yeni gid kaydırması döner"""
    kay = []
    for fg, src in list(G.TILESETS):
        if src not in G.STAMP_SETS:
            continue
        s = open(os.path.join(ROOT, 'harita', src), encoding='utf-8').read()
        img = re.search(r'<image source="([^"]+)"', s).group(1)
        n = int(re.search(r'tilecount="(\d+)"', s).group(1))
        cols = int(re.search(r'columns="(\d+)"', s).group(1))
        ad = 'Lanetli %d' % (len(kay) + 1)
        yeni = lanetli_renk(Image.open(os.path.normpath(os.path.join(ROOT, 'harita', img))))
        yeni.save(H_('harita', 'Kale', ad + '.png'))
        open(H_('harita', 'Kale', ad + '.tsx'), 'w', encoding='utf-8', newline='\n').write(
            '<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="%s" tilewidth="16" tileheight="16" tilecount="%d" columns="%d">\n'
            ' <image source="%s.png" width="%d" height="%d"/>\n</tileset>\n' % (ad, n, cols, ad, yeni.width, yeni.height))
        kay.append((fg, fg + n, ilk - fg))
        G.TILESETS.append((ilk, 'Kale/%s.tsx' % ad))
        ilk += n + 100
    return kay


def cevir(g, kay):
    for a, b, k in kay:
        if a <= g < b:
            return g + k
    return g


_acik = {}


def parca(ad):
    if ad not in _acik:
        k, kutu, _, _ = PARCA[ad]
        im = Image.open(KAYNAK[k]).convert('RGBA').crop(kutu)
        if ad in ('alevli', 'mangal', 'duvar_alev'):
            kb = im.getbbox()
            im = im.crop(kb)
        _acik[ad] = im
    return _acik[ad]


def nesne_boya(W, H):
    """lanetli yerdeki nesnelerin yosunu / dip otu da zeminle aynı tona döner (parça başına ortalama pay)"""
    t = renk_payi(lanet(W, H))
    for ad in {a for a, _, _ in YER}:
        pay = float(np.mean([t[min(int(y), H - 1), min(int(x), W - 1)] for a, x, y in YER if a == ad]))
        if pay > 0.02 and ad not in ('alevli', 'mangal', 'duvar_alev'):
            _acik[ad] = tas_boya(boya(parca(ad), pay, 0.55 if ad.startswith(AGAC_NESNE) else 0.0), 0.8 if ad.startswith(TAS_NESNE) else 0.3, True)


def sol_ust(ad, x, y):
    im = parca(ad)
    return round(x * T - im.width / 2.0), round(y * T - im.height + (3 if ad in ('alevli',) else 0))


def taban(ad, x, y):
    """kapalı hücreler: ayak satırından yukarı"""
    t = PARCA[ad][2]
    if t is None:
        return []
    en, boy = t
    x0 = int(round(x - en / 2.0))
    y1 = int(math.ceil(y)) - 1
    return [(i, j) for j in range(y1 - boy + 1, y1 + 1) for i in range(x0, x0 + en)]


DUVARDA = ('zincir', 'duvar_alev', 'sancak')     ## duvara / kapıya asılı: yeri aynen kalır


ARALIK = 7         ## nesne ile ağaç / çalı / çit arasında en az bu kadar boş piksel (ağaçlar oyunda sallanır)


def buyut(a, n):
    for _ in range(n):
        q = a.copy()
        q[1:] |= a[:-1]
        q[:-1] |= a[1:]
        q[:, 1:] |= a[:, :-1]
        q[:, :-1] |= a[:, 1:]
        a = q
    return a


def ortu(n=0, duz=True):
    """yerleşmiş nesnelerin (duvardakiler hariç) görünen pikselleri, n px büyütülmüş: (ad, x, y, maske) sırasıyla"""
    for ad, x, y in YER:
        if ad.startswith(DUVARDA) or (PARCA[ad][3] and not duz):
            continue
        px, py = sol_ust(ad, x, y)
        yield ad, px - n, py - n, buyut(np.pad(np.array(parca(ad))[..., 3] > 90, n), n)


def yerlestir(dolu, yol, w, ara=14):
    """her nesne listedeki yerine en yakın boş yere: görünen pikseli hiçbir şeye binmez, gövdesi yolda durmaz ve dar aralık bırakmaz"""
    dolu = dolu.copy()
    kap = w.copy()
    dy_, dx_ = np.mgrid[-ara:ara + 1, -ara:ara + 1]
    sira = sorted(zip(dy_.ravel(), dx_.ravel()), key=lambda q: q[0] ** 2 + q[1] ** 2)
    out, kayan = [], []
    for ad, x, y in sorted(YER, key=lambda q: -(parca(q[0]).width * parca(q[0]).height // 7000)):      ## büyükler önce yer seçer
        mk = np.array(parca(ad))[..., 3] > 90
        h, g = mk.shape
        for dy, dx in ([(0, 0)] if ad.startswith(DUVARDA) else sira):
            nx, ny = x + int(dx), y + int(dy)
            px, py = sol_ust(ad, nx, ny)
            t = taban(ad, nx, ny)
            if ad.startswith(DUVARDA):
                break
            if py < 0 or px < 0 or (dolu[py:py + h, px:px + g] & mk).any():
                continue
            if t:
                x0, y0, x1, y1 = t[0][0], t[0][1], t[-1][0], t[-1][1]
                if kap[y0:y1 + 1, x0:x1 + 1].any() or yol[y0:y1 + 1, x0:x1 + 1].any():
                    continue
                if not kap[y0 - 1:y1 + 2, x0 - 1:x1 + 2].any() and kap[y0 - 2:y1 + 3, x0 - 2:x1 + 3].any():
                    continue
            break
        else:
            raise AssertionError(('yer yok', ad, x, y))
        dolu[py - 2:py + h + 2, px - 2:px + g + 2] |= buyut(np.pad(mk, 2), 2)
        for a, b in t:
            kap[b, a] = True
        out.append((ad, nx, ny))
        if (nx, ny) != (x, y):
            kayan.append((ad, x, y, nx - x, ny - y))
    YER[:] = out
    return kayan


def ciz(full, duz):
    for ad, x, y in sorted(YER, key=lambda q: q[2]):
        if PARCA[ad][3] == duz:
            full.alpha_composite(parca(ad), sol_ust(ad, x, y))


def zemin_dokusu(W, H, dis_pay, k=4):
    """zemine binen yumuşak lanet lekesi (4 px / hücre): çimen solar, avlu kararır"""
    t = lanet(W, H, k)
    d = np.clip((buyult(dis_pay, k) - AVLU_PAY) / (1.0 - AVLU_PAY), 0, 1)
    rgba = np.zeros(t.shape + (4,), np.uint8)
    yy, xx = np.mgrid[0:H * k, 0:W * k] / float(k)
    mer = np.clip(np.hypot((xx - 212) / 24.0, (yy - 72) / 44.0), 0, 1)
    a = (0.34 + 0.22 * mer) * (1 - d) + 0.20 * renk_payi(t) * d
    rgba[..., :3] = np.array(LANET_AVLU) * (1 - d[..., None]) + np.array(LANET_YER) * d[..., None]
    rgba[..., 3] = np.round(a * 255)
    return Image.fromarray(rgba, 'RGBA')


TEPE_PNG = H_('assets', 'map', 'kale_vadisi_lanet_tepe.png')


def tepe_lekesi(leke, tepe_al):
    """tepe çimeninin (oyunda öne çizilir) kendi pikselleriyle kesilmiş lekesi, 1 px = 1 dünya px; sol üst köşesi döner"""
    a = np.array(leke.resize(tepe_al.shape[::-1], Image.BILINEAR))
    a[..., 3] = np.where(tepe_al > 128, a[..., 3], 0)
    ys, xs = np.nonzero(a[..., 3] > 12)
    x0, y0 = int(xs.min()), int(ys.min())
    Image.fromarray(a, 'RGBA').crop((x0, y0, int(xs.max()) + 1, int(ys.max()) + 1)).save(TEPE_PNG)
    return x0, y0


SUS_PNG, ALEV_PNG, DUVAR_PNG = (H_('assets', 'map', 'kale_sus', n) for n in ('sus.png', 'alevli_heykel.png', 'duvar_alevi.png'))


def serit(kaynak, kutular, yol):
    im = tas_boya(Image.open(kaynak), 0.7, True)
    kare = [im.crop(k) for k in kutular]
    b = [k.getbbox() for k in kare]
    u = (min(q[0] for q in b), min(q[1] for q in b), max(q[2] for q in b), max(q[3] for q in b))
    out = Image.new('RGBA', ((u[2] - u[0]) * len(kare), u[3] - u[1]), (0, 0, 0, 0))
    for i, k in enumerate(kare):
        out.paste(k.crop(u), (i * (u[2] - u[0]), 0))
    out.save(yol)
    return b[0][0] - u[0], b[0][1] - u[1]


def oyuna_yaz():
    """atlas + alev şeritleri; meta satırları döner: SUS_PARCALAR (ad -> bölge), SUSLER ([ad, sol üst px, ayak y, tür]); tür 0 yerde, 1 ayakta, 2 duvarda, 3 alevli heykel, 4 duvar alevi"""
    os.makedirs(os.path.dirname(SUS_PNG), exist_ok=True)
    kay = {'alevli': serit(KAYNAK['h'], [(80 * i, 0, 80 * i + 80, 80) for i in range(6)], ALEV_PNG),
           'duvar_alev': serit(KAYNAK['m'], [(64, 48 * i, 96, 48 * i + 48) for i in range(6)], DUVAR_PNG)}
    adlar = sorted({a for a, _, _ in YER if a not in kay}, key=lambda a: -parca(a).height)
    x = y = h = 0
    yer = {}
    for a in adlar:
        im = parca(a)
        if x + im.width > 512:
            x, y, h = 0, y + h + 1, 0
        yer[a] = (x, y)
        x += im.width + 1
        h = max(h, im.height)
    atlas = Image.new('RGBA', (512, y + h), (0, 0, 0, 0))
    for a, q in yer.items():
        atlas.paste(parca(a), q)
    atlas.save(SUS_PNG)
    sus = []
    for ad, gx, gy in YER:
        px, py = sol_ust(ad, gx, gy)
        tur = {'alevli': 3, 'duvar_alev': 4}.get(ad, 0 if PARCA[ad][3] else 2 if ad.startswith(DUVARDA) and ad != 'sancak' else 1)
        if ad in kay:
            px, py = px - kay[ad][0], py - kay[ad][1]
        sus.append('["%s", Vector2(%d, %d), %d, %d]' % (ad, px, py, round(gy * T), tur))
    return ['const SUS_PARCALAR := {%s}' % ', '.join('"%s": Rect2(%d, %d, %d, %d)' % ((a,) + q + parca(a).size) for a, q in yer.items()),
            'const SUSLER: Array = [%s]' % ', '.join(sus)]


def sis_boya(sis, W, H):
    """orman sisi üsse doğru açık griden koyu mora döner"""
    a = np.array(sis).astype(float)
    k = a.shape[1] // W
    t = lanet(W, H, k)[..., None]
    a[..., :3] = a[..., :3] * (1 - t) + np.array(SIS_KARA) * t
    a[..., 3:] *= 1 + 0.28 * t
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
