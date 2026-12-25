# BATAKLIK (bataklik_ada) üreteci - 3. küçük harita (docs/ada_haritalari/PLAN.md Aşama 3, 2026-12-04).
# Kullanıcı: "mini bataklık adanın boyutunun %130u civarı kadar olsun, bataklığın dışı tamamen kendisiyle uyumlu geçilemeyen ağaçlarla
# kaplı olacak ağaçlarda sis olacak böylece geçilemeyeceği anlaşılacak, sınır çitlerle kapatılacak."
# (PLAN.md'deki "takımada" silüeti bu istekle değişti: deniz yok, ORMANLA ÇEVRİLİ KAPALI AÇIKLIK.)
#
# AÇIKLIK = çitle kapalı yürünür alan (~adanın 1,3 katı, sığ bataklık suyu dahil). Çit açıklığın hemen dışında KAPALI 4-komşu halka
# (köşe / basamak karoları çöl yarımadasının hücre ortalı çit atlası). Çitin dışı Kara Bataklık setinin ağaçlarıyla sık orman (görünmez
# engel "Orman parçaları"), üstünde SİS perdesi (sinir_karartma mekanizması, sis rengi). Ortada ana haritanın evi.
#
# Kullanım (proje kökünden):
#   python -I tools/bataklik_ada/gen_bataklik_ada.py --siluet   -> tools/bataklik_ada/out/siluet.png (yerleşim seçenekleri + ölçek için ada)
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dort_kose'))
import gen_dort_kose as D  # noqa: E402

OUT_DIR = os.path.join(HERE, 'out')
SEED = 20261204
ORAN = 1.30               ## yürünür alan / adanın yürünür karası (kullanıcı: "%130u civarı")
CW, CH = 200, 160         ## çalışma tuvali (sonra kırpılır)
RX, RY = 32, 20           ## oyun alanının dışında kamera için orman çerçevesi (ana harita / çöl yarımadası gibi)
SIS_ADIM_ONIZLEME = 4.0   ## silüet önizlemesi: çitten bu kadar hücre içeride sis tam yoğun

## Seçenekler. en: en/boy oranı; n: süperelips üssü (2 = elips, büyük = köşeleri yuvarlak dikdörtgen -> çit uzun düz parçalar);
## su: iç su düzeni ('golcuk' kenarda gölcükler, 'dere' ormandan girip çıkan dere, 'kusak' çit boyunca sazlık kuşağı).
SECENEKLER = [
    dict(k='A', ad='Oval açıklık, kenarda 4 gölcük', en=1.65, n=2.6, su='golcuk', tohum=1),
    dict(k='B', ad='Yuvarlak açıklık, kıvrılan dere', en=1.25, n=2.4, su='dere', tohum=2),
    dict(k='C', ad='Geniş açıklık, çit boyu sazlık kuşağı', en=1.45, n=3.2, su='kusak', tohum=3),
]


def clearing_shape(opt, s):
    """süperelips + hafif harmonikler (koy yok: eğrilik pozitif kalacak kadar küçük genlik)"""
    r = random.Random(SEED + 101 * opt['tohum'])
    cx, cy = CW / 2.0, CH / 2.0
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    ra, rb = s * math.sqrt(opt['en']), s / math.sqrt(opt['en'])
    u, v = (xx - cx) / ra, (yy - cy) / rb
    th = np.arctan2(v, u)
    harm = [(k, amp * r.uniform(0.6, 1.0), r.uniform(0, math.tau)) for k, amp in ((2, 0.05), (3, 0.03), (4, 0.012))]
    rad = 1.0 + sum(am * np.cos(k * th + ph) for k, am, ph in harm)
    n = opt['n']
    e = (np.abs(u) ** n + np.abs(v) ** n) ** (1.0 / n)
    return e <= rad


def hv_convex(C):
    """her satır / sütunda açıklık tek parça (çit halkası temiz kapalı yol olsun): aradaki boşlukları doldur"""
    C = C.copy()
    for y in range(C.shape[0]):
        xs = np.nonzero(C[y])[0]
        if len(xs):
            C[y, xs.min():xs.max() + 1] = True
    for x in range(C.shape[1]):
        ys = np.nonzero(C[:, x])[0]
        if len(ys):
            C[ys.min():ys.max() + 1, x] = True
    return C


def fence_ring(C):
    """açıklığa 8-komşu dış hücreler = çit. hv-dışbükey açıklıkta her hücrenin tam 2 çit 4-komşusu olur (kapalı yol)"""
    pad = np.pad(C, 1)
    d8 = np.zeros_like(C)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            d8 |= pad[1 + dy:1 + dy + C.shape[0], 1 + dx:1 + dx + C.shape[1]]
    F = d8 & ~C
    fp = np.pad(F, 1)
    nb = fp[:-2, 1:-1].astype(int) + fp[2:, 1:-1] + fp[1:-1, :-2] + fp[1:-1, 2:]
    bad = int((F & (nb != 2)).sum())
    return F, bad


def plan_clearing(opt, target):
    lo, hi = 8.0, 60.0
    for _ in range(28):
        mid = (lo + hi) / 2
        C = hv_convex(D.tidy(clearing_shape(opt, mid)))
        if int(C.sum()) < target:
            lo = mid
        else:
            hi = mid
    C = hv_convex(D.tidy(clearing_shape(opt, (lo + hi) / 2)))
    F, bad = fence_ring(C)
    return dict(C=C, F=F, bad=bad)


def place_house_mask(C):
    house_w = D.HOUSE_SRC[2] - D.HOUSE_SRC[0] + 1
    house_h = D.HOUSE_SRC[3] - D.HOUSE_SRC[1] + 1
    ys, xs = np.nonzero(C)
    gcx, gcy = xs.mean(), ys.mean()
    hx = int(round(gcx - house_w / 2.0))
    hy = int(round(gcy - house_h / 2.0)) - 1
    return (hx, hy, hx + house_w - 1, hy + house_h - 1), (int(round(gcx)), hy + house_h + 1)


def _blob(cx, cy, rx, ry, r, shape):
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float64)
    th = np.arctan2(yy - cy, xx - cx)
    rad = 1.0 + 0.12 * np.cos(2 * th + r.uniform(0, 6.28)) + 0.07 * np.cos(3 * th + r.uniform(0, 6.28))
    return np.hypot((xx - cx) / rx, (yy - cy) / ry) <= rad


def creek_points(opt, C):
    """dere orta çizgisi (tuval hücresi, kayan): açıklığın dış üçte birinde kıvrılan yay, iki ucu çitin dışında (ormandan gelir / ormana gider)"""
    r = random.Random(SEED + 7 * opt['tohum'])
    ys, xs = np.nonzero(C)
    gcx, gcy = xs.mean(), ys.mean()
    a0 = r.uniform(0, math.tau)
    a1 = a0 + r.uniform(1.9, 2.3)
    ra = (xs.max() - xs.min()) / 2.0
    rb = (ys.max() - ys.min()) / 2.0
    pts = []
    for i in range(81):
        t = i / 80.0
        a = a0 + (a1 - a0) * t
        k = 1.08 - 0.42 * math.sin(math.pi * t) + 0.05 * math.sin(t * 9.0 + 1.3)
        pts.append((gcx + math.cos(a) * ra * k, gcy + math.sin(a) * rb * k))
    return dik_uclar(pts, C, gcx, gcy, ra, rb)


