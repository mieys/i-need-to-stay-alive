# ÇÖL YARIMADASI (col_ada) üreteci - 2. küçük harita (docs/ada_haritalari/PLAN.md Aşama 2, 2026-12-03).
# Kullanıcı: "çöl bir yarımada olsun ancak ada büyüklüğünde sınırları olsun diğer kısımları kapalı olsun".
# YARIMADA: anakaraya bağlı bir burun. Oynanır alan = burun (ada boyutu, ~1,1x = ~2900 yürünür hücre); anakara tarafı geçilmez kaya
# yamacıyla kapalı (anakara görünür ama girilmez), öteki yanlar deniz (yaratıklar ada gibi denizden yürüyerek gelir).
# Ada şekil yardımcıları tools/dort_kose/gen_dort_kose.py'den IMPORT edilir (adanın çıktısı değişmesin diye o dosyaya dokunulmaz).
#
# Kullanıcının seçtiği silüet: A (kuzeyden inen burun; doğu koyu madde 938'de kaldırıldı - kiteleme).
#
# ÇİZİM: Altın Kumlar'ın (tools/col/gen_col.py) karoları ve fonksiyonları - modül olarak import edilir, harita boyutu / doğuş / yoğunluk
# globalleri bu haritanınkiyle EZİLİR (Altın Kumlar'ın çıktısı değişmez; büyük haritanın bölgelerine bağlı yerleşimler burada yeniden yazıldı).
# Deniz = çöl setinin su karosu + kum kıyısı (ana haritanın su shader'ı, bake), anakara = geçilmez kaya şeridi (Altın Kumlar'ın dış şeridi gibi
# "Orman parçaları" görünmez engel + sık kaya). EV = ana haritanın kütük evi (Harita.tmx karoları AYNI firstgid'le, çöl setleri GID_OFFSET'ten).
#
# Kullanım (proje kökünden):
#   python -I tools/col_ada/gen_col_ada.py --siluet   -> tools/col_ada/out/siluet.png (silüet seçenekleri + ölçek için mevcut ada)
#   python -I tools/col_ada/gen_col_ada.py            -> önizleme + rapor (tools/col_ada/out/), TMX'e yazmaz
#   python -I tools/col_ada/gen_col_ada.py --write    -> harita/col_ada.tmx + assets/ui/minimap_col_ada.png + scripts/col_ada_meta.gd +
#                                                        assets/map/col_ada_su_derinlik.png (md5 kapısı; --force ezer)
#   Sonra: Godot --headless --path . --import ; Godot --headless --path . -s tools/col_ada/bake_col_ada.gd ; su dokusu `tools/gen_su_dokusu.gd -- col_ada`
import hashlib
import math
import os
import random
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dort_kose'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'col'))
import gen_dort_kose as D  # noqa: E402
import gen_col as C  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'col_ev'))
import gen_col_ev as CE  # noqa: E402
## ÇÖL EVİ (2026-12-05): eski kütük evin yerine craftpix cam ustası evi (tools/col_ev/gen_col_ev.py, kendi karo seti). Yeri eskisinin
## kutusundan: KAPI SÜTUNU ve TABAN SATIRI aynı (doğuş / yol / çit kapısı kaymaz), ev 1 satır yüksek. firstgid Harita.tmx setlerinin
## (en büyük ~34768) üstünde, GID_OFFSET'in altında.
EV_FIRSTGID = 43000

OUT_DIR = os.path.join(HERE, 'out')
HDIR = os.path.join(ROOT, 'harita')
TMX_PATH = os.path.join(HDIR, 'col_ada.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim.md5')
MINIMAP_PATH = os.path.join(ROOT, 'assets', 'ui', 'minimap_col_ada.png')
META_PATH = os.path.join(ROOT, 'scripts', 'col_ada_meta.gd')
WATER_MASK_PATH = os.path.join(ROOT, 'assets', 'map', 'col_ada_su_derinlik.png')
## madde 938: geçilmez anakaraya KUM PERDESİ (oyunda scripts/sinir_karartma.gd, profil "sinir_karartma"). İlk sürüm siyah karartmaydı
## (5 hücre ease-out, 0,88) - kullanıcı "bunu beğenmedim", prototiplerden (tools/col_ada/proto_sinir.py) D "kum perdesi" seçildi.
KARARTMA_PATH = os.path.join(ROOT, 'assets', 'map', 'col_ada_sinir_karartma.png')
KARARTMA_PX = 4         ## teksel / hücre (sinir_karartma.gd ölçeği 16 / KARARTMA_PX)
KARARTMA_RENK = (218, 198, 160)  ## açık toz rengi; prototip D'nin (renksizleştir %50 + (222,196,150) %62) düz alfa karşılığı, fark ~3/255
KARARTMA_MAX = 0.62     ## en yoğun alfa (arazi silik seçilir)
KARARTMA_ADIM = 4.0     ## hücre: sınırdan bu kadar içeride tam yoğun (smoothstep)
SECIM = 'A'
GID_OFFSET = 50000        ## çöl setlerinin ilk firstgid'i (Harita.tmx'in en büyüğü 34768 + karo sayısı; ev karoları kendi firstgid'iyle)
RX, RY = D.RX, D.RY       ## dış çerçeve (ana harita / ada ile aynı)
SEED = 20261203
TARGET_WALK = 2900        ## yürünür hücre (kıyı karosu hariç); ada 68x39 = 2652 -> ~1,1x
CW, CH = 240, 190         ## çalışma tuvali (sonra kırpılır)
SEA_MARGIN = D.SEA_MARGIN

## Silüet seçenekleri. deniz: burnun denize uzandığı yön (anakara tersinde). ra / rb: burnun deniz yönündeki / yanlardaki yarıçap çarpanı.
## cik: burun merkezinin anakara kıyısından denize çıkma payı (ra cinsinden; büyük = burun daha çok denizde).
## koy: (deniz yönünden açı derece, merkezden uzaklık, yarıçap) normalize burun koordinatında - burnun omzuna oyulan koy.
SECENEKLER = [
    ## madde 938 (kullanıcı 2026-12-03: "adada körfez olmasından hoşlanmadım oyuncuların yaratıkları kitelemesi zor oluyor"): A'nın doğu koyu
    ## kaldırıldı (eski: koy=(-55.0, 0.92, 0.46); yan eksen (-dy, dx): deniz güneyken + = batı)
    dict(k='A', ad='Kuzeyden inen burun (koysuz)', deniz=(0.0, 1.0), ra=1.05, rb=1.30, cik=0.42, koy=None, tohum=1),
    dict(k='B', ad='Batıdan uzanan uzun burun', deniz=(1.0, 0.0), ra=1.60, rb=0.92, cik=0.38, koy=None, tohum=2),
    dict(k='C', ad='Köşe yarımadası (anakara KB)', deniz=(0.6, 0.8), ra=1.30, rb=1.05, cik=0.40, koy=(-60.0, 0.95, 0.34), tohum=3),
]


def _norm(v):
    n = math.hypot(*v)
    return (v[0] / n, v[1] / n)


def peninsula_shape(opt, s):
    """(burun maskesi P, anakara maskesi M) - P: ada şekli (harmonikler + tümsekler) deniz yönüne yatırılmış; M: P merkezinin cik*ra
    gerisinden geçen dalgalı kıyı çizgisinin arkası."""
    r = random.Random(SEED + 101 * opt['tohum'])
    dx, dy = _norm(opt['deniz'])
    px, py = -dy, dx  ## yan eksen
    cx, cy = CW / 2.0, CH / 2.0
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    a = (xx - cx) * dx + (yy - cy) * dy   ## deniz yönünde
    b = (xx - cx) * px + (yy - cy) * py   ## yanlarda
    ra, rb = s * opt['ra'], s * opt['rb']
    u, v = a / ra, b / rb
    th = np.arctan2(v, u)
    harm = [(k, amp * r.uniform(0.7, 1.0), r.uniform(0, math.tau)) for k, amp in ((2, 0.08), (3, 0.07), (4, 0.04), (5, 0.03), (7, 0.015))]
    rad = 1.0 + sum(am * np.cos(k * th + ph) for k, am, ph in harm)
    for ang, amp, wid in ((r.uniform(-1.2, 1.2), 0.16, 0.30), (r.uniform(-1.4, 1.4), -0.10, 0.25)):
        d = np.angle(np.exp(1j * (th - ang)))
        rad = rad + amp * np.exp(-(d / wid) ** 2)
    rad = rad + 0.025 * np.sin(11 * th + 1.3) + 0.02 * np.sin(17 * th + 0.4)
    P = np.hypot(u, v) <= rad
    if opt['koy']:
        ka, kd, kr = opt['koy']
        ka = math.radians(ka)
        bu, bv = math.cos(ka) * kd, math.sin(ka) * kd
        kth = np.arctan2(v - bv, u - bu)
        krad = kr * (1.0 + 0.10 * np.cos(3 * kth + 0.7) + 0.05 * np.cos(5 * kth + 2.1))
        P &= np.hypot(u - bu, v - bv) > krad
    ## anakara: dalgalı kıyı çizgisi, burun merkezinin cik*ra gerisinde
    wob = sum(r.uniform(1.5, 3.0) * np.sin(b / r.uniform(9.0, 22.0) + r.uniform(0, math.tau)) for _ in range(3))
    M = a < (-opt['cik'] * ra + wob)
    return P, M


def walkable(P, M):
    land = P | M
    coast = D.edge_mask(land)
    return P & ~coast, land, coast


def plan_peninsula(opt):
    lo, hi = 10.0, 60.0
    for _ in range(28):
        mid = (lo + hi) / 2
        P, M = peninsula_shape(opt, mid)
        if int(walkable(P, M)[0].sum()) < TARGET_WALK:
            lo = mid
        else:
            hi = mid
    P, M = peninsula_shape(opt, (lo + hi) / 2)
    land = D.tidy(P | M)
    closed0 = M & ~P & land
    Pn = land & ~closed0
    lab, sizes = D.components(Pn)
    cy, cx = CH // 2, CW // 2
    pid = lab[cy, cx] if lab[cy, cx] else max(sizes, key=sizes.get)
    mainP = lab == pid
    closed = land & ~mainP  ## anakara (burunla bağlantısı kopan kırıntılar da kapalı sayılır)
    coast = D.edge_mask(land)
    walk = mainP & ~coast
    return dict(land=land, P=mainP, closed=closed, coast=coast, walk=walk)


def place_house_mask(walk):
    house = D.load_house()
    hw, hh = D.HOUSE_SRC[2] - D.HOUSE_SRC[0] + 1, D.HOUSE_SRC[3] - D.HOUSE_SRC[1] + 1
    inner = D.cheb_dist(walk, 3) >= 2
    my, mx = np.nonzero(walk)
    gcx, gcy = mx.mean(), my.mean()
    Mg = D.HOUSE_MARGIN
    best = None
    for hy in range(Mg, CH - hh - Mg):
        for hx in range(Mg, CW - hw - Mg):
            if not inner[hy - Mg:hy + hh + Mg, hx - Mg:hx + hw + Mg].all():
                continue
            d = math.hypot(hx + hw / 2 - gcx, hy + hh / 2 - gcy)
            if best is None or d < best[0]:
                best = (d, hx, hy)
    if best is None:
        return None, None
    _, hx, hy = best
    door = sorted(house['ev kapı'])
    door_dx = int(round(sum(c[0] for c in door) / len(door)))
    return (hx, hy, hx + hw - 1, hy + hh - 1), (hx + door_dx, hy + hh + 1)


