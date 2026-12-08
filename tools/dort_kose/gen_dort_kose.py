# DÖRT KÖŞE haritası üreteci (küçük ADA, 2026-11-29; kullanıcı çizimi: dört köşede L biçimli engel, "ana haritanın %10'u kadar olsun ve ana
# haritanın asset parçaları ile yapılacak" -> "dış kısımların su olmasını istiyorum bu bir ada olacak" -> "haritayı %60 küçült" -> "biraz daha iyi
# görünsün: ana haritadaki nehir gibi güney kıyısındaki su altına derinlik, etrafı süsle, adanın şekli doğal / asimetrik olsun").
#
# ADA: kara alanı ~ 68x39 hücre (ilk 108x61 = ana haritanın %10'u, "%60 küçült" ile alanın %40'ı = ana haritanın ~%4'ü). Şekil elips + düşük
# harmonikler + bir yarımada + bir koy (asimetrik), çevresinde birkaç ulaşılamaz adacık. Oyun alanı = adanın sınır kutusu; kutunun içindeki deniz
# ana haritadaki gibi SU collision'ıyla (terrain_collision "Su/Su" mavi pikseli) yürünmez, kutunun dışı görünmez engel (341) + 32/20 hücre çerçeve.
#
# YENİ GÖRSEL YOK: karolar Harita.tmx'in tileset'leri AYNI firstgid'lerle (kimlikler ana haritadan birebir):
#  - L engelleri = ana haritanın YÜKSELTİ (plato) parçaları ("Orman parçaları 2" tepe + "Orman parçaları" kaya; kurallar ana haritadan sayıldı).
#    L'ler adanın dört köşesine, adanın içinde kalacak yere kadar köşeden içeri kaydırılarak konur.
#  - Deniz "Su/Su" = düz mavi 3150 (saydamlık 0.44, ana haritadaki gibi; oyunda su shader'ı). Kıyı "Su/Su ayrıntılar 2" = ana haritanın ÇİMENLİ ADA
#    bloğu (1557..1619); GÜNEY kıyıları ana haritanın nehir kıyısı gibi KAYALI kıyı (1599/1600, iç köşe 1566/1567) + altında "Su/Su altı" BATIK KAYA
#    YAMACI (Ground_grass 213/169 dolgu, 123 alt kenar, 122/124 uç, 67/68 iç köşe, 212/214 yan; 2-3 satır) -> yarı saydam suyun altında derinlik.
#  - Süs: "Su/Su ayrıntılar 3" nilüferler (ana haritanın 2x2 çiçekli + 1x2 yaprak kalıpları), kıyıda ağaç ("Ağaç 0") / çalı / kaya
#    ("Animasyonsuz çalılar") = tools/dis_cerceve şablonları (Objects, sade ağaç ve taş, sadece_agac), çimende çiçek / ot filizi, plato üstünde yaprak.
#
# Kullanım (proje kökünden):
#   python -I tools/dort_kose/gen_dort_kose.py           -> önizleme (tools/dort_kose/out/), TMX'e yazmaz
#   python -I tools/dort_kose/gen_dort_kose.py --write   -> harita/dort_kose.tmx + assets/ui/minimap_dort_kose.png + scripts/dort_kose_meta.gd
#     (md5 kapısı: TMX son yazımdan sonra Tiled'da değiştiyse durur; --force ezer). Sonra: Godot --headless --import, bake_dort_kose.gd,
#     tools/gen_su_dokusu.gd -- dort_kose (yazdırılan alan -> map_profiles.gd "su_doku"), tools/dunya_haritasi (KITA_DISI oyun alanı).
#     HARİTA GÖLGESİ (madde 823): bake sonrası SHADOW_BAKE_SCENE=res://scenes/dort_kose_baked.tscn tools/bake_map_shadows.gd (gizli masaüstü,
#     --windowed) + python tools/bake_map_shadows.py <klasör> assets/map/dort_kose_golgeleri.png --alcak-hilal + --import (yoksa gölgeler eski yerde kalır).
#   --toprak-yok: toprak alanları açılmaz (madde 824 öncesi), --sus-yok: süs serpiştirmesiz (madde 821 öncesi hâl), --tmx-out <yol>: TMX'i başka yere yaz (karşılaştırma)
import hashlib
import math
import os
import random
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'forest_decor'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dis_cerceve'))
import tmxlib  # noqa: E402
from stamplib import Lib  # noqa: E402
import ring_stamps  # noqa: E402

sys.stdout.reconfigure(encoding='utf-8')

HDIR = os.path.join(ROOT, 'harita')
OUT_DIR = os.path.join(HERE, 'out')
TMX_PATH = os.path.join(HDIR, 'dort_kose.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim.md5')
MINIMAP_PATH = os.path.join(ROOT, 'assets', 'ui', 'minimap_dort_kose.png')
META_PATH = os.path.join(ROOT, 'scripts', 'dort_kose_meta.gd')

SEED = 20261129
T = 16
RX, RY = 32, 20           ## dış çerçeve (ana harita / Kara Bataklık ile aynı)
TARGET_LAND = 68 * 39     ## yürünür kara (kıyı karosu hariç) ~ önceki 68x39 oyun alanı
ASPECT = 1.75             ## çizimin en-boy oranı

## Harita.tmx'teki firstgid'lerle AYNI (yalnız kullanılanlar)
TILESETS = [(1, 'Ground_grass.tsx'), (438, 'exterior.tsx'), (1407, 'Water_coasts.tsx'), (2877, 'water.tsx'), (4055, 'spots_lianas.tsx'),
            (7655, 'Objects.tsx'), (8711, 'Water_lilis.tsx'), (9012, 'Ana Ev.tsx'), (9604, 'Flowers.tsx'), (9748, 'sade ağaç ve taş.tsx'), (32958, 'sadece_agac.tsx'),
            (40000, 'Yalı iskele.tsx'), (40400, 'Yalı kazık.tsx'), (40500, 'Yalı sandal.tsx'),  ## rıhtım + sandal (madde 867; ana haritada yok)
            (40800, 'Yalı konut.tsx'),  ## rıhtım süsleri (fıçı / çuval / halat; ana haritada 12666'da)
            (42000, 'Hamam ev/Exterrior_objects.tsx')]  ## ADANIN EVİ (2026-12-05, HAMAM_BLOCKS; ana haritada yok)
STAMP_SETS = ('Objects.tsx', 'sade ağaç ve taş.tsx', 'sadece_agac.tsx')

LAYERS = [('Yer', 'Zemin Toprak'), ('Yer', 'Zemin Çimen'),
          ('Su', 'Su altı'), ('Su', 'Su'), ('Su', 'Su ayrıntılar 2'), ('Su', 'Su ayrıntılar 3'),
          ('Orman parçaları', 'Orman parçaları'), ('Orman parçaları', 'Orman parçaları 2'), ('Orman parçaları', 'Orman parçaları 3'),
          ('ev', 'Ev ayrıntı'), ('ev', 'Ev'), ('ev', 'ev kapı'), ('ev', 'Ev Çatı 1'),
          ('Köprü', 'Köprü alt'), ('Köprü', 'Köprü üst'),
          ('Shader Eklenecek', 'Çiçekler 1'), ('Shader Eklenecek', 'Çalılar'), ('Shader Eklenecek', 'Animasyonsuz çalılar'),
          ('Shader Eklenecek', 'Ağaç 0')]
LAYER_OPACITY = {'Su': 0.44}  ## Harita.tmx'teki "Su" katmanıyla aynı
WATER = 3150
## çimenli ada kıyısı (Water_coasts): dış kenar / köşe + iç köşe (suyun olduğu çapraz yön); güney kenarı + güneye bakan iç köşeler KAYALI kıyı
## (ana haritanın nehir kıyısı: 1599/1600, 1566/1567)
COAST = {'TL': 1557, 'T': 1558, 'TR': 1559, 'L': 1587, 'R': 1589, 'BL': 1617, 'B': [1599, 1600], 'BR': 1619,
         'iSE': 1566, 'iSW': 1567, 'iNE': 1590, 'iNW': 1591}
DIRT, GRASS, WALL_INVIS = 78, 135, 341
## plato tepesi (Orman parçaları 2) - ana haritadan sayılan karolar (ring_base EDGE/INNER ile aynı)
TOP = {'TL': 115, 'TR': 117, 'BL': 153, 'BR': 155, 'L': 134, 'R': 136, 'T': [116, 141, 142], 'B': [154, 160, 161],
       'iNW': 157, 'iNE': 156, 'iSE': 137, 'iSW': 138, 'fill': 135}
## kaya yamaç (plato "Orman parçaları" + batık "Su altı"): komşu boşluğuna göre (ana haritada sayıldı). Batık dolguda 169 da (ana harita nehri).
ROCK = {'fill': [213], 'W': 212, 'E': 214, 'S': 123, 'WS': 122, 'ES': 124, 'iSE': 67, 'iSW': 68}
SUB_FILL = [213, 213, 169]
SUB_DEPTH = 2  ## batık yamaç: kıyı satırı + 2 satır (ana haritanın nehri gibi)
FLOWERS = [9724, 9725, 9655, 9722, 9707, 9719, 9732, 9688, 9718, 9689, 9714, 9712]
SPROUTS = [1357, 1358, 1374, 1375]
PLATEAU_TUFT = [(0, 0, 4697), (1, 0, 4698), (0, 1, 4718), (1, 1, 4719), (2, 1, 4720)]
PLATEAU_SINGLE = 4717
## nilüfer kalıpları (ana haritanın "Su ayrıntılar 3"ündeki gibi): 2x2 çiçekli, 1x2 yaprak
LILY_FLOWER = [(0, 0, 8742), (1, 0, 8743), (0, 1, 8749), (1, 1, 8750)]
LILY_LEAF = [(0, 0, 8725), (1, 0, 8726)]

THK = 4  ## plato duvarı kalınlığı (tepe)