## Derenin iki ucu çit halkasını DİK keser (kullanıcı 2026-12-04: "çitler suya girmiş"): yay ucu halkaya yatık giriyordu -> dere çit
## hattı boyunca akıyor, çit suyun içinde kalıyordu. Uç, çitten UC_ICERI hücre içeride yaydan ayrılır, en yakın eksen yönünde (elips
## normali yatay / dikeye yuvarlanır) dışarı kıvrılır (ikinci derece Bezier: yayın yönüyle başlar, halkada eksene dik).
UC_ICERI = 6


def dik_uclar(pts, C, gcx, gcy, ra, rb):
    H, W = C.shape
    dist = D.cheb_dist(C, 30)  ## açıklık hücresinin çit halkasına uzaklığı

    def ins(p, k=1):
        x, y = int(math.floor(p[0])), int(math.floor(p[1]))
        return 0 <= x < W and 0 <= y < H and bool(C[y, x]) and dist[y, x] >= k
    out = list(pts)
    for _ in range(2):
        i = next(k for k, p in enumerate(out) if ins(p, UC_ICERI))
        ex, ey = out[i]
        nx, ny = (ex - gcx) / (ra * ra), (ey - gcy) / (rb * rb)
        n = (math.copysign(1.0, nx), 0.0) if abs(nx) >= abs(ny) else (0.0, math.copysign(1.0, ny))
        s = 0.0
        while ins((ex + n[0] * s, ey + n[1] * s)):
            s += 0.25
        q = (ex + n[0] * (s + 3.0), ey + n[1] * (s + 3.0))  ## halkanın 2-3 hücre dışı (build() DERE_UZANTI kadar uzatır)
        j = min(i + 6, len(out) - 1)
        p0 = out[j]
        bez = []
        for k in range(24):
            t = k / 23.0
            bez.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * ex + t * t * q[0], (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * ey + t * t * q[1]))
        out = (bez[::-1] + out[j + 1:])[::-1]  ## öbür uç için ters çevrilir; iki turda yön eski haline döner
    return out


def plan_water(opt, plan, house_box):
    """iç su (yürünür sığ bataklık suyu). Ortada / ev çevresinde su yok (kullanıcı çölde: "ortadaki su olmasın")."""
    r = random.Random(SEED + 7 * opt['tohum'])
    C, F = plan['C'], plan['F']
    water = np.zeros_like(C)
    dist = D.cheb_dist(C, 30)            ## çite uzaklık (hücre)
    hx0, hy0, hx1, hy1 = house_box
    hcx, hcy = (hx0 + hx1) / 2.0, (hy0 + hy1) / 2.0
    ys, xs = np.nonzero(C)
    gcx, gcy = xs.mean(), ys.mean()
    house_keep = np.zeros_like(C)
    house_keep[max(0, hy0 - 7):hy1 + 9, max(0, hx0 - 8):hx1 + 9] = True
    if opt['su'] == 'golcuk':
        angs = [r.uniform(0, math.tau)]
        for _ in range(3):
            angs.append(angs[-1] + math.tau / 4 + r.uniform(-0.35, 0.35))
        for a in angs:
            ## açıklığın o yöndeki kenarından 6-7 hücre içeride
            px, py = gcx, gcy
            for t in range(200):
                qx, qy = gcx + math.cos(a) * t * 0.5, gcy + math.sin(a) * t * 0.5
                if not C[int(round(qy)), int(round(qx))]:
                    break
                px, py = qx, qy
            k = 7.5
            bx, by = px - math.cos(a) * k, py - math.sin(a) * k
            water |= _blob(bx, by, r.uniform(4.0, 5.2), r.uniform(2.8, 3.6), r, C.shape)
    elif opt['su'] == 'dere':
        pts = creek_points(opt, C)
        yy, xx = np.mgrid[0:C.shape[0], 0:C.shape[1]].astype(np.float64)
        dmin = np.full(C.shape, 1e9)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            vx, vy = x1 - x0, y1 - y0
            L = vx * vx + vy * vy or 1.0
            t = np.clip(((xx - x0) * vx + (yy - y0) * vy) / L, 0, 1)
            dmin = np.minimum(dmin, np.hypot(xx - x0 - t * vx, yy - y0 - t * vy))
        wid = 1.6 + 0.6 * np.sin(xx * 0.21 + yy * 0.13)
        water = dmin <= wid
    elif opt['su'] == 'kusak':
        yy, xx = np.mgrid[0:C.shape[0], 0:C.shape[1]].astype(np.float64)
        th = np.arctan2(yy - gcy, xx - gcx)
        sel = np.zeros_like(C)
        a = r.uniform(0, math.tau)
        for _ in range(3):
            w = r.uniform(0.55, 0.8)
            d = np.angle(np.exp(1j * (th - a)))
            sel |= np.abs(d) <= w / 2
            a += math.tau / 3 + r.uniform(-0.3, 0.3)
        band = (dist >= 2) & (dist <= 3 + (np.sin(th * 7.0) > 0.3))
        water = band & sel
    water &= C & ~house_keep
    water = D.tidy(water.copy())
    water &= C & ~house_keep
    return water


## ---------------------------------------------------------------- önizleme
C_FOREST, C_FOG = (40, 64, 44), (196, 206, 198)
C_GROUND, C_GRASS = (92, 104, 62), (86, 116, 66)
C_WATER, C_FENCE = (43, 86, 65), (150, 104, 60)
C_HOUSE, C_SPAWN = (150, 64, 44), (255, 255, 255)
PXC = 3


