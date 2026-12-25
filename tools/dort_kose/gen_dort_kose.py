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
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'forest_decor'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dis_cerceve'))
import tmxlib  # noqa: E402
from stamplib import Lib  # noqa: E402
import kopru_ahsap  # noqa: E402
import ring_stamps  # noqa: E402
import us_suru  # noqa: E402

sys.stdout.reconfigure(encoding='utf-8')

HDIR = os.path.join(ROOT, 'harita')
OUT_DIR = os.path.join(HERE, 'out')
IKI_ADA = '--iki-ada' in sys.argv
HARITA_ID = 'iki_ada' if IKI_ADA else 'dort_kose'
TMX_PATH = os.path.join(HDIR, HARITA_ID + '.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim_iki_ada.md5' if IKI_ADA else 'son_yazim.md5')
MINIMAP_PATH = os.path.join(ROOT, 'assets', 'ui', 'minimap_%s.png' % HARITA_ID)
META_PATH = os.path.join(ROOT, 'scripts', '%s_meta.gd' % HARITA_ID)

SEED = 20261129
T = 16
RX, RY = 32, 20           ## dış çerçeve (ana harita / Kara Bataklık ile aynı)
TARGET_LAND = 68 * 39     ## yürünür kara (kıyı karosu hariç) ~ önceki 68x39 oyun alanı
ASPECT = 1.75             ## çizimin en-boy oranı

## Harita.tmx'teki firstgid'lerle AYNI (yalnız kullanılanlar)
TILESETS = [(1, 'Ground_grass.tsx'), (438, 'exterior.tsx'), (1407, 'Water_coasts.tsx'), (2877, 'water.tsx'), (4055, 'spots_lianas.tsx'),
            (7655, 'Objects.tsx'), (8711, 'Water_lilis.tsx'), (9012, 'Ana Ev.tsx'), (9604, 'Flowers.tsx'), (9748, 'sade ağaç ve taş.tsx'), (32958, 'sadece_agac.tsx'),
            (34768, 'saklanma_calilik.tsx'),  ## saklanma çalılığı (2026-12-09, place_brush; ana haritadaki firstgid)
            (40000, 'Yalı iskele.tsx'), (40400, 'Yalı kazık.tsx'), (40500, 'Yalı sandal.tsx'),  ## rıhtım + sandal (madde 867; ana haritada yok)
            (40800, 'Yalı konut.tsx'),  ## rıhtım süsleri (fıçı / çuval / halat; ana haritada 12666'da)
            (42000, 'Hamam ev/Exterrior_objects.tsx'),  ## ADANIN EVİ (2026-12-05, HAMAM_BLOCKS; ana haritada yok)
            (43000, 'Kale/Kale sur.tsx'), (43600, 'Kale/Kale nesne.tsx'), (44200, 'Kale/Kale kapı.tsx'),  ## YARATIK KALESİ (2026-12-15, kale_sablon.py)
            (45000, 'Ahşap köprü.tsx')]  ## AHŞAP KÖPRÜ (2026-12-18, tools/dort_kose/kopru_ahsap.py; önce taştı)
STAMP_SETS = ('Objects.tsx', 'sade ağaç ve taş.tsx', 'sadece_agac.tsx')

LAYERS = [('Yer', 'Zemin Toprak'), ('Yer', 'Zemin Çimen'),
          ('Su', 'Su altı'), ('Su', 'Su'), ('Su', 'Su ayrıntılar 2'), ('Su', 'Su ayrıntılar 3'),
          ('Orman parçaları', 'Saklanma Çalılığı'),
          ('Orman parçaları', 'Orman parçaları'), ('Orman parçaları', 'Orman parçaları 2'), ('Orman parçaları', 'Orman parçaları 3'),
          ('ev', 'Ev ayrıntı'), ('ev', 'Ev'), ('ev', 'ev kapı'), ('ev', 'Ev Çatı 1'),
          ('Kale', 'Kale zemin'), ('Kale', 'Kale sur'), ('Kale', 'Kale'), ('Kale', 'Kale kule'), ('Kale', 'Kale pencere'),
          ('Köprü', 'Köprü alt'), ('Köprü', 'Köprü üst'),
          ('Shader Eklenecek', 'Çiçekler 1'), ('Shader Eklenecek', 'Çalılar'), ('Shader Eklenecek', 'Animasyonsuz çalılar'),
          ('Shader Eklenecek', 'Ağaç 0')]
if IKI_ADA:  ## üs suru + taş zemin (2026-12-18, us_suru.py)
    LAYERS.insert(2, ('Yer', us_suru.ZEMIN))
    LAYERS.insert(LAYERS.index(('Köprü', 'Köprü üst')) + 1, ('Köprü', 'Köprü uç'))  ## derinlikli korkuluk: ön korkuluk + karaya giren uçlar
    LAYERS[LAYERS.index(('Kale', 'Kale sur')):LAYERS.index(('Kale', 'Kale sur'))] = [('Kale', us_suru.KATMAN), ('Kale', us_suru.UST)]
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
WATER_MASK_PATH = os.path.join(ROOT, 'assets', 'map', '%s_su_derinlik.png' % HARITA_ID)
MASK_TEXEL = 2        ## dünya px / teksel (scripts/wade_fx.gd ile aynı)
MASK_DEPTH_PX = 40.0  ## kıyıdan bu kadar px açıkta derinlik tam (Kara Bataklık ile aynı)

rng = random.Random(SEED)

## İKİ ADA (2026-12-15, kullanıcı: "güncel adayı 2 ayrı yere böl ortaya büyük geniş bir koridor ile birleştir ada parçalarıyla ... yaratıkların
## büyük bir üssü olacak oradan doğarak gelecekler"): ada ağırlık merkezinden dikey kesilir, doğu yarı SPLIT_GAP hücre sağa kayar, aradaki
## denizi CORR_H hücre yüksekliğinde dalgalı kenarlı kara koridor birleştirir (kıyı / batık yamaç / çimen = adanın kendi kuralları).
## Batı yarı = ev + oyuncu doğuşu; doğu yarı = YARATIK KALESİ (kale_sablon.json, Hapishane paketi) + önünde toprak avlu (yaratık doğuş alanı,
## scripts/iki_ada_meta.gd YARATIK_USSU) + avludan koridor boyunca batı yarıya toprak yol. Duvarlar koridora / kaleye / yola konmaz.
## Ayrı mod haritası (madde 1257): `--iki-ada` -> harita/iki_ada.tmx + scripts/iki_ada_meta.gd; bayraksız = eski tek ada Dört Köşe (rıhtım + sandal).
SPLIT_GAP = 36   ## kullanıcı 2026-12-15: "koridor %100 daha uzun olsun" (18 -> 36)
CORR_H = 14
## TAŞ KÖPRÜLER (2026-12-16, kullanıcı: "3 ada arasındaki köprünün taştan bir köprü olarak yapılmasını istiyorum"): koridor ve orman boğazı kara
## değil; ev adası -> üs adası tek yatay taş köprü, ortasından ormana aynı genişlikte dikey köprü (T; kullanıcı: "ortası da köprü olmalı",
## "yukarı giden köprü de ... diğerleri kadar"). Bridges.png = harita/Taş köprü.tsx. T'yi scripts/bridge_deck.gd iki dikdörtgene böler.
KOPRU = True
KOPRU_GUVERTE = 5
KOPRU_MIN_PARCA = 60
KOPRU_GID = 45000
BRIDGES = []
BRIDGE_DECK_CELLS = []
KUZEY_AGIZ = ((0, 0), (0, 0), (0, 0), (0, 0), (-1, 1), (-1, 1), (0, 1), (1, 0), (2, -1))  ## dikey köprünün kara ucundan yukarı satır satır: sol / sağ kayma (hücre)
BRIDGE_ENGEL = []       ## karadaki korkuluğun engeli; standlar + kulelerden SONRA yazılır (onların yer seçimi değişmesin)
BRIDGE_LAND_CELLS = []  ## köprünün karaya giren güvertesi (kara; ayak suda sayılmaz)
KALE_JSON = os.path.join(HERE, 'kale_sablon.json')
KALE_SOL, KALE_SAG, KALE_ALT = -1, 15, 11   ## şablon hücre sınırları (kule uçları dahil); kapı merdiveni satır 11
AVLU = (2, 12, 12, 17)                      ## kale önü toprak avlu (dx0, dy0, dx1, dy1 dahil)
DOGUS_ALANI = (3, 17, 11, 20)               ## yaratık doğuş hücreleri (kapının önü, surun içi)
SPLIT = None   ## (kesim sütunu, doğu başı, koridor y0, y1) çıktı koordinatlarında
WEST = EAST = CORR = None
FORBID = None   ## duvar konmaz (koridor + kale + avlu + yol)
FORCE_DIRT = None
KALE_AT = None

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