## ADANIN ORTASINDA ANA HARİTANIN EVİ (kullanıcı 2026-11-29: "adanın ortasında ana haritadaki ev olsun, yaratıklar sudan yürüyerek gelsinler"):
## Harita.tmx "ev" grubunun kütük evi (Ana Ev.tsx) bu kutudan karo karo kopyalanır; açılış + kuşatma + babaanne (house_interior.gd) evi "ev/Ev"
## katmanından bulur. Kapı kutunun alt ortasında.
HOUSE_SRC = (115, 75, 126, 83)  ## Harita.tmx hücreleri (x0, y0, x1, y1 dahil)
HOUSE_LAYERS = ['Ev ayrıntı', 'Ev', 'ev kapı', 'Ev Çatı 1']
HOUSE_MARGIN = 4      ## evin çevresinde boş çimen (kıyıya / duvara / süse)
## HAMAM EVİ (2026-12-05, kullanıcı: "bu paketle hem dış ev hem iç ev yap... bu ev adadaki ev olacak"; tools/hamam_ev/gen_hamam_ev.py):
## bu adada ana haritanın kütük evi yerine craftpix Fantasy Bathhouse paketinin kiremit çatılı kütük evi (harita/Hamam ev/Exterrior_objects.png,
## 12 sütun). Çöl yarımadası + Sisli Bataklık load_house() ile ESKİ evi almaya devam eder. Bloklar: (katman, sayfa sütun c0..c1, satır r0..r1,
## evdeki sütun, satır). "Ev" = gövde + odunluk + kuyu (çarpışma tabanı, house_interior.gd evi bu katmanın en büyük kümesinden bulur),
## "ev kapı" = kapı hücreleri (sayfa 3..5, 5..7; gövdeden çıkarılır), "Ev Çatı 1" = çatı saçakları + baca (çarpışmasız).
HAMAM_FIRSTGID = 42000
HAMAM_COLS = 12
HAMAM_BLOCKS = [('Ev', 9, 11, 0, 4, 0, 3),          ## odunluk (sundurma, altında odun + kömür)
                ('Ev', 1, 7, 1, 7, 3, 1),           ## ev gövdesi: çatının ortası + duvar + pencereler
                ('Ev Çatı 1', 0, 0, 1, 6, 2, 1),    ## sol saçak
                ('Ev Çatı 1', 8, 8, 1, 6, 10, 1),   ## sağ saçak
                ('Ev Çatı 1', 6, 6, 0, 0, 8, 0),    ## baca
                ('Ev', 9, 11, 16, 18, 11, 5)]       ## kuyu
HAMAM_DOOR = (4, 5, 5, 7)  ## sayfa hücreleri (c0, c1, r0, r1): "Ev"den "ev kapı"ya (kapı x 60..84: sütun 3'te yalnız 4 px, "Ev"de kalır;
                           ## giriş = kapı sütunlarının soldaki ortası = sütun 4, kapının ekseni)
## Oyun alanı = ada kutusu + SEA_MARGIN hücre deniz: yaratıklar denizde doğup sudan yürüyerek gelir (oyuncu suya giremez - terrain_collision
## "denizden_gelir"), kutunun dışı görünmez engel.
SEA_MARGIN = 10
WATER_MASK_PATH = os.path.join(ROOT, 'assets', 'map', 'dort_kose_su_derinlik.png')
MASK_TEXEL = 2        ## dünya px / teksel (scripts/wade_fx.gd ile aynı)
MASK_DEPTH_PX = 40.0  ## kıyıdan bu kadar px açıkta derinlik tam (Kara Bataklık ile aynı)

rng = random.Random(SEED)

## ada planından sonra dolar (plan_island)
W = H = PX0 = PY0 = PW = PH = 0
SPAWN = (0, 0)


def cheb_dist(mask, maxd):
    """mask dışındaki (False) en yakın hücreye Chebyshev uzaklığı, maxd'de kırpılır"""
    d = np.where(mask, maxd, 0).astype(np.int32)
    cur = mask.copy()
    for k in range(1, maxd):
        nb = cur.copy()
        nb[1:, :] &= cur[:-1, :]
        nb[:-1, :] &= cur[1:, :]
        nb[:, 1:] &= cur[:, :-1]
        nb[:, :-1] &= cur[:, 1:]
        nb[1:, 1:] &= cur[:-1, :-1]
        nb[:-1, :-1] &= cur[1:, 1:]
        nb[1:, :-1] &= cur[:-1, 1:]
        nb[:-1, 1:] &= cur[1:, :-1]
        d[cur & ~nb] = np.minimum(d[cur & ~nb], k)
        cur = nb
    return d


def edge_mask(land):
    """8 komşusundan biri su olan kara hücresi = kıyı karosu"""
    pad = np.pad(land, 1, constant_values=False)
    allnb = np.ones_like(land)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            allnb &= pad[1 + dy:1 + dy + land.shape[0], 1 + dx:1 + dx + land.shape[1]]
    return land & ~allnb


def tidy(land, keep=None):
    """kıyı karosu çizilemeyen parçaları temizle: 1 hücrelik dil / su, çift çapraz su, dama tahtası"""
    Hh, Ww = land.shape
    for _ in range(60):
        changed = 0
        for y in range(1, Hh - 1):
            for x in range(1, Ww - 1):
                n, s_, w, e = land[y - 1, x], land[y + 1, x], land[y, x - 1], land[y, x + 1]
                if land[y, x] and ((not n and not s_) or (not w and not e)):
                    land[y, x] = False
                    changed += 1
                elif not land[y, x] and ((n and s_) or (w and e)):
                    land[y, x] = True
                    changed += 1
                elif land[y, x] and n and s_ and w and e:
                    wet = [(dx, dy) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)) if not land[y + dy, x + dx]]
                    if len(wet) >= 2:
                        for dx, dy in wet:
                            land[y + dy, x + dx] = True
                        changed += 1
                elif land[y, x]:
                    for dx, dy in ((1, 1), (-1, 1)):
                        if land[y + dy, x + dx] and not land[y + dy, x] and not land[y, x + dx]:
                            land[y + dy, x] = True
                            changed += 1
        if not changed:
            break
    return land


def components(mask):
    lab = np.zeros(mask.shape, np.int32)
    n = 0
    sizes = {}
    for y, x in zip(*np.nonzero(mask)):
        if lab[y, x]:
            continue
        n += 1
        st = [(y, x)]
        lab[y, x] = n
        c = 0
        while st:
            cy, cx = st.pop()
            c += 1
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = cy + dy, cx + dx
                if 0 <= yy < mask.shape[0] and 0 <= xx < mask.shape[1] and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    st.append((yy, xx))
        sizes[n] = c
    return lab, sizes


## ---------------------------------------------------------------- ada planı (asimetrik şekil + adacıklar)
def island_shape(scale, CW, CH):
    r = random.Random(SEED + 11)
    cx, cy = CW / 2.0, CH / 2.0
    ## düşük harmonikler (asimetri) + bir yarımada + bir koy (açı, genlik, genişlik)
    harm = [(k, amp * r.uniform(0.7, 1.0), r.uniform(0, math.tau)) for k, amp in ((1, 0.09), (2, 0.10), (3, 0.07), (4, 0.04), (5, 0.03), (7, 0.015))]
    bumps = [(r.uniform(0, math.tau), 0.26, 0.30), (r.uniform(0, math.tau), -0.17, 0.26), (r.uniform(0, math.tau), 0.12, 0.45)]
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    ry = scale
    rx = scale * ASPECT
    u, v = (xx - cx) / rx, (yy - cy) / ry
    th = np.arctan2(v, u)
    rad = 1.0 + sum(a * np.cos(k * th + ph) for k, a, ph in harm)
    for ang, amp, wid in bumps:
        d = np.angle(np.exp(1j * (th - ang)))
        rad = rad + amp * np.exp(-(d / wid) ** 2)
    ## kıyıya ince dalga (yüksek frekans, küçük)
    rad = rad + 0.025 * np.sin(11 * th + 1.3) + 0.02 * np.sin(17 * th + 0.4)
    return np.hypot(u, v) <= rad, rad, (cx, cy, rx, ry)


def plan_island():
    global W, H, PX0, PY0, PW, PH, SPAWN
    CW, CH = 220, 150
    lo, hi = 10.0, 40.0
    for _ in range(30):
        mid = (lo + hi) / 2
        land, _rad, _g = island_shape(mid, CW, CH)
        walk = int(land.sum() - edge_mask(land).sum())
        if walk < TARGET_LAND:
            lo = mid
        else:
            hi = mid
    land, rad, (cx, cy, rx, ry) = island_shape((lo + hi) / 2, CW, CH)
    land = tidy(land)
    lab, sizes = components(land)
    main_id = max(sizes, key=sizes.get)
    land = lab == main_id
    land = tidy(regularize_south(land))
    lab, sizes = components(land)
    land = lab == max(sizes, key=sizes.get)
    main = land.copy()
    ## adacıklar: adanın çevresinde 3-4 küçük ada, ana adadan en az 4 hücre deniz
    r = random.Random(SEED + 23)
    near = cheb_dist(~main, 6)  ## suyun ana adaya uzaklığı (karada 0)
    islets = []
    for _try in range(400):
        if len(islets) >= 4:
            break
        ang = r.uniform(0, math.tau)
        rr = r.uniform(2.2, 3.6)
        k = 1.0
        while True:
            px, py = cx + math.cos(ang) * rx * k, cy + math.sin(ang) * ry * k
            if not (0 <= int(px) < CW and 0 <= int(py) < CH) or not main[int(py), int(px)]:
                break
            k += 0.02
        dist_out = r.uniform(5.5, 9.0) + rr
        px += math.cos(ang) * dist_out * ASPECT * 0.8
        py += math.sin(ang) * dist_out * 0.8
        yy, xx = np.mgrid[0:CH, 0:CW]
        blob = np.hypot((xx - px) / (rr * 1.3), (yy - py) / rr) <= 1.0
        if not blob.any() or ((blob & (near < 5)) | (blob & main)).any():
            continue
        if any((blob & _dilate(b, 4)).any() for b in islets):
            continue
        islets.append(blob)
    for b in islets:
        land |= b
    land = tidy(land)
    lab, sizes = components(land)
    land = np.isin(lab, [k for k, s in sizes.items() if s >= 12])
    lab, sizes = components(land)
    main_id = max(sizes, key=sizes.get)
    main = lab == main_id
    ys, xs = np.nonzero(main)
    bx0, bx1, by0, by1 = xs.min(), xs.max(), ys.min(), ys.max()
    PW, PH = int(bx1 - bx0 + 1), int(by1 - by0 + 1)
    W, H = PW + 2 * RX, PH + 2 * RY
    PX0, PY0 = RX, RY
    out = np.zeros((H, W), bool)
    outm = np.zeros((H, W), bool)
    sy0, sx0 = by0 - RY, bx0 - RX
    for y in range(H):
        for x in range(W):
            yy_, xx_ = y + sy0, x + sx0
            if 0 <= yy_ < CH and 0 <= xx_ < CW:
                out[y, x] = land[yy_, xx_]
                outm[y, x] = main[yy_, xx_]
    out[0, :] = out[-1, :] = False
    out[:, 0] = out[:, -1] = False
    ## doğuş: ana adanın kıyıdan en uzak noktalarından ağırlık merkezine en yakın olanı
    dist = cheb_dist(outm, 30)
    my, mx = np.nonzero(outm)
    gcx, gcy = mx.mean(), my.mean()
    cand = [(abs(x - gcx) + abs(y - gcy), x, y) for y, x in zip(*np.nonzero(dist >= 8))]
    SPAWN = min(cand)[1:] if cand else (int(gcx), int(gcy))
    ## yaratıklar denizde doğup sudan yürüyerek gelsin: oyun alanı adanın çevresindeki SEA_MARGIN hücre denizi de kapsar (oyuncu suya giremez)
    PX0, PY0, PW, PH = PX0 - SEA_MARGIN, PY0 - SEA_MARGIN, PW + 2 * SEA_MARGIN, PH + 2 * SEA_MARGIN
    return out, outm, len(islets)