def _font(size):
    for f in ('arial.ttf', 'C:/Windows/Fonts/arial.ttf'):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def render_option(plan, water, house_box, spawn):
    C, F = plan['C'], plan['F']
    img = np.zeros((CH, CW, 3), np.float64)
    img[:] = C_FOREST
    ## orman dokusu (önizleme: koyu / açık benekler = ağaç tepeleri)
    rr = np.random.default_rng(5)
    speck = rr.random((CH, CW))
    img[(speck > 0.72) & ~C & ~F] = (52, 80, 52)
    img[(speck < 0.12) & ~C & ~F] = (30, 48, 34)
    ## sis: çitten uzaklaştıkça yoğun
    inside = C | F
    dout = D.cheb_dist(~inside, 12).astype(np.float64)
    t = np.clip(dout / SIS_ADIM_ONIZLEME, 0, 1)
    a = (0.68 * t * t * (3 - 2 * t))[..., None]
    img = img * (1 - a) + np.array(C_FOG) * a
    rng = np.random.default_rng(9)
    g = rng.random((CH, CW))
    img[C] = C_GROUND
    img[C & (g > 0.55)] = C_GRASS
    img[water] = C_WATER
    img[F] = C_FENCE
    x0, y0, x1, y1 = house_box
    img[y0:y1 + 1, x0:x1 + 1] = C_HOUSE
    ys, xs = np.nonzero(inside)
    bx0, bx1, by0, by1 = xs.min(), xs.max(), ys.min(), ys.max()
    cx0, cy0 = max(0, bx0 - 10), max(0, by0 - 8)
    cx1, cy1 = min(CW, bx1 + 11), min(CH, by1 + 9)
    crop = Image.fromarray(np.clip(img[cy0:cy1, cx0:cx1], 0, 255).astype(np.uint8), 'RGB')
    crop = crop.resize(((cx1 - cx0) * PXC, (cy1 - cy0) * PXC), Image.NEAREST)
    dr = ImageDraw.Draw(crop)
    sx, sy = (spawn[0] - cx0) * PXC + PXC // 2, (spawn[1] - cy0) * PXC + PXC // 2
    dr.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=C_SPAWN)
    return crop


def ada_walk_and_img():
    out, outm, _n = D.plan_island()
    walk = int((outm & ~D.edge_mask(out)).sum())
    img = np.zeros((D.H, D.W, 3), np.uint8)
    img[:] = (38, 84, 116)
    img[out] = (120, 150, 80)
    img[D.edge_mask(out)] = (226, 200, 140)
    x0, y0 = max(0, D.PX0 - 8), max(0, D.PY0 - 8)
    x1, y1 = min(D.W, D.PX0 + D.PW + 8), min(D.H, D.PY0 + D.PH + 8)
    crop = Image.fromarray(img[y0:y1, x0:x1], 'RGB').resize(((x1 - x0) * PXC, (y1 - y0) * PXC), Image.NEAREST)
    return walk, crop


def siluet():
    os.makedirs(OUT_DIR, exist_ok=True)
    ada_walk, ada_img = ada_walk_and_img()
    target = int(round(ada_walk * ORAN))
    print('ada yürünür %d -> hedef %d (x%.2f)' % (ada_walk, target, ORAN))
    panels = []
    for opt in SECENEKLER:
        plan = plan_clearing(opt, target)
        house_box, spawn = place_house_mask(plan['C'])
        water = plan_water(opt, plan, house_box)
        ys, xs = np.nonzero(plan['C'])
        print('%s %s: yürünür %d (ada x%.2f), açıklık %dx%d, çit %d hücre (bozuk %d), su %d hücre (%%%.0f), ev %s' % (
            opt['k'], opt['ad'], int(plan['C'].sum()), plan['C'].sum() / float(ada_walk), xs.max() - xs.min() + 1,
            ys.max() - ys.min() + 1, int(plan['F'].sum()), plan['bad'], int(water.sum()), 100.0 * water.sum() / plan['C'].sum(), house_box))
        panels.append(('%s - %s' % (opt['k'], opt['ad']), render_option(plan, water, house_box, spawn)))
    panels.append(('Mevcut ada (ölçek için, aynı büyütme)', ada_img))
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


## ================================================================ HARİTA (seçilen yerleşim, Kara Bataklık setiyle)
## Kullanıcı 2026-12-04: yerleşim B (yuvarlak açıklık + kıvrılan dere), yaratıklar SİSLİ ORMANDAN gelir (adadaki "deniz yalnız yaratıklara
## açık" kuralının eşi). Katmanlar:
##  - "Orman parçaları/Orman parçaları": oyun alanının DIŞI (kamera çerçevesi) + açıklıkta kapalı cep -> herkese engel (ada / çöl gibi);
##  - "Orman parçaları/Sis ormanı": oyun alanında açıklığın dışı (çit dahil) -> YALNIZ oyuncuya engel (terrain_collision.gd, profil
##    "ormandan_gelir"); yaratık yol ızgarası saymaz, yaratıklar orada doğup ağaçların arasından yürür, alçak çiti aşar.
## Çizim: Kara Bataklık'ın (tools/bataklik/gen_bataklik.py) karoları ve fonksiyonları - modül import edilir, boyut / doğuş / bölge / yoğunluk
## globalleri EZİLİR (Kara Bataklık'ın çıktısı değişmez). EV = ana haritanın kütük evi (Harita.tmx karoları AYNI firstgid'le, bataklık setleri
## GID_OFFSET'ten). Çit = çöl yarımadasının hücre ortalı çit atlasının bataklık kopyası.
SECIM = 'B'
CAMUR_ESIK = 0.66          ## çamur gürültüsünün açıklıktaki eşiği (yüzdelik): 0,66 -> açıklığın ~%26'sı çamur
GID_OFFSET = 50000        ## bataklık setlerinin ilk firstgid'i (Harita.tmx'in en büyüğü 34768 + karo sayısı; ev karoları kendi firstgid'iyle)
SERIT = 8                 ## açıklık kutusundan oyun alanı kenarına en az (hücre): yaratık şeridi (sisli orman, oyuncuya kapalı)
DERE_UZANTI = 6           ## dere çitin dışına (sisli ormana) bu kadar hücre uzanır (ormandan gelir / ormana gider)
DOGUS_GERI = (3, 7)       ## yaratık doğuş hücreleri: çitten bu kadar (en az, en çok) hücre geride (sisin içinden çıksın)
HDIR = os.path.join(ROOT, 'harita')
TMX_PATH = os.path.join(HDIR, 'bataklik_ada.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim.md5')
MINIMAP_PATH = os.path.join(ROOT, 'assets', 'ui', 'minimap_bataklik_ada.png')
META_PATH = os.path.join(ROOT, 'scripts', 'bataklik_ada_meta.gd')
WATER_MASK_PATH = os.path.join(ROOT, 'assets', 'map', 'bataklik_ada_su_derinlik.png')
SIS_PATH = os.path.join(ROOT, 'assets', 'map', 'bataklik_ada_sinir_karartma.png')  ## sis; ad çöl yarımadasının karartmasıyla aynı kalıpta (uret.py load_full bindirir)
SIS_PX = 4                ## teksel / hücre (scripts/sinir_karartma.gd PX)
SIS_RENK = (192, 202, 194)  ## soluk yeşilimsi gri sis
SIS_MAX = 0.56            ## en yoğun alfa (ağaçlar sisin ardında okunur)
SIS_ADIM = 5.0            ## hücre: çitten bu kadar geride tam yoğun (smoothstep)
SIS_KATMAN = 'Sis ormanı'
## orman ağacı karışımı (ağırlık) - Kara Bataklık TREE_SETS; yön bölgesine göre REGION_TREES de karışır
ICERI_AGAC = 6            ## açıklıkta tek ağaç (az engel: çöl yarımadası madde 939 dersi)
ICERI_AGAC_ARALIK = 12
CIT_SRC = os.path.join(HDIR, 'Ev', 'Tiled_files', 'exterior.png')
CIT_KESIM = [('H', 192, 32), ('V', 184, 48), ('TL', 184, 32), ('TR', 208, 32), ('BL', 184, 64), ('BR', 208, 64), ('UL', 192, 32), ('UR', 192, 32)]
CIT_IDX = {k: i for i, (k, _, _) in enumerate(CIT_KESIM)}
HOUSE_GROUP = 'ev'