def keep_big(land):
    lab, sizes = components(land)
    if IKI_ADA and KOPRU:
        return np.isin(lab, [k for k, v in sizes.items() if v >= KOPRU_MIN_PARCA])
    return lab == max(sizes, key=sizes.get)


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


def _erode(m, r):
    return ~_dilate(~m, r)


def split_island(land, cx, cy):
    """ağırlık merkezinden dikey kes, doğu yarıyı SPLIT_GAP kaydır, kesik kıyıları dalgalandır, aradaki denize koridor"""
    r = random.Random(SEED + 97)
    ys, xs = np.nonzero(land)
    cut = int(round(xs.mean()))
    gy = float(ys.mean())
    out = np.zeros_like(land)
    out[:, :cut] = land[:, :cut]
    out[:, cut + SPLIT_GAP:] = land[:, cut:land.shape[1] - SPLIT_GAP]
    ph1, ph2 = r.uniform(0, math.tau), r.uniform(0, math.tau)
    hh = max(1.0, (ys.max() - ys.min()) / 2.0)
    for y in range(land.shape[0]):  ## kesik kıyı düz kalmasın: uçlara doğru içe kıvrılan yay + dalga
        q = ((y - gy) / hh) ** 2
        d1 = int(round(min(14.0, 1.0 + 11.0 * q + 1.2 * math.sin(y * 0.31 + ph1))))
        d2 = int(round(min(14.0, 1.0 + 11.0 * q + 1.2 * math.sin(y * 0.27 + ph2))))
        out[y, max(0, cut - max(d1, 0)):cut] = False
        out[y, cut + SPLIT_GAP:cut + SPLIT_GAP + d2] = False
    y0 = int(round(gy - CORR_H / 2.0))
    if IKI_ADA and KOPRU:
        return out, cut, y0, cx + SPLIT_GAP / 2.0
    ph3, ph4 = r.uniform(0, math.tau), r.uniform(0, math.tau)
    for x in range(cut - 5, cut + SPLIT_GAP + 5):
        top = y0 + int(round(1.1 * math.sin(x * 0.42 + ph3)))
        bot = y0 + CORR_H - 1 + int(round(1.1 * math.sin(x * 0.37 + ph4)))
        out[top:bot + 1, x] = True
    out = _erode(_dilate(out, 2), 2) | out   ## koridorun yarılara birleştiği iç köşeler yuvarlansın
    return out, cut, y0, cx + SPLIT_GAP / 2.0


## ---------------------------------------------------------------- iki orman (IKI_ADA, kullanıcı 2026-12-15 çizimi)
## Koridorun ortasından kuzeye ve güneye dar bir boğazla bağlanan iki orman adası; içlerinde çizilen çizgiler boyunca mini tepe sırtları,
## uçta boss açıklığı (toprak). Koordinatlar ormansız haritanın hücreleri (kullanıcının üzerine çizdiği önizleme); ORMAN_KAYMA ile adalardan
## uzaklaştırılır. Adalara en az ORMAN_ARA hücre deniz (boğaz hariç).
ORMAN_KAYMA = (-5, 5)
ORMAN_OLCEK = 1.06    ## kullanıcı 2026-12-16: güney ormanı kaldırıldı, kuzey önceki 1.5'in yarısı, sırt yok, boss arenası (boğaz ucundan ölçeklenir)
ORMAN_CAPA = ((101, 34), (101, 55.5))
ORMAN_ARA = 6
ORMAN_KUZEY = [(83.5, 33), (83, 29), (82, 22), (80, 19.5), (73, 18.4), (63, 17.8), (59.8, 13), (59.8, 8), (61, 5.5), (65.9, 3.3), (72, 2.3),
               (80, 1.8), (90, 1.5), (100, 1.4), (112, 1.2), (124, 1.1), (132, 1.2), (137, 2), (139.5, 5), (138.5, 8), (134, 11.5), (130, 14),
               (126, 17), (121, 22), (117, 25.5), (112.5, 28), (111.5, 31), (108, 33.5), (100, 34), (92, 34)]
ORMAN_GUNEY = [(97, 55.5), (90, 55.5), (88, 59), (88, 64.4), (84.8, 68), (78.5, 73), (70.9, 77), (68.4, 82), (70.3, 88.3), (79.7, 91.4),
               (96, 92), (111, 93.6), (130, 93), (133.9, 88.3), (133.6, 82), (128.8, 77), (122.5, 69.4), (118.8, 60.6), (113.7, 56.8), (106, 55)]
SIRT_KUZEY = [(80.5, 10.5), (82, 12), (84, 14), (87, 14.4), (91, 14.4), (95, 13.5), (98.6, 13), (103, 12.8), (107.4, 12.8), (112, 13.3),
              (116, 13.3), (120.6, 12)]
SIRT_GUNEY = [(89.5, 79), (92, 74), (94.5, 69), (96.5, 66), (98.6, 65.6), (100.5, 66.3), (102.4, 67.5), (104.5, 70), (106.2, 73), (109, 76.5),
              (112.5, 80.7)]
BOSS_KUZEY = (101, 9.3, 8, 5)
BOSS_GUNEY = (102, 89.5, 8, 2.6)
FORESTS = None        ## çıktı hücrelerinde [kuzey, güney] maskesi
FOREST_ALL = None
ISLAND = None         ## ormansız ana kara (çıktı hücreleri)
FOREST_RIDGES = []    ## çıktı hücrelerinde sırt çoklu çizgileri
FOREST_BOSS = []      ## çıktı hücrelerinde (cx, cy, rx, ry)
FOREST_NECKS = []     ## çıktı hücrelerinde boğaz kutuları (x0, y0, x1, y1)


def _chaikin(pts, n):
    for _ in range(n):
        out = []
        for i in range(len(pts)):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % len(pts)]
            out += [(0.75 * x0 + 0.25 * x1, 0.75 * y0 + 0.25 * y1), (0.25 * x0 + 0.75 * x1, 0.25 * y0 + 0.75 * y1)]
        pts = out
    return pts


def _poly_mask(pts, CW, CH, ox, oy, seed):
    k = 4
    img = Image.new('L', (CW * k, CH * k), 0)
    ImageDraw.Draw(img).polygon([((x + ox) * k, (y + oy) * k) for x, y in _chaikin(pts, 3)], fill=255)
    a = np.asarray(img.resize((CW, CH), Image.BOX)) >= 128
    r = random.Random(seed)
    ph = [r.uniform(0, math.tau) for _ in range(4)]
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    dx = 1.3 * np.sin(yy * 0.37 + ph[0]) + 0.8 * np.sin(yy * 0.83 + xx * 0.21 + ph[1])
    dy = 1.3 * np.sin(xx * 0.29 + ph[2]) + 0.8 * np.sin(xx * 0.71 + yy * 0.19 + ph[3])
    sx = np.clip(np.round(xx + dx).astype(int), 0, CW - 1)
    sy = np.clip(np.round(yy + dy).astype(int), 0, CH - 1)
    return a[sy, sx]


def add_forests(land, cut, cy0):
    """kanvas hücrelerinde: ada + iki orman; (yeni kara, [kuzey, güney] orman maskesi, sırtlar, boss, boğazlar) kanvas koordinatında"""
    CH, CW = land.shape
    ys, xs = np.nonzero(land)
    ox, oy = xs.min() - RX, ys.min() - RY
    far = cheb_dist(~land, ORMAN_ARA + 2)
    mx = cut + SPLIT_GAP / 2.0
    outs, ridges, boss, necks = [], [], [], []
    for i, (poly, ridge, bs, dyk) in enumerate(((ORMAN_KUZEY, [], BOSS_KUZEY, ORMAN_KAYMA[0]),)):
        ax, ay = ORMAN_CAPA[i]

        def sc(pt):
            return (ax + (pt[0] - ax) * ORMAN_OLCEK, ay + (pt[1] - ay) * ORMAN_OLCEK)

        poly, ridge = [sc(q) for q in poly], [sc(q) for q in ridge]
        bx_, by_ = sc(bs[:2])
        bs = (bx_, by_, bs[2], bs[3])
        blob = _poly_mask([(x, y + dyk) for x, y in poly], CW, CH, ox, oy, SEED + 301 + i) & (far >= ORMAN_ARA)
        bys = np.nonzero(blob)[0]
        if i == 0:
            nx0, nx1 = int(round(mx - 5)), int(round(mx + 5))
            ny0, ny1 = int(bys.max()) - 3, cy0 + 2
        else:
            nx0, nx1 = int(round(mx - 4)), int(round(mx + 3))
            ny0, ny1 = cy0 + CORR_H - 3, int(bys.min()) + 3
        neck = np.zeros_like(land)
        if not KOPRU:
            neck[ny0:ny1 + 1, nx0:nx1 + 1] = True
        f = blob | neck
        f = _erode(_dilate(f, 2), 2) | f
        f = regularize_south(tidy(f))
        outs.append(f)
        if ridge:
            ridges.append([(x + ox, y + dyk + oy) for x, y in ridge])
        boss.append((bs[0] + ox, bs[1] + dyk + oy, bs[2], bs[3]))
        if not KOPRU:
            necks.append((nx0, ny0, nx1, ny1))
    new = land.copy()
    for o in outs:
        new |= o
    new = keep_big(tidy(new))
    return new, [o & new & ~land for o in outs], ridges, boss, necks