def place_features(plan, house_box, tohum):
    """vaha (yürünmez küçük göl + çimen halkası) + rüzgâr oyması kaya sütunları (siper) - yalnız önizleme işaretleri"""
    r = random.Random(SEED + 7 * tohum)
    walk = plan['walk']
    dist = D.cheb_dist(walk, 12)
    hx0, hy0, hx1, hy1 = house_box
    hcx, hcy = (hx0 + hx1) / 2.0, (hy0 + hy1) / 2.0
    cand = [(x, y) for y, x in zip(*np.nonzero(dist >= 7)) if math.hypot(x - hcx, y - hcy) >= 16]
    oasis = None
    if cand:
        cand.sort(key=lambda p: -math.hypot(p[0] - hcx, p[1] - hcy))
        oasis = cand[r.randrange(max(1, len(cand) // 4))]
    pillars = []
    cand = [(x, y) for y, x in zip(*np.nonzero(dist >= 3))
            if not (hx0 - 6 <= x <= hx1 + 6 and hy0 - 6 <= y <= hy1 + 8)
            and (oasis is None or math.hypot(x - oasis[0], y - oasis[1]) >= 8)]
    r.shuffle(cand)
    for x, y in cand:
        if len(pillars) >= SUTUN_YER:
            break
        if all(math.hypot(x - qx, y - qy) >= SUTUN_ARALIK for qx, qy in pillars):
            pillars.append((x, y))
    return oasis, pillars


def place_islets(plan, tohum):
    r = random.Random(SEED + 13 * tohum)
    land = plan['land']
    near = D.cheb_dist(~land, 14)  ## denizin karaya uzaklığı
    P = plan['P']
    ys, xs = np.nonzero(P)
    x0, x1, y0, y1 = xs.min() - SEA_MARGIN, xs.max() + SEA_MARGIN, ys.min() - SEA_MARGIN, ys.max() + SEA_MARGIN
    islets = np.zeros_like(land)
    yy, xx = np.mgrid[0:CH, 0:CW]
    n = 0
    for _ in range(500):
        if n >= 2:
            break
        x, y = r.randint(x0, x1), r.randint(y0, y1)
        if not (0 <= x < CW and 0 <= y < CH) or land[y, x] or not (6 <= near[y, x] <= 10):
            continue
        rr = r.uniform(1.8, 2.8)
        blob = np.hypot((xx - x) / (rr * 1.3), (yy - y) / rr) <= 1.0
        if (blob & (near < 5)).any() or (blob & D._dilate(islets, 5)).any():
            continue
        islets |= blob
        n += 1
    return islets


## ---------------------------------------------------------------- önizleme
C_SEA, C_SHALLOW = (38, 84, 116), (62, 128, 146)
C_SAND, C_COAST = (226, 200, 140), (240, 220, 168)
C_CLOSED, C_CLIFF = (172, 136, 90), (112, 78, 54)
C_HOUSE, C_SPAWN = (150, 64, 44), (255, 255, 255)
C_OASIS, C_GRASS, C_PILLAR = (60, 150, 160), (118, 158, 74), (92, 62, 44)
PXC = 3  ## önizleme: hücre başına piksel


def _font(size):
    for f in ('arial.ttf', 'C:/Windows/Fonts/arial.ttf'):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def render_option(plan, islets, house_box, spawn, oasis, pillars):
    land = plan['land'] | islets
    img = np.zeros((CH, CW, 3), np.uint8)
    img[:] = C_SEA
    shallow = (D.cheb_dist(~land, 3) <= 2) & ~land
    img[shallow] = C_SHALLOW
    img[land] = C_SAND
    img[plan['coast'] & ~plan['closed']] = C_COAST
    img[islets & D.edge_mask(islets)] = C_COAST
    img[plan['closed']] = C_CLOSED
    cliff = plan['closed'] & D._dilate(plan['P'], 2)
    img[cliff] = C_CLIFF
    if oasis:
        yy, xx = np.mgrid[0:CH, 0:CW]
        e = np.hypot((xx - oasis[0]) / 3.6, (yy - oasis[1]) / 2.6)
        img[(e <= 1.9) & plan['walk']] = C_GRASS
        img[e <= 1.0] = C_OASIS
    for x, y in pillars:
        img[y - 1:y + 1, x - 1:x + 1] = C_PILLAR
    if house_box:
        x0, y0, x1, y1 = house_box
        img[y0:y1 + 1, x0:x1 + 1] = C_HOUSE
    ys, xs = np.nonzero(plan['P'])
    bx0, bx1, by0, by1 = xs.min() - SEA_MARGIN, xs.max() + SEA_MARGIN, ys.min() - SEA_MARGIN, ys.max() + SEA_MARGIN
    cx0, cy0 = max(0, bx0 - 8), max(0, by0 - 8)
    cx1, cy1 = min(CW, bx1 + 9), min(CH, by1 + 9)
    crop = Image.fromarray(img[cy0:cy1, cx0:cx1], 'RGB').resize(((cx1 - cx0) * PXC, (cy1 - cy0) * PXC), Image.NEAREST)
    dr = ImageDraw.Draw(crop)
    ## oyun alanı (burun kutusu + deniz payı) çerçevesi
    dr.rectangle([(bx0 - cx0) * PXC, (by0 - cy0) * PXC, (bx1 - cx0 + 1) * PXC - 1, (by1 - cy0 + 1) * PXC - 1], outline=(255, 255, 255))
    if spawn:
        sx, sy = (spawn[0] - cx0) * PXC + PXC // 2, (spawn[1] - cy0) * PXC + PXC // 2
        dr.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=C_SPAWN)
    return crop


def render_ada():
    out, outm, _n = D.plan_island()
    img = np.zeros((D.H, D.W, 3), np.uint8)
    img[:] = C_SEA
    img[(D.cheb_dist(~out, 3) <= 2) & ~out] = C_SHALLOW
    img[out] = C_SAND
    img[D.edge_mask(out)] = C_COAST
    x0, y0 = max(0, D.PX0 - 8), max(0, D.PY0 - 8)
    x1, y1 = min(D.W, D.PX0 + D.PW + 8), min(D.H, D.PY0 + D.PH + 8)
    crop = Image.fromarray(img[y0:y1, x0:x1], 'RGB').resize(((x1 - x0) * PXC, (y1 - y0) * PXC), Image.NEAREST)
    dr = ImageDraw.Draw(crop)
    dr.rectangle([(D.PX0 - x0) * PXC, (D.PY0 - y0) * PXC, (D.PX0 - x0 + D.PW) * PXC - 1, (D.PY0 - y0 + D.PH) * PXC - 1], outline=(255, 255, 255))
    walk = int((outm & ~D.edge_mask(out)).sum())
    return crop, walk


def siluet():
    os.makedirs(OUT_DIR, exist_ok=True)
    panels = []
    ada_img, ada_walk = render_ada()
    for opt in SECENEKLER:
        plan = plan_peninsula(opt)
        house_box, spawn = place_house_mask(plan['walk'])
        oasis, pillars = place_features(plan, house_box, opt['tohum']) if house_box else (None, [])
        islets = place_islets(plan, opt['tohum'])
        walk = int(plan['walk'].sum())
        ys, xs = np.nonzero(plan['P'])
        print('%s %s: yürünür %d (ada x%.2f), burun kutusu %dx%d, ev %s, vaha %s, sütun %d' % (
            opt['k'], opt['ad'], walk, walk / float(ada_walk), xs.max() - xs.min() + 1, ys.max() - ys.min() + 1,
            'SIĞMADI' if house_box is None else house_box, oasis, len(pillars)))
        panels.append(('%s - %s' % (opt['k'], opt['ad']), render_option(plan, islets, house_box, spawn, oasis, pillars)))
    panels.append(('Mevcut ada (ölçek için, aynı büyütme)', ada_img))
    print('mevcut ada yürünür %d' % ada_walk)
    font = _font(15)
    pad, lab = 10, 22
    cw = max(p[1].width for p in panels)
    chh = max(p[1].height for p in panels)
    sheet = Image.new('RGB', (2 * cw + 3 * pad, 2 * (chh + lab) + 3 * pad), (28, 28, 30))
    dr = ImageDraw.Draw(sheet)
    for i, (title, im) in enumerate(panels):
        gx, gy = i % 2, i // 2
        x = pad + gx * (cw + pad)
        y = pad + gy * (chh + lab + pad)
        dr.text((x, y), title, fill=(235, 235, 235), font=font)
        sheet.paste(im, (x, y + lab))
    path = os.path.join(OUT_DIR, 'siluet.png')
    sheet.save(path)
    print('yazıldı:', path, sheet.size)


## ================================================================ HARİTA (seçilen silüet, çöl karolarıyla)
## Yoğunluklar (Altın Kumlar'ın YOGUNLUK'u 243x243 oyun alanı için; burada ~2900 yürünür hücre). Hücre başına olasılıklar aynen kalır.
## madde 939 (kullanıcı 2026-12-03: "yarımadada çok engel var engelleri azalt ve ortadaki su olmasın"): vaha (göl + çimen + palmiye) YOK,
## engel nesneleri azaldı - eski: kaya 9, kaktus 12, tek_agac 4, sütun kümesi 10 yer x (1 + 1-3 eşlikçi), aralık 9. Düz yer süsleri aynı.
VAHA = False
## madde 940 (kullanıcı 2026-12-03: "duvarı ve kumdan kaleleri falan boşverip sınırları çitlerle kapatsak arka tarafını da hafif kalabalık
## rasgele çöl malzemeleriyle doldursak" -> prototip tools/col_ada/proto_cit.py, "perdeli iyi ama çitler daha iyi eklenmeli eksik yerler var"):
## CIT = yarımada-anakara sınırı ahşap çit ("Çit/Çit", harita/col/c_cit.png ana evin exterior.png çitinden HÜCRE ORTALI yeniden kesim), anakara
## sık kaya sütunu yerine karışık seyrek çöl malzemesi (place_band_mix), yarımadada kaya sütunu / tek kaya yok, duvar hizalama KAPALI
## (seyrek arka malzemede anakara kenarını açıyordu -> çitin arkasına geçilirdi).
CIT = True
CIT_TOL = 1               ## komşu sınır sütunlarının taban farkı bu kadarsa aynı düz çit parçası (çit en fazla 1 hücre öne çıkar)
CIT_MIN, CIT_MAX = 2, 20  ## düz çit parçası uzunluğu
CIT_ARALIK = 3            ## arka malzeme kök aralığı (hücre)
CIT_KIYI = 1              ## çitin uçları kıyı karosuna bu kadar hücre uzar (uçta boş kum kalmasın; fazlası kıyı boyunca çit çeker)
CIT_GERI = 3              ## arka malzeme / anakara ölü ağaçları sınırdan bu kadar geride başlar (çitin önüne taşmasın)
## madde 942 (kullanıcı 2026-12-03: "şurdan şöyle yukarı doğru asimetrik bir şekilde konvoyun geçebileceği genişlikte bir yol yapmanı istiyorum
## (burası başka haritaya geçiş yolu gibi olacak ama sadece bossu kesince geçilebilecek)"; hangi boss -> K10 final): en uzun düz çit parçasının
## ortasından kuzeye kıvrılan, iki yanı çitli YOL; ağzında KAPI ("Çit/Kapı" katmanı, kanat hücreleri orman duvarında). Zaferde scripts/zafer_kapisi.gd açar.
YOL = CIT
YOL_GEN = 6               ## kapı / yolun en dar yeri (konvoy arabası 5 hücrelik koridor ister: world_event_manager.gd)
YOL_EK = 2                ## her kenar ayrı ayrı bu kadar dışa açılabilir (asimetri)
YOL_SALINIM = 5           ## yol ekseni kapı ekseninden en çok bu kadar sapar
YOL_ARALIK = 6            ## eksen kontrol noktası aralığı (satır)
YOL_TOHUM = 942
## yol (oyun alanı içi) + kapı kanatları zafere dek orman katmanında BU karoyla duvar (sınır duvarı C.BLOCKER_TILE'dan ayrı): kapı kapalıyken
## yol görev noktası / doğuş / ada güvenliği için kapalı cep değil DUVAR; scripts/zafer_kapisi.gd zaferde bu karonun tüm hücrelerini siler
YOL_KILIT = ('taban', (0, 0))
## madde 943 (kullanıcı 2026-12-04: "ama yol at arabası yolu gibi görünmüyor taşlı bir yol falan eklemeyi dener misin" -> prototip
## tools/col_ada/proto_yol.py, seçim "A yuvarlak taş"): çitli koridorun ortasında yol ekseni boyunca yumuşak kıvrılan ARNAVUT KALDIRIMI
## şeridi ("Yer/Yol", harita/col/c_yol.png + "Çöl yol.tsx", her çalıştırmada yeniden kesilir). Taş = ana haritanın yol paketi (depo DIŞI:
## Harita içerikleri/Yollar/PNG_Tiled) Road5_ground kesintisiz orta karosu, dünya ızgarasına hizalı; şeridin içinde MERKEZİ kalan taşlar
## tutulur (kenar taş taş girintili), kenara paketin koyu toprak çizgisi. Kapının güneyinde YOL_TAS_UZANTI satır burna taşar, yuvarlak biter.
YOL_TAS = YOL
YOL_TAS_PNG_SRC = os.path.normpath(os.path.join(ROOT, '..', 'Harita içerikleri', 'Yollar', 'PNG_Tiled', 'Road5_ground.png'))
YOL_TAS_KARO = (2, 2)     ## Road5_ground'da kesintisiz düzensiz arnavut taşı (B kare taş = (7, 7))
YOL_TAS_YARI = 42         ## şerit yarı genişliği (dünya px; ~5 hücre), koridor darsa kırpılır
YOL_TAS_PAY = 6           ## şerit kenar çiti hücresinden en az bu kadar içeride (px)
YOL_TAS_UZANTI = 6        ## kapının güneyinde burna taşan satır
YOL_PNG = os.path.join(HDIR, 'col', 'c_yol.png')
YOL_TSX = os.path.join(HDIR, 'col', 'Çöl yol.tsx')
YOL_COLS = 16
SUTUN_YER = 0 if CIT else 4  ## kaya sütunu kümesi sayısı ("kumdan kale"; CIT'te yok)
SUTUN_ESLIK = (0, 1)      ## kümede büyük sütunun yanına küçük kaya / sütun
SUTUN_ARALIK = 14         ## kümeler arası en az (hücre)
ADET = {'kaya': 0 if CIT else 3, 'kaktus': 5, 'cimen': 5, 'tek_agac': 2, 'tumsek': 110, 'kemik': 30, 'leke': 70, 'su_dalga': 0.012}
## kullanıcı 2026-12-05 "çöle palmiye ağaçlarından ekle": vaha kalkınca (madde 939) palmiyeler de gitmişti. Burunda PALMIYE_YER yerde 1 + 0-2
## eşlikçi palmiye (kıyı çimeninde çimen palmiyesi, kumda kum palmiyesi). Ağaç katmanı -> gövde dibi engel (TREE_BAND, oyunla aynı kural).
## Ayrı rastgele kaynak (PALMIYE_TOHUM): C.rng tüketilmez, diğer süslerin yeri kaymaz.
PALMIYE_YER = 7
PALMIYE_ESLIK = (0, 2)
PALMIYE_ARALIK = 13       ## kümeler arası en az (hücre)
PALMIYE_TOHUM = 969
PALMIYE_G = [k for k in C.PALM_G if k.startswith('palmiye')]   ## 'yuvarlak_*' / 'cali_agac_*' palmiye gibi görünmüyor
PALMIYE_S = [k for k in C.PALM_S if k.startswith('palmiye')]
PALMIYE_KAPI = 16        ## kapıdan / yoldan bu kadar hücre içinde palmiye yok (kullanıcı: kapı önünde ağaç istemiyor)
PALMIYE_DUVAR = 6         ## çitten / kapıdan / anakaradan en az (hücre): taç kapının önünü kapatmasın
## kullanıcı 2026-12-05 "bazı şeyler collision içermesi gerekirken içermiyor içlerinden geçebiliyoruz": oyunun nesne kuralı
## (terrain_collision.gd is_solid_prop) YEŞİL nesneyi çalı sayıp geçirir -> agav (palmiye boyunda), çalı, çiçekli kaktüs içinden geçiliyordu.
## Bu anahtarların ayak izi (compute_blocked'ın katı nesne bandı, oyunla aynı) "Orman parçaları"na görünmez engel karosu olarak yazılır.
## Tek hücrelik küçük bitkiler (mini kaktüs, filiz, ot; "Çalılar" katmanı) geçilir kalır.
KATI_YESIL = set(C.AGAVE_S + C.AGAVE_G + C.FLOWER_CACTI_S + C.FLOWER_CACTI_G + ['cali_1'])

## ---------------------------------------------------------------- çit (madde 940)
CIT_SRC = os.path.join(HDIR, 'Ev', 'Tiled_files', 'exterior.png')
CIT_PNG = os.path.join(HDIR, 'col', 'c_cit.png')
CIT_TSX = os.path.join(HDIR, 'col', 'Çöl çit.tsx')
## exterior.png çit çerçevesinden 16x16 kesimler (dünya pikseli): her karoda ANA DİREK x 2-6'da, yatay ray y 6-8'de, dikey raylar x 1 ve 7'de ->
## basamaktaki dikey bağlantı kopmaz (çerçevenin sol kenarı karonun sağ yarısında, sağ kenarı sol yarısında duruyordu: prototipte yarım karo kayma)
CIT_KESIM = [('H', 192, 32), ('V', 184, 48), ('TL', 184, 32), ('TR', 208, 32), ('BL', 184, 64), ('BR', 208, 64), ('UL', 192, 32), ('UR', 192, 32)]
CIT_IDX = {k: i for i, (k, _, _) in enumerate(CIT_KESIM)}
## anakaranın karışık çöl malzemesi: (ağırlık, anahtarlar). kirik_sutun_* YOK: kaynak paketteki yükselen sütun animasyonunun gömülme
## kareleri, tek başına yarım kesik parça gibi görünür (kullanıcı 11-19 Altın Kumlar'da ve 12-03 burada "eksik parça" dedi; gen_col.py de siler)
CIT_MIX = [
    (30, C.DEAD_BIG_S + C.DEAD_SMALL_S),
    (22, ['kaya_orta', 'kaya_kucuk', 'kaya_kucuk', 'kaya_buyuk']),
    (24, C.CACTI + C.BARREL + C.AGAVE_S),
    (10, ['kafatasi_k_s', 'kafatasi_o_s', 'dev_kafatasi_s']),
    (6, ['kemik_parca_1_s', 'kemik_parca_3_s', 'kemik_parca_5_s', 'kemik_parca_7_s', 'kemik_parca_9_s', 'kemik_parca_11_s']),
]


def cit_atlas():
    """harita/col/c_cit.png (8 karo) + Çöl çit.tsx; içerik değişmediyse dosyaya dokunmaz. UL/UR = sol / sağ uç (H'nin dışa taşan rayı silinir)."""
    src = Image.open(CIT_SRC).convert('RGBA')
    out = Image.new('RGBA', (16 * len(CIT_KESIM), 16), (0, 0, 0, 0))
    for i, (k, sx, sy) in enumerate(CIT_KESIM):
        t = np.array(src.crop((sx, sy, sx + 16, sy + 16)))
        if k == 'UL':
            t[:, :2] = 0
        elif k == 'UR':
            t[:, 15:] = 0
        out.paste(Image.fromarray(t, 'RGBA'), (16 * i, 0))
    new = out.tobytes()
    if not os.path.exists(CIT_PNG) or Image.open(CIT_PNG).convert('RGBA').tobytes() != new:
        out.save(CIT_PNG)
    tsx = ('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Çöl çit" tilewidth="16" tileheight="16" '
           'tilecount="%d" columns="%d">\n <image source="c_cit.png" width="%d" height="16"/>\n</tileset>\n' % (len(CIT_KESIM), len(CIT_KESIM), 16 * len(CIT_KESIM)))
    if not os.path.exists(CIT_TSX) or open(CIT_TSX, encoding='utf-8').read() != tsx:
        with open(CIT_TSX, 'w', encoding='utf-8', newline='\n') as f:
            f.write(tsx)


if CIT:
    ## çit karo seti en sona (firstgid sırası); "Çit/Çit" katmanı kendi grubunda, SU katmanlarından sonra (uçlar kıyı karosunun kumuna
    ## basar - "Yer" grubunda kıyı karosunun altında kalıyordu) ve nesne / karakter altında (hepsi çitin önünde durur)
    if not any(k == 'cit' for k, _, _, _ in C.TILESETS):
        C.TILESETS.append(('cit', 'col/Çöl çit.tsx', len(CIT_KESIM), len(CIT_KESIM)))
        C.TS_FILES['cit'] = 'c_cit.png'
    if ('Çit', 'Çit') not in C.LAYERS:
        C.LAYERS.insert(C.LAYERS.index(('Su', 'Su ayrıntılar 2')) + 1, ('Çit', 'Çit'))
    if YOL and ('Çit', 'Kapı') not in C.LAYERS:
        C.LAYERS.insert(C.LAYERS.index(('Çit', 'Çit')) + 1, ('Çit', 'Kapı'))
    ## taş yol: zemin grubunun en üstü (yer süslerinin üstünde; şeride değen süs zaten silinir), karo sayısı build()'de belli olur
    if YOL and YOL_TAS and ('Yer', 'Yol') not in C.LAYERS:
        C.LAYERS.insert(C.LAYERS.index(('Yer', 'Filiz')) + 1, ('Yer', 'Yol'))

## madde 945 (kullanıcı 2026-12-04, turuncu kum referansıyla: "çölün kumları için buna benzer bir shader hazırlar mısın renkleri de dahil buna
## benzemeli" -> prototip tools/col_ada/proto_kum.py, seçim "C sakin"): yarımadanın kumu TURUNCU. Renk karoların kendisinde: çöl karo setlerinin
## (Altın Kumlar ile ortak harita/col/) KUM AİLESİ pikselleri (ton 15-52 derece, doygunluk > 0,25, parlaklık > 0,12: düz kum, kum gölgesi,
## kıyı kumu, kum tümseği / lekesi, nesne ve kaya altındaki kum, ölü ağaç kahvesi) KUM_ESKI -> KUM_ACIK oranıyla kaydırılıp yarımadaya özel
## harita/col_ada_kum/ kopyalarına yazılır (TSX'ler birebir kopya); kemik, su, yeşil, kaktüs değişmez. Böylece nesne / süs / kıyı / minimap /
## "zemin ayrıntısı kapalı" hepsi aynı turuncuda. Koyu dalga şeritleri shader'da (shaders/col_desen.gdshaderinc kum_stil 1, bake verir).
KUM_TURUNCU = True
KUM_ESKI = (210, 178, 104)    ## Altın Kumlar düz kumu #d2b268
KUM_ACIK = (209, 151, 95)     ## düz kum (bake: col_zemin kum_taban); madde 945 referans turuncusu (227,158,91) göz yorduğu için yumuşatıldı (2026-12-16)
KUM_DIR = os.path.join(HDIR, 'col_ada_kum')
KUM_SETLERI = ('zemin', 'leke', 'kiyi', 'filiz', 'nesne', 'kaktus', 'calilik')
KUM_KAYNAK = {}


def kum_orani(rgb):
    return tuple(int(min(255, round(v * a / e))) for v, a, e in zip(rgb, KUM_ACIK, KUM_ESKI))


def kum_ailesi(rgb):
    """(..., 3) 0-255 -> bool: kum ailesi (ton 15-52 derece, doygunluk > 0,25, parlaklık > 0,12)"""
    f = rgb.astype(np.float64) / 255.0
    mx, mn = f.max(-1), f.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    ## madde 947: çöl çimeni (#afa046 ton 51, açık çimen 47-48) kumla aynı ton aralığında ama daha doygun (>0,56; kumun en açığı 0,51): kum
    ## sayılmaz, setin kendi rengiyle kalır (eskiden çimen pikselleri de turuncuya çekiliyordu; madde 945'te yarımadada çimen yoktu)
    return (h >= 15) & (h <= 52) & (s > 0.25) & (mx > 0.12) & ~((h > 44) & (s > 0.56))


def kum_setleri():
    """harita/col_ada_kum/: turuncu PNG + birebir TSX kopyaları (içerik aynıysa dokunmaz)"""
    os.makedirs(KUM_DIR, exist_ok=True)
    oran = np.array(KUM_ACIK, np.float64) / np.array(KUM_ESKI, np.float64)
    for k, (tsx_src, png) in KUM_KAYNAK.items():
        a = np.array(Image.open(os.path.join(C.CDIR, png)).convert('RGBA'))
        sel = kum_ailesi(a[..., :3]) & (a[..., 3] > 0)
        a[sel, :3] = np.clip(a[sel, :3] * oran + 0.5, 0, 255).astype(np.uint8)
        out = Image.fromarray(a, 'RGBA')
        dst = os.path.join(KUM_DIR, png)
        if not os.path.exists(dst) or Image.open(dst).convert('RGBA').tobytes() != out.tobytes():
            out.save(dst)
        txt = open(os.path.join(HDIR, tsx_src), encoding='utf-8').read()
        dt = os.path.join(KUM_DIR, os.path.basename(tsx_src))
        if not os.path.exists(dt) or open(dt, encoding='utf-8').read() != txt:
            with open(dt, 'w', encoding='utf-8', newline='\n') as f:
                f.write(txt)


if KUM_TURUNCU:
    for _i, (_k, _src, _cols, _count) in enumerate(C.TILESETS):
        if _k in KUM_SETLERI and not _src.startswith('col_ada_kum/'):
            KUM_KAYNAK[_k] = (_src, C.TS_FILES[_k])
            C.TILESETS[_i] = (_k, 'col_ada_kum/' + os.path.basename(_src), _cols, _count)
            C.TS_FILES[_k] = os.path.join('..', 'col_ada_kum', C.TS_FILES[_k])
    KARARTMA_RENK = kum_orani(KARARTMA_RENK)


def _dil(mk, n=1):
    for _ in range(n):
        g = mk.copy()
        g[1:] |= mk[:-1]
        g[:-1] |= mk[1:]
        g[:, 1:] |= mk[:, :-1]
        g[:, :-1] |= mk[:, 1:]
        mk = g
    return mk


def _bilesenler(mk):
    """4-komşu bağlı bileşen etiketleri (scipy yok)"""
    Hh, Ww = mk.shape
    lab = np.zeros((Hh, Ww), np.int32)
    cur = 0
    for y in range(Hh):
        for x in range(Ww):
            if mk[y, x] and lab[y, x] == 0:
                cur += 1
                st = [(y, x)]
                lab[y, x] = cur
                while st:
                    a, b = st.pop()
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        yy, xx = a + dy, b + dx
                        if 0 <= yy < Hh and 0 <= xx < Ww and mk[yy, xx] and lab[yy, xx] == 0:
                            lab[yy, xx] = cur
                            st.append((yy, xx))
    return lab, cur


def yol_tas(yol, kanat):
    """madde 943: taş şerit, harita boyu RGBA (H*T, W*T, 4). Eksen = satır başına koridor ortası (Gauss yumuşatma), kapının güneyinde kapı ortası."""
    T = C.T
    Hh, Ww = yol.shape
    b = min(y for _, y in kanat)
    gl, gr = min(x for x, _ in kanat), max(x for x, _ in kanat)
    c = np.full(Hh, np.nan)
    for y in range(Hh):
        xs = np.nonzero(yol[y])[0]
        if len(xs):
            c[y] = (xs.min() + xs.max() + 1) / 2.0
    for y in range(b, min(Hh, b + YOL_TAS_UZANTI + 1)):
        c[y] = (gl + gr + 1) / 2.0
    ys = np.nonzero(~np.isnan(c))[0]
    y0, y1 = int(ys.min()), int(ys.max())
    sm = np.full(Hh, (gl + gr + 1) / 2.0)
    for y in ys:
        w = np.exp(-0.5 * ((ys - y) / 2.5) ** 2)
        sm[y] = float((c[ys] * w).sum() / w.sum())
    py = np.arange(y0 * T, (y1 + 1) * T)
    cy = np.interp(py / T - 0.5, np.arange(Hh), sm) * T
    M = np.zeros((Hh * T, Ww * T), bool)
    xs = np.arange(Ww * T)
    hw = float(YOL_TAS_YARI)
    end_y = (y1 + 1) * T
    for i, p in enumerate(py):
        h = hw
        row = np.nonzero(yol[p // T])[0]
        if len(row):
            h = min(h, cy[i] - (row.min() * T + YOL_TAS_PAY), (row.max() + 1) * T - YOL_TAS_PAY - cy[i])
        if p > end_y - hw:  ## güney ucu yuvarlak
            dy = (p - (end_y - hw)) / hw
            h *= float(np.sqrt(max(0.0, 1.0 - dy * dy)))
        M[p, (xs >= cy[i] - h) & (xs <= cy[i] + h)] = True
    if not os.path.exists(YOL_TAS_PNG_SRC):
        raise SystemExit('taş yol kaynağı yok (depo dışı yol paketi): %s' % YOL_TAS_PNG_SRC)
    src = Image.open(YOL_TAS_PNG_SRC).convert('RGBA')
    kx, ky = YOL_TAS_KARO
    t = np.array(src.crop((kx * T, ky * T, kx * T + T, ky * T + T)))
    ## kenar çizgisi rengi: _ground sürümünde düz sürümde olmayan piksellerin en sık rengi (paketin koyu toprak kenarı)
    g = np.array(src)[16:64, 16:64]
    pl = np.array(Image.open(YOL_TAS_PNG_SRC.replace('_ground', '')).convert('RGBA'))[16:64, 16:64]
    sel = (g[..., 3] > 200) & (pl[..., 3] < 50)
    cols, n = np.unique(g[sel][:, :3], axis=0, return_counts=True)
    rim_c = cols[np.argmax(n)]
    ry, rx = np.nonzero(M)
    by0, by1 = max(0, ry.min() - 4), min(Hh * T, ry.max() + 5)
    bx0, bx1 = max(0, rx.min() - 4), min(Ww * T, rx.max() + 5)
    tex = np.tile(t, ((by1 - by0) // T + 2, (bx1 - bx0) // T + 2, 1))
    tex = tex[by0 % T:by0 % T + by1 - by0, bx0 % T:bx0 % T + bx1 - bx0]
    lum = tex[..., :3].astype(np.float32) @ np.array([0.3, 0.59, 0.11], np.float32)
    lab, nl = _bilesenler(lum > (lum.min() + lum.max()) / 2.0)
    Ml = M[by0:by1, bx0:bx1]
    keep = np.zeros(nl + 1, bool)
    for i in range(1, nl + 1):
        yy, xx = np.nonzero(lab == i)
        keep[i] = bool(Ml[int(yy.mean()), int(xx.mean())])
    K = keep[lab]
    L = ~_dil(~_dil(K, 2), 2) | K   ## taş arası derzler kapanır
    rim = _dil(L, 1) & ~L
    out = np.zeros((Hh * T, Ww * T, 4), np.uint8)
    sub = out[by0:by1, bx0:bx1]
    sub[L] = tex[L]
    sub[L, 3] = 255
    sub[rim, :3] = rim_c
    sub[rim, 3] = 255
    return out


def yol_atlas(road):
    """taş şeridi hücrelere böler: {hücre: (sütun, satır)}; aynı karolar tek (doku dünya ızgarasına hizalı, iç karolar özdeş).
    harita/col/c_yol.png + Çöl yol.tsx yazar (içerik değişmediyse dokunmaz), C.TILESETS'e 'yol' girdisini (karo sayısıyla) koyar."""
    T = C.T
    Hh, Ww = road.shape[0] // T, road.shape[1] // T
    a = road[..., 3].reshape(Hh, T, Ww, T).any(axis=(1, 3))
    tiles, idx, cells = [], {}, {}
    for y, x in zip(*np.nonzero(a)):
        t = road[y * T:(y + 1) * T, x * T:(x + 1) * T]
        k = t.tobytes()
        if k not in idx:
            idx[k] = len(tiles)
            tiles.append(t)
        i = idx[k]
        cells[(int(x), int(y))] = (i % YOL_COLS, i // YOL_COLS)
    rows = (len(tiles) + YOL_COLS - 1) // YOL_COLS
    img = np.zeros((rows * T, YOL_COLS * T, 4), np.uint8)
    for i, t in enumerate(tiles):
        img[(i // YOL_COLS) * T:(i // YOL_COLS + 1) * T, (i % YOL_COLS) * T:(i % YOL_COLS + 1) * T] = t
    out = Image.fromarray(img, 'RGBA')
    if not os.path.exists(YOL_PNG) or Image.open(YOL_PNG).convert('RGBA').tobytes() != out.tobytes() or Image.open(YOL_PNG).size != out.size:
        out.save(YOL_PNG)
    count = rows * YOL_COLS
    tsx = ('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Çöl yol" tilewidth="16" tileheight="16" '
           'tilecount="%d" columns="%d">\n <image source="c_yol.png" width="%d" height="%d"/>\n</tileset>\n' % (count, YOL_COLS, YOL_COLS * T, rows * T))
    if not os.path.exists(YOL_TSX) or open(YOL_TSX, encoding='utf-8').read() != tsx:
        with open(YOL_TSX, 'w', encoding='utf-8', newline='\n') as f:
            f.write(tsx)
    C.TILESETS[:] = [e for e in C.TILESETS if e[0] != 'yol'] + [('yol', 'col/Çöl yol.tsx', YOL_COLS, count)]
    C.TS_FILES['yol'] = 'c_yol.png'
    return cells


def plan_fence(closed, cape, land):
    """sınır sütunu: kuzeyden bitişik kapalı bloğun en güney hücresinin altı burun karası (kıyı dahil, deniz değil). Komşu sınır sütunları
    taban farkı <= CIT_TOL olan düz parçalara (CIT_MIN..CIT_MAX) bölünür, parçanın çiti en güneydeki tabanda; komşu parçalar farklı satırdaysa
    alttakinin başına / üsttekinin sonuna dikey bağlantı. İlk / son parça kıyıya kadar uzar (kapalı kara hücresi denize değene dek, en çok
    CIT_KIYI): uçta çitle deniz arasında boş kum kalmasın. Dönüş: (çitin arkası dahil yeni kapalı maske, {hücre: karo adı}, parçalar)."""
    H, W = closed.shape
    south = np.full(W, -1)
    for x in range(W):
        if not closed[0, x]:
            continue
        y = 0
        while y + 1 < H and closed[y + 1, x]:
            y += 1
        if y + 1 < H and cape[y + 1, x]:
            south[x] = y
    runs = []
    x = 0
    while x < W:
        if south[x] < 0:
            x += 1
            continue
        lo = hi = int(south[x])
        x1 = x
        while x1 + 1 < W and south[x1 + 1] >= 0 and x1 + 1 - x < CIT_MAX and max(hi, south[x1 + 1]) - min(lo, south[x1 + 1]) <= CIT_TOL:
            x1 += 1
            lo, hi = min(lo, int(south[x1])), max(hi, int(south[x1]))
        if runs and x1 - x + 1 < CIT_MIN and runs[-1][1] == x - 1:
            px0, _, pb = runs.pop()
            runs.append((px0, x1, max(pb, hi)))
        else:
            runs.append((x, x1, hi))
        x = x1 + 1
    if runs:
        x0, x1, b = runs[0]
        k = 0
        while k < CIT_KIYI and x0 - 1 >= 0 and south[x0 - 1] < 0 and closed[b, x0 - 1] and land[b, x0 - 1]:
            x0 -= 1
            k += 1
        runs[0] = (x0, x1, b)
        x0, x1, b = runs[-1]
        k = 0
        while k < CIT_KIYI and x1 + 1 < W and south[x1 + 1] < 0 and closed[b, x1 + 1] and land[b, x1 + 1]:
            x1 += 1
            k += 1
        runs[-1] = (x0, x1, b)
    cells = set()
    for x0, x1, b in runs:
        for c in range(x0, x1 + 1):
            cells.add((c, b))
    for (a0, a1, ab), (b0, b1, bb) in zip(runs, runs[1:]):
        if b0 != a1 + 1 or ab == bb:
            continue
        col, ylo, yhi = (b0, ab, bb) if bb > ab else (a1, bb, ab)
        for y in range(ylo, yhi + 1):
            cells.add((col, y))
    closed2 = closed.copy()
    for x0, x1, b in runs:
        closed2[:b + 1, x0:x1 + 1] = True
    return closed2, cit_karolari(cells), runs


def cit_karolari(cells):
    """çit hücre kümesi -> {hücre: karo adı} (4-komşuluktan: düz, köşe, dikey, uç)"""
    fence = {}
    for (c, y) in cells:
        n, s, w, e = (c, y - 1) in cells, (c, y + 1) in cells, (c - 1, y) in cells, (c + 1, y) in cells
        if w and e:
            k = 'H'
        elif e and s:
            k = 'TL'
        elif w and s:
            k = 'TR'
        elif e and n:
            k = 'BL'
        elif w and n:
            k = 'BR'
        elif n or s:
            k = 'V'
        elif e:
            k = 'UL'
        elif w:
            k = 'UR'
        else:
            k = 'H'
        fence[(c, y)] = k
    return fence


def plan_road(closed, fence, runs):
    """madde 942: en uzun düz çit parçasının ortasında YOL_GEN genişliğinde kapı; yol kuzeye harita kenarına dek kıvrılır (eksen YOL_ARALIK
    satırda bir rastgele kontrol noktası, kenarlar ayrı ayrı 0..YOL_EK açılır; her kenar satır başına en çok 1 hücre ve en az 3 satırda bir
    kayar -> çit merdiveni temiz kalır). Yolun iki yanı (8-komşu kapalı hücreler) çit. Dönüş: (yolsuz kapalı maske, tüm çit karoları,
    {kapı hücresi: karo} (kanatlar + iki direğin üstüne yatay ray), yol maskesi, kapı kanadı hücreleri)"""
    H, W = closed.shape
    rng = random.Random(YOL_TOHUM)
    x0, x1, b = max(runs, key=lambda r: r[1] - r[0])
    gl = (x0 + x1 + 1) // 2 + 1 - YOL_GEN // 2
    gr = gl + YOL_GEN - 1
    assert x0 + 2 <= gl and gr <= x1 - 2, 'kapı çit parçasına sığmadı'
    ## hedef kenarlar: eksen + kenar açılması kontrol noktalarından kosinüsle
    ys = list(range(b - 1, -YOL_ARALIK - 1, -YOL_ARALIK))
    eks = [0.0, rng.choice([-2, 2])] + [float(rng.randint(-YOL_SALINIM, YOL_SALINIM)) for _ in ys[2:]]
    ek_l = [0.0] + [float(rng.randint(0, YOL_EK)) for _ in ys[1:]]
    ek_r = [0.0] + [float(rng.randint(0, YOL_EK)) for _ in ys[1:]]

    def interp(vals, y):
        t = (b - 1 - y) / float(YOL_ARALIK)
        i = min(int(t), len(vals) - 2)
        f = t - i
        f = (1.0 - math.cos(f * math.pi)) * 0.5
        return vals[i] * (1.0 - f) + vals[i + 1] * f
    edges = {}
    l, r = gl, gr
    son_l = son_r = b
    for y in range(b - 1, -1, -1):
        if y < b - 2:
            tl = gl + interp(eks, y) - interp(ek_l, y)
            tr = gr + interp(eks, y) + interp(ek_r, y)
            ## içe kayma yalnız genişlik YOL_GEN'in altına düşmüyorsa
            if son_l - y >= 3 and abs(tl - l) >= 0.75 and (tl < l or r - l >= YOL_GEN):
                l += 1 if tl > l else -1
                son_l = y
            if son_r - y >= 3 and abs(tr - r) >= 0.75 and (tr > r or r - l >= YOL_GEN):
                r += 1 if tr > r else -1
                son_r = y
        edges[y] = (l, r)
    yol = np.zeros((H, W), bool)
    for y, (l, r) in edges.items():
        assert 1 <= l and r <= W - 2 and closed[y, l - 1:r + 2].all(), 'yol anakaradan taştı: %d %d-%d' % (y, l, r)
        yol[y, l:r + 1] = True
    kanat = {(x, b) for x in range(gl, gr + 1)}
    ## kenar çiti: her satırda yolun hemen solu / sağı; kenar bir satırdan ötekine kayınca DAR satırda (yolun dışında) yatay bağlantı hücresi
    ## (8-komşuluk içe giren 2 satırlık girintide 2x2 çit kümesi yapıyordu)
    kenar = set()
    for y, (l, r) in edges.items():
        kenar.add((l - 1, y))
        kenar.add((r + 1, y))
        if y + 1 in edges and y + 1 < b:
            l2, r2 = edges[y + 1]
            if l2 != l:
                kenar.add((min(l, l2) - 1, y if l > l2 else y + 1))
            if r2 != r:
                kenar.add((max(r, r2) + 1, y if r < r2 else y + 1))
    cells = (set(fence) - kanat) | (kenar - kanat)
    kapi = {c: 'H' for c in kanat}
    kapi[(gl - 1, b)] = 'H'
    kapi[(gr + 1, b)] = 'H'
    closed2 = closed & ~yol
    print('yol: kapı %d-%d satır %d, genişlik %d..%d, kenar çiti %d hücre' % (gl, gr, b, min(r - l + 1 for l, r in edges.values()),
                                                                           max(r - l + 1 for l, r in edges.values()), len(kenar)))
    return closed2, cit_karolari(cells), kapi, yol, kanat


def place_band_mix(m):
    """kapalı anakaraya hafif kalabalık karışık çöl malzemesi (madde 940): sınırdan CIT_GERI hücre geride, kök aralığı CIT_ARALIK + tümsek / kemik"""
    rng = C.rng
    total = sum(w for w, _ in CIT_MIX)

    def pick():
        r = rng.uniform(0, total)
        for w, keys in CIT_MIX:
            r -= w
            if r <= 0:
                return rng.choice(keys)
        return rng.choice(CIT_MIX[0][1])
    near_open = C.cheb_dist(~m.forest, CIT_GERI + 1) <= CIT_GERI
    ys, xs = np.nonzero(m.forest & m.c_land & ~near_open)
    order = list(zip(xs.tolist(), ys.tolist()))
    rng.shuffle(order)
    roots = set()
    n = 0
    sp = CIT_ARALIK
    for (x, y) in order:
        if any((x + dx, y + dy) in roots for dx in range(-sp, sp + 1) for dy in range(-sp + 1, sp)):
            continue
        key = pick()
        if not C.root_ok(m, key, x, y, 'land', avoid_forest=False, rows=1):
            continue
        if C.place_obj(m, key, x, y, 'nesne', cover_bases=True) is not None:
            roots.add((x, y))
            n += 1
    for _ in range(int(m.forest.sum()) // 40):
        y, x = rng.randrange(m.forest.shape[0]), rng.randrange(m.forest.shape[1])
        if m.forest[y, x] and not near_open[y, x]:
            C.place_flat(m, rng.choice(C.MOUNDS + C.BONES_S), x, y, 'sand')
    return n
OASIS_R = (3.4, 2.4)      ## vaha gölü yarıçapı (köşe)
GRASS_RING = 3.2          ## vaha çimen halkası (köşe)
## madde 947 (kullanıcı 2026-12-04: "çölün bazı kısımlarında kendisiyle uygun yeşil yerler olmasını istiyorum sahile yakın"): kıyıya yakın
## birkaç ÇİMEN yaması (denizle arasında 1-2 hücre kum plajı kalır: "deniz kıyısında çimen yok" kuralı). Çimen = setin çöl çimeni; geçiş
## karoları ve çimene özel ot / çiçek / çimen serpiştirmesi vaha için zaten vardı (c_grass). Yarımada burnunda, çit / kapı / yoldan uzakta.
## Kullanıcı aynı gün: "sen yaratma assetlerimizi kullan" -> çimen setin KENDİ karosu, rengi değiştirilmez (turuncu boyamadan da korunur).
SAHIL_CIMEN = True
SAHIL_CIMEN_EN = 7.0      ## kıyıdan içeri en çok (köşe), gürültüyle ±2
SAHIL_CIMEN_PAY = 0.42    ## kıyı şeridinin çimen olan payı (yaklaşık)
SAHIL_CIMEN_OLCEK = 9     ## yama seçici gürültü ölçeği (büyük = iri, az yama)
SAHIL_CIMEN_EN_AZ = 16    ## bundan küçük yama (köşe) silinir


def to_map(plan, opt):
    """tuval -> harita: oyun alanı = burun kutusu + SEA_MARGIN deniz, KARE (gen_col fonksiyonları PLAY x PLAY bekler; fazlası anakara
    tarafına eklenir - orası zaten kapalı), çevresinde RX / RY hücre çerçeve."""
    ys, xs = np.nonzero(plan['P'])
    px0, py0 = int(xs.min()) - SEA_MARGIN, int(ys.min()) - SEA_MARGIN
    pw, ph = int(xs.max()) - int(xs.min()) + 1 + 2 * SEA_MARGIN, int(ys.max()) - int(ys.min()) + 1 + 2 * SEA_MARGIN
    S = max(pw, ph)
    dx, dy = _norm(opt['deniz'])
    ## eksik boyu anakara tarafına (deniz yönünün tersi) ekle; öbür eksende ortala
    if ph < S:
        py0 -= (S - ph) if dy > 0.3 else ((S - ph) // 2 if abs(dy) <= 0.3 else 0)
    if pw < S:
        px0 -= (S - pw) if dx > 0.3 else ((S - pw) // 2 if abs(dx) <= 0.3 else 0)
    ox, oy = px0 - RX, py0 - RY
    W, H = S + 2 * RX, S + 2 * RY
    assert ox >= 0 and oy >= 0 and ox + W <= CW and oy + H <= CH, ('tuval küçük', ox, oy, W, H)
    return dict(ox=ox, oy=oy, W=W, H=H, PX0=RX, PY0=RY, PLAY=S)


def setup_col_globals(g, spawn_map):
    C.W, C.H, C.PX0, C.PY0, C.PLAY = g['W'], g['H'], g['PX0'], g['PY0'], g['PLAY']
    C.SPAWN = (spawn_map[0] - g['PX0'], spawn_map[1] - g['PY0'])
    C.rng = random.Random(SEED + 500)
    C.REGIONS = {'kervan': C.SPAWN}
    C.CLEARINGS = {'kervan': 6}
    C.OASES = []
    C.YOGUNLUK = dict(C.YOGUNLUK, leke=ADET['leke'], su_dalga=ADET['su_dalga'])


def build_terrain_ada(m, land_cells, oasis_map, izin_cells=None):
    """köşe ızgarası: köşe karadır <=> çevresindeki 4 hücre kara (kara hücresi denize 8-komşuysa kıyı karosu olur - ada ile aynı kural).
    Vaha: yeşil vaha gibi çimen kıyılı küçük göl + çimen halkası."""
    rng = C.rng
    Hh, Ww = land_cells.shape
    p = np.pad(land_cells, 1, mode='edge')
    v_land = p[:-1, :-1] & p[:-1, 1:] & p[1:, :-1] & p[1:, 1:]
    VH, VW = Hh + 1, Ww + 1
    n1 = C.fbm((VH, VW), 18, SEED + 1)
    n2 = C.fbm((VH, VW), 8, SEED + 2)
    yy, xx = np.mgrid[0:VH, 0:VW].astype(np.float64)
    lush = np.zeros((VH, VW), bool)
    if oasis_map:
        ox, oy = oasis_map[0] + 0.5, oasis_map[1] + 0.5
        wet = 1.0 - C.ellipse_field(xx, yy, ox, oy, OASIS_R[0], OASIS_R[1], rng.uniform(-0.25, 0.25)) + (n1 - 0.5) * 0.42 + (n2 - 0.5) * 0.07
        lush = (wet > 0) & v_land
        lush = C.smooth_mask(lush, 1) & v_land
    water = ~v_land | lush
    water = C.fix_diagonals(water, prefer=True)
    land = ~water
    lush &= water & (C.cheb_dist(~v_land, 3) > 2)  ## deniz kıyısına değen kısım vaha sayılmaz
    d = C.cheb_dist(lush, 16).astype(float)
    m.lush_dist = d
    grass = land & (d <= GRASS_RING + (n1 - 0.5) * 4.0 + (n2 - 0.5) * 1.5) if lush.any() else np.zeros_like(land)
    ## vahanın ötesinde 2 küçük bozkır yaması
    if lush.any():
        for _ in range(2):
            a = rng.uniform(0, math.tau)
            dd = max(OASIS_R) + GRASS_RING + rng.uniform(4, 7)
            px_, py_ = ox + math.cos(a) * dd, oy + math.sin(a) * dd * 0.8
            grass |= land & (C.ellipse_field(xx, yy, px_, py_, rng.uniform(2.0, 3.0), rng.uniform(1.5, 2.2), rng.uniform(0, 3)) +
                             (n2 - 0.5) * 0.5 < 1.0)
    grass = C.smooth_mask(grass, 1)
    grass &= land & (C.cheb_dist(water & ~lush, 2) > 1)  ## deniz kıyısında çimen yok (kum kıyısı)
    grass = C.remove_small(grass, 14, True)
    grass = C.remove_small(grass, 8, False)
    grass = C.fix_diagonals(grass, prefer=False)
    near_lush = C.cheb_dist(lush, 2) <= 1
    grass |= land & near_lush
    grass = C.fix_diagonals(grass, prefer=True)
    grass &= land
    grass |= land & near_lush
    if SAHIL_CIMEN and izin_cells is not None:
        ## madde 947: kıyı şeridi (deniz köşesinden 2..~7) içinde gürültüyle seçilen yamalar; izin = burun, çit / kapı / yoldan uzak (köşe)
        q = np.pad(izin_cells, 1, mode='constant')
        izin = q[:-1, :-1] & q[:-1, 1:] & q[1:, :-1] & q[1:, 1:]
        sd = C.cheb_dist(water, 12)
        sec = C.fbm((VH, VW), SAHIL_CIMEN_OLCEK, SEED + 9)
        serit = land & izin & (sd >= 2) & (sd <= SAHIL_CIMEN_EN + (n2 - 0.5) * 4.0)
        if serit.any():
            esik = np.quantile(sec[serit], 1.0 - SAHIL_CIMEN_PAY)
            sg = C.smooth_mask(serit & (sec > esik), 2)
            sg &= land & izin & (C.cheb_dist(water, 2) > 1)
            sg = C.remove_small(sg, SAHIL_CIMEN_EN_AZ, True)
            sg = C.remove_small(sg, 10, False)
            sg = C.fix_diagonals(sg, prefer=False)
            grass |= sg & land
        m.sahil_cimen = int(grass.sum())
    m.v_water, m.v_land, m.v_grass = water, land, grass
    m.v_lush_water, m.v_sand_water = lush, np.zeros_like(lush)
    m.n3 = C.fbm((VH, VW), 30, SEED + 3)
    m.brush_sites = []


def build_band_ada(m, closed_cells):
    """geçilmez şerit = kapalı anakara (kara hücreleri) + oyun alanı dışı (ada gibi görünmez engel). Deniz oyun alanında AÇIK kalır (yaratıklar)."""
    yy, xx = np.mgrid[0:C.H, 0:C.W]
    outside = ~((xx >= C.PX0) & (xx < C.PX0 + C.PLAY) & (yy >= C.PY0) & (yy < C.PY0 + C.PLAY))
    band = (closed_cells & m.c_land) | outside
    ## kapalı anakaranın kıyı karoları da şerit (kıyıdan anakaraya sızılmasın)
    band |= closed_cells & ~m.c_land & ~m.c_water
    m.forest = band
    m.mesa = np.zeros_like(band)
    for y, x in zip(*np.nonzero(band)):
        m.put('Orman parçaları', (int(x), int(y)), *C.BLOCKER_TILE)


def place_pillars(m, sites):
    """rüzgâr oyması kaya sütunu kümeleri (siper): her yerde 1 büyük sütun + 1-3 küçük kaya / sütun"""
    rng = C.rng
    n = 0
    for (sx, sy) in sites:
        main_keys = C.HOODOO_S[:]
        rng.shuffle(main_keys)
        ok = False
        for key in main_keys:
            for jx, jy in [(0, 0)] + [(rng.randint(-2, 2), rng.randint(-2, 2)) for _ in range(12)]:
                x, y = sx + jx, sy + jy
                if C.near_spawn(x, y, 8) or not C.root_ok(m, key, x, y, 'sand'):
                    continue
                if C.place_obj(m, key, x, y) is not None:
                    ok = True
                    n += 1
                    break
            if ok:
                break
        if not ok:
            continue
        for _ in range(rng.randint(*SUTUN_ESLIK)):
            key = rng.choice(C.ROCK_SMALL + C.HOODOO_S[:3] + ['tas_top_1_s'])
            for _t in range(15):
                x, y = sx + rng.randint(-4, 4), sy + rng.randint(-3, 3)
                if C.near_spawn(x, y, 8) or not C.root_ok(m, key, x, y, 'sand'):
                    continue
                if C.place_obj(m, key, x, y) is not None:
                    n += 1
                    break
    return n


def place_scatter_ada(m):
    rng = C.rng
    out = {}

    def sand_far(x, y):
        return m.c_sand[y, x] and not m.forest[y, x] and m.c_wd[y, x] >= 3 and not C.near_spawn(x, y, 10)

    out['kaya'] = C.scatter(m, ADET['kaya'], lambda x, y: rng.choice(C.HOODOO_S + C.ROCK_SMALL * 2), sand_far, spacing=4)

    def cactus_key(x, y):
        if m.c_lush[y, x] < 16 and rng.random() < 0.5:
            return rng.choice(C.FLOWER_CACTI_S)
        r = rng.random()
        return rng.choice(C.CACTI) if r < 0.45 else (rng.choice(C.BARREL) if r < 0.75 else rng.choice(C.AGAVE_S))
    out['kaktus'] = C.scatter(m, ADET['kaktus'], cactus_key, sand_far, spacing=3)
    out['cimen'] = C.scatter(m, ADET['cimen'], lambda x, y: rng.choice(['cali_1', 'cali_1'] + C.AGAVE_G + C.FLOWER_CACTI_G),
                             lambda x, y: m.c_grass[y, x] and m.c_wd[y, x] >= 2 and not m.forest[y, x], spacing=3, ground='grass')
    return out


def collect_trees_ada(m):
    """Altın Kumlar collect_trees'in bu haritaya düşen parçaları: vaha halkasında palmiye, kumda tek tük ölü ağaç, anakara kayaları arasında
    ölü ağaç"""
    rng = C.rng
    trees = []
    trunk = {}

    def free(cx, by, r):
        return not any((cx + dx, by + dy) in trunk for dx in range(-r, r + 1) for dy in range(-r, r + 1))

    def add(key, cx, by, flip):
        trees.append((key, cx, by, flip))
        trunk[(cx, by)] = True

    def try_add(key, x, y, ground, r):
        flip = key not in C.NO_FLIP and rng.random() < 0.5
        if not free(x, y, r) or not C.root_ok(m, key, x, y, ground) or not C.south_of_objects(m, key, x, y, flip):
            return False
        add(key, x, y, flip)
        return True

    PX0, PY0, PLAY = C.PX0, C.PY0, C.PLAY
    cand = [(rng.random(), x, y) for y in range(PY0, PY0 + PLAY) for x in range(PX0, PX0 + PLAY)
            if m.c_land[y, x] and m.c_lush[y, x] <= 7 and not m.forest[y, x]]
    cand.sort()
    for _, x, y in cand:
        if C.near_spawn(x, y, 10):
            continue
        if m.c_grass[y, x]:
            try_add(rng.choice(C.PALM_G), x, y, 'grass', C.YOGUNLUK['palmiye_aralik'])
        elif m.c_sand[y, x] and rng.random() < 0.5:
            try_add(rng.choice(C.PALM_S), x, y, 'sand', C.YOGUNLUK['palmiye_aralik'] + 1)
    singles = 0
    cand = [(rng.random(), x, y) for y in range(PY0, PY0 + PLAY) for x in range(PX0, PX0 + PLAY)
            if m.c_sand[y, x] and not m.forest[y, x] and m.c_wd[y, x] >= 3]
    cand.sort()
    for _, x, y in cand:
        if singles >= ADET['tek_agac']:
            break
        if C.near_spawn(x, y, 12):
            continue
        key = rng.choice(C.DEAD_SMALL_S) if rng.random() < 0.75 else rng.choice(C.DEAD_BIG_S)
        if try_add(key, x, y, 'sand', 10):
            singles += 1
    ## palmiye kümeleri (ayrı rastgele kaynak)
    prng = random.Random(PALMIYE_TOHUM)

    def palm(x, y, r):
        if not (PX0 <= x < PX0 + PLAY and PY0 <= y < PY0 + PLAY) or m.forest[y, x] or not m.c_land[y, x] or m.c_wd[y, x] < 2:
            return False
        ground = 'grass' if m.c_grass[y, x] else ('sand' if m.c_sand[y, x] else None)
        if ground is None:
            return False
        key = prng.choice(PALMIYE_G if ground == 'grass' else PALMIYE_S)
        flip = key not in C.NO_FLIP and prng.random() < 0.5
        if not free(x, y, r) or not C.root_ok(m, key, x, y, ground) or not C.south_of_objects(m, key, x, y, flip):
            return False
        add(key, x, y, flip)
        return True
    uzak = C.cheb_dist(m.forest & m.c_land, PALMIYE_DUVAR + 1) > PALMIYE_DUVAR
    yasak = getattr(collect_trees_ada, 'yasak', None)
    if yasak is not None:
        uzak &= ~yasak
    cand = [(x, y) for y in range(PY0, PY0 + PLAY) for x in range(PX0, PX0 + PLAY) if m.c_land[y, x] and not m.forest[y, x] and uzak[y, x]]
    prng.shuffle(cand)
    sites = []
    for x, y in cand:
        if len(sites) >= PALMIYE_YER:
            break
        if C.near_spawn(x, y, 12) or any(math.hypot(x - sx, y - sy) < PALMIYE_ARALIK for sx, sy in sites):
            continue
        if not palm(x, y, 4):
            continue
        sites.append((x, y))
        for _ in range(prng.randint(*PALMIYE_ESLIK)):
            for _t in range(16):
                dx, dy = prng.randint(-4, 4), prng.randint(-3, 3)
                if abs(dx) + abs(dy) >= 3 and uzak[min(y + dy, m.forest.shape[0] - 1), min(x + dx, m.forest.shape[1] - 1)] and palm(x + dx, y + dy, 2):
                    break
    collect_trees_ada.palmiye = sum(1 for t in trees if t[0] in PALMIYE_S or t[0] in PALMIYE_G)
    ys, xs = np.nonzero(m.forest & m.c_land)
    order = list(zip(xs.tolist(), ys.tolist()))
    rng.shuffle(order)
    near_open = C.cheb_dist(~m.forest, CIT_GERI + 1) <= CIT_GERI if CIT else np.zeros_like(m.forest)
    for (x, y) in order:
        if rng.random() < 0.85 or near_open[y, x]:
            continue
        key = rng.choice(C.DEAD_BIG_S + C.DEAD_SMALL_S)
        flip = rng.random() < 0.5
        if not free(x, y, 5) or not C.root_ok(m, key, x, y, 'land', avoid_forest=False, rows=1) or not C.south_of_objects(m, key, x, y, flip):
            continue
        add(key, x, y, flip)
    return trees


def place_ground_decor_ada(m):
    rng = C.rng
    n = {'tumsek': 0, 'kemik': 0, 'iskelet': 0}
    PX0, PY0, PLAY = C.PX0, C.PY0, C.PLAY
    for _ in range(ADET['tumsek']):
        x, y = rng.randint(PX0, PX0 + PLAY - 1), rng.randint(PY0, PY0 + PLAY - 1)
        if C.near_spawn(x, y, 6):
            continue
        n['tumsek'] += C.place_flat(m, rng.choice(C.MOUNDS), x, y, 'sand')
    for _ in range(ADET['kemik'] * 4):
        if n['kemik'] >= ADET['kemik']:
            break
        x, y = rng.randint(PX0, PX0 + PLAY - 1), rng.randint(PY0, PY0 + PLAY - 1)
        if m.c_grass[y, x]:
            n['kemik'] += C.place_flat(m, rng.choice(C.BONES_G), x, y, 'grass')
        else:
            n['kemik'] += C.place_flat(m, rng.choice(C.BONES_S), x, y, 'sand')
    for key in ['yilan_1_s']:
        for _ in range(300):
            x, y = rng.randint(PX0, PX0 + PLAY - 1), rng.randint(PY0, PY0 + PLAY - 1)
            if not C.near_spawn(x, y, 14) and m.c_wd[y, x] >= 3 and C.place_flat(m, key, x, y, 'sand'):
                n['iskelet'] += 1
                break
    return n


def yesil_engel(m, imgs):
    """KATI_YESIL nesnelerin ayak izi -> 'Orman parçaları' görünmez engel (oyun yeşil nesneyi geçirir, bkz. KATI_YESIL). Ayak izi
    compute_blocked'ın katı nesne bandıyla aynı: solid_prop bu anahtarlar için geçici True. Dönen maske = yeni engel hücreleri."""
    once, _ = C.compute_blocked(m, imgs)
    eski = C.solid_prop
    C.solid_prop = lambda k: k in KATI_YESIL or eski(k)
    try:
        sonra, _ = C.compute_blocked(m, imgs)
    finally:
        C.solid_prop = eski
    yeni = sonra & ~once
    play = np.zeros_like(yeni)
    play[C.PY0:C.PY0 + C.PLAY, C.PX0:C.PX0 + C.PLAY] = True
    yeni &= play
    for y, x in zip(*np.nonzero(yeni)):
        m.put('Orman parçaları', (int(x), int(y)), *C.BLOCKER_TILE)
        m.forest[y, x] = True
    print('yeşil katı nesne engel hücresi %d' % int(yeni.sum()))
    return yeni


def seal_pockets_ada(m, imgs, water_cells, acik=()):
    """Altın Kumlar seal_pockets'i, DENİZ HARİÇ: ulaşılamayan su hücresi mühürlenmez (deniz yaratıklara yürünür, "denizden_gelir").
    acik: kapı kanatları (madde 942) AÇIK sayılır -> arkasındaki yol cep sayılıp mühürlenmez; dönen reach yolu da içerir."""
    blocked, cat = C.compute_blocked(m, imgs)
    gecis = blocked.copy()
    for (x, y) in acik:
        gecis[y, x] = False
    reach = C.flood(gecis, C.P(*C.SPAWN))
    play = np.zeros((C.H, C.W), bool)
    play[C.PY0:C.PY0 + C.PLAY, C.PX0:C.PX0 + C.PLAY] = True
    pocket = ~blocked & ~reach & play & ~water_cells
    for y, x in zip(*np.nonzero(pocket)):
        m.put('Orman parçaları', (int(x), int(y)), *C.BLOCKER_TILE)
        m.forest[y, x] = True
    return blocked, reach, int(pocket.sum()), cat


## ---------------------------------------------------------------- ev (Harita.tmx karoları) + TMX
HOUSE_GROUP = 'ev'


def house_tilesets_harita():
    root = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    return sorted((int(t.get('firstgid')), t.get('source')) for t in root.findall('tileset'))


def house_tilesets(house):
    """evin gid'lerini içeren Harita.tmx tileset'leri: [(firstgid, source)] (AYNI firstgid - karolar ana haritadan birebir)"""
    root = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    sets = sorted((int(t.get('firstgid')), t.get('source')) for t in root.findall('tileset'))
    assert sets[-1][0] < GID_OFFSET, ('GID_OFFSET küçük', sets[-1])
    used = set()
    for cells in house.values():
        for gid in cells.values():
            g = gid & 0x1FFFFFFF
            fg = max(f for f, _ in sets if f <= g)
            used.add(fg)
    return [(f, s) for f, s in sets if f in used]


def tmx_layers():
    out = []
    for grp, name in C.LAYERS:
        out.append((grp, name))
        if name == 'Orman parçaları':
            out += [(HOUSE_GROUP, n) for n in D.HOUSE_LAYERS]
    return out


def write_tmx(m, house_layers, hsets, path):
    first = {}
    g = GID_OFFSET
    for key, _, cols, count in C.TILESETS:
        first[key] = (g, cols)
        g += count
    layers = tmx_layers()
    W, H = C.W, C.H
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<map version="1.10" tiledversion="1.12.2" orientation="orthogonal" renderorder="right-down" width="%d" height="%d" '
             'tilewidth="16" tileheight="16" infinite="0" nextlayerid="%d" nextobjectid="1">' % (W, H, len(layers) + 20)]
    for fg, src in hsets:
        lines.append(' <tileset firstgid="%d" source="%s"/>' % (fg, src))
    for key, src, cols, count in C.TILESETS:
        lines.append(' <tileset firstgid="%d" source="%s"/>' % (first[key][0], src))
    lid = 1
    cur = None
    for grp, name in layers:
        if grp != cur:
            if cur is not None:
                lines.append(' </group>')
            lines.append(' <group id="%d" name="%s">' % (lid, grp))
            lid += 1
            cur = grp
        rows = []
        if grp == HOUSE_GROUP:
            data = house_layers[name]
            for y in range(H):
                rows.append(','.join(str(data.get((x, y), 0)) for x in range(W)))
        else:
            data = m.layers[name]
            for y in range(H):
                row = []
                for x in range(W):
                    t = data.get((x, y))
                    if t is None:
                        row.append('0')
                    else:
                        ts, (c, r), fl = t
                        g0, cols = first[ts]
                        gg = g0 + r * cols + c
                        row.append(str(gg | C.FH if fl else gg))
                rows.append(','.join(row))
        lines.append('  <layer id="%d" name="%s" width="%d" height="%d">' % (lid, name, W, H))
        lid += 1
        lines.append('   <data encoding="csv">')
        lines.append(',\n'.join(rows))
        lines.append('</data>')
        lines.append('  </layer>')
    lines.append(' </group>')
    lines.append('</map>')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def water_mask_ada(m, imgs):
    """YARATIK AYAĞI SUDA maskesi (scripts/wade_fx.gd; adanınkiyle aynı biçim): L8, MASK_TEXEL dünya px / teksel, 0 = kara, 1..255 = su +
    kıyıya uzaklık. Su = "Su" karosu olan hücre eksi kıyı karosunun mavi olmayan opak pikselleri (collision taklidiyle aynı kural)."""
    W, H, T = C.W, C.H, C.T
    water = np.zeros((H * T, W * T), bool)
    for (x, y) in m.layers['Su']:
        px = np.ones((T, T), bool)
        ov = m.layers['Su ayrıntılar 2'].get((x, y))
        if ov:
            t2 = C.tile_rgba(imgs, ov[0], ov[1], ov[2])
            px &= ~((t2[..., 3] > 127) & ~C.is_blue(t2))
        water[y * T:(y + 1) * T, x * T:(x + 1) * T] = px
    k = D.MASK_TEXEL
    w2 = water.reshape(H * T // k, k, W * T // k, k).sum(axis=(1, 3)) >= 3
    steps = int(D.MASK_DEPTH_PX / k)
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


def sinir_karartma(closed_land, cape_land):
    """kapalı anakaraya kum perdesi (KARARTMA_RENK + alfa): aydınlık bölgenin (burun karası + ulaşılır + engelsiz kara) sınırında 0, ona
    Öklid uzaklığıyla içeri doğru smoothstep ile KARARTMA_MAX'a (KARARTMA_ADIM hücrede). Burnun içi TAM 0 (bulanıklık girintili köşelerde yürünür alana taşıyordu). Yalnız anakara karası kararır
    (deniz / adacıklar açık; kıyıda ~yarım hücre yumuşak kenar). scipy yok: uzaklık = yarıçap içindeki kaydırmaların en küçüğü."""
    R = KARARTMA_PX

    def up(a):
        return Image.fromarray((np.kron(a.astype(np.uint8), np.ones((R, R), np.uint8)) * 255), 'L')
    cape = np.asarray(up(cape_land)) > 0
    lim = int(math.ceil(KARARTMA_ADIM * R))
    d2 = np.full(cape.shape, lim * lim + 1, np.int32)
    hh, ww = cape.shape
    for dy in range(-lim, lim + 1):
        for dx in range(-lim, lim + 1):
            q = dx * dx + dy * dy
            if q > lim * lim:
                continue
            ## (y, x) pikselinin (y + dy, x + dx) komşusu burunda mı
            src = cape[max(0, dy):hh + min(0, dy), max(0, dx):ww + min(0, dx)]
            dst = d2[max(0, -dy):hh + min(0, -dy), max(0, -dx):ww + min(0, -dx)]
            np.minimum(dst, np.where(src, q, dst), out=dst)
    t = np.clip(np.sqrt(d2) / float(lim), 0.0, 1.0)
    ramp = t * t * (3.0 - 2.0 * t)
    shore = np.asarray(up(closed_land).filter(ImageFilter.GaussianBlur(0.6 * R)), np.float64) / 255.0
    a = KARARTMA_MAX * ramp * np.clip((shore - 0.25) / 0.5, 0.0, 1.0)
    rgba = np.zeros(a.shape + (4,), np.uint8)
    rgba[..., :3] = KARARTMA_RENK
    rgba[..., 3] = np.round(a * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')


def write_meta(spawn_map, path):
    sx, sy = spawn_map
    lines = ['extends RefCounted', '',
             '## ÇÖL YARIMADASI (col_ada) haritasının çalışma anı verisi - tools/col_ada/gen_col_ada.py --write ÜRETİR (elle düzenleme; üreteç ezer).',
             '## Koordinatlar dünya pikseli (Harita (0,0)\'da). Oyun alanı = burun kutusu + deniz payı (KARE; kuzeyi kapalı anakara).', '',
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % (C.PX0, C.PY0, C.PLAY, C.PLAY),
             'const SPAWN := Vector2(%d, %d)' % (sx * C.T + 8, sy * C.T + 8)]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def render_house(full, house_layers, hsets):
    root = ET.Element('map')
    for fg, src in hsets:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts = D.tmxlib.Tilesets(root)
    for name in D.HOUSE_LAYERS:
        for (x, y), gid in sorted(house_layers[name].items(), key=lambda kv: (kv[0][1], kv[0][0])):
            t = ts.tile(gid)
            if t is not None:
                full.alpha_composite(t.convert('RGBA'), (x * C.T, y * C.T))


def build():
    opt = next(o for o in SECENEKLER if o['k'] == SECIM)
    plan = plan_peninsula(opt)
    house_box_c, spawn_c = place_house_mask(plan['walk'])
    assert house_box_c, 'ev sığmadı'
    oasis_c, pillars_c = place_features(plan, house_box_c, opt['tohum'])
    islets_c = place_islets(plan, opt['tohum'])
    g = to_map(plan, opt)
    ox, oy, W, H = g['ox'], g['oy'], g['W'], g['H']

    def cut(a):
        return a[oy:oy + H, ox:ox + W].copy()
    land = cut(plan['land'] | islets_c)
    closed = cut(plan['closed'])
    cape = cut(plan['P'])
    fence, fruns = {}, []
    if CIT:
        cit_atlas()
        ## çitin arkası (en fazla CIT_TOL hücrelik burun şeridi + basamak) kapalıya katılır: engel şeridi tam çit çizgisinde biter
        closed, fence, fruns = plan_fence(closed, cape, land)
    kapi, kanat, yol = {}, set(), np.zeros_like(closed)
    if CIT and YOL:
        closed, fence, kapi, yol, kanat = plan_road(closed, fence, fruns)
    tas = {}
    if CIT and YOL and YOL_TAS:
        ## taş şerit karo seti load_sheets'ten ÖNCE yazılır (C.TILESETS'e 'yol' girdisi, en sonda: diğer firstgid'ler kaymaz)
        tas = yol_atlas(yol_tas(yol, kanat))
    hb = (house_box_c[0] - ox, house_box_c[1] - oy, house_box_c[2] - ox, house_box_c[3] - oy)
    spawn = (spawn_c[0] - ox, spawn_c[1] - oy)
    ## çöl evi kutusu: kapı sütunu = eski kapı (doğuşun x'i), taban = eski taban
    hx0 = spawn[0] - CE.EXT_DOOR_COL
    hb = (hx0, hb[3] - CE.EXT_BOTTOM_ROW, hx0 + CE.EXT_W - 1, hb[3])
    oasis = (oasis_c[0] - ox, oasis_c[1] - oy) if oasis_c and VAHA else None
    pillars = [(x - ox, y - oy) for x, y in pillars_c]
    setup_col_globals(g, spawn)
    if KUM_TURUNCU:
        kum_setleri()
    imgs = C.load_sheets()
    C.IMGS = imgs
    m = C.Map(imgs)
    ## ev + doğuş çevresi: nesne / ağaç kökü konmaz (root_ok -> in_meadow); güneyde uzun nesnelerin tacı eve binmesin diye 7 hücre
    reserved = np.zeros((H, W), bool)
    reserved[hb[1] - 3:hb[3] + 8, hb[0] - 3:hb[2] + 4] = True
    reserved[spawn[1] - 3:spawn[1] + 4, spawn[0] - 3:spawn[0] + 4] = True
    if yol.any():
        ## yol + kapının önü (burunda 3 satır) + 4 hücre: nesne / ağaç kökü yok (konvoy geçsin, geniş nesne yanlardan çite / yola / kapıya binmesin)
        onluk = yol.copy()
        for (x, y) in kanat:
            onluk[y:y + 4, x] = True
        reserved |= C.cheb_dist(onluk, 5) <= 4
        ## kapı / yol ağzının önünde (kapı -> ev arası açıklık) palmiye YOK - kullanıcı 2026-12-05 "bunlar olmasın burda ağaç istemiyorum"
        ## (kanatlar ağaç yerleşiminde henüz engel maskesinde değil, bu yüzden açık yasak)
        collect_trees_ada.yasak = C.cheb_dist(onluk, PALMIYE_KAPI + 1) <= PALMIYE_KAPI

    def in_reserved(_m, x, y, pad=0.0):
        return 0 <= x < W and 0 <= y < H and bool(reserved[y, x])
    C.in_meadow = in_reserved
    izin_c = None
    if SAHIL_CIMEN:
        ## kıyı çimeni yalnız oyun burnunda; çit / kapı / yol hücrelerinden 4+ hücre uzakta
        engel_c = yol.copy()
        for (x, y) in list(fence) + list(kapi):
            engel_c[y, x] = True
        izin_c = cape & ~closed & (C.cheb_dist(engel_c, 5) > 4)
    build_terrain_ada(m, land, oasis, izin_c)
    C.cell_masks(m)
    build_band_ada(m, closed)
    C.paint_terrain(m)
    for (x, y), k in fence.items():
        m.put('Çit', (x, y), 'cit', (CIT_IDX[k], 0))
    for (x, y), k in kapi.items():
        m.put('Kapı', (x, y), 'cit', (CIT_IDX[k], 0))
    for c, co in tas.items():
        m.put('Yol', c, 'yol', co)
    n_pillar = place_pillars(m, pillars)
    n_band = place_band_mix(m) if CIT else C.place_band_rocks(m)
    scat = place_scatter_ada(m)
    trees = collect_trees_ada(m)
    placed, skipped = C.assign_tree_layers(m, trees)
    ndec = place_ground_decor_ada(m)
    nspots = C.place_spots(m, imgs)
    nplants = C.place_plants(m)
    nwater = C.place_water_decor(m, imgs)
    ncut = ncik = 0
    if not CIT:
        ## CIT'te kapalı: seyrek arka malzemede anakara kenarındaki nesnesiz hücreleri açıyordu (çitin arkasına yürünürdü)
        cov = C.harita_duvar.nesne_ortusu(m, imgs, C.tile_rgba, C.OBJ_LAYERS + ['Ağaç %d' % i for i in range(C.TREE_LAYERS)], H, W, C.T, C.FEET_SHIFT)
        ncut = C.harita_duvar.duvari_hizala(m, imgs, cov, C.compute_blocked, C.flood, C.P(*C.SPAWN), (C.PX0, C.PY0, C.PLAY, C.PLAY))
        ncik = C.harita_duvar.cikinti_temizle(m, imgs, C.compute_blocked, C.flood, C.P(*C.SPAWN), (C.PX0, C.PY0, C.PLAY, C.PLAY))
    water_cells = np.zeros((H, W), bool)
    for (x, y) in m.layers['Su']:
        water_cells[y, x] = True
    kilit = set()
    if yol.any():
        assert YOL_KILIT != C.BLOCKER_TILE
        play_m = np.zeros((H, W), bool)
        play_m[C.PY0:C.PY0 + C.PLAY, C.PX0:C.PX0 + C.PLAY] = True
        kilit = {(int(x), int(y)) for y, x in zip(*np.nonzero(yol & play_m))} | set(kanat)
        for (x, y) in kilit:
            m.put('Orman parçaları', (x, y), *YOL_KILIT)
            m.forest[y, x] = True
    m.yesil_engel = yesil_engel(m, imgs)
    blocked, reach, npocket, cat = seal_pockets_ada(m, imgs, water_cells, kilit)
    ## ev karoları (Harita.tmx gid'leri) + evin altındaki süsler temizlenir
    house = CE.load_house_col(EV_FIRSTGID)
    assert sorted(house['ev kapı'])[0][0] == CE.EXT_DOOR_COL, sorted(house['ev kapı'])
    house_layers = {n: {} for n in D.HOUSE_LAYERS}
    for name, cells in house.items():
        for (dx, dy), gid in cells.items():
            house_layers[name][(hb[0] + dx, hb[1] + dy)] = gid
    ## evin kutusuna (±1) değen süs nesnesi TÜMÜYLE silinir: eskiden yalnız kutu içindeki karoları siliniyordu, kutudan taşan yarısı
    ## (kemik / tümsek / ot) evin yanında yarım kalıyordu (kullanıcı 12-03: "eksik parçaları düzelt")
    temiz = ('Çalılar', 'Çalılar1', 'Çiçekler 1', 'Kum süsleri', 'Filiz', 'Leke')

    def in_box(c):
        return hb[0] - 1 <= c[0] <= hb[2] + 1 and hb[1] - 1 <= c[1] <= hb[3] + 1
    for ob in m.objects:
        if ob['layer'] in temiz and ob['kind'] != 'silindi' and any(in_box(c) for c in ob['cells']):
            for c in ob['cells']:
                m.layers[ob['layer']].pop(c, None)
            ob['kind'] = 'silindi'
    for lname in temiz:
        for c in [c for c in m.layers[lname] if in_box(c)]:
            m.layers[lname].pop(c, None)
    ## çit hücresine (ve taş yola, madde 943) değen yer süsü / bitki de tümüyle silinir (kemik / ot çitin üstüne biniyordu)
    nsil = 0
    for ob in m.objects:
        if ob['layer'] in temiz and ob['kind'] != 'silindi' and any(c in fence or c in kapi or c in tas for c in ob['cells']):
            for c in ob['cells']:
                m.layers[ob['layer']].pop(c, None)
            ob['kind'] = 'silindi'
            nsil += 1
    for lname in temiz:
        for c in [c for c in m.layers[lname] if c in fence or c in kapi or c in tas]:
            m.layers[lname].pop(c, None)
    if CIT:
        print('çite / taş yola değen süs silindi: %d, taş yol %d hücre, %d ayrı karo' % (nsil, len(tas), len(set(tas.values()))))
    hsets = [(EV_FIRSTGID, CE.EXT_TSX)]
    assert max(f for f, _ in house_tilesets_harita()) < EV_FIRSTGID
    walk = int((reach & m.c_land).sum())
    print('harita %dx%d, oyun alanı %d,%d %dx%d, ev %s, doğuş %s, vaha %s' % (W, H, C.PX0, C.PY0, C.PLAY, C.PLAY, hb, spawn, oasis))
    print('palmiye %d' % getattr(collect_trees_ada, 'palmiye', 0))
    print('sütun kümesi nesnesi %d, şerit kaya %d, serpiştirme %s, ağaç %d (sığmayan %d), yer süsü %s, leke %d, bitki %s, su süsü %d' % (
        n_pillar, n_band, scat, placed, skipped, ndec, nspots, nplants, nwater))
    print('duvar hizalama kırpılan %d, çıkıntı %d, mühürlenen cep %d, engel kategori %s, ulaşılır kara %d hücre (ada ~2650)' % (
        ncut, ncik, npocket, cat, walk))
    print('ev tileset\'leri:', hsets)
    print('burunda engel hücresi (su hariç) %d, burun karası %d' % (int((cape & blocked & ~water_cells).sum()), int(cape.sum())))
    ## karartma son ENGEL katmanından ölçülür: duvar hizalama anakara kenarında kayasız hücreleri açar (~90 hücre) - engelsiz, susuz her
    ## kara hücresi (nesne altı dahil) aydınlık kalır (test_col_ada aynı kuralla denetler)
    wall = np.zeros((H, W), bool)
    for (x, y) in m.layers['Orman parçaları']:
        wall[y, x] = True
    fmask = np.zeros((H, W), bool)
    for (x, y) in fence:
        fmask[y, x] = True
    for (x, y) in kapi:
        fmask[y, x] = True
    if CIT:
        ## çit hücresi engel şeridinde olmalı (yoksa çitin içinden geçilir); perde çitin ARKASINDAN başlar (çit + önü aydınlık)
        acik = [c for c in list(fence) + list(kapi) if not wall[c[1], c[0]]]
        print('çit hücresi %d, düz parça %d, engelsiz çit hücresi %d %s' % (len(fence), len(fruns), len(acik), acik[:8]))
    return m, imgs, house_layers, hsets, spawn, blocked, reach, sinir_karartma(closed, (cape & ~closed) | fmask | yol | reach | (land & ~wall & ~water_cells))


def main():
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    m, imgs, house_layers, hsets, spawn, blocked, reach, karartma = build()
    full = C.render(m, imgs)
    render_house(full, house_layers, hsets)
    ## önizleme: oyundaki gibi kararma bindirilmiş (onizleme_karartma_4.png)
    kar = full.convert('RGBA')
    kar.alpha_composite(karartma.resize(kar.size, Image.BILINEAR))
    kar.convert('RGB').resize((full.width // 4, full.height // 4), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_karartma_4.png'))
    T = C.T
    play = full.crop((C.PX0 * T, C.PY0 * T, (C.PX0 + C.PLAY) * T, (C.PY0 + C.PLAY) * T))
    play.resize((play.width // 2, play.height // 2), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_oyun_2.png'))
    full.resize((full.width // 4, full.height // 4), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_4.png'))
    ov = np.array(full.resize((C.W * 4, C.H * 4), Image.BOX).convert('RGBA'))
    bm = np.kron(blocked, np.ones((4, 4), bool))
    rm = np.kron(reach, np.ones((4, 4), bool))
    ov[bm] = (ov[bm] * 0.45 + np.array([200, 30, 30, 255]) * 0.55).astype(np.uint8)
    ov[~bm & ~rm] = (ov[~bm & ~rm] * 0.5 + np.array([30, 30, 220, 255]) * 0.5).astype(np.uint8)
    Image.fromarray(ov, 'RGBA').save(os.path.join(OUT_DIR, 'engel_4.png'))
    ## minimap (madde 950): gen_col.minimap oyun alanı dışındaki HER hücreyi (Orman parçaları) koyulaştırır; burada deniz de oyun alanı
    ## dışında kaldığı için minimapte oyun alanının suyu açık bir dikdörtgen gibi görünüyordu (kullanıcı: "minimapteki tuhaflık").
    ## Su hücreleri koyulaşmaz; yalnız kapalı KARA koyulaşır.
    su_h = np.zeros(m.forest.shape, bool)
    for (x, y) in m.layers['Su']:
        su_h[y, x] = True
    mm_a = np.array(full.resize((C.W, C.H), Image.BOX).convert('RGB')).astype(np.float32)
    ## yeşil katı nesnelerin görünmez engeli (yesil_engel) minimapte koyulaşmaz (anakara değil)
    mm_a = np.where((m.forest & ~su_h & ~m.yesil_engel)[..., None], mm_a * 0.62, mm_a)
    ## minimap görünümü haritadan taşar (160 hücre > 156x132); dışarısı dokunun KENAR pikselleri uzatılarak çizilir (minimap.gd UV sıkıştırma)
    ## -> kenardaki tek tük süs / kıyı pikselleri uzun çizgilere dönüşüyordu. Dış halka düz renk: su hücresi = suyun ortalaması, kara = kapalı
    ## karanın ortalaması.
    kara_h = m.forest & ~su_h & ~m.yesil_engel
    su_ort, kara_ort = mm_a[su_h & ~m.forest].mean(0), mm_a[kara_h].mean(0)
    halka = np.zeros(su_h.shape, bool)
    halka[0, :] = halka[-1, :] = halka[:, 0] = halka[:, -1] = True
    mm_a[halka & su_h] = su_ort
    mm_a[halka & ~su_h] = kara_ort
    mm = Image.fromarray(np.clip(mm_a, 0, 255).astype(np.uint8), 'RGB')
    mm.save(os.path.join(OUT_DIR, 'minimap.png'))
    if write:
        if os.path.exists(TMX_PATH) and os.path.exists(MD5_PATH) and '--force' not in sys.argv:
            now = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
            if now != open(MD5_PATH).read().strip():
                print('DURDU: harita/col_ada.tmx son yazımdan sonra değişmiş (Tiled?) - yazılmadı. Bilerek ezmek için --write --force.')
                sys.exit(2)
        write_tmx(m, house_layers, hsets, TMX_PATH)
        mm.save(MINIMAP_PATH)
        write_meta(spawn, META_PATH)
        water_mask_ada(m, imgs).save(WATER_MASK_PATH)
        karartma.save(KARARTMA_PATH)
        sys.path.insert(0, os.path.join(ROOT, 'tools', 'cit8'))
        import cit8  ## 4 yönlü çit hücreleri -> 8 yönlü çit (TMX + minimap)
        cit8.uygula('col_ada', TMX_PATH, MINIMAP_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


if __name__ == '__main__':
    if '--siluet' in sys.argv:
        siluet()
    else:
        main()