sys.path.insert(0, os.path.join(ROOT, 'tools', 'bataklik'))
import gen_bataklik as B  # noqa: E402

if not any(k == 'cit' for k, _, _, _ in B.TILESETS):
    B.TILESETS.append(('cit', 'bataklik/Bataklık çit.tsx', len(CIT_KESIM), len(CIT_KESIM)))
    B.TS_FILES['cit'] = 'b_cit.png'
if ('Çit', 'Çit') not in B.LAYERS:
    B.LAYERS.insert(B.LAYERS.index(('Su', 'Su ayrıntılar 2')) + 1, ('Çit', 'Çit'))
if ('Orman parçaları', SIS_KATMAN) not in B.LAYERS:
    B.LAYERS.insert(B.LAYERS.index(('Orman parçaları', 'Orman parçaları')) + 1, ('Orman parçaları', SIS_KATMAN))


def cit_atlas():
    """harita/bataklik/b_cit.png (8 karo) + Bataklık çit.tsx - çöl yarımadasının cit_atlas'ıyla aynı kesim (ana evin çit çerçevesi, hücre ortalı)"""
    src = Image.open(CIT_SRC).convert('RGBA')
    out = Image.new('RGBA', (16 * len(CIT_KESIM), 16), (0, 0, 0, 0))
    for i, (k, sx, sy) in enumerate(CIT_KESIM):
        t = np.array(src.crop((sx, sy, sx + 16, sy + 16)))
        if k == 'UL':
            t[:, :2] = 0
        elif k == 'UR':
            t[:, 15:] = 0
        out.paste(Image.fromarray(t, 'RGBA'), (16 * i, 0))
    png = os.path.join(B.BDIR, 'b_cit.png')
    if not os.path.exists(png) or Image.open(png).convert('RGBA').tobytes() != out.tobytes():
        out.save(png)
    tsx = ('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Bataklık çit" tilewidth="16" tileheight="16" '
           'tilecount="%d" columns="%d">\n <image source="b_cit.png" width="%d" height="16"/>\n</tileset>\n' % (len(CIT_KESIM), len(CIT_KESIM), 16 * len(CIT_KESIM)))
    path = os.path.join(B.BDIR, 'Bataklık çit.tsx')
    if not os.path.exists(path) or open(path, encoding='utf-8').read() != tsx:
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(tsx)


def cit_karolari(cells):
    """çit hücre kümesi -> {hücre: karo adı}; halkada her hücrenin 2 çit 4-komşusu var (düz ya da köşe). Dere geçişinde halka kesilir
    (çit suya girmez, kullanıcı 2026-12-04): yatay uç UL / UR (bitiş direği), dikey uç V (çöl yarımadasının cit_karolari'si gibi)"""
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


def to_map(plan):
    """tuval -> harita: oyun alanı = açıklık + çit kutusu + en az SERIT hücre yaratık şeridi, KARE (gen_bataklik PLAY x PLAY bekler),
    çevresinde RX / RY hücre kamera çerçevesi"""
    ys, xs = np.nonzero(plan['C'] | plan['F'])
    bw, bh = int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)
    S = max(bw, bh) + 2 * SERIT
    px0 = int(xs.min()) - (S - bw) // 2
    py0 = int(ys.min()) - (S - bh) // 2
    ox, oy = px0 - RX, py0 - RY
    W, H = S + 2 * RX, S + 2 * RY
    assert ox >= 0 and oy >= 0 and ox + W <= CW and oy + H <= CH, ('tuval küçük', ox, oy, W, H)
    return dict(ox=ox, oy=oy, W=W, H=H, PX0=RX, PY0=RY, PLAY=S)


def setup_globals(g, spawn_map, regions):
    B.W, B.H, B.PX0, B.PY0, B.PLAY = g['W'], g['H'], g['PX0'], g['PY0'], g['PLAY']
    B.SPAWN = (spawn_map[0] - g['PX0'], spawn_map[1] - g['PY0'])
    B.rng = random.Random(SEED + 500)
    B.nprng = np.random.default_rng(SEED + 500)
    B.REGIONS = regions
    B.CLEARINGS = {k: 4 for k in regions}
    B.YOGUNLUK = dict(B.YOGUNLUK, orman_aralik=2, nesne_sayi=16, leke_deneme=140, tek_sayi=0)


def regions_for(C_m, spawn, creek_mid, g):
    """bölge adları ağaç / nesne / bitki karışımını seçer (nearest_region): doğuş = kamp, dere ortası = sazlık, açıklığın dört yanı ölü orman /
    mantar / eğrelti / cadı (orman halkası da yönüne göre farklı ağaç karışımı alır)"""
    ys, xs = np.nonzero(C_m)
    gcx, gcy = xs.mean(), ys.mean()
    ra, rb = (xs.max() - xs.min()) / 2.0, (ys.max() - ys.min()) / 2.0
    out = {'kamp': (spawn[0] - g['PX0'], spawn[1] - g['PY0']), 'sazlik': (creek_mid[0] - g['PX0'], creek_mid[1] - g['PY0'])}
    for name, a in (('olu_orman', -0.6), ('mantar', 0.9), ('egrelti', 2.4), ('cadi', 3.9)):
        out[name] = (gcx + math.cos(a) * ra * 0.85 - g['PX0'], gcy + math.sin(a) * rb * 0.85 - g['PY0'])
    return out