def south_profile(land):
    """sütun -> en alttaki kara satırı (yalnız kara olan sütunlar)"""
    b = {}
    for x in range(land.shape[1]):
        ys = np.nonzero(land[:, x])[0]
        if len(ys):
            b[x] = int(ys.max())
    return b


SOUTH_MIN_RUN = 4  ## güney kıyısında düz koşu en az bu kadar sütun (batık yamaç ana haritanın nehri gibi uzun düz parçalar ister)


def regularize_south(land):
    """GÜNEY KIYISI: yalnız zaten SIĞ eğimli kesimler (6 sütunda en çok 3 satır değişen, en az 6 sütun) düz koşulara oturtulur - profil 7 sütun
    ortalamayla yumuşatılır, SOUTH_MIN_RUN'dan kısa koşular komşuya katılır, koşular arası basamak 1 satır; uçlar asıl kıyıya bağlanır.
    Dik yan kıyılar ve kısa kesimler olduğu gibi kalır (ilk deneme hepsini düzleştirip kutu gibi 2-4 satırlık basamaklar veriyordu)."""
    b = south_profile(land)
    xs = sorted(b)
    n = len(xs)
    arr = np.array([b[x] for x in xs], np.float64)
    shallow = np.array([abs(arr[min(i + 3, n - 1)] - arr[max(i - 3, 0)]) <= 3 and land[:, xs[i]].sum() >= 8 for i in range(n)])
    sm = arr.astype(int).copy()
    i = 0
    while i < n:
        if not shallow[i]:
            i += 1
            continue
        j = i
        while j + 1 < n and shallow[j + 1] and xs[j + 1] == xs[j] + 1:
            j += 1
        if j - i + 1 >= 6:
            seg = arr[i:j + 1]
            k = 7
            pad = np.pad(seg, k // 2, mode='edge')
            s = np.round(np.convolve(pad, np.ones(k) / k, mode='valid')).astype(int)
            s[0], s[-1] = int(seg[0]), int(seg[-1])  ## uçlar asıl kıyıya bağlı
            for _ in range(40):
                runs, a = [], 0
                while a < len(s):
                    c = a
                    while c + 1 < len(s) and s[c + 1] == s[a]:
                        c += 1
                    runs.append((a, c))
                    a = c + 1
                short = [(a, c) for a, c in runs[1:-1] if c - a + 1 < SOUTH_MIN_RUN]
                if not short:
                    break
                a, c = short[0]
                nb = [v for v in (s[a - 1], s[c + 1])]
                s[a:c + 1] = min(nb, key=lambda v: abs(v - s[a]))
            ## basamak en çok 1 satır: büyük sıçrama varsa sıçramanın yarısında ara değer
            for a in range(1, len(s)):
                if abs(s[a] - s[a - 1]) > 1:
                    s[a] = s[a - 1] + (1 if s[a] > s[a - 1] else -1)
            sm[i:j + 1] = s
        i = j + 1
    out = land.copy()
    for idx, x in enumerate(xs):
        tgt, cur = int(sm[idx]), b[x]
        if tgt == cur or abs(tgt - cur) > 3:
            continue
        if tgt < cur:
            out[tgt + 1:cur + 1, x] = False
        elif tgt > cur:
            out[cur + 1:tgt + 1, x] = True
    return out


def _dilate(m, r):
    out = m.copy()
    for _ in range(r):
        nb = out.copy()
        nb[1:, :] |= out[:-1, :]
        nb[:-1, :] |= out[1:, :]
        nb[:, 1:] |= out[:, :-1]
        nb[:, :-1] |= out[:, 1:]
        out = nb
    return out


class Map:
    def __init__(self):
        self.g = {name: np.zeros((H, W), np.int64) for _, name in LAYERS}
        self.occ = np.zeros((H, W), bool)  ## şablon / plato dolu hücre (süsler üst üste binmesin)


def in_play(x, y):
    return PX0 <= x < PX0 + PW and PY0 <= y < PY0 + PH


## ---------------------------------------------------------------- ev (ana haritanın kütük evi)
HOUSE_BOX = None  ## (x0, y0, x1, y1) yerleştirilince


def load_house():
    """Harita.tmx "ev" grubundan HOUSE_LAYERS'ın HOUSE_SRC kutusundaki karoları: katman -> {(dx, dy): gid} (yalnız okur)"""
    root = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    x0, y0, x1, y1 = HOUSE_SRC
    out = {}
    for g in root.findall('group'):
        if g.get('name') != 'ev':
            continue
        for lay in g.findall('layer'):
            if lay.get('name') not in HOUSE_LAYERS:
                continue
            d = lay.find('data')
            cells = {}
            chunks = d.findall('chunk')
            parts = [(int(c.get('x')), int(c.get('y')), int(c.get('width')), c.text or '') for c in chunks] if chunks \
                else [(0, 0, int(lay.get('width')), d.text or '')]
            for cx, cy, cw, txt in parts:
                vals = [int(v) for v in txt.replace('\n', '').split(',') if v.strip()]
                for i, v in enumerate(vals):
                    x, y = cx + i % cw, cy + i // cw
                    if v and x0 <= x <= x1 and y0 <= y <= y1:
                        cells[(x - x0, y - y0)] = v
            out[lay.get('name')] = cells
    assert set(out) == set(HOUSE_LAYERS) and out['Ev'], ('ev katmanları bulunamadı', list(out))
    return out


def load_house_hamam():
    """HAMAM_BLOCKS'tan load_house() biçiminde katman -> {(dx, dy): gid}; boş karolar atlanır, kapı hücreleri "ev kapı"ya."""
    img = Image.open(os.path.join(HDIR, 'Hamam ev', 'Exterrior_objects.png')).convert('RGBA')
    out = {n: {} for n in HOUSE_LAYERS}
    dc0, dc1, dr0, dr1 = HAMAM_DOOR
    for layer, c0, c1, r0, r1, dx, dy in HAMAM_BLOCKS:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                if img.crop((c * T, r * T, c * T + T, r * T + T)).getbbox() is None:
                    continue
                name = 'ev kapı' if (layer == 'Ev' and dc0 <= c <= dc1 and dr0 <= r <= dr1) else layer
                out[name][(dx + c - c0, dy + r - r0)] = HAMAM_FIRSTGID + r * HAMAM_COLS + c
    assert out['Ev'] and out['ev kapı'], 'hamam evi boş'
    return out


def place_house(m, main):
    """Ev adanın ağırlık merkezine en yakın, çevresinde HOUSE_MARGIN hücre kıyı olmayan kara kalan yere; doğuş kapının 2 hücre güneyi."""
    global HOUSE_BOX, SPAWN
    ## Yer arama + doluluk (m.occ) + HOUSE_BOX ESKİ evin kutusuyla (HOUSE_SRC 12x9): adanın geri kalanının rastgele yerleşimi (ağaç, çalı,
    ## çiçek, süs) 2026-12-05 öncesiyle birebir aynı kalır. Hamam evi kapısı eski kapının sütununa, tabanı eski evin tabanına hizalanır
    ## (1'er sütun taşar - HOUSE_MARGIN içinde).
    old = load_house()
    house = load_house_hamam()
    hw, hh = HOUSE_SRC[2] - HOUSE_SRC[0] + 1, HOUSE_SRC[3] - HOUSE_SRC[1] + 1
    inner = cheb_dist(main, 2) >= 2  ## kıyı karosu değil, kıyıya bitişik değil
    my, mx = np.nonzero(main)
    gcx, gcy = mx.mean(), my.mean()
    best = None
    M = HOUSE_MARGIN
    for hy in range(M, H - hh - M):
        for hx in range(M, W - hw - M):
            if not inner[hy - M:hy + hh + M, hx - M:hx + hw + M].all():
                continue
            d = math.hypot(hx + hw / 2 - gcx, (hy + hh / 2 - gcy) * ASPECT)
            if best is None or d < best[0]:
                best = (d, hx, hy)
    assert best is not None, 'ev sığmadı'
    _, hx, hy = best
    HOUSE_BOX = (hx, hy, hx + hw - 1, hy + hh - 1)
    m.occ[hy - 2:hy + hh + 2, hx - 2:hx + hw + 2] = True
    door = sorted(old['ev kapı'])
    door_dx = int(round(sum(c[0] for c in door) / len(door)))
    SPAWN = (hx + door_dx, hy + hh + 1)
    ## ÖNCE ESKİ ev çizilir (süs serpiştirme ev karolarını engel sayar: rastgele sıra aynı kalsın); hamam evi en sonda swap_house() ile.
    ## Hamam evinin kapı sütunlarının soldaki ortası (house_interior.gd girişi) eski kapı ortasına, en alt satırı eski evin en altına.
    for name, cells in old.items():
        for (dx, dy), gid in cells.items():
            m.g[name][hy + dy, hx + dx] = gid
    global HAMAM_AT
    ndoor = sorted({x for x, _ in house['ev kapı']})
    ncells = [xy for c in house.values() for xy in c]
    HAMAM_AT = (hx + door_dx - ndoor[(len(ndoor) - 1) // 2], hy + hh - 1 - max(y for _, y in ncells))
    return HOUSE_BOX


HAMAM_AT = None
## evin yeni kutusuna taşan süs (çiçek / çalı / taş) silinir - nesne çok karoluysa komşu karoları da (aynı katmanda bitişik)
SWAP_CLEAR_LAYERS = ('Orman parçaları 3', 'Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar', 'Ağaç 0', 'Ev ayrıntı')


def swap_house(m):
    """Eski evin karolarını siler, hamam evini HAMAM_AT'a çizer; yeni ev hücrelerine değen süs nesneleri TÜMÜYLE silinir."""
    house = load_house_hamam()
    ox, oy = HAMAM_AT
    for name in HOUSE_LAYERS:
        m.g[name][:] = 0
    cover = set()
    for name, cells in house.items():
        for (dx, dy), gid in cells.items():
            cover.add((ox + dx, oy + dy))
    removed = 0
    for name in SWAP_CLEAR_LAYERS:
        g = m.g[name]
        hit = [(x, y) for x, y in cover if g[y, x]]
        stack = list(hit)
        seen = set()
        while stack:
            x, y = stack.pop()
            if (x, y) in seen or not (0 <= x < W and 0 <= y < H) or not g[y, x]:
                continue
            seen.add((x, y))
            stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        for x, y in seen:
            g[y, x] = 0
        removed += len(seen)
    for name, cells in house.items():
        for (dx, dy), gid in cells.items():
            m.g[name][oy + dy, ox + dx] = gid
    return removed


## ---------------------------------------------------------------- plato duvarları (4 adet, rastgele yer + biçim)
## Kullanıcı: "duvar engelleri de asimetrik olsun, rasgele yerlerde arkasına saklanabileceğimiz 4 duvar olmalı". Biçimler: L (4 yönden biri,
## kollar ayrı boyda), düz yatay, düz dikey; kalınlık 4 (plato tepesi kenar + dolgu + kenar ister). Kaya hücreleri hareketi ve mermiyi keser.
WALL_KINDS = ['L', 'L', 'yatay', 'dikey']
WALL_GAP = 9          ## duvarların sınır kutuları arası en az (hücre)
WALL_SPAWN_GAP = 9    ## doğuşa en az (hücre)


def wall_rects(kind, ax, ay, a, b, corner=None):
    """sol üst (ax, ay) + boylar -> tepe dikdörtgenleri (x0, y0, x1, y1 dahil)"""
    if kind == 'yatay':
        return [(ax, ay, ax + a - 1, ay + THK - 1)]
    if kind == 'dikey':
        return [(ax, ay, ax + THK - 1, ay + b - 1)]
    ## L: a = yatay kol, b = dikey kol; corner = dirseğin olduğu köşe (sol_ust / sag_ust / sol_alt / sag_alt), kutu (ax, ay, a, b)
    x1, y1 = ax + a - 1, ay + b - 1
    hy0 = ay if corner in ('sol_ust', 'sag_ust') else y1 - THK + 1
    vx0 = ax if corner in ('sol_ust', 'sol_alt') else x1 - THK + 1
    return [(ax, hy0, x1, hy0 + THK - 1), (vx0, ay, vx0 + THK - 1, y1)]


def place_walls(main):
    """4 duvar adanın rastgele yerlerine: tepe + 2 satır kaya + 2 hücre pay kıyıdan en az 3 hücre içeride, birbirinden WALL_GAP, doğuştan
    WALL_SPAWN_GAP uzak. Sığmazsa boylar küçültülerek yeniden denenir."""
    inner = cheb_dist(main, 6) >= 3
    r = random.Random(SEED + 41)
    kinds = WALL_KINDS[:]
    r.shuffle(kinds)
    sx, sy = SPAWN
    boxes = []
    out = {}
    for i, kind in enumerate(kinds):
        placed = None
        for attempt in range(4000):
            shrink = attempt // 1000  ## her 1000 denemede boylar biraz kısalır
            if kind == 'L':
                a, b = r.randint(8, 13) - shrink, r.randint(7, 11) - shrink
                corner = r.choice(['sol_ust', 'sag_ust', 'sol_alt', 'sag_alt'])
            elif kind == 'yatay':
                a, b, corner = r.randint(11, 16) - 2 * shrink, THK, None
            else:
                a, b, corner = THK, r.randint(9, 13) - 2 * shrink, None
            ax = r.randint(PX0, PX0 + PW - a)
            ay = r.randint(PY0, PY0 + PH - b)
            rects = wall_rects(kind, ax, ay, a, b, corner)
            ok = True
            for x0, y0, x1, y1 in rects:
                ys0, ys1, xs0, xs1 = y0 - 2, y1 + 2 + 2, x0 - 2, x1 + 2
                if ys0 < 0 or xs0 < 0 or ys1 >= H or xs1 >= W or not inner[ys0:ys1 + 1, xs0:xs1 + 1].all():
                    ok = False
                    break
            if not ok:
                continue
            bx0, by0, bx1, by1 = ax, ay, ax + a - 1, ay + b - 1 + 2  ## kaya 2 satır aşağı iner
            if max(bx0 - sx, sx - bx1, by0 - sy, sy - by1) < WALL_SPAWN_GAP:
                continue
            if any(max(bx0 - c1, c0 - bx1, by0 - d1, d0 - by1) < WALL_GAP for c0, d0, c1, d1 in boxes):
                continue
            if HOUSE_BOX is not None:
                c0, d0, c1, d1 = HOUSE_BOX
                if max(bx0 - c1, c0 - bx1, by0 - d1, d0 - by1) < HOUSE_MARGIN + 2:
                    continue
            placed = rects
            boxes.append((bx0, by0, bx1, by1))
            break
        assert placed is not None, ('duvar sığmadı', kind)
        out['duvar_%d_%s' % (i + 1, kind)] = placed
    return out


def rock_tile(r, x, y, fill):
    if not r(x, y + 1):
        return ROCK['WS'] if not r(x - 1, y) else ROCK['ES'] if not r(x + 1, y) else ROCK['S']
    if not r(x + 1, y):
        return ROCK['E']
    if not r(x - 1, y):
        return ROCK['W']
    if not r(x + 1, y + 1):
        return ROCK['iSE']
    if not r(x - 1, y + 1):
        return ROCK['iSW']
    return rng.choice(fill)


def build_plateaus(m, shapes):
    P = np.zeros((H, W), bool)
    for rects in shapes.values():
        for x0, y0, x1, y1 in rects:
            P[y0:y1 + 1, x0:x1 + 1] = True

    def p(x, y):
        return 0 <= x < W and 0 <= y < H and P[y, x]

    top = m.g['Orman parçaları 2']
    for y, x in zip(*np.nonzero(P)):
        n, s, w, e = p(x, y - 1), p(x, y + 1), p(x - 1, y), p(x + 1, y)
        if not n and not w:
            t = TOP['TL']
        elif not n and not e:
            t = TOP['TR']
        elif not s and not w:
            t = TOP['BL']
        elif not s and not e:
            t = TOP['BR']
        elif not n:
            t = rng.choice(TOP['T'])
        elif not s:
            t = rng.choice(TOP['B'])
        elif not w:
            t = TOP['L']
        elif not e:
            t = TOP['R']
        elif not p(x - 1, y - 1):
            t = TOP['iNW']
        elif not p(x + 1, y - 1):
            t = TOP['iNE']
        elif not p(x + 1, y + 1):
            t = TOP['iSE']
        elif not p(x - 1, y + 1):
            t = TOP['iSW']
        else:
            t = TOP['fill']
        top[y, x] = t
    R = np.zeros((H, W), bool)
    for y, x in zip(*np.nonzero(P)):
        if p(x, y - 1):
            R[y, x] = True
        if not p(x, y + 1):
            R[y + 1, x] = True
            R[y + 2, x] = True

    def r(x, y):
        return 0 <= x < W and 0 <= y < H and R[y, x]

    wall = m.g['Orman parçaları']
    for y, x in zip(*np.nonzero(R)):
        wall[y, x] = rock_tile(r, x, y, ROCK['fill'])
    m.P, m.R = P, R
    m.occ |= _dilate(P | R, 1)
    tufts = m.g['Orman parçaları 3']
    fill = top == TOP['fill']
    cand = list(zip(*np.nonzero(fill)))
    rng.shuffle(cand)
    for y, x in cand[:len(cand) // 6]:
        if rng.random() < 0.5 and all(fill[y + dy, x + dx] and tufts[y + dy, x + dx] == 0 for dx, dy, _ in PLATEAU_TUFT
                                      if 0 <= y + dy < H and 0 <= x + dx < W):
            for dx, dy, g in PLATEAU_TUFT:
                tufts[y + dy, x + dx] = g
        elif tufts[y, x] == 0:
            tufts[y, x] = PLATEAU_SINGLE


## ---------------------------------------------------------------- deniz + kıyı + batık yamaç
def build_island(m, land):
    m.land = land

    def l(x, y):
        return 0 <= x < W and 0 <= y < H and land[y, x]

    coast, water, grass = m.g['Su ayrıntılar 2'], m.g['Su'], m.g['Zemin Çimen']
    m.coast = np.zeros((H, W), bool)
    south = []
    for y in range(H):
        for x in range(W):
            if not land[y, x]:
                water[y, x] = WATER
                continue
            n, s_, w, e = l(x, y - 1), l(x, y + 1), l(x - 1, y), l(x + 1, y)
            t = None
            if not n and not w:
                t = 'TL'
            elif not n and not e:
                t = 'TR'
            elif not s_ and not w:
                t = 'BL'
            elif not s_ and not e:
                t = 'BR'
            elif not n:
                t = 'T'
            elif not s_:
                t = 'B'
            elif not w:
                t = 'L'
            elif not e:
                t = 'R'
            elif not l(x + 1, y + 1):
                t = 'iSE'
            elif not l(x - 1, y + 1):
                t = 'iSW'
            elif not l(x + 1, y - 1):
                t = 'iNE'
            elif not l(x - 1, y - 1):
                t = 'iNW'
            if t is None:
                grass[y, x] = GRASS
                continue
            g = COAST[t]
            coast[y, x] = rng.choice(g) if isinstance(g, list) else g
            water[y, x] = WATER  ## kıyı karosunun saydam kısmında su görünür
            m.coast[y, x] = True
            if not s_:
                south.append((x, y))
    ## BATIK KAYA YAMACI (ana haritanın nehir kıyısı gibi, kullanıcı ilk sürümde "çok fazla bozunma, eksik parçalar" dedi): her kara parçasının
    ## ALT profili (sütunun en alttaki kıyı hücresi) boyunca, KIYI SATIRINDAN başlayıp SUB_DEPTH satır aşağı KESİNTİSİZ bant. Yalnız sığ eğimli
    ## kesimlerde (komşu sütun farkı <= 1, en az 5 sütun; adacıkta 3): dik yan kıyıda çapraz basamaklar kopuk parçalar veriyordu.
    ## 2. düzeltme (kullanıcı yine "hala bozunmalar var eksiklikler var"): yalnız düz kesimlere konan bant çapraz kıyılarda boşluk bırakıyordu ->
    ## şimdi adanın HER güneye bakan kıyı hücresinin altına (kara aşağı uzatılmış gibi) kıyı satırı + SUB_DEPTH satır; komşu sütunlar basamakta
    ## üst üste biner -> çapraz kıyıda kesintisiz merdiven bant. Sonra tek hücrelik dişler / delikler kapatılır (rock_tile iki yanı açık parça bilmez).
    sub = np.zeros((H, W), bool)
    for y in range(H - 1):
        for x in range(W):
            if land[y, x] and not land[y + 1, x]:
                for yy in range(y, min(H, y + 1 + SUB_DEPTH)):
                    if yy == y or not land[yy, x]:
                        sub[yy, x] = True
    for _ in range(4):
        ch = False
        for y in range(1, H - 1):
            for x in range(1, W - 1):
                if not sub[y, x] and not land[y, x] and sub[y, x - 1] and sub[y, x + 1] and (sub[y - 1, x] or land[y - 1, x]):
                    sub[y, x] = True  ## yatay delik
                    ch = True
                elif sub[y, x] and not sub[y, x - 1] and not sub[y, x + 1] and not land[y, x]:
                    ## iki yanı açık tek sütunluk suda parça: yanındaki karaya bitişik tarafa genişlet (yoksa sil)
                    if land[y - 1, x - 1] or sub[y - 1, x - 1]:
                        sub[y, x - 1] = True
                    elif land[y - 1, x + 1] or sub[y - 1, x + 1]:
                        sub[y, x + 1] = True
                    else:
                        sub[y, x] = False
                    ch = True
        if not ch:
            break

    def r(x, y):
        return 0 <= x < W and 0 <= y < H and sub[y, x]

    under = m.g['Su altı']
    for y, x in zip(*np.nonzero(sub)):
        under[y, x] = rock_tile(r, x, y, SUB_FILL)
    m.sub = sub
    return len(south), int(sub.sum())




def place_lilies(m):
    water = ~m.land
    far = cheb_dist(water, 8)  ## suyun karaya uzaklığı
    n = 0
    tries = list(zip(*np.nonzero((far >= 2) & (far <= 6))))
    rng.shuffle(tries)
    lay = m.g['Su ayrıntılar 3']
    want = {'cicek': 10, 'yaprak': 16}
    for y, x in tries:
        kind = 'cicek' if want['cicek'] > 0 and rng.random() < 0.45 else 'yaprak'
        if want[kind] <= 0:
            kind = 'yaprak' if kind == 'cicek' else 'cicek'
            if want[kind] <= 0:
                break
        pat = LILY_FLOWER if kind == 'cicek' else LILY_LEAF
        cells = [(x + dx, y + dy, g) for dx, dy, g in pat]
        if any(not (0 <= cx < W and 0 <= cy < H) or far[cy, cx] < 2 or lay[max(0, cy - 2):cy + 3, max(0, cx - 2):cx + 3].any()
               for cx, cy, _ in cells):
            continue
        for cx, cy, g in cells:
            lay[cy, cx] = g
        want[kind] -= 1
        n += 1
    return n


## ---------------------------------------------------------------- kıyı süsleri (ağaç / çalı / kaya şablonları)
def load_stamps():
    full = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    root = ET.Element('map')
    for e in full.findall('tileset'):
        if e.get('source') in STAMP_SETS:
            root.append(e)
    lib = Lib(tmxlib.Tilesets(root))
    TREES, SHRUBS, _sd, _mush, _st, ROCKS = ring_stamps.build(lib)
    return TREES['lush_big'] + TREES['lush_mid'] + TREES['dark_pine'], SHRUBS, ROCKS


def stamp_cells(st, cx, by):
    base_row = (st['basepx'] - 1) // T
    x0, y0 = cx - st['w'] // 2, by - base_row
    return [(x0 + i, y0 + j, g) for (i, j, g) in st['tiles']]


def place_decor(m, main):
    trees, shrubs, rocks = load_stamps()
    grass_cell = m.land & ~m.coast & ~getattr(m, 'dirt_zone', np.zeros((H, W), bool))
    shore = cheb_dist(m.land, 8)  ## karada kıyıya uzaklık
    sx, sy = SPAWN
    counts = {'agac': 0, 'cali': 0, 'kaya': 0, 'adacik': 0}

    def try_put(st, cx, by, layer, need_dist=(2, 7), islet=False):
        if not (0 <= by - 1 and by < H and 0 <= cx < W):
            return False
        if not (grass_cell[by, cx] and grass_cell[by - 1, cx]):
            return False
        if not islet and not (need_dist[0] <= shore[by, cx] <= need_dist[1]):
            return False
        if not islet and math.hypot(cx - sx, (by - sy) * ASPECT) < 14:
            return False
        cells = stamp_cells(st, cx, by)
        if any(not (0 <= x < W and 0 <= y < H) or m.occ[y, x] for x, y, _ in cells):
            return False
        g = m.g[layer]
        for x, y, gid in cells:
            g[y, x] = gid
        for x, y, _ in cells:
            m.occ[y, x] = True
        return True

    cand = list(zip(*np.nonzero(grass_cell & main & (shore >= 2) & (shore <= 6))))
    rng.shuffle(cand)
    for y, x in cand:
        if counts['agac'] < 9 and try_put(rng.choice(trees), x, y, 'Ağaç 0'):
            counts['agac'] += 1
        elif counts['cali'] < 16 and try_put(rng.choice(shrubs), x, y, 'Animasyonsuz çalılar', (2, 4)):
            counts['cali'] += 1
        elif counts['kaya'] < 7 and try_put(rng.choice(rocks), x, y, 'Animasyonsuz çalılar', (2, 3)):
            counts['kaya'] += 1
    ## adacıklar: her birine bir ağaç (sığmazsa çalı)
    lab, sizes = components(m.land & ~main)
    for k in sizes:
        cells = list(zip(*np.nonzero((lab == k) & grass_cell)))
        rng.shuffle(cells)
        done = False
        for pool, layer in ((trees, 'Ağaç 0'), (shrubs, 'Animasyonsuz çalılar')):
            for y, x in cells:
                if try_put(rng.choice(pool), x, y, layer, islet=True):
                    done = True
                    break
            if done:
                break
        counts['adacik'] += int(done)
    return counts


## ---------------------------------------------------------------- zemin + süs
def build_ground(m):
    m.g['Zemin Toprak'][:, :] = DIRT
    flowers, sprouts = m.g['Çiçekler 1'], m.g['Çalılar']
    grass_cell = m.land & ~m.coast
    sx, sy = SPAWN
    for y in range(H):
        for x in range(W):
            if not grass_cell[y, x] or m.occ[max(0, y - 1):y + 2, max(0, x - 1):x + 2].any():
                continue
            if abs(x - sx) <= 2 and abs(y - sy) <= 2:
                continue
            r = rng.random()
            if r < 0.01:  ## madde 824: kullanıcı "detayları %50 azalt" (önce 0.02 / 0.05)
                flowers[y, x] = rng.choice(FLOWERS)
            elif r < 0.025:
                sprouts[y, x] = rng.choice(SPROUTS) | (0x80000000 if rng.random() < 0.5 else 0)


def build_walls(m, main):
    """oyun alanı dışı + ADACIKLARIN karası görünmez engel (341): açık hava haritasında doğuş yalnız engel / suya bakar (ulaşılabilirlik
    denetimi zindan haritalarında) -> adacıktan yaratık doğuyordu (kullanıcı: "adanın dışına yerleştirdiğin yerlerden de düşmanlar doğuyor")"""
    wall = m.g['Orman parçaları']
    islet = m.land & ~main
    for y in range(H):
        for x in range(W):
            if (not in_play(x, y) or islet[y, x]) and wall[y, x] == 0:
                wall[y, x] = WALL_INVIS


## ---------------------------------------------------------------- toprak alanları (madde 824)
## Kullanıcı 2026-11-30 (örnek görsel: koyu çimende kenarı düzensiz toprak öbekleri): "adada sadece çimen olmasın bazı kısımları toprak da
## olsun". Zemin Çimen'den delik açılır (altta Zemin Toprak = DIRT görünür), deliğin çevresindeki çimen karoları ana haritanın çimen->toprak
## kenar karoları (plato tepesiyle AYNI set, TOP; Harita.tmx'ten komşuluk sayımıyla doğrulandı). Kıyıdan / platodan / evden / doğuştan uzak.
## Kenar karosu çizemeyeceği biçimler (tek hücre dil, karşılıklı iki eksik, kenara değmeyen çapraz eksik) toprağa katılarak temizlenir.
## Ayrı rastgele kaynak (SEED + 71). Süsler toprağa ve kenar karolarına konmaz (m.occ).
DIRT_PATCHES = 6          ## hedef öbek sayısı
DIRT_GAP = 5              ## öbekler arası en az hücre


def _dilate8(m):
    """8 komşulu tek adım genişletme (_dilate yalnız 4 komşulu: çapraz komşu kenar karosu almıyordu - madde 826)"""
    out = _dilate(m, 1)
    out[1:, 1:] |= m[:-1, :-1]
    out[1:, :-1] |= m[:-1, 1:]
    out[:-1, 1:] |= m[1:, :-1]
    out[:-1, :-1] |= m[1:, 1:]
    return out


def _grass_cfg_ok(g, x, y):
    def q(dx, dy):
        xx, yy = x + dx, y + dy
        return not (0 <= xx < W and 0 <= yy < H) or g[yy, xx]
    n, s_, w, e = q(0, -1), q(0, 1), q(-1, 0), q(1, 0)
    if (not n and not s_) or (not w and not e):
        return False
    miss_d = [(dx, dy) for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)) if not q(dx, dy)]
    loose = [(dx, dy) for dx, dy in miss_d if q(dx, 0) and q(0, dy)]  ## yanındaki kenara değmeyen çapraz eksik
    if n and s_ and w and e:
        return len(loose) <= 1
    return not loose


def carve_dirt(m):
    r = random.Random(SEED + 71)
    shore = cheb_dist(m.land, 8)
    allowed = m.land & ~m.coast & (shore >= 4) & ~_dilate(m.P | m.R, 2)
    if HOUSE_BOX is not None:
        c0, d0, c1, d1 = HOUSE_BOX
        allowed[max(0, d0 - 3):d1 + 5, max(0, c0 - 3):c1 + 4] = False
    sx, sy = SPAWN
    allowed[max(0, sy - 4):sy + 5, max(0, sx - 4):sx + 5] = False
    inner = allowed & ~_dilate(~allowed, 1)  ## kenar karosu halkası da izinli alanda kalsın
    dirt = np.zeros((H, W), bool)
    cand = list(zip(*np.nonzero(inner)))
    r.shuffle(cand)
    made = 0
    yy, xx = np.mgrid[0:H, 0:W]
    for cy, cx in cand:
        if made >= DIRT_PATCHES:
            break
        if _dilate(dirt, DIRT_GAP)[cy, cx]:
            continue
        blob = np.zeros((H, W), bool)
        for _ in range(r.randint(2, 3)):
            ox, oy = cx + r.uniform(-2.5, 2.5), cy + r.uniform(-1.5, 1.5)
            rx, ry = r.uniform(1.6, 3.6), r.uniform(1.2, 2.6)
            blob |= ((xx - ox) / rx) ** 2 + ((yy - oy) / ry) ** 2 <= 1.0
        new = dirt | blob
        for _ in range(12):  ## kenar karosunun çizemediği çimen biçimlerini toprağa kat
            g = ~new
            ring = _dilate8(new) & g
            bad = [(y, x) for y, x in zip(*np.nonzero(ring)) if not _grass_cfg_ok(g, x, y)]
            if not bad:
                break
            for y, x in bad:
                new[y, x] = True
        if (new & ~inner).any() or (new.sum() - dirt.sum()) < 8:
            continue
        dirt = new
        made += 1
    grass = m.g['Zemin Çimen']
    g = ~dirt

    def p(x, y):
        return not (0 <= x < W and 0 <= y < H) or g[y, x]

    ## HATA (kullanıcı 2026-11-30: "kenarları yanlış yapmışsın çimenlerle toprağı ayıran kısımların"): halka 4 komşuluydu -> toprağa yalnız
    ## ÇAPRAZ değen çimen hücresi iç köşe karosu (137/138/156/157) almıyor, düz 135 kalıp köşede kare blok bırakıyordu. Artık 8 komşulu.
    ring = _dilate8(dirt) & ~dirt
    for y, x in zip(*np.nonzero(dirt)):
        grass[y, x] = 0
    for y, x in zip(*np.nonzero(ring)):
        n, s_, w, e = p(x, y - 1), p(x, y + 1), p(x - 1, y), p(x + 1, y)
        if not n and not w:
            t = TOP['TL']
        elif not n and not e:
            t = TOP['TR']
        elif not s_ and not w:
            t = TOP['BL']
        elif not s_ and not e:
            t = TOP['BR']
        elif not n:
            t = r.choice(TOP['T'])
        elif not s_:
            t = r.choice(TOP['B'])
        elif not w:
            t = TOP['L']
        elif not e:
            t = TOP['R']
        elif not p(x - 1, y - 1):
            t = TOP['iNW']
        elif not p(x + 1, y - 1):
            t = TOP['iNE']
        elif not p(x + 1, y + 1):
            t = TOP['iSE']
        else:
            t = TOP['iSW']
        grass[y, x] = t
    m.dirt = dirt
    m.dirt_zone = dirt | ring
    m.occ |= dirt | ring
    return {'obek': made, 'hucre': int(dirt.sum())}


## ---------------------------------------------------------------- süs serpiştirme (madde 821)
## Kullanıcı 2026-11-29 (madde 820 prototip S3 seçildi): "çim assetlerini çalıları v.s de kullan haritada sadece shader yapmak zorunda
## değilsin". Haritanın KENDİ karolarından küçük parçalar (sus_damgalar.json; tools/proto_20261129/ada_sus/damga_bul.py buldu):
## yaprak/ot filizi (spots_lianas -> "Orman parçaları 3"), aynı türden 2-4'lü çiçek kümeleri (Flowers -> "Çiçekler 1"), kenara yakın küçük
## yeşil çalı + çakıl taşı (Objects -> "Animasyonsuz çalılar"; terrain_collision kuralıyla hepsi engel DEĞİL: yeşil / küçük). Düz çimen
## karosuna, engelden (kıyı, uçurum, ev, ağaç, mevcut süs) uzak değil ama üstünde değil; kenara yakın daha sık. Ayrı rastgele kaynak
## (SEED + 61): önceki adımların çıktısı değişmez. Yoğunluk = prototip "dolu".
SUS_DAMGA_PATH = os.path.join(HERE, 'sus_damgalar.json')
SUS_FIRSTGID = {'Flowers.tsx': 9604, 'spots_lianas.tsx': 4055, 'Objects.tsx': 7655}
## filiz taban, filiz kenar, çiçek kümesi, çalı (kenar), taş taban, taş kenar. Madde 824: kullanıcı "haritada çok fazla şey var detayları %50
## azalt" -> hepsi yarıya (önce 0.10, 0.25, 0.02, 0.04, 0.008, 0.02).
SUS_YOGUNLUK = (0.05, 0.125, 0.01, 0.02, 0.004, 0.01)
SUS_ENGEL_LAYERS = ('Su ayrıntılar 2', 'Su ayrıntılar 3', 'Orman parçaları 3', 'Ev ayrıntı', 'Ev', 'ev kapı', 'Ev Çatı 1', 'Çiçekler 1',
                    'Çalılar', 'Animasyonsuz çalılar', 'Ağaç 0')


def place_sus(m):
    import json
    dm = json.load(open(SUS_DAMGA_PATH, encoding='utf-8'))
    r = random.Random(SEED + 61)
    top = m.g['Orman parçaları 2']
    engel = np.zeros((H, W), bool)
    for name in SUS_ENGEL_LAYERS:
        engel |= m.g[name] != 0
    engel |= (m.g['Zemin Çimen'] == 0) & (top == 0)
    engel |= (m.g['Orman parçaları'] != 0) & (top == 0)
    flat = np.where(top != 0, top == GRASS, m.g['Zemin Çimen'] == GRASS)
    R = 4
    ey, ex = np.nonzero(engel)
    near = np.full((H, W), 99.0)
    for dy in range(-R, R + 1):
        for dx in range(-R, R + 1):
            d = math.hypot(dx, dy)
            sh = np.zeros((H, W), bool)
            sh[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)] = engel[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)]
            near[sh] = np.minimum(near[sh], d)
    kenar = np.clip(1.0 - near / R, 0.0, 1.0)
    uygun = flat & ~engel
    sx, sy = SPAWN
    uygun[max(0, sy - 2):sy + 3, max(0, sx - 2):sx + 3] = False
    dolu = np.zeros((H, W), bool)

    def yer(d, x, y, halka):
        for yy in range(-halka, d['h'] + halka):
            for xx in range(-halka, d['w'] + halka):
                cx, cy = x + xx, y + yy
                ic = 0 <= xx < d['w'] and 0 <= yy < d['h']
                if not (0 <= cx < W and 0 <= cy < H):
                    if ic:
                        return False
                    continue
                if dolu[cy, cx] or (ic and not uygun[cy, cx]):
                    return False
        return True

    def koy(d, x, y, layer):
        fg = SUS_FIRSTGID[d['tsx']]
        for yy in range(d['h']):
            for xx in range(d['w']):
                m.g[layer][y + yy, x + xx] = fg + (d['y'] + yy) * d['cols'] + d['x'] + xx
                dolu[y + yy, x + xx] = True

    y0 = SUS_YOGUNLUK
    hucre = [(int(x), int(y)) for y, x in zip(*np.nonzero(uygun))]
    n = {'filiz': 0, 'cicek': 0, 'cali': 0, 'tas': 0}
    for x, y in hucre:  ## çalı + taş önce (1 karo boşluk halkası)
        k = kenar[y, x]
        if k > 0.4 and r.random() < y0[3] * k:
            d = r.choice(dm['cali'])
            if yer(d, x, y, 1):
                koy(d, x, y, 'Animasyonsuz çalılar')
                n['cali'] += 1
                continue
        if r.random() < y0[4] + y0[5] * k:
            d = r.choice(dm['tas'])
            if yer(d, x, y, 1):
                koy(d, x, y, 'Animasyonsuz çalılar')
                n['tas'] += 1
    for x, y in hucre:  ## çiçek kümeleri: aynı türden 2-4, merkez çevresinde
        if r.random() >= y0[2]:
            continue
        d = r.choice(dm['cicek'])
        for _ in range(r.randint(2, 4)):
            ax, ay = x + r.randint(-2, 2), y + r.randint(-1, 1)
            if yer(d, ax, ay, 0):
                koy(d, ax, ay, 'Çiçekler 1')
                n['cicek'] += 1
    for x, y in hucre:  ## yaprak / ot filizi: kenara yakın sık
        if r.random() < y0[0] + y0[1] * kenar[y, x]:
            d = r.choice(dm['filiz'])
            if yer(d, x, y, 0):
                koy(d, x, y, 'Orman parçaları 3')
                n['filiz'] += 1
    return n