def ridge_mask(main):
    """sırt çizgileri -> THK kalınlığında plato maskesi (orman içinde, kıyıdan en az 3 hücre)"""
    P = np.zeros((H, W), bool)
    for pts in FOREST_RIDGES:
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 4) + 1
            for k in range(n + 1):
                t = k / n
                cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                a, b = int(round(cx - THK / 2.0)), int(round(cy - THK / 2.0))
                P[max(0, b):b + THK, max(0, a):a + THK] = True
    inner = cheb_dist(main, 8) >= 4
    P &= inner & FOREST_ALL
    P = _dilate(_erode(P, 1), 1) & P
    P = _erode(_dilate(P, 1), 1) & inner
    for _ in range(6):
        ch = False
        for y in range(1, H - 2):
            for x in range(1, W - 1):
                if P[y, x] and ((not P[y - 1, x] and not P[y + 1, x]) or (not P[y, x - 1] and not P[y, x + 1])):
                    P[y, x] = False
                    ch = True
        if not ch:
            break
    return P


ORMAN_KAMP_SAYI = 0      ## tarafsız yaratık kampı yok (kullanıcı 2026-12-16 "tarafsız yaratıkları kaldır"; önce 3, MOBA ormanı gibi)
ORMAN_KAMP_ARA = 15
ORMAN_KAMP_R = (3.6, 2.6)
ORMAN_KUTU_SAYI = 6
ORMAN_KUTU_ARA = 9
FOREST_CAMPS = []
FOREST_CRATES = []
FOREST_TREES = []   ## kırılabilir orman ağaçları (2026-12-16): (gövde dünya px x, y, [(hücre x, y)...])
ORMAN_AGAC_ALAN = 60  ## ormanda alan // bu kadar hücreye bir ağaç (önce 150; kullanıcı 2026-12-16 "ağaçla zenginleştir", ağaçlar kırılabilir)


def pick_forest_camps(m):
    """plato + kıyı + boss + boğazdan uzak, birbirinden ORMAN_KAMP_ARA hücre: kamp açıklığı (toprak) merkezleri"""
    r = random.Random(SEED + 151)
    shore = cheb_dist(m.land, 10)
    wall = _dilate(m.P | m.R, 4)
    keep = forest_keep_clear()
    out = []
    for f in FORESTS:
        ok = f & (shore >= 6) & ~wall & ~_dilate(keep, 7)
        cand = list(zip(*np.nonzero(ok)))
        r.shuffle(cand)
        got = []
        for y, x in cand:
            if len(got) >= ORMAN_KAMP_SAYI:
                break
            if all(max(abs(x - a), abs(y - b)) >= ORMAN_KAMP_ARA for a, b in got + out):
                got.append((int(x), int(y)))
        out += got
    FOREST_CAMPS[:] = out
    d = np.zeros((H, W), bool)
    yy, xx = np.mgrid[0:H, 0:W]
    rx, ry = ORMAN_KAMP_R
    for cx, cy in out:
        d |= ((xx + 0.5 - (cx + 0.5)) / rx) ** 2 + ((yy + 0.5 - (cy + 0.5)) / ry) ** 2 <= 1.0
    np.logical_or(FORCE_DIRT, d, out=FORCE_DIRT)
    return len(out)


def pick_forest_crates(m):
    r = random.Random(SEED + 157)
    shore = cheb_dist(m.land, 8)
    keep = forest_keep_clear()
    free = ~_dilate(m.occ, 1) & m.land & ~m.coast & ~getattr(m, 'dirt_zone', np.zeros((H, W), bool))
    out = []
    for f in FORESTS:
        cand = list(zip(*np.nonzero(f & free & (shore >= 3) & ~_dilate(keep, 2))))
        r.shuffle(cand)
        got = []
        for y, x in cand:
            if len(got) >= ORMAN_KUTU_SAYI:
                break
            if all(max(abs(x - a), abs(y - b)) >= ORMAN_KUTU_ARA for a, b in got):
                got.append((int(x), int(y)))
        out += got
    for x, y in out:
        m.occ[y - 1:y + 2, x - 1:x + 2] = True
    FOREST_CRATES[:] = out
    return len(out)


def forest_keep_clear():
    keep = np.zeros((H, W), bool)
    yy, xx = np.mgrid[0:H, 0:W]
    for cx, cy in FOREST_CAMPS:
        keep |= ((xx - cx - 0.5) / (ORMAN_KAMP_R[0] + 2.5)) ** 2 + ((yy - cy - 0.5) / (ORMAN_KAMP_R[1] + 2.0)) ** 2 <= 1.0
    for cx, cy, rx, ry in FOREST_BOSS:
        keep |= ((xx - cx) / (rx + 2.5)) ** 2 + ((yy - cy) / (ry + 2.0)) ** 2 <= 1.0
    for x0, y0, x1, y1 in FOREST_NECKS:
        keep[y0 - 2:y1 + 3, x0 - 1:x1 + 2] = True
    return keep


def boss_dirt():
    d = np.zeros((H, W), bool)
    yy, xx = np.mgrid[0:H, 0:W]
    for cx, cy, rx, ry in FOREST_BOSS:
        d |= ((xx + 0.5 - cx) / rx) ** 2 + ((yy + 0.5 - cy) / ry) ** 2 <= 1.0
    return d & FOREST_ALL