def build_terrain_ada(m, C_m, F_m, creek_pts, house_box, spawn):
    """köşe ızgarası (Kara Bataklık build_terrain gibi): su = dere (orta çizgiye uzaklık <= gürültülü yarı genişlik), ev çevresi kuru, çitin
    dışında DERE_UZANTI hücreye kadar (dere ormandan gelir); çamur = parçalı doğal yamalar, açıklığın ~%26'sı (sudan en az 2 köşe)"""
    H, W = B.H, B.W
    VH, VW = H + 1, W + 1
    yy, xx = np.mgrid[0:VH, 0:VW].astype(np.float64)
    n1 = B.fbm((VH, VW), 22, SEED + 1)
    n2 = B.fbm((VH, VW), 9, SEED + 2)
    d = B.dist_field((VH, VW), [creek_pts])
    wid = (1.15 + 0.55 * n1 + 0.45 * np.sin(xx * 0.21 + yy * 0.13)) * 1.05
    ## çit halkasını geçtiği yerde dere daralır: çitsiz su geçidi kısa kalır (kullanıcı 2026-12-04: "çitler suya girmiş")
    fd = np.pad(D.cheb_dist(~F_m, 4).astype(np.float64), 1, constant_values=4.0)
    fdc = np.minimum.reduce([fd[:-1, :-1], fd[:-1, 1:], fd[1:, :-1], fd[1:, 1:]])
    wid = np.minimum(wid, 1.0 + 0.3 * fdc)
    water = d <= wid
    ## dere yalnız açıklıkta + çitin dışında DERE_UZANTI hücreye kadar (oyun alanını / çerçeveyi geçmez)
    near = D.cheb_dist(~(C_m | F_m), DERE_UZANTI + 2) <= DERE_UZANTI
    pc = np.pad(near, 1, constant_values=False)
    corner_ok = pc[:-1, :-1] & pc[:-1, 1:] & pc[1:, :-1] & pc[1:, 1:]
    water &= corner_ok
    hx0, hy0, hx1, hy1 = house_box
    water[max(0, hy0 - 7):hy1 + 10, max(0, hx0 - 8):hx1 + 10] = False
    water = B.remove_small(water, 3, True)
    water = B.remove_small(water, 4, False)
    water = B.fix_diagonals(water, prefer=True)
    land = ~water
    ## ÇAMUR - PARÇALI + DOĞAL (kullanıcı 2026-12-04: "bataklıkta hiç çamur v.s yok heryerin yeşillik olmasından hoşlanmadım" -> büyük
    ## düzlük / patika / çamur taban önizlemelerinden sonra "daha parçalı ve doğal dursun"): bükülmüş (domain warp) iki ölçekli gürültü + bölge
    ## yoğunluğu + dereye yakınlık; açıklığın ~%26'sı, her yana dağılmış düzensiz yamalar ve içlerinde çimen adacıkları. Eskisi ev önü
    ## avlusu + %7 yama (~%9). Sudan en az 2 köşe (setin kıyı karoları çimen saçaklı); ormanın çamuru forest_floor'dan.
    sx, sy = spawn
    pcm = np.pad(C_m, 1, constant_values=False)
    in_c = pcm[:-1, :-1] & pcm[:-1, 1:] & pcm[1:, :-1] & pcm[1:, 1:]
    wx = (B.fbm((VH, VW), 14, SEED + 11) - 0.5) * 12
    wy = (B.fbm((VH, VW), 14, SEED + 12) - 0.5) * 12
    iy = np.clip(np.rint(yy + wy).astype(int), 0, VH - 1)
    ix = np.clip(np.rint(xx + wx).astype(int), 0, VW - 1)
    big = B.fbm((VH, VW), 6, SEED + 4)[iy, ix]
    small = B.fbm((VH, VW), 3, SEED + 5)[iy, ix]
    yogun = B.fbm((VH, VW), 22, SEED + 6)  ## bölge bölge seyrek / sık (hiçbir yan boş kalmaz)
    wet = np.exp(-np.maximum(d - wid, 0.0) / 12.0)
    f = 0.6 * big + 0.4 * small + 0.10 * yogun + 0.10 * wet
    mud = in_c & (f > np.quantile(f[in_c], CAMUR_ESIK))
    mud |= np.hypot((xx - sx - 0.5) / 4.5, (yy - sy - 0.5) / 2.6) + (n2 - 0.5) * 0.6 < 1.0  ## kapı önü
    wd = B.cheb_dist(water, 4)
    mud &= land & (wd > 2)
    mud = B.remove_small(mud, 6, True)
    mud = B.remove_small(mud, 3, False)
    mud = B.fix_diagonals(mud, prefer=False)
    mud &= land & (wd > 2)
    mud = B.fix_diagonals(mud, prefer=False)
    grass = land & ~mud
    print('çamur: açıklık köşelerinin %%%.0f' % (100.0 * (mud & in_c).sum() / max(1, in_c.sum())))
    m.v_water, m.v_land, m.v_mud, m.v_grass, m.v_tall = water, land, mud, grass, np.zeros_like(land)
    m.trail_dist = np.full((VH, VW), 99.0)
    yy_i, xx_i = np.mgrid[0:VH, 0:VW]
    lx, ly = xx_i - B.PX0, yy_i - B.PY0
    m.edge = np.minimum.reduce([lx, ly, B.PLAY - lx, B.PLAY - ly])
    m.pools, m.islands = [], []
    m.river_dist = np.full((VH, VW), 1e9)


def build_forest_ada(m, C_m, F_m):
    """orman = açıklığın dışı (çit dahil). Oyun alanının dışı herkese engel ("Orman parçaları"), içi yalnız oyuncuya ("Sis ormanı")."""
    H, W = B.H, B.W
    m.forest = ~C_m
    m.forest_band = m.forest.copy()
    m.zone = np.where(m.forest, 2, 0)
    m.D = np.zeros((H, W))
    yy, xx = np.mgrid[0:H, 0:W]
    play = (xx >= B.PX0) & (xx < B.PX0 + B.PLAY) & (yy >= B.PY0) & (yy < B.PY0 + B.PLAY)
    m.play = play
    for y, x in zip(*np.nonzero(m.forest & ~play)):
        m.put('Orman parçaları', (int(x), int(y)), *B.BLOCKER_TILE)
    for y, x in zip(*np.nonzero(m.forest & play)):
        m.put(SIS_KATMAN, (int(x), int(y)), *B.BLOCKER_TILE)


def collect_trees_ada(m, C_m, F_m, house_box):
    """orman: sık ağaç (gövde aralığı orman_aralik), hiçbir karosu açıklığa / çite / çitin 1 hücre içine binmez (güney çitinde uzun ağaç
    geride kalır) -> ikinci geçişte boşluklar küçük ağaçla dolar. Açıklık: ICERI_AGAC tek ağaç (evden, sudan, çitten uzak)."""
    rng = B.rng
    H, W = B.H, B.W
    forbid = C_m | F_m
    trees = []
    trunk = {}

    def free(cx, by, r):
        return not any((cx + dx, by + dy) in trunk for dx in range(-r, r + 1) for dy in range(-r, r + 1))

    def cells_ok(key, x, y):
        for (c, _) in m.obj_cells(key, x, y):
            if not (0 <= c[0] < W and 0 <= c[1] < H) or forbid[c[1], c[0]]:
                return False
        return True

    fy, fx = np.nonzero(m.forest & ~F_m)
    order = list(zip(fx.tolist(), fy.tolist()))
    rng.shuffle(order)
    for small in (False, True):
        for (x, y) in order:
            if not m.c_land[y, x] and not small:
                continue
            if not free(x, y, B.YOGUNLUK['orman_aralik'] if not small else 1):
                continue
            reg = B.nearest_region(x, y)
            key = B.pick_tree(reg, big=not small)
            if small and B.ATLAS['objects'][key]['ht'] > 4:
                continue
            if not B.obj_rect_ok(m, key, x, y) or not cells_ok(key, x, y) or not B.south_of_objects(m, key, x, y):
                continue
            trees.append((key, x, y))
            trunk[(x, y)] = True
    n_forest = len(trees)
    ## açıklıktaki tek ağaçlar
    hx0, hy0, hx1, hy1 = house_box
    dist_f = D.cheb_dist(C_m, 12)
    cand = [(rng.random(), x, y) for y, x in zip(*np.nonzero(C_m & (dist_f >= 6)))]
    cand.sort()
    inner = []
    for _, x, y in cand:
        if len(inner) >= ICERI_AGAC:
            break
        if hx0 - 10 <= x <= hx1 + 10 and hy0 - 8 <= y <= hy1 + 12:
            continue
        if m.c_wd[y, x] < 3 or any(math.hypot(x - a, y - b) < ICERI_AGAC_ARALIK for a, b in inner):
            continue
        key = B.pick_tree(B.nearest_region(x, y))
        if not B.obj_rect_ok(m, key, x, y) or not B.south_of_objects(m, key, x, y):
            continue
        if any(not C_m[c[1], c[0]] or (hx0 - 2 <= c[0] <= hx1 + 2 and hy0 - 2 <= c[1] <= hy1 + 2) for c, _ in m.obj_cells(key, x, y)):
            continue
        trees.append((key, x, y))
        inner.append((x, y))
    return trees, n_forest, len(inner)