## ---------------------------------------------------------------- yazma / önizleme
## RIHTIM + SANDAL (madde 867, kullanıcı 2026-12-01: "işaretlediğim kısma doğru küçük bir rıhtım yapıp bir sal ekle", işaret = kuzeydoğu kıyısı).
## Görsel: arşivdeki "yalı" paketinin iskele tahtaları (Exterior_tiles.png -> "Yalı iskele.tsx"), kazık dipleri (piles.png -> "Yalı kazık.tsx") ve
## sallanan küçük sandalı (Small_boat_v1_1.png -> "Yalı sandal.tsx"; pakette sal yok); dizilim paketin örnek haritası Fishing_dock.tmx'ten.
## Güverte "Köprü/Köprü alt" (ana haritanın köprüsü gibi: terrain_collision altındaki suyu açar = üstünde yürünür, depth_occluders/bridge_deck uçtan
## çıkanı güvertede tutar, yanlardan inmeyi engeller), direkler "Köprü/Köprü üst". Kazık dipleri + sandal suyun içinde "Su/Su ayrıntılar 3"te
## (güvertenin altında çizilir, su rengi ayarı - madde 833 - mavi gölgelerine de uygulanır). Konum elle (harita tohumla sabit); kıyı değişirse
## place_dock denetimi durdurur. Kıyı ucu x0 = kara başladığı sütun: güverte dikdörtgeninin kuzey/güney komşuları su (yandan "altına" girilmesin).
DOCK_X0, DOCK_X1, DOCK_Y0 = 117, 123, 30   ## güverte x0..x1 (dahil), 4 satır DOCK_Y0..+3
DOCK_FRONT_POSTS = (118, 122)               ## ön direk sütunları (araları sandala boş)
DOCK_BACK_POSTS = (118, 120, 122)           ## arka direkler (güvertenin kuzey kenarında)
BOAT_X = 119                                ## sandal 3x6 karo, burnu güvertenin son satırının altında
IS, KZ, SD, YK = 40000, 40400, 40500, 40800  ## firstgid'ler (TILESETS)
## KARA UCU (kullanıcı 2026-12-01: "çok keskin başlıyor kenarları düzgün yapmamışsın"): tahtalar DOCK_LAND sütun karaya uzanır, çerçeveli uçla
## biter. Bu kısım "Su/Su ayrıntılar 3"te (köprü katmanı DEĞİL: köprü dikdörtgeni karaya taşarsa güneydeki karadan yandan girilir).
DOCK_LAND = 2
## güverte süsleri ("Köprü üst", direklerle çakışmayan hücreler; arka kenarda: üstünden yürüyen oyuncu önde çizilir): (x, y üst, [karo kimlikleri yukarıdan aşağı])
DOCK_PROPS = [(119, 30, [299, 314]),   ## fıçı
              (121, 31, [329]),        ## çuval
              (123, 30, [299, 314])]   ## fıçı (uçta)