def place_forest(m):
    trees, shrubs, rocks = load_stamps()
    r = random.Random(SEED + 131)
    grass_cell = m.land & ~m.coast & ~getattr(m, 'dirt_zone', np.zeros((H, W), bool))
    shore = cheb_dist(m.land, 8)
    keep = forest_keep_clear()
    counts = {'agac': 0, 'cali': 0, 'kaya': 0}

    def try_put(st, cx, by, layer):
        if not (1 <= by < H and 0 <= cx < W) or not (grass_cell[by, cx] and grass_cell[by - 1, cx]) or shore[by, cx] < 2:
            return False
        cells = stamp_cells(st, cx, by)
        if any(not (0 <= x < W and 0 <= y < H) or m.occ[y, x] or keep[y, x] for x, y, _ in cells):
            return False
        g = m.g[layer]
        for x, y, gid in cells:
            g[y, x] = gid
            m.occ[y, x] = True
        if layer == 'Ağaç 0':
            FOREST_TREES.append(((cx - st['w'] // 2 + st['w'] / 2.0) * T, (by + 1) * T - 4, [(x, y) for x, y, _ in cells]))
        return True

    FOREST_TREES.clear()
    for f in FORESTS:
        area = int(f.sum())
        want = {'agac': area // ORMAN_AGAC_ALAN, 'cali': area // 380, 'kaya': area // 700}
        got = {'agac': 0, 'cali': 0, 'kaya': 0}
        cand = list(zip(*np.nonzero(f & grass_cell & (shore >= 2) & ~keep)))
        r.shuffle(cand)
        for y, x in cand:
            if got['agac'] < want['agac'] and try_put(r.choice(trees), x, y, 'Ağaç 0'):
                got['agac'] += 1
            elif got['cali'] < want['cali'] and try_put(r.choice(shrubs), x, y, 'Animasyonsuz çalılar'):
                got['cali'] += 1
            elif got['kaya'] < want['kaya'] and try_put(r.choice(rocks), x, y, 'Animasyonsuz çalılar'):
                got['kaya'] += 1
        for k in counts:
            counts[k] += got[k]
    counts['boss_tas'] = 0
    for cx, cy, rx, ry in FOREST_BOSS:
        for k in range(BOSS_TAS_SAYI):
            ang = -math.pi / 2 + (k + 0.5) * math.tau / BOSS_TAS_SAYI
            if abs(math.remainder(ang - math.pi / 2, math.tau)) < BOSS_GIRIS_YARIM:
                continue
            for push in (1.6, 2.2, 2.8):
                bx, by = int(round(cx + math.cos(ang) * (rx + push))), int(round(cy + math.sin(ang) * (ry + push)))
                if 0 <= by < H and 0 <= bx < W and grass_cell[by, bx] and shore[by, bx] >= 2:
                    cells = stamp_cells(r.choice(rocks), bx, by)
                    if not any(not (0 <= x < W and 0 <= y < H) or m.occ[y, x] for x, y, _ in cells):
                        g = m.g['Animasyonsuz çalılar']
                        st = r.choice(rocks)
                        for x, y, gid in stamp_cells(st, bx, by):
                            if 0 <= x < W and 0 <= y < H and not m.occ[y, x]:
                                g[y, x] = gid
                                m.occ[y, x] = True
                        counts['boss_tas'] += 1
                        break
    return counts


BOSS_TAS_SAYI = 12       ## boss arenasının çevresinde taş halkası (güneye, boğaza bakan giriş açık)
BOSS_GIRIS_YARIM = 0.75  ## radyan


def plan_island():
    global W, H, PX0, PY0, PW, PH, SPAWN, SPLIT, WEST, EAST, CORR
    CW, CH = 220, 150
    lo, hi = 10.0, 40.0
    for _ in range(30):
        mid = (lo + hi) / 2
        land, _rad, _g = island_shape(mid, CW, CH)
        walk = int(land.sum() - edge_mask(land).sum())
        if walk < TARGET_LAND * (1.5 if IKI_ADA else 1.0):  ## iki adada her yarı eski adanın ~%75'i
            lo = mid
        else:
            hi = mid
    land, rad, (cx, cy, rx, ry) = island_shape((lo + hi) / 2, CW, CH)
    land = tidy(land)
    lab, sizes = components(land)
    main_id = max(sizes, key=sizes.get)
    land = lab == main_id
    if IKI_ADA:
        land, cut, cy0, cx = split_island(tidy(land), cx, cy)
        rx += SPLIT_GAP / 2.0
    land = keep_big(tidy(regularize_south(land)))
    island_c = land.copy()
    forests_c = []
    if IKI_ADA:
        land, forests_c, ridges_c, boss_c, necks_c = add_forests(land, cut, cy0)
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
    if IKI_ADA and KOPRU:
        main = np.isin(lab, [int(k) for k in np.unique(lab[main & (lab > 0)])])
    else:
        main = lab == max(sizes, key=sizes.get)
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

    def crop(mask):
        res = np.zeros((H, W), bool)
        ya, yb = max(0, -sy0), min(H, CH - sy0)
        xa, xb = max(0, -sx0), min(W, CW - sx0)
        res[ya:yb, xa:xb] = mask[ya + sy0:yb + sy0, xa + sx0:xb + sx0]
        return res

    global ISLAND, FORESTS, FOREST_ALL, FOREST_RIDGES, FOREST_BOSS, FOREST_NECKS
    ISLAND = crop(island_c) & outm
    FORESTS = [crop(f) & outm for f in forests_c]
    FOREST_ALL = np.zeros((H, W), bool)
    for f in FORESTS:
        FOREST_ALL |= f
    if IKI_ADA:
        FOREST_RIDGES = [[(x - sx0, y - sy0) for x, y in pts] for pts in ridges_c]
        FOREST_BOSS = [(cx - sx0, cy - sy0, rx_, ry_) for cx, cy, rx_, ry_ in boss_c]
        FOREST_NECKS = [(a - sx0, b - sy0, c - sx0, d - sy0) for a, b, c, d in necks_c]
        c_out, e_out, y_out = cut - sx0, cut + SPLIT_GAP - sx0, cy0 - sy0
        SPLIT = (c_out, e_out, y_out, y_out + CORR_H - 1)
        xx = np.arange(W)[None, :]
        WEST = ISLAND & (xx < c_out - 4)
        EAST = ISLAND & (xx >= e_out + 4)
        CORR = ISLAND & ~WEST & ~EAST
        if KOPRU:
            cut_m = plan_bridges(outm)
            for msk in [out, outm, ISLAND, WEST, EAST, CORR, FOREST_ALL] + FORESTS:
                msk &= ~cut_m
    ## doğuş: ana adanın kıyıdan en uzak noktalarından ağırlık merkezine en yakın olanı
    dist = cheb_dist(ISLAND, 30)
    my, mx = np.nonzero(ISLAND)
    gcx, gcy = mx.mean(), my.mean()
    cand = [(abs(x - gcx) + abs(y - gcy), x, y) for y, x in zip(*np.nonzero(dist >= 8))]
    SPAWN = min(cand)[1:] if cand else (int(gcx), int(gcy))
    ## yaratıklar denizde doğup sudan yürüyerek gelsin: oyun alanı adanın çevresindeki SEA_MARGIN hücre denizi de kapsar (oyuncu suya giremez)
    PX0, PY0, PW, PH = PX0 - SEA_MARGIN, PY0 - SEA_MARGIN, PW + 2 * SEA_MARGIN, PH + 2 * SEA_MARGIN
    return out, outm, len(islets)


def plan_bridges(outm):
    """köprü dikdörtgenleri (çıktı hücreleri) + oyulacak kara: tek yatay köprü (ev adası -> üs adası) + ortasından ormana dikey köprü (T);
    dikdörtgenlerin yanları su, uçları kara (scripts/bridge_deck.gd T'yi iki dikdörtgene böler)"""
    global BRIDGES
    c_out, e_out, y0, y1 = SPLIT
    hx = int(round((c_out + e_out) / 2.0))
    hy = (y0 + y1) / 2.0
    d0 = int(round(hy - KOPRU_GUVERTE / 2.0))
    d1 = d0 + KOPRU_GUVERTE - 1
    BRIDGES = []

    def full_col(x):
        return all(outm[y, x] for y in range(d0, d1 + 1))

    ends = []
    for step in (-1, 1):
        x = hx
        for _ in range(200):
            if full_col(x):
                break
            x += step
        else:
            raise AssertionError('köprü kıyıya ulaşmadı')
        ends.append(x - step)
    BRIDGES.append({'yon': 'y', 'x0': ends[0], 'x1': ends[1], 'y0': d0, 'y1': d1})
    half = KOPRU_GUVERTE // 2
    v0, v1 = hx - half, hx - half + KOPRU_GUVERTE - 1

    def full_row(y):
        return all(outm[y, x] for x in range(v0, v1 + 1))

    y = d0 - 1
    for _ in range(200):
        if full_row(y):
            break
        y -= 1
    else:
        raise AssertionError('dikey köprü ormana ulaşmadı')
    BRIDGES.append({'yon': 'd', 'x0': v0, 'x1': v1, 'y0': y + 1, 'y1': d0 - 1})
    cut = np.zeros_like(outm)
    for br in BRIDGES:
        if br['yon'] == 'y':
            cut[br['y0'] - 3:br['y1'] + 8, br['x0']:br['x1'] + 1] = True
        else:
            cut[br['y0']:br['y1'] + 1, br['x0'] - 2:br['x1'] + 3] = True
    return cut


def place_bridges(m):
    """ahşap köprü (2026-12-18): suyun üstündeki güverte "Köprü alt" (yürünür, köprü dikdörtgenine girer), korkuluk + ayak üstü "Köprü üst", suya
    batan ayaklar "Su altı". Uçlar kopru_ahsap.UZANTI hücre KARAYA girer: oradaki güverte zemindir ("Su ayrıntılar 3", köprü dikdörtgenine GİRMEZ),
    korkuluğu "Köprü uç" (KALE_TABANLARI derinliği + görünmez engel). Ön korkuluk bütün boyda "Köprü uç"ta da durur: güvertedekinin ayağını örter.
    Korkuluk / ayak "Su ayrıntılar *" katmanına KONMAZ: terrain_collision oradaki dolu pikselleri kara sayar, korkuluğun üstü yürünür olur."""
    alt, ust, uc, det, sub = (m.g[n] for n in ('Köprü alt', 'Köprü üst', 'Köprü uç', 'Su ayrıntılar 3', 'Su altı'))
    BRIDGE_DECK_CELLS.clear()
    BRIDGE_LAND_CELLS.clear()
    b = [v for v in BRIDGES if v['yon'] == 'y'][0]
    s = [v for v in BRIDGES if v['yon'] == 'd'][0]
    k = kopru_ahsap.Kopru(b, s)
    atlas = kopru_ahsap.Atlas()
    U = kopru_ahsap.UZANTI

    def koy(g, tuval, x, y):
        i = atlas.ekle(k.karo(tuval, x, y))
        if i:
            g[y, x] = KOPRU_GID + i
        return bool(i)

    def engel(x, y):  ## köprünün yanındaki su da bir satır YUKARIDA engeldir (terrain_collision ayak kayması); aynı hiza olmazsa uçta takılınır
        y -= 1
        BRIDGE_ENGEL.append((x, y))

    for name in ('Su ayrıntılar 2', 'Su ayrıntılar 3'):  ## yalnız köprünün altı: yandaki kıyı karoları yarım kalmasın
        m.g[name][b['y0'] - 1:b['y1'] + 2, b['x0']:b['x1'] + 1] = 0
        m.g[name][s['y0']:s['y1'] + 1, s['x0'] - 1:s['x1'] + 2] = 0
    sub[b['y0'] - 1:b['y1'] + 1, b['x0']:b['x1'] + 1] = 0
    kiyi = np.zeros((H, W), bool)  ## kıyı karosunun altında kalan toprak kenarı (yarı saydam sudan leke gibi görünüyordu)
    kiyi[b['y0'] - 2:b['y1'] + 3, b['x0'] - 1 - U:b['x1'] + 2 + U] = True
    m.g['Zemin Çimen'][kiyi & m.coast] = 0
    for x in range(b['x0'] - 1 - U, b['x1'] + 2 + U):
        kara = not b['x0'] - 1 <= x <= b['x1'] + 1
        for y in range(b['y0'], b['y1'] + 1):
            koy(det if kara else alt, k.guverte, x, y)
            (BRIDGE_LAND_CELLS if kara else BRIDGE_DECK_CELLS).append((x, y))
        if not s['x0'] <= x <= s['x1']:
            koy(uc if kara else ust, k.korkuluk, x, b['y0'] - 1)
            engel(x, b['y0'] - 1)
        koy(uc, k.korkuluk, x, b['y1'] + 1)
        engel(x, b['y1'] + 1)
        if not kara:
            ayak = b['x0'] <= x <= b['x1'] and not m.land[b['y1'] + 2:b['y1'] + 6, x].any()
            if ayak:  ## ayak korkuluğun arkasından iner
                t, a = k.karo(k.korkuluk, x, b['y1'] + 1), k.karo(k.ayak, x, b['y1'] + 1)
                bos = t[..., 3] == 0
                t[bos] = a[bos]
            koy(ust, k.korkuluk, x, b['y1'] + 1)
            koy(uc, k.korkuluk, x, b['y1'] + 1)
            if ayak:
                koy(ust, k.ayak, x, b['y1'] + 2)
                for j in range(3, 6):
                    koy(sub, k.ayak, x, b['y1'] + j)
    for y in range(s['y0'] - 1 - U, s['y1'] + 1):
        kara = y < s['y0'] - 1
        for x in range(s['x0'], s['x1'] + 1):
            koy(det if kara else alt, k.guverte, x, y)
            (BRIDGE_LAND_CELLS if kara else BRIDGE_DECK_CELLS).append((x, y))
        for x in (s['x0'] - 1, s['x1'] + 1):
            if y < s['y1']:
                koy(uc if kara else ust, k.korkuluk, x, y)
                engel(x, y)
            if kara:
                KALE_TABANLARI.append((x, y, 1, 1, (y + 1) * T))
    KALE_TABANLARI.append((b['x0'] - 1 - U, b['y1'] + 1, b['x1'] - b['x0'] + 3 + 2 * U, 1, (b['y1'] + 2) * T - 3))
    for x in (b['x0'] - 1 - U, b['x1'] + 2):
        KALE_TABANLARI.append((x, b['y0'] - 1, U, 1, b['y0'] * T - 2))
    for x, y in BRIDGE_LAND_CELLS:  ## uzantının üstüne taşan süs kalmasın
        for name in ('Çiçekler 1', 'Çalılar', 'Animasyonsuz çalılar'):
            m.g[name][y, x] = 0
    return {'kopru': [(v['yon'], v['x0'], v['x1'], v['y0'], v['y1']) for v in BRIDGES], 'guverte': len(BRIDGE_DECK_CELLS), 'karada': len(BRIDGE_LAND_CELLS),
            'karo': atlas.yaz()}


def kopru_agizlari(m):
    """köprü ağızlarında kıyı + toprak (2026-12-18, kullanıcı: "doğal durmuyor"). EN SONDA çalışır: önceki adımların rastgele sırası ve haritanın geri
    kalanı aynen kalır. Kıyı: köprü oyuğunun üstünde kalan tek hücrelik kara çıkıntısı (yarım kıyı karosu) denize katılır. Toprak: ormandaki
    dikdörtgen yama daralan patika ağzı olur."""
    b = [v for v in BRIDGES if v['yon'] == 'y'][0]
    s = [v for v in BRIDGES if v['yon'] == 'd'][0]
    y = b['y0'] - 4
    land = m.land.copy()
    cik = [x for x in range(b['x0'], b['x1'] + 1) if land[y, x] and not land[y + 1, x]]
    if cik:
        for x in cik:
            land[y, x] = False
        st = rng.getstate()
        n = Map()
        build_island(n, land)
        rng.setstate(st)
        x0, x1, y0, y1 = min(cik) - 2, max(cik) + 3, y - 2, b['y0'] - 1
        kutu = (slice(y0, y1), slice(x0, x1))
        for name in ('Su', 'Su altı', 'Su ayrıntılar 2', 'Zemin Çimen'):
            m.g[name][kutu] = n.g[name][kutu]
        m.land, m.coast[kutu], m.sub[kutu] = land, n.coast[kutu], n.sub[kutu]
    dirt = m.dirt.copy()
    for k, (a, c) in enumerate(KUZEY_AGIZ):
        y = s['y0'] - 1 - k
        dirt[y, s['x0'] - 3:s['x1'] + 4] = False
        dirt[y, s['x0'] + a:s['x1'] + 1 + c] = True
    kutu = (s['x0'] - 4, s['y0'] - 2 - len(KUZEY_AGIZ), s['x1'] + 4, s['y0'] - 1)
    for _ in range(12):
        g = ~dirt
        bad = [(y, x) for y, x in zip(*np.nonzero(_dilate8(dirt) & g)) if kutu[0] <= x <= kutu[2] and kutu[1] <= y <= kutu[3] and not _grass_cfg_ok(g, x, y)]
        if not bad:
            break
        for y, x in bad:
            dirt[y, x] = True
    yeni = _dilate8(dirt) & ~_dilate8(m.dirt)
    for name in ('Çiçekler 1', 'Orman parçaları 3', 'Animasyonsuz çalılar', 'Çalılar'):
        m.g[name][yeni] = 0
    _toprak_kenari(m, dirt, random.Random(SEED + 1219), kutu)
    m.dirt = dirt
    return {'cikinti': cik, 'toprak': int(dirt.sum())}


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
    area = WEST if IKI_ADA else main  ## iki adada ev batı yarının ortasında
    inner = (cheb_dist(main, 2) >= 2) & area  ## kıyı karosu değil, kıyıya bitişik değil
    my, mx = np.nonzero(area)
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


## ---------------------------------------------------------------- yaratık kalesi + avlu + toprak yol (IKI_ADA)
def load_castle():
    import json
    data = json.load(open(KALE_JSON, encoding='utf-8'))
    fg = {tsx: g for g, tsx in ((g, src.split('/')[-1]) for g, src in TILESETS)}
    return data['katmanlar'], {name: [(x, y, fg[t] + i) for x, y, t, i in cells] for name, cells in data['hucreler'].items()}


def _thick_line(mask, a, b, half):
    (x0, y0), (x1, y1) = a, b
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    yy, xx = np.mgrid[0:H, 0:W]
    for i in range(n + 1):
        t = i / n
        px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        y_lo, y_hi = int(py - half - 1), int(py + half + 2)
        x_lo, x_hi = int(px - half - 1), int(px + half + 2)
        sub = (xx[y_lo:y_hi, x_lo:x_hi] - px) ** 2 + (yy[y_lo:y_hi, x_lo:x_hi] - py) ** 2 <= half * half
        mask[y_lo:y_hi, x_lo:x_hi] |= sub


def place_castle(m, main):
    """kale doğu yarının en kuzeyine (arkası kıyıya, kapısı güneye); önünde avlu, avludan koridor boyunca batıya toprak yol"""
    global KALE_AT, FORBID, FORCE_DIRT
    order, cells = load_castle()
    inner = (cheb_dist(main, 3) >= 3) & EAST
    ey, ex = np.nonzero(EAST)
    ecx = ex.mean()
    best = None
    for oy in range(2, H - 30):
        for ox in range(4, W - 20):
            x0, x1 = ox + KALE_SOL - 1, ox + KALE_SAG + 1
            if not inner[oy:oy + AVLU[3] + 2, x0:x1 + 1].all():
                continue
            key = (oy, abs(ox + 7 - ecx))
            if best is None or key < best[0]:
                best = (key, ox, oy)
    assert best is not None, 'kale sığmadı'
    _, ox, oy = best
    KALE_AT = (ox, oy)
    for name in order:
        for dx, dy, gid in cells[name]:
            m.g[name][oy + dy, ox + dx] = gid
    wall = m.g['Orman parçaları']
    blk = np.zeros((H, W), bool)
    blk[oy:oy + 8, ox + KALE_SOL:ox + KALE_SAG + 1] = True
    blk[oy + 8:oy + KALE_ALT, ox + 1:ox + 14] = True
    for x in range(ox + KALE_SOL, ox + KALE_SAG + 1):  ## kalenin arkası (kıyıya kadar) da kapalı: arkasında yürüyen kalenin üstünde çizilirdi
        y = oy - 1
        while y >= 0 and main[y, x]:
            blk[y, x] = True
            y -= 1
    wall[blk & (wall == 0)] = WALL_INVIS
    m.occ[max(0, oy - 1):oy + AVLU[3] + 2, ox + KALE_SOL - 1:ox + KALE_SAG + 2] = True
    m.occ |= blk
    yy, xx = np.mgrid[0:H, 0:W]
    ax0, ay0, ax1, ay1 = AVLU
    cxa, cya = ox + (ax0 + ax1) / 2.0, oy + (ay0 + ay1) / 2.0
    dirt = ((xx - cxa) / ((ax1 - ax0) / 2.0 + 0.6)) ** 2 + ((yy - cya) / ((ay1 - ay0) / 2.0 + 0.6)) ** 2 <= 1.0
    c_out, e_out, y0, y1 = SPLIT
    mid = (y0 + y1) / 2.0
    r = random.Random(SEED + 113)
    pts = [(cxa, cya + 2), (e_out + 6, mid + r.uniform(-1, 1))]
    steps = 6
    for i in range(1, steps + 1):  ## koridor boyunca hafif kıvrımlı
        x = e_out + 6 + (c_out - 6 - (e_out + 6)) * i / steps
        pts.append((x, mid + (1.2 * math.sin(i * 1.3 + r.uniform(0, 1)) if i < steps else 0.0)))
    path = np.zeros((H, W), bool)
    for a, b in zip(pts, pts[1:]):
        _thick_line(path, a, b, 2.1)
    dirt |= path
    dirt &= cheb_dist(main, 8) >= 3
    for br in BRIDGES if KOPRU else []:  ## yol köprü ağzına kadar (taş köprü 2026-12-16)
        if br['yon'] == 'y':
            ry0, ry1 = br['y0'], br['y1'] + 1
            for x0_, step in ((br['x0'] - 2, -1), (br['x1'] + 2, 1)):
                x = x0_
                while 0 <= x < W and not dirt[ry0:ry1, x].all():
                    dirt[ry0:ry1, x] |= main[ry0:ry1, x]
                    x += step
        else:
            dirt[br['y0'] - 5:br['y0'], br['x0']:br['x1'] + 1] |= main[br['y0'] - 5:br['y0'], br['x0']:br['x1'] + 1]
    FORCE_DIRT = dirt
    FORBID = _dilate(dirt, 3) | CORR | _dilate(blk, 3)
    FORBID[oy - 2:oy + AVLU[3] + 4, ox + KALE_SOL - 3:ox + KALE_SAG + 4] = True
    return {'kale': (ox, oy), 'yol_hucre': int(dirt.sum())}


## ---------------------------------------------------------------- plato duvarları (4 adet, rastgele yer + biçim)
## Kullanıcı: "duvar engelleri de asimetrik olsun, rasgele yerlerde arkasına saklanabileceğimiz 4 duvar olmalı". Biçimler: L (4 yönden biri,
## kollar ayrı boyda), düz yatay, düz dikey; kalınlık 4 (plato tepesi kenar + dolgu + kenar ister). Kaya hücreleri hareketi ve mermiyi keser.
WALL_KINDS = ['L', 'L', 'yatay', 'dikey']
WALL_GAP = 9          ## duvarların sınır kutuları arası en az (hücre)
WALL_SPAWN_GAP = 9    ## doğuşa en az (hücre)
if IKI_ADA:           ## iki adada her yarı küçük: duvarlar birbirine / doğuşa biraz daha yakın olabilir
    WALL_GAP, WALL_SPAWN_GAP = 6, 7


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
            if FORBID is not None and FORBID[max(0, by0 - 2):by1 + 3, max(0, bx0 - 2):bx1 + 3].any():
                continue
            placed = rects
            boxes.append((bx0, by0, bx1, by1))
            break
        if placed is None and IKI_ADA:  ## iki adada yer dar: sığmayan duvar atlanır
            print('duvar sığmadı, atlandı:', kind)
            continue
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


def build_plateaus(m, shapes, extra=None):
    P = np.zeros((H, W), bool) if extra is None else extra.copy()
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

    cand = list(zip(*np.nonzero(grass_cell & main & ~FOREST_ALL & (shore >= 2) & (shore <= 6))))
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


def _toprak_kenari(m, dirt, r, kutu=None):
    """toprak maskesini "Zemin Çimen"e işler (toprakta boş, çevresinde kenar karosu); kutu (x0, y0, x1, y1): yalnız orası yeniden çizilir, kıyıya dokunmaz"""
    grass = m.g['Zemin Çimen']
    al = np.ones((H, W), bool)
    if kutu is not None:
        al[:] = False
        al[kutu[1]:kutu[3] + 1, kutu[0]:kutu[2] + 1] = True
        al &= m.land & ~m.coast
        grass[al] = GRASS
    g = ~dirt

    def p(x, y):
        return not (0 <= x < W and 0 <= y < H) or g[y, x]

    ## HATA (kullanıcı 2026-11-30: "kenarları yanlış yapmışsın çimenlerle toprağı ayıran kısımların"): halka 4 komşuluydu -> toprağa yalnız
    ## ÇAPRAZ değen çimen hücresi iç köşe karosu (137/138/156/157) almıyor, düz 135 kalıp köşede kare blok bırakıyordu. Artık 8 komşulu.
    ring = _dilate8(dirt) & ~dirt
    for y, x in zip(*np.nonzero(dirt & al)):
        grass[y, x] = 0
    for y, x in zip(*np.nonzero(ring & al)):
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
    return ring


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
    if FORCE_DIRT is not None:  ## kale avlusu + yol (IKI_ADA): önce o, kenar karosunun çizemediği biçimler toprağa katılır
        dirt = FORCE_DIRT.copy()
        for _ in range(12):
            g = ~dirt
            bad = [(y, x) for y, x in zip(*np.nonzero(_dilate8(dirt) & g)) if not _grass_cfg_ok(g, x, y)]
            if not bad:
                break
            for y, x in bad:
                dirt[y, x] = True
        inner &= ~_dilate(dirt, DIRT_GAP)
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
    ring = _toprak_kenari(m, dirt, r)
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


## SAKLANMA ÇALILIĞI (kullanıcı 2026-12-09: "işaretlediğim yerlere saklanılabilecek miktarda saklanılabilir çalılardan ekle"; işaret = iki L
## duvarın dirsek iç köşesi; sonra "çalı duvarla birleşik olsun, iki çalı da aynı şekilde olmasın, biri duvarın etrafını da sarabilir ufaktan
## 1 karakter yürüyüşü boyutu şeklinde"). Ana haritanın L1 "Uzun Yaprak" atlası (saklanma_calilik.tsx: sütun = açık kenar maskesi 1 K / 2 G /
## 4 B / 8 D, satır = varyant 0-3; ana harita da yalnız 0-3'ü kullanır). Açık kenar karosunun o kenarı saydamdır -> duvara (plato tepesi / kaya)
## bakan kenar KAPALI sayılır, çalı duvara dayanır (boşluk kalmaz). Öbek = dirsek köşesine göre elips birleşimi (BRUSH_SHAPES, L'ler soldan
## sağa); 'sar' > 0 ise dikey kolun (tepe + 2 satır kaya) iç yanını ve dibini o genişlikte şeritle dolanır (dış yan YOK: 3. turda kullanıcı
## "sağ kısımdaki çalıları kaldır"). Yalnız düz çimen
## hücresi (toprak geçişi / nesne / su yok), köşeye bağlı tek bileşen kalır; öbeğe değen filiz / çiçek kalıpları bütünüyle silinir.
## KAYA KENARI: kaya yamacının alt satırı (S/WS/ES, alt ~6 px saydam) ve yan sütunu (W/E, ~10 px saydam) çalıya bakıyorsa o kaya hücresi de
## çalılık olur; duvar tarafı AÇIK karo -> yırtık uç kayanın dibinin önüne düşer, araya çimen şeridi girmez (hücre zaten yürünmez).
## PLATO KENARI (3. tur, "duvarla gerçekten birleştir, hala boşluk var"): plato tepesinin yan / alt köşe karosu (L/R ~4 px saydam + koyu kontur,
## BL/BR alt-yan saydam) çalıya bakıyorsa o hücre de çalılık (aynı kural: duvar tarafı açık) -> çalının yırtık ucu platonun kenarına biner.
BRUSH_LAYER = 'Saklanma Çalılığı'
BRUSH_FIRSTGID = 34768
## blobs (bx, by, rx, ry): köşe noktasından duvardan UZAĞA (bx yatay kol boyunca, by dikey kol boyunca) elips merkezi + yarıçapları (hücre)
BRUSH_SHAPES = [
    {'blobs': [(0, 0, 7.6, 3.4), (0, 2, 3.4, 5.2)], 'sar': 0},  ## sol L: yatay kolun altında yassı + dikey kol boyunca inen dil
    {'blobs': [(0, 0, 4.6, 4.2)], 'sar': 2},                    ## sağ L: yuvarlak köşe + dikey kolun iç yanı ve dibini dolanan 2 hücre (1 karakter) şerit
]
BRUSH_MIN = 12
BRUSH_FREE = ('Zemin Toprak', 'Zemin Çimen', 'Çiçekler 1', 'Orman parçaları 3', BRUSH_LAYER)
BRUSH_CLEAR = ('Çiçekler 1', 'Orman parçaları 3')
NB4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
ROCK_EDGE_SIDES = {ROCK['S']: ((0, 1),), ROCK['WS']: ((0, 1), (-1, 0)), ROCK['ES']: ((0, 1), (1, 0)), ROCK['W']: ((-1, 0),), ROCK['E']: ((1, 0),)}
TOP_EDGE_SIDES = {TOP['L']: ((-1, 0),), TOP['R']: ((1, 0),), TOP['BL']: ((-1, 0), (0, 1)), TOP['BR']: ((1, 0), (0, 1))}


def place_brush(m, shapes):
    r = random.Random(SEED + 71)
    top, rock = m.g['Orman parçaları 2'], m.g['Orman parçaları']

    def wall(x, y):
        return 0 <= x < W and 0 <= y < H and (top[y, x] != 0 or (rock[y, x] != 0 and rock[y, x] != WALL_INVIS))

    def ok(x, y):
        if not (0 <= x < W and 0 <= y < H) or m.g['Zemin Çimen'][y, x] != GRASS:
            return False
        return not any(m.g[name][y, x] for _, name in LAYERS if name not in BRUSH_FREE)

    out = {}
    ls = sorted((k for k in shapes if k.endswith('_L')), key=lambda k: shapes[k][0][0])
    for key, spec in zip(ls, BRUSH_SHAPES):
        (hx0, hy0, hx1, hy1), (vx0, vy0, vx1, vy1) = shapes[key]
        down = hy0 == vy0
        left = vx1 == hx1
        sx = -1 if left else 1
        sy = 1 if down else -1
        cx = vx0 - 1 if left else vx1 + 1
        cy = hy1 + 3 if down else hy0 - 1
        want = set()
        for dy in range(13):
            for dx in range(13):
                if any(((dx + 0.5 - bx) / rx) ** 2 + ((dy + 0.5 - by) / ry) ** 2 < 1.0 for bx, by, rx, ry in spec['blobs']):
                    want.add((cx + sx * dx, cy + sy * dy))
        k = spec['sar'] if (down or not IKI_ADA) else 0  ## iki adada L yönü farklı çıkabilir: dirseği altta L'de şerit yok
        if k:
            assert down, ('şerit yalnız dirseği üstte L için', key)
            fy1 = vy1 + 2
            for y in range(vy0, fy1 + k + 1):
                for x in (range(vx0 - k, vx1 + 1) if left else range(vx0, vx1 + k + 1)):
                    if not (vx0 <= x <= vx1 and y <= fy1):
                        want.add((x, y))
        cs = {c for c in want if ok(*c)}
        for _ in range(2):
            for c in list(cs):
                if sum((c[0] + d[0], c[1] + d[1]) in cs for d in NB4) <= 1:
                    cs.discard(c)
        start = (cx, cy) if (cx, cy) in cs else (min(cs, key=lambda c: abs(c[0] - cx) + abs(c[1] - cy)) if cs else None)
        comp = set()
        stack = [start] if start else []
        while stack:
            c = stack.pop()
            if c in comp or c not in cs:
                continue
            comp.add(c)
            stack.extend((c[0] + d[0], c[1] + d[1]) for d in NB4)
        cs = comp
        if len(cs) < BRUSH_MIN:
            out[key] = 0
            continue

        edge = set()
        for y in range(H):
            for x in range(W):
                sides = TOP_EDGE_SIDES.get(int(top[y, x])) if top[y, x] else ROCK_EDGE_SIDES.get(int(rock[y, x]))
                if sides and any((x + d[0], y + d[1]) in cs for d in sides):
                    edge.add((x, y))
        allc = cs | edge

        def closed(x, y, at_edge):
            return (x, y) in allc or (not at_edge and wall(x, y))

        var_of = {}
        for c in sorted(allc, key=lambda c: (c[1], c[0])):
            x, y = c
            e = c in edge
            mask = (0 if closed(x, y - 1, e) else 1) | (0 if closed(x, y + 1, e) else 2) | (0 if closed(x - 1, y, e) else 4) | \
                   (0 if closed(x + 1, y, e) else 8)
            banned = {var_of.get((x - 1, y)), var_of.get((x, y - 1))}
            v = r.choice([q for q in range(4) if q not in banned])
            var_of[c] = v
            m.g[BRUSH_LAYER][y, x] = BRUSH_FIRSTGID + v * 16 + mask
        for name in BRUSH_CLEAR:
            g = m.g[name]
            stack = [c for c in cs if g[c[1], c[0]]]
            while stack:
                x, y = stack.pop()
                if not g[y, x]:
                    continue
                g[y, x] = 0
                for dx, dy in NB4:
                    if 0 <= x + dx < W and 0 <= y + dy < H and g[y + dy, x + dx]:
                        stack.append((x + dx, y + dy))
        out[key] = (len(cs), len(edge))
    return out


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


def render(m, zemin=(0, 0, 0, 255)):
    root = ET.Element('map')
    for fg, src in TILESETS:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts = tmxlib.Tilesets(root)
    canvas = Image.new('RGBA', (W * T, H * T), zemin)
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
    for x, y in BRIDGE_DECK_CELLS + BRIDGE_LAND_CELLS:
        water[y * T:(y + 1) * T, x * T:(x + 1) * T] = False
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


## SİLAH STANDLARI (2026-12-15, kullanıcı görseli: koridorun batı ağzının kuzey ve güney kenarı, "silah yerleştirme sistemi için sihirli standa
## benzer birşey"): her biri 2x2 hücre çimen (kıyıdan en az 1 hücre, yoldan uzak); üstündeki / değen süs nesneleri tümüyle silinir.
## Oyunda sahne düğümü olarak kurulur (scripts/weapon_stands.gd), karo değil. En sonda çağrılır: önceki rastgele sıralar aynı kalır.
STANDS = []


def place_stands(m, main):
    global STANDS
    c_out, e_out, y0, y1 = SPLIT
    rock = m.g['Orman parçaları'] != 0
    walk = main & ~m.coast & ~rock
    d = cheb_dist(walk, 4)
    dirt = _dilate(FORCE_DIRT, 1) if FORCE_DIRT is not None else np.zeros((H, W), bool)
    mid = (y0 + y1) // 2

    def ok(x, y):
        return all(d[yy, xx] >= 1 and not dirt[yy, xx] for yy in (y - 1, y) for xx in (x, x + 1))

    out = []
    for ys in (range(mid, y0 - 6, -1), range(mid + 1, y1 + 6)):
        found = None
        for y in ys:
            bx = BRIDGES[0]['x0'] - 1 if KOPRU and BRIDGES else c_out - 2
            for x in (bx - 2, bx - 3, bx - 1, bx - 4, bx - 5):
                if ok(x, y):
                    found = (x, y)
                    break
            if found:
                break
        assert found, 'silah standı yeri bulunamadı'
        out.append(found)
    removed = 0
    for x, y in out:
        cover = {(xx, yy) for xx in range(x - 1, x + 3) for yy in range(y - 2, y + 2)}
        for name in SWAP_CLEAR_LAYERS:
            g = m.g[name]
            stack = [(cx, cy) for cx, cy in cover if g[cy, cx]]
            seen = set()
            while stack:
                cx, cy = stack.pop()
                if (cx, cy) in seen or not (0 <= cx < W and 0 <= cy < H) or not g[cy, cx]:
                    continue
                seen.add((cx, cy))
                stack += [(cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)]
            for cx, cy in seen:
                g[cy, cx] = 0
            removed += len(seen)
        for name in ('Çiçekler 1', 'Filizler'):
            if name in m.g:
                for xx, yy in cover:
                    m.g[name][yy, xx] = 0
    STANDS = out
    return {'standlar': out, 'silinen_sus': removed}


## ÜS KULELERİ (2026-12-16, kullanıcı: "koridor sonunda üs adasının girişine 2 adet kule"): koridorun doğu ağzında yolun kuzey ve güney
## kenarı. Kule sahne düğümüdür (scripts/base_tower.gd); burada yalnız yer seçilir ve görselin kapladığı hücrelerdeki süsler silinir.
KALE_TABANLARI = []   ## us_suru.place: (hücre x, y, en, boy, taban px) - derinlik
TOWERS = []
KULELER_PX = None   ## us_suru.place: kulelerin surla bitişik son yeri (px)
KULE_EN = 2
KULE_BOY = 7


def place_towers(m, main):
    global TOWERS
    c_out, e_out, y0, y1 = SPLIT
    rock = m.g['Orman parçaları'] != 0
    walk = main & ~m.coast & ~rock
    d = cheb_dist(walk, 4)
    dirt = _dilate(FORCE_DIRT, 1) if FORCE_DIRT is not None else np.zeros((H, W), bool)
    mid = (y0 + y1) // 2

    def ok(x, y):
        return all(d[yy, xx] >= 1 and not dirt[yy, xx] for yy in (y - 1, y) for xx in range(x - KULE_EN, x + KULE_EN))

    out = []
    if KOPRU and BRIDGES:  ## kullanıcı 2026-12-16 "kulelerin pozisyonu simetrik değil": aynı sütun, gövdeler yola eşit uzaklıkta
        br = BRIDGES[0]
        bx = br['x1'] + 1
        for x in (bx + 3, bx + 4, bx + 2, bx + 5, bx + 6, bx + 7):
            for yn in range(br['y0'] - 2, br['y0'] - 8, -1):
                ys_ = br['y0'] + br['y1'] + KULE_BOY - 2 - yn
                if ok(x, yn) and ok(x, ys_):
                    out = [(x, yn), (x, ys_)]
                    break
            if out:
                break
        assert out, 'simetrik kule yeri bulunamadı'
    for ys in (() if out else (range(mid - 3, y0 - 6, -1), range(mid + 4, y1 + 6))):
        found = None
        for y in ys:
            bx = e_out
            for x in (bx + 3, bx + 4, bx + 2, bx + 5, bx + 6):
                if ok(x, y):
                    found = (x, y)
                    break
            if found:
                break
        assert found, 'kule yeri bulunamadı'
        out.append(found)
    removed = 0
    for x, y in out:
        cover = {(xx, yy) for xx in range(x - KULE_EN - 1, x + KULE_EN + 1) for yy in range(y - KULE_BOY, y + 1)}
        for name in SWAP_CLEAR_LAYERS:
            g = m.g[name]
            stack = [(cx, cy) for cx, cy in cover if 0 <= cx < W and 0 <= cy < H and g[cy, cx]]
            seen = set()
            while stack:
                cx, cy = stack.pop()
                if (cx, cy) in seen or not (0 <= cx < W and 0 <= cy < H) or not g[cy, cx]:
                    continue
                seen.add((cx, cy))
                stack += [(cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)]
            for cx, cy in seen:
                g[cy, cx] = 0
            removed += len(seen)
        for name in ('Çiçekler 1', 'Filizler'):
            if name in m.g:
                for xx, yy in cover:
                    if 0 <= xx < W and 0 <= yy < H:
                        m.g[name][yy, xx] = 0
    TOWERS = out
    return {'kuleler': out, 'silinen_sus': removed}


def write_meta(path):
    sx, sy = SPAWN
    lines = ['extends RefCounted', '', '',  ## oyun kodunda yorum yok (madde 994); koordinatlar dünya pikseli
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % (PX0, PY0, PW, PH),
             'const SPAWN := Vector2(%d, %d)' % (sx * T + 8, sy * T + 8)]
    if IKI_ADA:
        ox, oy = KALE_AT
        a0, b0, a1, b1 = DOGUS_ALANI
        lines.append('const YARATIK_USSU := Rect2(%d, %d, %d, %d)' % ((ox + a0) * T, (oy + b0) * T, (a1 - a0 + 1) * T, (b1 - b0 + 1) * T))
        lines.append('const KALE := Rect2(%d, %d, %d, %d)' % ((ox + KALE_SOL) * T, oy * T, (KALE_SAG - KALE_SOL + 1) * T, (KALE_ALT + 1) * T))
        lines.append('const SILAH_STANDLARI: Array[Vector2] = [%s]' % ', '.join('Vector2(%d, %d)' % ((x + 1) * T, (y + 1) * T) for x, y in STANDS))
        lines.append('const KULELER: Array[Vector2] = [%s]' % ', '.join('Vector2(%d, %d)' % p for p in (KULELER_PX or [(x * T, (y + 1) * T) for x, y in TOWERS])))
        lines.append('const KALE_TABANLARI: Array = [%s]' % ', '.join('[Rect2i(%d, %d, %d, %d), %d]' % t for t in KALE_TABANLARI))
        rects = []
        for f in FORESTS:
            fy, fx = np.nonzero(f)
            rects.append('Rect2(%d, %d, %d, %d)' % (fx.min() * T, fy.min() * T, (fx.max() - fx.min() + 1) * T, (fy.max() - fy.min() + 1) * T))
        lines.append('const ORMANLAR: Array[Rect2] = [%s]' % ', '.join(rects))
        lines.append('const ORMAN_KAMPLARI: Array[Vector2] = [%s]' % ', '.join('Vector2(%d, %d)' % (x * T + 8, y * T + 8) for x, y in FOREST_CAMPS))
        lines.append('const ORMAN_AGACLARI: Array = [%s]' % ', '.join('[Vector2(%g, %g), [%s]]' % (tx, ty, ', '.join('Vector2i(%d, %d)' % c for c in cells)) for tx, ty, cells in FOREST_TREES))
        lines.append('const ORMAN_KUTULARI: Array[Vector2] = [%s]' % ', '.join('Vector2(%d, %d)' % (x * T + 8, y * T + 12) for x, y in FOREST_CRATES))
        lines.append('const ORMAN_BOSS_ALANLARI: Array[Vector2] = [%s]' % ', '.join('Vector2(%d, %d)' % (cx * T, cy * T) for cx, cy, _rx, _ry in FOREST_BOSS))
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def main():
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    land, mainland, n_islets = plan_island()
    m = Map()
    house_box = place_house(m, mainland)
    if IKI_ADA:
        print('yaratık kalesi + avlu + yol (2026-12-15): %s' % place_castle(m, mainland))
        np.logical_or(FORCE_DIRT, boss_dirt(), out=FORCE_DIRT)
    shapes = place_walls(ISLAND)
    build_plateaus(m, shapes, ridge_mask(mainland) if IKI_ADA else None)
    n_south, n_sub = build_island(m, land)
    n_lily = place_lilies(m)
    if IKI_ADA:
        print('orman kampları (2026-12-15): %d' % pick_forest_camps(m))
    toprak = carve_dirt(m) if '--toprak-yok' not in sys.argv else {}
    print('toprak alanları (madde 824): %s' % toprak)
    counts = place_decor(m, mainland)
    if IKI_ADA:
        print('iki orman (2026-12-15): %s' % place_forest(m))
        print('orman kutuları (2026-12-15): %d' % pick_forest_crates(m))
    build_ground(m)
    build_walls(m, mainland)
    sus = place_sus(m) if '--sus-yok' not in sys.argv else {}
    print('süs serpiştirme (madde 821): %s' % sus)
    if not IKI_ADA:
        print('rıhtım + sandal (madde 867): %s' % place_dock(m))  ## en sonda: önceki adımların rastgele sırası (ve haritanın geri kalanı) aynen kalır
    print('hamam evi (2026-12-05): eski evin yerine, silinen süs karosu %d' % swap_house(m))
    print('saklanma çalılığı (2026-12-09, L dirsekleri): %s' % place_brush(m, shapes))
    if IKI_ADA:
        if KOPRU:
            print('köprü ağızları (2026-12-18): %s' % kopru_agizlari(m))
            print('ahşap köprü (2026-12-18): %s' % place_bridges(m))
        print('silah standları (2026-12-15): %s' % place_stands(m, mainland))
        print('üs kuleleri (2026-12-16): %s' % place_towers(m, mainland))
        for x, y in BRIDGE_ENGEL:
            if m.land[y, x] and not m.g['Orman parçaları'][y, x]:
                m.g['Orman parçaları'][y, x] = WALL_INVIS
        tabanlar, bilgi = us_suru.place(m, mainland, sys.modules[__name__])  ## en sonda: önceki rastgele sıralar aynı kalır
        KALE_TABANLARI.extend(tabanlar)
        print('üs suru + taş zemin (2026-12-18): %s' % bilgi)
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
        if not IKI_ADA:
            print('SONRA ÇALIŞTIR: cimen_patika.py --write (üst çimen + patikalar, madde 1540; bu yazım onları sildi)')
        write_meta(META_PATH)
        water_mask(m).save(WATER_MASK_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


if __name__ == '__main__':
    main()