def house_tilesets(house):
    """evin gid'lerini içeren Harita.tmx tileset'leri: [(firstgid, source)] (AYNI firstgid - karolar ana haritadan birebir)"""
    import xml.etree.ElementTree as ET
    root = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    sets = sorted((int(t.get('firstgid')), t.get('source')) for t in root.findall('tileset'))
    assert sets[-1][0] < GID_OFFSET, ('GID_OFFSET küçük', sets[-1])
    used = set()
    for cells in house.values():
        for gid in cells.values():
            gg = gid & 0x1FFFFFFF
            used.add(max(f for f, _ in sets if f <= gg))
    return [(f, s) for f, s in sets if f in used]


def tmx_layers():
    """B.LAYERS + ev grubu "Orman parçaları" grubunun hemen ardında (çöl yarımadasındaki sırayla)"""
    out = []
    last_orman = max(i for i, (g, _) in enumerate(B.LAYERS) if g == 'Orman parçaları')
    for i, (grp, name) in enumerate(B.LAYERS):
        out.append((grp, name))
        if i == last_orman:
            out += [(HOUSE_GROUP, n) for n in D.HOUSE_LAYERS]
    return out


def write_tmx(m, house_layers, hsets, path):
    first = {}
    g = GID_OFFSET
    for key, _, cols, count in B.TILESETS:
        first[key] = (g, cols)
        g += count
    layers = tmx_layers()
    W, H = B.W, B.H
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<map version="1.10" tiledversion="1.12.2" orientation="orthogonal" renderorder="right-down" width="%d" height="%d" '
             'tilewidth="16" tileheight="16" infinite="0" nextlayerid="%d" nextobjectid="1">' % (W, H, len(layers) + 20)]
    for fg, src in hsets:
        lines.append(' <tileset firstgid="%d" source="%s"/>' % (fg, src))
    for key, src, cols, count in B.TILESETS:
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
                        ts, (c, r) = t
                        g0, cols = first[ts]
                        row.append(str(g0 + r * cols + c))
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


def render_house(full, house_layers, hsets):
    import xml.etree.ElementTree as ET
    root = ET.Element('map')
    for fg, src in hsets:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts = D.tmxlib.Tilesets(root)
    for name in D.HOUSE_LAYERS:
        for (x, y), gid in sorted(house_layers[name].items(), key=lambda kv: (kv[0][1], kv[0][0])):
            t = ts.tile(gid)
            if t is not None:
                full.alpha_composite(t.convert('RGBA'), (x * B.T, y * B.T))