DOCK_CELLS = []                             ## güverte hücreleri (su maskesi bunları kara sayar)


def place_dock(m):
    x0, x1, y0 = DOCK_X0, DOCK_X1, DOCK_Y0
    y1 = y0 + 3
    ## denetim: batı ucu karaya değer, güverte dikdörtgeninin (direk satırı dahil) kuzey/güney komşuları ve sandal alanı denizde
    xl = x0 - DOCK_LAND
    assert all(m.land[y, x] and not any(m.g[n][y, x] for n in ('Orman parçaları', 'Orman parçaları 2', 'Ev', 'Ağaç 0'))
               for y in range(y0, y1 + 1) for x in range(xl, x0)), 'rıhtım: kara ucu karada / boş değil'
    for x in range(x0 + 1, x1 + 1):
        for y in (y0 - 2, y0 - 1, y1 + 1):
            assert not m.land[y, x], 'rıhtım: (%d,%d) kara - güverte yanları su olmalı' % (x, y)
    for y in range(y1 + 1, y1 + 6):
        for x in range(BOAT_X, BOAT_X + 3):
            assert not m.land[y, x], 'sandal: (%d,%d) kara' % (x, y)
    ## yerleşimin altındaki süsleri temizle (nilüfer kalıbının tamamı; çiçek / çalı / filiz güvertenin üstünde çizilirdi)
    foot = np.zeros((H, W), bool)
    foot[y0 - 1:y1 + 6, xl:x1 + 1] = True
    lily = m.g['Su ayrıntılar 3'] != 0
    hit = foot & lily
    while hit.any():
        grow = hit.copy()
        grow[1:, :] |= hit[:-1, :]
        grow[:-1, :] |= hit[1:, :]
        grow[:, 1:] |= hit[:, :-1]
        grow[:, :-1] |= hit[:, 1:]
        grow &= lily
        if (grow == hit).all():
            break
        hit = grow
    m.g['Su ayrıntılar 3'][hit] = 0
    for name in ('Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar', 'Ağaç 0', 'Orman parçaları 3'):
        assert name != 'Ağaç 0' or not m.g[name][foot].any(), 'rıhtım: ağacın üstüne düşüyor'
        m.g[name][foot] = 0
    ## güverte: üst kenar / iki tahta sırası / alt kenar (tahtalar 7'li döngü); iki uçta çerçeveli kapak. Kara ucu (xl..x0-1) zemin üstünde
    ## "Su ayrıntılar 3"te (bkz. DOCK_LAND), denizdeki kısım "Köprü alt".
    for x in range(xl, x1 + 1):
        i = (x - xl) % 7
        if x == x1:
            col = (13, 27, 27, 41)
        elif x == xl:
            col = (11, 25, 25, 39)
        else:
            col = (0 + i, 14 + i, 28 + i, 42 + i)
        for k, t in enumerate(col):
            if x < x0:
                m.g['Su ayrıntılar 3'][y0 + k, x] = IS + t
            else:
                m.g['Köprü alt'][y0 + k, x] = IS + t
                DOCK_CELLS.append((x, y0 + k))
    ## direkler: arka (güvertenin kuzeyinde, üst kenarı örter), ön (alt iki satırda) + suda kazık dipleri
    for x in DOCK_BACK_POSTS:
        m.g['Köprü üst'][y0 - 1, x] = IS + 135
        m.g['Köprü üst'][y0, x] = IS + 149
    for x in DOCK_FRONT_POSTS:
        m.g['Köprü üst'][y1 - 1, x] = IS + 130
        m.g['Köprü üst'][y1, x] = IS + 144
        m.g['Su ayrıntılar 3'][y1, x] = KZ + 0
        m.g['Su ayrıntılar 3'][y1 + 1, x] = KZ + 3
    ## sandal: 3x6 karo, ilk satırı (halat ucu) güvertenin son satırının altında
    for r in range(6):
        for c in range(3):
            m.g['Su ayrıntılar 3'][y1 + r, BOAT_X + c] = SD + r * 36 + c
    ## kara ucunun ALTI da toprak (kullanıcı 2026-12-01 "bu bozunmayı düzelt"): çerçeveli uç karosunun solunda 5 px, üstte 3 px, altta 5 px saydam
    ## pay var (paket suya göre çizilmiş); altında çimen / kenar tutamı / kıyı karosu kalınca köşede yeşil kare + dişli şerit görünüyordu.
    under = np.zeros((H, W), bool)
    ## Yalnız ORTA iki satır toprak (patikanın devamı); üst / alt satır çimen kalır -> uç karosunun üst payında düz çimen, alt payında toprak
    ## kenarının tutamları, sol payında patikanın kenarı. Bu yüzden DOCK_Y0 = 30: 29'da kara ucunun üstü çapraz kıyı karosuydu (düz alt kenarı
    ## toprağa yeşil kare olarak dayanıyordu, toprak olunca da suya dayanan düz toprak çizgisi).
    under[y0 + 1:y1, xl:x0] = True
    m.g['Su ayrıntılar 2'][under] = 0
    m.g['Su'][under] = 0
    carve_dock_path(m, xl, y0 + 1, under)
    ## güverte süsleri (direk hücreleriyle çakışmaz)
    for x, y, ids in DOCK_PROPS:
        for r, t in enumerate(ids):
            assert m.g['Köprü üst'][y + r, x] == 0 and x0 <= x <= x1, 'rıhtım süsü direkle çakışıyor: (%d,%d)' % (x, y + r)
            m.g['Köprü üst'][y + r, x] = YK + t
    return {'guverte': len(DOCK_CELLS), 'nilufer_silinen': int(hit.sum())}


## RIHTIM PATİKASI (kullanıcı 2026-12-01 "biraz daha detay lazım"): rıhtımın kara ucundan batıdaki toprak öbeğine (carve_dirt) 2 hücre genişliğinde
## yürünmüş toprak yol; kenarları carve_dirt'ün çimen->toprak kenar karoları (TOP). Yalnız yolun çevresi yeniden boyanır (öbeklerin geri kalanı aynen).
def carve_dock_path(m, x_end, y_top, under):
    r = random.Random(SEED + 91)
    dirt = m.dirt.copy() if hasattr(m, 'dirt') else np.zeros((H, W), bool)
    xs = [x for x in range(x_end - 1, x_end - 14, -1)]
    path = under.copy()
    for x in xs:  ## en yakın toprağa varınca dur
        if dirt[y_top, x] or dirt[y_top + 1, x]:
            break
        path[y_top:y_top + 2, x] = True
    new = dirt | path
    for _ in range(12):  ## kenar karosunun çizemediği çimen biçimlerini toprağa kat (carve_dirt ile aynı)
        g = ~new
        ring = _dilate8(new) & g
        bad = [(y, x) for y, x in zip(*np.nonzero(ring & _dilate8(_dilate8(path)))) if not _grass_cfg_ok(g, x, y)]
        if not bad:
            break
        for y, x in bad:
            new[y, x] = True
    added = new & ~dirt
    zone = _dilate8(_dilate8(added))
    grass = m.g['Zemin Çimen']
    g = ~new

    def p(x, y):
        return not (0 <= x < W and 0 <= y < H) or g[y, x]

    ring = _dilate8(new) & ~new & zone
    for y, x in zip(*np.nonzero(added)):
        grass[y, x] = 0
    for y, x in zip(*np.nonzero(ring)):
        if grass[y, x] == 0:
            continue  ## kıyı / boş hücre: çimen karosu yok
        n, s_, w, e = p(x, y - 1), p(x, y + 1), p(x - 1, y), p(x + 1, y)
        if not n and not w:
            t = TOP['TL']
        elif not n and not e:
            t = TOP['TR']
        elif not s_ and not w:
            t = TOP['BL']
        elif not s_ and not e:
            t = TOP['BR']
        elif not n:
            t = r.choice(TOP['T'])
        elif not s_:
            t = r.choice(TOP['B'])
        elif not w:
            t = TOP['L']
        elif not e:
            t = TOP['R']
        elif not p(x - 1, y - 1):
            t = TOP['iNW']
        elif not p(x + 1, y - 1):
            t = TOP['iNE']
        elif not p(x + 1, y + 1):
            t = TOP['iSE']
        elif not p(x - 1, y + 1):
            t = TOP['iSW']
        else:
            t = GRASS
        grass[y, x] = t
    clear = added | ring
    for name in ('Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar', 'Orman parçaları 3'):
        m.g[name][clear] = 0
    m.dirt = new
    return int(added.sum())