def sis_dokusu(lit):
    """SİS PERDESİ (scripts/sinir_karartma.gd, profil "sinir_karartma"): aydınlık bölge (açıklık + çit) sınırında 0, Öklid uzaklığıyla
    SIS_ADIM hücrede SIS_MAX'a (smoothstep). Hücre başına SIS_PX teksel. scipy yok: uzaklık = yarıçap içindeki kaydırmaların en küçüğü."""
    R = SIS_PX
    big = np.kron(lit.astype(np.uint8), np.ones((R, R), np.uint8)) > 0
    lim = int(math.ceil(SIS_ADIM * R))
    d2 = np.full(big.shape, lim * lim + 1, np.int32)
    hh, ww = big.shape
    for dy in range(-lim, lim + 1):
        for dx in range(-lim, lim + 1):
            q = dx * dx + dy * dy
            if q > lim * lim:
                continue
            src = big[max(0, dy):hh + min(0, dy), max(0, dx):ww + min(0, dx)]
            dst = d2[max(0, -dy):hh + min(0, -dy), max(0, -dx):ww + min(0, -dx)]
            np.minimum(dst, np.where(src, q, dst), out=dst)
    t = np.clip(np.sqrt(d2) / float(lim), 0.0, 1.0)
    a = SIS_MAX * t * t * (3.0 - 2.0 * t)
    rgba = np.zeros(a.shape + (4,), np.uint8)
    rgba[..., :3] = SIS_RENK
    rgba[..., 3] = np.round(a * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')


def write_meta(spawn_map, path, n_dogus):
    sx, sy = spawn_map
    lines = ['extends RefCounted', '',
             '## BATAKLIK (bataklik_ada) haritasının çalışma anı verisi - tools/bataklik_ada/gen_bataklik_ada.py --write ÜRETİR (elle düzenleme; üreteç ezer).',
             '## Koordinatlar dünya pikseli (Harita (0,0)\'da). Oyun alanı = çitli açıklık + sisli orman şeridi (KARE).', '',
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % (B.PX0, B.PY0, B.PLAY, B.PLAY),
             'const SPAWN := Vector2(%d, %d)' % (sx * B.T + 8, sy * B.T + 8),
             '## Yaratık doğuş hücreleri (Sis ormanı, çitten %d..%d hücre geride, ağaç gövdesi değil, açıklığa yaratık yoluyla ulaşılır): %d' % (
                 DOGUS_GERI[0], DOGUS_GERI[1], n_dogus),
             'const SIS_DOGUS_GERI := Vector2i(%d, %d)' % DOGUS_GERI]
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def build():
    opt = next(o for o in SECENEKLER if o['k'] == SECIM)
    ada_walk = 2660
    plan = plan_clearing(opt, int(round(ada_walk * ORAN)))
    house_box_c, spawn_c = place_house_mask(plan['C'])
    pts_c = creek_points(opt, plan['C'])
    g = to_map(plan)
    ox, oy, W, H = g['ox'], g['oy'], g['W'], g['H']

    def cut(a):
        return a[oy:oy + H, ox:ox + W].copy()
    C_m, F_m = cut(plan['C']), cut(plan['F'])
    hb = (house_box_c[0] - ox, house_box_c[1] - oy, house_box_c[2] - ox, house_box_c[3] - oy)
    spawn = (spawn_c[0] - ox, spawn_c[1] - oy)
    ## dere: tuval -> harita köşe koordinatı (hücre (x, y)'nin merkezi = köşe x + 0.5), iki uç ormana uzatılır
    pts = [(x - ox + 0.5, y - oy + 0.5) for x, y in pts_c]
    for end, nxt in ((0, 1), (-1, -2)):
        ex, ey = pts[end]
        dx, dy = ex - pts[nxt][0], ey - pts[nxt][1]
        L = math.hypot(dx, dy) or 1.0
        ext = [(ex + dx / L * k, ey + dy / L * k) for k in range(1, DERE_UZANTI + 4)]
        pts = (ext[::-1] + pts) if end == 0 else (pts + ext)
    creek_mid = pts[len(pts) // 2]
    setup_globals(g, spawn, regions_for(C_m, spawn, creek_mid, g))
    cit_atlas()
    B.ensure_base_tiles()
    imgs = B.load_sheets()
    m = B.Map(imgs)
    ## ev + kapı önü: nesne / bitki / ağaç kökü yok (B.near_spawn'a eklenir: place_props / place_brush / çiçek)
    reserved = np.zeros((H, W), bool)
    reserved[hb[1] - 3:hb[3] + 8, hb[0] - 3:hb[2] + 4] = True
    near_spawn0 = B.near_spawn

    def near_spawn_res(x, y, r):
        return near_spawn0(x, y, r) or (0 <= x < W and 0 <= y < H and bool(reserved[y, x]))
    B.near_spawn = near_spawn_res
    build_terrain_ada(m, C_m, F_m, pts, hb, spawn)
    B.cell_masks(m)
    build_forest_ada(m, C_m, F_m)
    B.forest_floor(m)
    B.cell_masks(m)
    B.paint_terrain(m)
    ## çit yalnız dört köşesi kara olan hücrede: dere halkayı kestiği yerde çit suya girmez, iki kıyıda biter (kullanıcı 2026-12-04:
    ## "çitler suya girmiş"); geçilmezlik "Sis ormanı" katmanında (halkanın su hücreleri de orada), görünmez
    fence = cit_karolari({(int(x), int(y)) for y, x in zip(*np.nonzero(F_m & m.c_land))})
    gaps = sorted((int(x), int(y)) for y, x in zip(*np.nonzero(F_m & ~m.c_land)))
    print('çit dere geçişi (çitsiz halka hücresi) %d: %s' % (len(gaps), gaps))
    for (x, y), k in fence.items():
        m.put('Çit', (x, y), 'cit', (CIT_IDX[k], 0))
    trees, n_forest, n_inner = collect_trees_ada(m, C_m, F_m, hb)
    placed, skipped = B.assign_tree_layers(m, trees)
    nprops = B.place_props(m)
    nbrush = B.place_brush(m)
    nplants = B.place_plants(m)
    wdec = B.place_water_decor(m, imgs)
    nspots = B.place_spots(m, imgs)
    ## ev karoları + evin kutusuna / çite değen süs nesnesi TÜMÜYLE silinir (çöl yarımadası madde 941: yarım kalmasın)
    house = D.load_house()
    house_layers = {n: {} for n in D.HOUSE_LAYERS}
    for name, cells in house.items():
        for (dx, dy), gid in cells.items():
            house_layers[name][(hb[0] + dx, hb[1] + dy)] = gid
    temiz = ('Çalılar', 'Çalılar1', 'Çiçekler 1', 'Leke', 'Animasyonsuz çalılar', 'Orman parçaları 3', 'Saklanma Çalılığı')

    def bad_cell(c):
        return (hb[0] - 1 <= c[0] <= hb[2] + 1 and hb[1] - 1 <= c[1] <= hb[3] + 1) or c in fence
    nsil = 0
    for ob in m.objects:
        if ob['layer'] in temiz and ob['kind'] != 'silindi' and any(bad_cell(c) for c in ob['cells']):
            for c in ob['cells']:
                m.layers[ob['layer']].pop(c, None)
            ob['kind'] = 'silindi'
            nsil += 1
    for lname in temiz + ('Su süsleri',):
        for c in [c for c in m.layers[lname] if bad_cell(c)]:
            m.layers[lname].pop(c, None)
    m.objects = [o for o in m.objects if o['kind'] != 'silindi']
    ## OYUNCU engeli: orman (Sis ormanı + çerçeve) + gövde / katı nesne bantları; açıklıkta doğuştan ulaşılamayan cep -> herkese engel
    blocked, cat = B.compute_blocked(m, imgs)
    reach = B.flood(blocked, spawn)
    pocket = ~blocked & ~reach & C_m
    for y, x in zip(*np.nonzero(pocket)):
        m.put('Orman parçaları', (int(x), int(y)), *B.BLOCKER_TILE)
    ## YARATIK engeli: çerçeve + gövde / nesne bantları (Sis ormanı ve çit yok). Açıklığa yaratık yoluyla ulaşılamayan şerit hücresi -> herkese
    ## engel (orada doğan yaratık sıkışmasın); doğuş adayı = çitten DOGUS_GERI uzaklıkta kalan şerit hücreleri
    forest0 = m.forest
    m.forest = np.zeros_like(forest0)
    for (x, y) in m.layers['Orman parçaları']:
        m.forest[y, x] = True
    cblocked, _ = B.compute_blocked(m, imgs)
    m.forest = forest0
    creach = B.flood(cblocked, spawn)
    band = forest0 & m.play & ~C_m
    dead = band & ~cblocked & ~creach
    for y, x in zip(*np.nonzero(dead)):
        m.put('Orman parçaları', (int(x), int(y)), *B.BLOCKER_TILE)
        m.layers[SIS_KATMAN].pop((int(x), int(y)), None)
    dfence = D.cheb_dist(~(C_m | F_m), DOGUS_GERI[1] + 2)
    dogus = band & ~F_m & creach & ~cblocked & (dfence >= DOGUS_GERI[0]) & (dfence <= DOGUS_GERI[1])
    hsets = house_tilesets(house)
    walk = int((reach & C_m).sum())
    print('harita %dx%d, oyun alanı %d,%d %dx%d, ev %s, doğuş %s' % (W, H, B.PX0, B.PY0, B.PLAY, B.PLAY, hb, spawn))
    print('ağaç %d (orman %d, açıklık %d, sığmayan %d), nesne %d, çalılık %d, bitki %d, su süsü %s, leke %d, temizlenen süs %d' % (
        placed, n_forest, n_inner, skipped, nprops, nbrush, nplants, wdec, nspots, nsil))
    print('çit %d hücre, ulaşılır açıklık %d hücre (ada 2660 -> x%.2f), su hücresi (açıklık) %d, cep %d, engel kategori %s' % (
        len(fence), walk, walk / 2660.0, int((m.c_water & C_m).sum()), int(pocket.sum()), cat))
    print('yaratık şeridi %d hücre: ölü (yolsuz) %d, doğuş adayı %d' % (int(band.sum()), int(dead.sum()), int(dogus.sum())))
    print('ev tileset\'leri:', hsets)
    return m, imgs, house_layers, hsets, spawn, blocked, reach, sis_dokusu(C_m | F_m), int(dogus.sum()), dogus


## MİNİMAP RENGİ (2026-12-04): oyunda çimen = adanın "Örnek çayır" rampası + "G3" ton dönüşü (scenes/bataklik_ada_cimen.gdshader), çamur =
## kullanıcının çamur dokusu (scenes/bataklik_zemin.gdshader camur_dokulu). Önizleme ham karoyla çizilir -> minimap'te aynı dönüşüm (Python
## eşi; shaders/cimen_desen.gdshaderinc cd_ornek_renk + cim_renk_cevir + cimen_maske stil 1 / cim_zeytin), yoksa açık yeşil kalırdı.
CIM_RENK = (92.0, 0.5, 1.08)  ## tools/bataklik_ada/bake_bataklik_ada.gd CIM_RENK ile AYNI
CAMUR_DOKU = os.path.join(ROOT, 'assets', 'map', 'bataklik_ada_camur.png')
ORNEK_A = np.array([0.25, 0.4256, 0.4798, 0.5104, 0.5789, 0.6721, 0.7472, 0.90])
ORNEK_C = np.array([(0.059, 0.231, 0.173), (0.106, 0.357, 0.231), (0.082, 0.412, 0.337), (0.110, 0.408, 0.282), (0.133, 0.463, 0.298),
                    (0.145, 0.533, 0.278), (0.184, 0.600, 0.373), (0.204, 0.725, 0.396)])
YW_ = np.array([0.299, 0.587, 0.114])
IW_ = np.array([0.596, -0.274, -0.322])
QW_ = np.array([0.211, -0.523, 0.312])


def cim_rengi(c):
    """c (N, 3) 0..1 -> oyundaki çimen rengi (cd_ornek_renk + cim_renk_cevir)"""
    L = c @ YW_
    o = np.stack([np.interp(L, ORNEK_A, ORNEK_C[:, k]) for k in range(3)], -1)
    lo = L <= ORNEK_A[0]
    o[lo] = ORNEK_C[0] * (L[lo] / ORNEK_A[0])[:, None]
    y = (o @ YW_) * CIM_RENK[2]
    i, q = o @ IW_, o @ QW_
    r = math.radians(CIM_RENK[0])
    i, q = (i * math.cos(r) - q * math.sin(r)) * CIM_RENK[1], (i * math.sin(r) + q * math.cos(r)) * CIM_RENK[1]
    return np.clip(np.stack([y + 0.95617 * i + 0.62143 * q, y - 0.27269 * i - 0.64681 * q, y - 1.10374 * i + 1.70062 * q], -1), 0, 1)


def yesil_mi(c):
    """cimen_maske stil 1 + cim_zeytin"""
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx, mn = c.max(-1), c.min(-1)
    d = np.maximum(mx - mn, 1e-4)
    h = np.where(mx == r, np.mod((g - b) / d, 6.0) * 60.0, np.where(mx == g, ((b - r) / d + 2.0) * 60.0, ((r - g) / d + 4.0) * 60.0))
    zeytin = (mx > 0) & ((mx - mn) / np.maximum(mx, 1e-4) > 0.56) & (h >= 44.0) & (h <= 90.0)
    return zeytin | ((g > r * 1.05) & (g > b * 1.1))


def minimap_ada(m, full):
    """B.minimap + oyunun zemin renkleri (çimen dönüşümü, çamur hücreleri doku ortalamasına oranla)"""
    a = np.array(full.resize((B.W, B.H), Image.BOX).convert('RGB')).astype(np.float64) / 255.0
    kara = ~m.c_water
    yes = yesil_mi(a) & kara
    a[yes] = cim_rengi(a[yes])
    dok = np.asarray(Image.open(CAMUR_DOKU).convert('RGB')).reshape(-1, 3).mean(0) / 255.0
    camur = m.c_mud & kara & ~yes
    a[camur] = a[camur] * (dok / (np.array([124, 117, 56]) / 255.0))
    a = np.where(m.forest[..., None], a * 0.55, a)
    return Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8), 'RGB')