def write_tmx(m, path):
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<map version="1.10" tiledversion="1.12.2" orientation="orthogonal" renderorder="right-down" width="%d" height="%d" '
             'tilewidth="16" tileheight="16" infinite="0" nextlayerid="%d" nextobjectid="1">' % (W, H, len(LAYERS) + 10)]
    for fg, src in TILESETS:
        lines.append(' <tileset firstgid="%d" source="%s"/>' % (fg, src))
    lid = 1
    cur = None
    for grp, name in LAYERS:
        if grp != cur:
            if cur is not None:
                lines.append(' </group>')
            lines.append(' <group id="%d" name="%s">' % (lid, grp))
            lid += 1
            cur = grp
        op = (' opacity="%s"' % LAYER_OPACITY[name]) if name in LAYER_OPACITY else ''
        lines.append('  <layer id="%d" name="%s" width="%d" height="%d"%s>' % (lid, name, W, H, op))
        lid += 1
        lines.append('   <data encoding="csv">')
        lines.append(',\n'.join(','.join(str(int(v)) for v in row) for row in m.g[name]))
        lines.append('</data>')
        lines.append('  </layer>')
    lines.append(' </group>')
    lines.append('</map>')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def render(m):
    root = ET.Element('map')
    for fg, src in TILESETS:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts = tmxlib.Tilesets(root)
    canvas = Image.new('RGBA', (W * T, H * T), (0, 0, 0, 255))
    for _, name in LAYERS:
        g = m.g[name]
        if name == 'Su':  ## önizleme: oyundaki deniz rengine yakın yarı saydam renk (oyunda su shader'ı) - batık yamaç görünsün
            lay = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
            for y, x in zip(*np.nonzero(g)):
                lay.paste((58, 112, 150, 200), (int(x) * T, int(y) * T, int(x) * T + T, int(y) * T + T))
            canvas.alpha_composite(lay)
            continue
        for y, x in zip(*np.nonzero(g)):
            gid = int(g[y, x])
            if gid == WALL_INVIS:
                continue
            t = ts.tile(gid)
            if t is not None:
                canvas.alpha_composite(t, (int(x) * T, int(y) * T))
    return canvas