def main():
    if '--siluet' in sys.argv:
        siluet()
        return
    import hashlib
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    m, imgs, house_layers, hsets, spawn, blocked, reach, sis, n_dogus, dogus = build()
    full = B.render(m, imgs, os.path.join(OUT_DIR, 'onizleme_tam.png'))
    render_house(full, house_layers, hsets)
    ## Çit katmanı B.render'da çizilir (LAYERS sırası); sis bindirilmiş önizleme
    sisli = full.convert('RGBA')
    sisli.alpha_composite(sis.resize(sisli.size, Image.BILINEAR))
    sisli.convert('RGB').resize((full.width // 4, full.height // 4), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_sis_4.png'))
    T = B.T
    play = sisli.crop((B.PX0 * T, B.PY0 * T, (B.PX0 + B.PLAY) * T, (B.PY0 + B.PLAY) * T))
    play.convert('RGB').resize((play.width // 2, play.height // 2), Image.BOX).save(os.path.join(OUT_DIR, 'onizleme_oyun_2.png'))
    ov = np.array(full.resize((B.W * 4, B.H * 4), Image.BOX).convert('RGBA'))
    bm = np.kron(blocked, np.ones((4, 4), bool))
    dm = np.kron(dogus, np.ones((4, 4), bool))
    ov[bm] = (ov[bm] * 0.45 + np.array([200, 30, 30, 255]) * 0.55).astype(np.uint8)
    ov[dm] = (ov[dm] * 0.4 + np.array([240, 220, 40, 255]) * 0.6).astype(np.uint8)
    Image.fromarray(ov, 'RGBA').save(os.path.join(OUT_DIR, 'engel_4.png'))
    mm = minimap_ada(m, full)
    mm.save(os.path.join(OUT_DIR, 'minimap.png'))
    if write:
        if os.path.exists(TMX_PATH) and os.path.exists(MD5_PATH) and '--force' not in sys.argv:
            now = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
            if now != open(MD5_PATH).read().strip():
                print('DURDU: harita/bataklik_ada.tmx son yazımdan sonra değişmiş (Tiled?) - yazılmadı. Bilerek ezmek için --write --force.')
                sys.exit(2)
        write_tmx(m, house_layers, hsets, TMX_PATH)
        mm.save(MINIMAP_PATH)
        write_meta(spawn, META_PATH, n_dogus)
        B.water_mask(m, imgs).save(WATER_MASK_PATH)
        sis.save(SIS_PATH)
        sys.path.insert(0, os.path.join(ROOT, 'tools', 'cit8'))
        import cit8  ## 4 yönlü çit hücreleri -> 8 yönlü çit (TMX + minimap)
        cit8.uygula('bataklik_ada', TMX_PATH, MINIMAP_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


if __name__ == '__main__':
    main()