def water_mask(m):
    """YARATIK AYAĞI SUDA maskesi (scripts/wade_fx.gd, Kara Bataklık'taki gibi): harita tamamı, MASK_TEXEL dünya px / teksel, L8: 0 = kara,
    1..255 = görünür su + kıyıya uzaklık (MASK_DEPTH_PX'te 255). Su = kara olmayan hücre + kıyı karosunun saydam pikselleri; teksel 2x2'sinin
    en az 3'ü su ise su."""
    root = ET.Element('map')
    for fg, src in TILESETS:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts = tmxlib.Tilesets(root)
    water = np.repeat(np.repeat(~m.land, T, axis=0), T, axis=1)
    coast = m.g['Su ayrıntılar 2']
    for y, x in zip(*np.nonzero(coast)):
        t = ts.tile(int(coast[y, x]))
        if t is not None:
            water[y * T:(y + 1) * T, x * T:(x + 1) * T] = np.array(t)[..., 3] <= 127
    for x, y in DOCK_CELLS:  ## rıhtım güvertesi kara: üstünde yürüyenin ayağı suda görünmesin (madde 867)
        water[y * T:(y + 1) * T, x * T:(x + 1) * T] = False
    k = MASK_TEXEL
    w2 = water.reshape(H * T // k, k, W * T // k, k).sum(axis=(1, 3)) >= 3
    steps = int(MASK_DEPTH_PX / k)
    dist = np.zeros(w2.shape, np.int32)
    cur = w2.copy()
    for _ in range(steps):
        er = cur.copy()
        er[1:, :] &= cur[:-1, :]
        er[:-1, :] &= cur[1:, :]
        er[:, 1:] &= cur[:, :-1]
        er[:, :-1] &= cur[:, 1:]
        dist += er
        cur = er
    val = np.where(w2, 1 + np.round(dist / max(1, steps) * 254.0), 0).astype(np.uint8)
    return Image.fromarray(val, 'L')


def minimap(m, full):
    """1 doku pikseli = 1 hücre (harita tamamı, köken 0,0); plato kayası koyulaştırılmış"""
    a = np.array(full.resize((W, H), Image.BOX).convert('RGB')).astype(np.float32)
    rock = (m.g['Orman parçaları'] != 0) & (m.g['Orman parçaları'] != WALL_INVIS)
    a = np.where(rock[..., None], a * 0.55, a)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB')


def write_meta(path):
    sx, sy = SPAWN
    lines = ['extends RefCounted', '',
             '## DÖRT KÖŞE haritasının çalışma anı verisi - tools/dort_kose/gen_dort_kose.py --write ÜRETİR (elle düzenleme; üreteç ezer).',
             '## Koordinatlar dünya pikseli (Harita (0,0)\'da). Oyun alanı = adanın sınır kutusu (içindeki deniz su collision\'ıyla yürünmez).', '',
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % (PX0, PY0, PW, PH),
             'const SPAWN := Vector2(%d, %d)' % (sx * T + 8, sy * T + 8)]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def main():
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    land, mainland, n_islets = plan_island()
    m = Map()
    house_box = place_house(m, mainland)
    shapes = place_walls(mainland)
    build_plateaus(m, shapes)
    n_south, n_sub = build_island(m, land)
    n_lily = place_lilies(m)
    toprak = carve_dirt(m) if '--toprak-yok' not in sys.argv else {}
    print('toprak alanları (madde 824): %s' % toprak)
    counts = place_decor(m, mainland)
    build_ground(m)
    build_walls(m, mainland)
    sus = place_sus(m) if '--sus-yok' not in sys.argv else {}
    print('süs serpiştirme (madde 821): %s' % sus)
    print('rıhtım + sandal (madde 867): %s' % place_dock(m))  ## en sonda: önceki adımların rastgele sırası (ve haritanın geri kalanı) aynen kalır
    print('hamam evi (2026-12-05): eski evin yerine, silinen süs karosu %d' % swap_house(m))
    walk = int((mainland & ~m.coast).sum())
    print('harita %dx%d, oyun alanı (ada kutusu) %d,%d %dx%d, yürünür kara %d hücre (ana haritanın %%%.1f), adacık %d, güney kıyısı %d, '
          'batık yamaç %d, nilüfer %d, süs %s, doğuş %s, ev %s' % (W, H, PX0, PY0, PW, PH, walk, 100.0 * walk / (256 * 256), n_islets, n_south,
                                                               n_sub, n_lily, counts, SPAWN, house_box))
    full = render(m)
    full.save(os.path.join(OUT_DIR, 'onizleme_tam.png'))
    full.resize((full.width // 2, full.height // 2), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_2.png'))
    mm = minimap(m, full)
    mm.save(os.path.join(OUT_DIR, 'minimap.png'))
    if '--tmx-out' in sys.argv:  ## denetim: canlı haritaya dokunmadan başka yere yaz
        write_tmx(m, sys.argv[sys.argv.index('--tmx-out') + 1])
    if write:
        if os.path.exists(TMX_PATH) and os.path.exists(MD5_PATH) and '--force' not in sys.argv:
            now = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
            if now != open(MD5_PATH).read().strip():
                print('DURDU: harita/dort_kose.tmx son yazımdan sonra değişmiş (Tiled?) - yazılmadı. Bilerek ezmek için --write --force.')
                sys.exit(2)
        write_tmx(m, TMX_PATH)
        mm.save(MINIMAP_PATH)
        write_meta(META_PATH)
        water_mask(m).save(WATER_MASK_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


if __name__ == '__main__':
    main()
