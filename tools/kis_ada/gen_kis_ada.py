# AYAZ ZİRVESİ (kis_ada) üreteci - 4. küçük harita (docs/ada_haritalari/PLAN.md Aşama 4, 2026-12-04/05).
# Kullanıcı: "4. mini haritamız olan kış temalı haritamızın yapımına başlayabilirsin adanın boyutunun %130'u kadar olacak." ->
# (ilk silüet önizlemesi deniz adasıydı) "buzların üstünde bir tepede aşağı inilemeyecek şekilde büyük derin uçurumların olduğu biyer olsun"
# + "bir dağın tepesindeymişiz gibi düşün".
#
# ZİRVE: oynanan alan bir dağın düz tepesi (~adanın 1,3 katı yürünür kar). Kenarların hepsi inilemeyen DERİN UÇURUM: güneye bakan kenarda
# uzun kaya yüzü görünür (üstten 3/4 bakış), kuzey / yanlarda yalnız kayalık dudak + dipte gölge. En dipte donmuş buz düzlüğü.
# Sanat (sonraki adım): kar tepesi + buz = Kış seti (harita/kis), uçurum yüzü = Flying Islands paketinin açık taş yüzleri
# (Harita içerikleri/Ucan Adalar Tileseti, mevcut sanat), dip gölgesi = aynı paketin Shadow_gradients'ı.
# Yaratıklar (varsayılan, bataklığın "Sis ormanı" kuralının uçurum sürümü): dipteki buzda doğar, uçurumdan TIRMANIP zirveye çıkar;
# uçurum + dip buz yalnız oyuncuya engel (terrain_collision _player_only_cells).
#
# Önceki adaların dersleri (madde 938 / 939 / 959): koy yok (kiteleme), az engel, ortada su / göl yok, her haritanın kendi silüeti.
# Soğuk iklim (madde 709): ateşten 120 sn uzak kalan donar -> önizleme her yürünür hücreden en yakın ateşe yürüme süresini yazar.
#
# Kullanım (proje kökünden):
#   python -I tools/kis_ada/gen_kis_ada.py --siluet   -> tools/kis_ada/out/siluet.png (zirve seçenekleri + ölçek için mevcut ada)
import math
import os
import random
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dort_kose'))
import gen_dort_kose as D  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, 'tools', 'avci_ev'))
import gen_avci_ev as AE  # noqa: E402
## AVCI KULÜBESİ (2026-12-06, kullanıcı: "karlı mini harita için diğerlerinden farklı bir ev" -> önizlemeden "A"): eski kütük evin yerine
## craftpix avcı paketinin saman çatılı kulübesi + yan eşyaları (tools/avci_ev/gen_avci_ev.py, kendi karo seti). Yeri eskisinin kutusundan:
## KAPI SÜTUNU ve TABAN SATIRI aynı (doğuş kaymaz), ev 1 satır yüksek + sağa 4 sütun (deri germe çerçevesi; place_house'un 4 hücrelik boş
## payının içinde). firstgid Harita.tmx setlerinin üstünde, GID_OFFSET'in altında (çöl evi gibi).
EV_FIRSTGID = 43000

OUT_DIR = os.path.join(HERE, 'out')
SEED = 20261205
ORAN = 1.30               ## yürünür alan / adanın yürünür karası (kullanıcı: "%130'u kadar")
CW, CH = 230, 180         ## çalışma tuvali
YUZ = 7                   ## güneye bakan uçurum yüzünün görünen yüksekliği (hücre) - "büyük derin"
YAN_YUZ = 2               ## doğu / batı köşelerde yüz kısalır (3/4 bakış)
DIP = 8                   ## uçurum dibinden çerçeveye buz (yaratık doğuş şeridi)
YURUME = 82.0 / 16.0      ## oyuncu yürüme hızı hücre/sn (~82 px/sn, hafıza: prototype-scale-vs-game)
ATES_SAYI = 3             ## önizlemede ısınma noktası (evden başka; 4'te her yerden ateşe <= 8 sn -> donma anlamsızlaşıyordu)

## Seçenekler. en: en/boy oranı; n: süperelips üssü; dag: zirvedeki geçilmez kaya düzeni.
SECENEKLER = [
    dict(k='A', ad='Zirve kayası', not_='ortada kayalık doruk + dar boğaz, ev güneyde', en=1.55, n=2.3, dag='halka', tohum=1),
    dict(k='B', ad='Düz zirve', not_='içeride engel yok, ev ortada, her yanı uçurum', en=1.70, n=2.2, dag=None, tohum=2),
    dict(k='C', ad='İkiz doruk', not_='doğu + batıda iki kayalık doruk, ev ortada (8 döngüsü)', en=1.95, n=2.5, dag='ikiz', tohum=3),
]


def summit_shape(opt, s):
    """süperelips + küçük harmonikler (koy yok: eğrilik pozitif kalacak kadar küçük genlik)"""
    r = random.Random(SEED + 101 * opt['tohum'])
    cx, cy = CW / 2.0, CH / 2.0 - YUZ / 2.0
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    ra, rb = s * math.sqrt(opt['en']), s / math.sqrt(opt['en'])
    u, v = (xx - cx) / ra, (yy - cy) / rb
    th = np.arctan2(v, u)
    harm = [(k, amp * r.uniform(0.6, 1.0), r.uniform(0, math.tau)) for k, amp in ((2, 0.05), (3, 0.035), (4, 0.015), (6, 0.008))]
    rad = 1.0 + sum(am * np.cos(k * th + ph) for k, am, ph in harm)
    rad = rad + 0.012 * np.sin(11 * th + 1.3) + 0.01 * np.sin(17 * th + 0.4)
    n = opt['n']
    e = (np.abs(u) ** n + np.abs(v) ** n) ** (1.0 / n)
    return e <= rad, (cx, cy, ra, rb)


def _blob(cx, cy, rx, ry, seed, amp=0.10):
    r = random.Random(seed)
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    u, v = (xx - cx) / rx, (yy - cy) / ry
    th = np.arctan2(v, u)
    rad = 1.0 + sum(amp * r.uniform(0.5, 1.0) / k * np.cos(k * th + r.uniform(0, math.tau)) for k in (2, 3, 5, 7))
    return np.hypot(u, v) <= rad


def _carve(mask, pts, hw, seed):
    """pts boyunca hw yarı genişlikte yol oy (hafif salınımlı)"""
    r = random.Random(seed)
    ph = r.uniform(0, math.tau)
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float64)
    out = mask.copy()
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for j in range(n + 1):
            t = j / float(n)
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            w = hw + 0.5 * math.sin((i + t) * 2.1 + ph)
            out &= np.hypot(xx - x, yy - y) > w
    return out


def peaks(opt, g):
    cx, cy, ra, rb = g
    sd = SEED + 37 * opt['tohum']
    if opt['dag'] == 'halka':
        mx, my = cx + 0.04 * ra, cy - 0.20 * rb
        M = _blob(mx, my, 0.46 * ra, 0.40 * rb, sd, 0.12)
        a = math.radians(-35.0)
        L = 0.55 * ra
        pts = [(mx - math.cos(a) * L, my - math.sin(a) * L * 0.8), (mx - 0.05 * ra, my + 0.03 * rb), (mx + math.cos(a) * L, my + math.sin(a) * L * 0.8)]
        return _carve(M, pts, 2.0, sd + 1)
    if opt['dag'] == 'ikiz':
        return _blob(cx - 0.55 * ra, cy - 0.06 * rb, 0.17 * ra, 0.34 * rb, sd, 0.16) | _blob(cx + 0.55 * ra, cy + 0.08 * rb, 0.17 * ra, 0.32 * rb, sd + 5, 0.16)
    return np.zeros((CH, CW), bool)


def cliff_face(top):
    """zirvenin güneye bakan kenarının altında görünen kaya yüzü: her sütunda zirvenin son satırından aşağı YUZ hücre; sütunun zirve
    genişliğinin uçlarına doğru YAN_YUZ'a kısalır (yuvarlak dağ gövdesi). Dönüş: (yüz maskesi, yüzdeki derinlik 0..1)."""
    face = np.zeros_like(top)
    depth = np.zeros(top.shape, np.float32)
    cols = np.nonzero(top.any(axis=0))[0]
    if not len(cols):
        return face, depth
    c0, c1 = cols.min(), cols.max()
    for x in cols:
        ys = np.nonzero(top[:, x])[0]
        yb = ys.max()
        k = min(x - c0, c1 - x) / max(1.0, (c1 - c0) / 2.0)        ## 0 kenar .. 1 orta
        h = int(round(YAN_YUZ + (YUZ - YAN_YUZ) * min(1.0, k * 2.2) ** 0.7))
        for d in range(1, h + 1):
            y = yb + d
            if y < top.shape[0] and not top[y, x]:
                face[y, x] = True
                depth[y, x] = d / float(h)
    return face, depth


def plan_option(opt, target):
    def build(s):
        top, g = summit_shape(opt, s)
        top = D.tidy(top)
        lip = D.edge_mask(top)              ## uçurum dudağı (kayalık kenar, yürünmez)
        rock = peaks(opt, g) & top
        walk = top & ~lip & ~rock
        return dict(top=top, lip=lip, rock=rock, walk=walk, g=g)

    lo, hi = 10.0, 70.0
    for _ in range(26):
        mid = (lo + hi) / 2
        if int(build(mid)['walk'].sum()) < target:
            lo = mid
        else:
            hi = mid
    p = build((lo + hi) / 2)
    lab, sizes = D.components(p['walk'])
    main = lab == max(sizes, key=sizes.get)
    p['rock'] |= p['walk'] & ~main   ## kopuk cepler kayaya katılır (oyunda mühürlenir)
    p['walk'] = main
    p['face'], p['face_d'] = cliff_face(p['top'])
    return p


def place_house(p, opt):
    D.load_house()
    hw, hh = D.HOUSE_SRC[2] - D.HOUSE_SRC[0] + 1, D.HOUSE_SRC[3] - D.HOUSE_SRC[1] + 1
    walk = p['walk']
    inner = D.cheb_dist(walk, 3) >= 2
    cx, cy, ra, rb = p['g']
    if opt['dag'] == 'halka':
        tx, ty = cx, cy + 0.55 * rb   ## güney düzlüğü
    else:
        my, mx = np.nonzero(walk)
        tx, ty = mx.mean(), my.mean()
    Mg = D.HOUSE_MARGIN
    best = None
    for hy in range(Mg, CH - hh - Mg):
        for hx in range(Mg, CW - hw - Mg):
            if not inner[hy - Mg:hy + hh + Mg, hx - Mg:hx + hw + Mg].all():
                continue
            d = math.hypot(hx + hw / 2.0 - tx, hy + hh / 2.0 - ty)
            if best is None or d < best[0]:
                best = (d, hx, hy)
    if best is None:
        return None, None
    _, hx, hy = best
    return (hx, hy, hx + hw - 1, hy + hh - 1), (hx + hw // 2, hy + hh + 1)


def _bfs(walk, starts):
    """4 komşu yürüme uzaklığı (hücre); ulaşılamayan -1"""
    dist = np.full(walk.shape, -1, np.int32)
    q = []
    for x, y in starts:
        if walk[y, x] and dist[y, x] < 0:
            dist[y, x] = 0
            q.append((x, y))
    i = 0
    while i < len(q):
        x, y = q[i]
        i += 1
        dd = dist[y, x] + 1
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < walk.shape[1] and 0 <= ny < walk.shape[0] and walk[ny, nx] and dist[ny, nx] < 0:
                dist[ny, nx] = dd
                q.append((nx, ny))
    return dist


def place_fires(p, spawn):
    """ev kapısından başlayıp en uzak yürünür noktaya (yürüme uzaklığı) ateş koy - ATES_SAYI kez; uçurumdan / kayadan 3 hücre içeride"""
    walk = p['walk']
    ok = D.cheb_dist(walk, 4) >= 3
    fires = []
    src = [spawn]
    for _ in range(ATES_SAYI):
        d = _bfs(walk, src)
        cand = np.where(ok & (d >= 0), d, -1)
        y, x = np.unravel_index(np.argmax(cand), cand.shape)
        fires.append((int(x), int(y)))
        src = [spawn] + fires
    far = _bfs(walk, [spawn] + fires)
    return fires, int(far.max())


def frame(p):
    """oyun alanı: zirve + yüz + her yanda DIP hücre buz (yaratık doğuş şeridi)"""
    ys, xs = np.nonzero(p['top'] | p['face'])
    return xs.min() - DIP, xs.max() + DIP, ys.min() - DIP, ys.max() + DIP


## ---------------------------------------------------------------- önizleme
C_ICE, C_ICE_DARK = np.array((150, 190, 214)), np.array((62, 88, 116))
C_SNOW, C_LIP = (228, 236, 242), (176, 186, 198)
C_FACE_TOP, C_FACE_BOT = np.array((214, 204, 184)), np.array((108, 98, 92))   ## Flying Islands'ın açık taş yüzü tonları (kabaca)
C_ROCK, C_ROCK_EDGE = (120, 126, 136), (84, 90, 102)
C_HOUSE, C_SPAWN, C_FIRE = (150, 64, 44), (255, 255, 255), (255, 150, 40)
PXC = 3  ## önizleme: hücre başına piksel
ATES_YARICAP = 120.0 / 16.0   ## kamp ateşi ısınma yarıçapı (hücre; gen_kis HEAT_RADIUS)


def _font(size):
    for f in ('arial.ttf', 'C:/Windows/Fonts/arial.ttf'):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def render_option(p, house_box, spawn, fires):
    img = np.zeros((CH, CW, 3), np.float32)
    ## dip buz: uçuruma yakın koyu (derinlik / gölge), açıldıkça açık
    near = D.cheb_dist(~(p['top'] | p['face']), 7).astype(np.float32)   ## buzun uçuruma uzaklığı
    t = np.clip((near - 1.0) / 6.0, 0.0, 1.0)[..., None]
    img[:] = C_ICE_DARK * (1 - t) + C_ICE * t
    fd = p['face_d'][..., None]
    fimg = C_FACE_TOP * (1 - fd) + C_FACE_BOT * fd
    img[p['face']] = fimg[p['face']]
    img[p['top']] = C_SNOW
    img[p['lip']] = C_LIP
    img[p['rock']] = C_ROCK
    img[p['rock'] & D.edge_mask(p['rock'])] = C_ROCK_EDGE
    if house_box:
        x0, y0, x1, y1 = house_box
        img[y0:y1 + 1, x0:x1 + 1] = C_HOUSE
    img = img.astype(np.uint8)
    bx0, bx1, by0, by1 = frame(p)
    cx0, cy0 = max(0, bx0 - 3), max(0, by0 - 3)
    cx1, cy1 = min(CW, bx1 + 4), min(CH, by1 + 4)
    crop = Image.fromarray(img[cy0:cy1, cx0:cx1], 'RGB').resize(((cx1 - cx0) * PXC, (cy1 - cy0) * PXC), Image.NEAREST)
    dr = ImageDraw.Draw(crop)
    dr.rectangle([(bx0 - cx0) * PXC, (by0 - cy0) * PXC, (bx1 - cx0 + 1) * PXC - 1, (by1 - cy0 + 1) * PXC - 1], outline=(255, 255, 255))
    rr = ATES_YARICAP * PXC
    for x, y in fires:
        fx, fy = (x - cx0) * PXC + PXC // 2, (y - cy0) * PXC + PXC // 2
        dr.ellipse([fx - rr, fy - rr, fx + rr, fy + rr], outline=C_FIRE)
        dr.ellipse([fx - 4, fy - 4, fx + 4, fy + 4], fill=C_FIRE)
    if spawn:
        sx, sy = (spawn[0] - cx0) * PXC + PXC // 2, (spawn[1] - cy0) * PXC + PXC // 2
        dr.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=C_SPAWN)
    return crop


def render_ada():
    C_SEA, C_SHALLOW = (30, 58, 88), (52, 92, 124)
    out, outm, _n = D.plan_island()
    img = np.zeros((D.H, D.W, 3), np.uint8)
    img[:] = C_SEA
    img[(D.cheb_dist(~out, 3) <= 2) & ~out] = C_SHALLOW
    img[out] = (150, 190, 110)
    img[D.edge_mask(out)] = (196, 210, 150)
    x0, y0 = max(0, D.PX0 - 3), max(0, D.PY0 - 3)
    x1, y1 = min(D.W, D.PX0 + D.PW + 3), min(D.H, D.PY0 + D.PH + 3)
    crop = Image.fromarray(img[y0:y1, x0:x1], 'RGB').resize(((x1 - x0) * PXC, (y1 - y0) * PXC), Image.NEAREST)
    dr = ImageDraw.Draw(crop)
    dr.rectangle([(D.PX0 - x0) * PXC, (D.PY0 - y0) * PXC, (D.PX0 - x0 + D.PW) * PXC - 1, (D.PY0 - y0 + D.PH) * PXC - 1], outline=(255, 255, 255))
    walk = int((outm & ~D.edge_mask(out)).sum())
    return crop, walk


def siluet():
    os.makedirs(OUT_DIR, exist_ok=True)
    ada_img, ada_walk = render_ada()
    target = int(round(ORAN * ada_walk))
    print('mevcut ada yürünür %d -> hedef %d (x%.2f)' % (ada_walk, target, ORAN))
    panels = []
    for opt in SECENEKLER:
        p = plan_option(opt, target)
        house_box, spawn = place_house(p, opt)
        fires, far = place_fires(p, spawn) if house_box else ([], 0)
        walk = int(p['walk'].sum())
        bx0, bx1, by0, by1 = frame(p)
        print('%s %s: yürünür %d (ada x%.2f), kaya %d, uçurum yüzü %d hücre, oyun alanı %dx%d, ev %s, ateş %s, en uzak ateşe %d hücre = %.0f sn' % (
            opt['k'], opt['ad'], walk, walk / float(ada_walk), int(p['rock'].sum()), int(p['face'].sum()),
            bx1 - bx0 + 1, by1 - by0 + 1, 'SIĞMADI' if house_box is None else house_box, fires, far, far / YURUME))
        panels.append(('%s - %s: %s' % (opt['k'], opt['ad'], opt['not_']), render_option(p, house_box, spawn, fires)))
    panels.append(('Mevcut ada (ölçek için). Turuncu = ateş + ısınma alanı', ada_img))
    font = _font(12)
    pad, lab = 10, 22
    cw = max(im.width for _t, im in panels)
    chh = max(im.height for _t, im in panels)
    sheet = Image.new('RGB', (2 * cw + 3 * pad, 2 * (chh + lab) + 3 * pad), (28, 28, 30))
    dr = ImageDraw.Draw(sheet)
    for i, (title, im) in enumerate(panels):
        x = pad + (i % 2) * (cw + pad)
        y = pad + (i // 2) * (chh + lab + pad)
        dr.text((x, y), title, fill=(235, 235, 235), font=font)
        sheet.paste(im, (x, y + lab))
    path = os.path.join(OUT_DIR, 'siluet.png')
    sheet.save(path)
    print('yazıldı:', path, sheet.size)


## ---------------------------------------------------------------- gerçek karolu uçurum önizlemesi (--ucurum)
## Kullanıcı 2026-12-05 B "Düz zirve"yi seçti. Uçurum karışımı: kar = Kış karı (SNOW_FILL) + Kış'ın kendi kar kenarı (BLOCK_SNOW, ikili ızgara
## köşe kodu - kenar karosunun dışı saydam), saydam kısmın ALTINDA güneye bakan kenarda Flying Islands taş yüzü (Ground_grass.png).
## 1. deneme (bantlı 7 hücre yüz + hemen altta koyulaşan buz) REDDEDİLDİ (kullanıcı: "bir dağın üstünde bir kenarındaki düzlükte duruyormuşuz gibi
## olmalı arkaplanı çok tuhaf ... dağın üstündeymişiz gibi durmuyor ... yükseklik ayarını yanlış yapmışsın kesik kesik bitiyor yanlış birleştirdiğin
## için parçayı"). 2. deneme: yüz = FI'nın TEK PARÇA derin yüzü (satır 50-53, açık üst -> koyu alt, üst üste konmaz), her sütunda AYNI boy;
## boşluğa sarkan yüzün dibi sise gömülür; düzlük DAĞIN GÜNEY KENARINDA: kuzeyde dağ basamak basamak yükselir (yükseklik haritası h: -1 boşluk,
## 0 düzlük, 1-2 dağ; her basamağın güney yüzü bir alttakinin karına oturur, dibinde kar yığını). "Uzak aşağısı" ayrı katman (oyunda dünyaya sabit döşeli gök,
## hareketsiz): A bulut denizi / B yarım ölçek puslu buz.
SECIM = 'B'
FI_DIR = os.path.join(os.path.dirname(ROOT), 'Harita içerikleri', 'Ucan Adalar Tileseti', 'Tiled_files')
KIS_DIR = os.path.join(ROOT, 'harita', 'kis')
## Flying Islands Ground_grass.png: 5 karoluk sarkık parçanın (10-14, 50-53) dolu orta sütunları; satır 50 açık taş üst, 51-52 koyulaşan
## gövde, 53 sivri uçlu saçak. Sütunlar 11-12-13 döngüsü yatayda dikişsiz (ölçüm: komşu fark 7-9, karo içi 13,8).
FI_FACE_TOP = [50, 51]     ## parçanın gerçek üstü (açık taş) + gövde başı
FI_FACE_TIPS = [53, 54]    ## sivri uç 54. satıra da taşar (2. denemede kesilmişti)
FI_PIECES = [[1, 2, 3], [5, 6, 7, 8], [10, 11, 12, 13, 14]]   ## 3 / 4 / 5 karoluk sarkık parçalar - yan yana dizilince çeşitli sarkıt saçağı
FI_INNER = {1: 2, 2: 2, 3: 2, 5: 6, 6: 6, 7: 7, 8: 7, 10: 11, 11: 11, 12: 12, 13: 13, 14: 13}   ## kenar sütunun dolu komşusu (orta karo saydamsız)
## 3. deneme (kullanıcı: "derinlikler daha derin yükseklikler daha yüksek olsun üstünden atlanabilecekmiş gibi duruyor"): paketlerde dikey döşenebilir
## uzun yüz yok -> orta karo = iç sütunun 52. satırı, ışık geçişi satır satır düzleştirilmiş + alt 5 satırı kendi üstüne yumuşak geçiş (dikey dikişsiz);
## koyulaşma tüm yüze sürekli rampa (karo başına sıfırlanmaz -> bant yok).
ORTA_DUSUS = 5             ## boşluğa düşen yüz: 2 + 5 + 1 = 8 karo opak + 2 satır sivri uç, sonra sis / bulut
## TEK DİK DUVAR (kullanıcı 2026-12-05: "bu katman katman artışı sevmedim direk tek bir dikey artış olsun dümdüz yukarı doğru. yükseklik algısı
## bozuluyor yoksa oyunda"): eskiden 3 basamak (her biri 7 karo); şimdi dağ TEK seviye, düzlükten tek dik yüzle yükselir.
ORTA_BASAMAK = 13          ## dağ duvarı: 2 + 13 + 1 = 16 karo (256 px; ekranın ~yarısı, oyuncu ~2 karo)
SEVIYE = 2                 ## h: -1 boşluk, 0 düzlük, 1 dağ
## DOĞAL BİTİŞ (kullanıcı aynı gün, cetvel gibi duvara: "burası dümdüz bi duvar gibi bitmesin oval asimetrik doğal dağ temasına uygun bir
## bitişi olsun"): duvarın dibi düzlüğün OVAL kuzey kenarını izler (yumuşatılmış), üstüne uzun dalgalı hafif girinti / çıkıntı; düzlüğün iki
## ucunda eğim sınırlı (merdiven olmasın), dışında dağın yamacı gibi azalan eğimle bulutlara iner. Hâlâ TEK duvar (basamak yok).
DAG_YUMUSAK = 4            ## düzlüğün kuzey kenarının yumuşatması (gauss σ, hücre)
DAG_DALGA = (19, 31, 53)   ## girinti / çıkıntı dalga boyları (hücre)
DAG_DALGA_GENLIK = 0.9     ## dalga başına genlik (hücre)
DAG_EGIM_MAX = 1.0         ## düzlük üstünde duvar dibinin sütun başına en çok inişi (hücre)
DAG_YAN_EGIM = 0.15        ## düzlüğün dışında yamacın sütun başına en az inişi (uçtaki eğimden buna azalır)
DAG_YAN_SONUM = 0.93       ## yamaç eğiminin sütun başına azalma çarpanı
DUSUS_YUZ = len(FI_FACE_TOP) + ORTA_DUSUS + 1
BASAMAK_YUZ = len(FI_FACE_TOP) + ORTA_BASAMAK + 1
ORTA_DAG_DUSUS = ORTA_BASAMAK + ORTA_DUSUS + 3   ## dağdan doğrudan boşluğa: duvar + düzlüğün düşüşü kadar (bulut aynı derinlikte)
DAG_DUSUS_YUZ = BASAMAK_YUZ + DUSUS_YUZ
YUZ_KOYU = 0.62            ## yüzün dibinde parlaklık çarpanı
FI_SKY = (27, 64)          ## FI örnek haritasının "Background" karosu (düz gök mavisi 157,188,207)
K_SNOW_FILL = (12, 30)
K_BLOCK_SNOW = ((11, 29), (14, 29))
K_SNOW_FOOT = (12, 29)     ## kar kenarının "üst kenar" karosu (alt yarısı kar): basamak yüzünün dibine kar yığını
K_ICE_FILLS = [(1, 45), (4, 45), (7, 45), (10, 45), (13, 45)]
SIS = (226, 236, 242)      ## A: uçurum dibini örten sis (FI bulut tonu)
PUS = (176, 204, 222)      ## B: uzak buzun üstündeki hava pusu
DAG1_GERI = BASAMAK_YUZ    ## 1. basamağın dudağı düzlüğün kuzey kenarından yüz boyu kadar geride: yüz tam düzlüğün kenarında biter
DAG2_GERI = 16              ## yalnız eski --ucurum önizlemesi (3 basamak) kullanır
DAG3_GERI = 14


def vertex_mask(top):
    """hücre maskesini ikili ızgaranın köşe maskesi say; köşegen (kod 6 / 9) 2x2'leri doldur (Kış kenar setinde karşılığı yok)"""
    v = top.copy()
    for _ in range(8):
        a, b, c, d = v[:-1, :-1], v[:-1, 1:], v[1:, :-1], v[1:, 1:]
        bad = (a & d & ~b & ~c) | (b & c & ~a & ~d)
        if not bad.any():
            break
        ys, xs = np.nonzero(bad)
        v[ys, xs] = v[ys, xs + 1] = v[ys + 1, xs] = v[ys + 1, xs + 1] = True
    return v


def cell_codes(v):
    """kod[y, x] = KB 1 | KD 2 | GB 4 | GD 8 (gen_kis.corner_code)"""
    c = np.zeros((v.shape[0] - 1, v.shape[1] - 1), np.int32)
    c |= v[:-1, :-1].astype(np.int32)
    c |= v[:-1, 1:].astype(np.int32) << 1
    c |= v[1:, :-1].astype(np.int32) << 2
    c |= v[1:, 1:].astype(np.int32) << 3
    return c


def block_xy(code):
    (bx, by), (ix, iy) = K_BLOCK_SNOW
    m = {8: (bx, by), 12: (bx + 1, by), 4: (bx + 2, by), 10: (bx, by + 1), 15: (bx + 1, by + 1), 5: (bx + 2, by + 1),
         2: (bx, by + 2), 3: (bx + 1, by + 2), 1: (bx + 2, by + 2), 7: (ix, iy), 11: (ix + 1, iy), 13: (ix, iy + 1), 14: (ix + 1, iy + 1)}
    return m[code]


def _smooth1d(v, sigma):
    k = np.exp(-0.5 * (np.arange(-3 * sigma, 3 * sigma + 1) / float(sigma)) ** 2)
    pad = np.pad(v, 3 * sigma, mode='edge')
    return np.convolve(pad, k / k.sum(), 'valid')


def height_map(p):
    """h: -1 boşluk, 0 düzlük (zirve şekli), 1 kuzeyde TEK dik duvarla yükselen dağ. Duvarın dibi düzlüğün oval kuzey kenarını izler
    (DAG_YUMUSAK + uzun dalgalar + uçlarda DAG_EGIM_MAX), dudak = dip - DAG1_GERI; düzlüğün dışında yamaç azalan eğimle bulutlara iner.
    Duvarla düzlük arası düzlüğün sütunlarında kar (h 0) ile doldurulur: düzlük duvarın dibindeki sahanlık."""
    top = p['top']
    h = np.where(top, 0, -1).astype(np.int32)
    cols = np.nonzero(top.any(axis=0))[0]
    c0, c1 = int(cols.min()), int(cols.max())
    first = np.full(CW, CH, np.int32)
    for x in range(c0, c1 + 1):
        first[x] = np.nonzero(top[:, x])[0].min()
    r = random.Random(SEED + 404)
    xs = np.arange(CW)
    dalga = sum(r.uniform(0.7, 1.3) * np.sin(xs * 2 * np.pi / wl + r.uniform(0, 6.3)) for wl in DAG_DALGA) * DAG_DALGA_GENLIK
    foot = np.zeros(CW)
    foot[c0:c1 + 1] = _smooth1d(first[c0:c1 + 1].astype(np.float64), DAG_YUMUSAK) + dalga[c0:c1 + 1]
    pk = c0 + int(np.argmin(foot[c0:c1 + 1]))
    for x in range(pk + 1, c1 + 1):
        foot[x] = min(foot[x], foot[x - 1] + DAG_EGIM_MAX)
    for x in range(pk - 1, c0 - 1, -1):
        foot[x] = min(foot[x], foot[x + 1] + DAG_EGIM_MAX)
    sl = max(DAG_YAN_EGIM, foot[c1] - foot[c1 - 1])
    for x in range(c1 + 1, CW):
        sl = max(DAG_YAN_EGIM, sl * DAG_YAN_SONUM)
        foot[x] = foot[x - 1] + sl + (dalga[x] - dalga[x - 1])
    sl = max(DAG_YAN_EGIM, foot[c0] - foot[c0 + 1])
    for x in range(c0 - 1, -1, -1):
        sl = max(DAG_YAN_EGIM, sl * DAG_YAN_SONUM)
        foot[x] = foot[x + 1] + sl + (dalga[x] - dalga[x + 1])
    lip1 = np.round(foot - DAG1_GERI).astype(int)
    for x in range(CW):
        for y in range(CH):
            if y <= lip1[x]:
                h[y, x] = 1
            elif c0 <= x <= c1 and y < first[x] and h[y, x] < 0:
                h[y, x] = 0     ## duvarın oturduğu sahanlık
    return h


def lips(S):
    """S'nin güneye bakan dudak hücreleri: sütundaki her kesintisiz parçanın en altı -> [(x, y)]"""
    out = []
    for x in range(S.shape[1]):
        col = S[:, x]
        out += [(x, int(y)) for y in np.nonzero(col[:-1] & ~col[1:])[0]]
    return out


def face_strip(fi_arr, c, orta, uc):
    """tek sütunluk yüz şeridi (float RGBA, satır*16 x 16): parçanın gerçek üstü (50, 51) + orta karo x orta + dip (iç sütunun 52'si)
    [+ sivri uç 53, 54]; üstten alta sürekli koyulaşır"""
    def t(cc, r):
        return fi_arr[r * 16:r * 16 + 16, cc * 16:cc * 16 + 16].astype(np.float32).copy()

    def flat(x, tgt):
        m = x[..., :3].mean(axis=(1, 2))
        x[..., :3] *= (tgt / np.maximum(m, 1.0))[:, None, None]
        return x
    ic = FI_INNER[c]
    mid = flat(t(ic, 52), 118.0)
    for k in range(5):
        w = (k + 1) / 6.0
        mid[11 + k] = mid[11 + k] * (1 - w) + mid[0] * w
    seq = [t(c, r) for r in FI_FACE_TOP] + [mid.copy() for _ in range(orta)] + [flat(t(ic, 52), 110.0)]
    if uc:
        seq += [t(c, r) for r in FI_FACE_TIPS]
    st = np.concatenate(seq)
    st[..., :3] *= np.linspace(1.0, YUZ_KOYU, st.shape[0], dtype=np.float32)[:, None, None]
    return np.clip(st, 0, 255)


def _components(alpha, grow=2):
    """saydam olmayan piksellerin (grow px birleştirerek) parçaları -> [(x0, y0, x1, y1)]"""
    m = alpha > 0
    g = m.copy()
    for _ in range(grow):
        g[1:, :] |= g[:-1, :].copy()
        g[:-1, :] |= g[1:, :].copy()
        g[:, 1:] |= g[:, :-1].copy()
        g[:, :-1] |= g[:, 1:].copy()
    seen = np.zeros_like(g)
    boxes = []
    H_, W_ = g.shape
    for sy, sx in zip(*np.nonzero(g)):
        if seen[sy, sx]:
            continue
        st = [(sy, sx)]
        seen[sy, sx] = True
        y0 = y1 = sy
        x0 = x1 = sx
        while st:
            y, x = st.pop()
            y0, y1, x0, x1 = min(y0, y), max(y1, y), min(x0, x), max(x1, x)
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < H_ and 0 <= nx < W_ and g[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    st.append((ny, nx))
        boxes.append((int(x0), int(y0), int(x1) + 1, int(y1) + 1))
    return boxes


def ucurum():
    os.makedirs(OUT_DIR, exist_ok=True)
    opt = [o for o in SECENEKLER if o['k'] == SECIM][0]
    _img, ada_walk = render_ada()
    p = plan_option(opt, int(round(ORAN * ada_walk)))
    house_box, spawn = place_house(p, opt)
    fires, far = place_fires(p, spawn)
    h = height_map(p)

    def sheet(path):
        return Image.open(path).convert('RGBA')
    fi = sheet(os.path.join(FI_DIR, 'Ground_grass.png'))
    clouds_im = sheet(os.path.join(FI_DIR, 'Clouds.png'))
    kz = sheet(os.path.join(KIS_DIR, 'k_zemin.png'))
    kn = sheet(os.path.join(KIS_DIR, 'k_nesne.png'))
    import json
    atlas = json.load(open(os.path.join(ROOT, 'tools', 'kis', 'atlas.json'), encoding='utf-8'))['objects']
    cloud_boxes = [b for b in _components(np.array(clouds_im)[..., 3]) if (b[2] - b[0]) >= 24 and (b[3] - b[1]) >= 12]

    def tile(im, cx, cy):
        return im.crop((cx * 16, cy * 16, cx * 16 + 16, cy * 16 + 16))
    ## çerçeve: düzlük + güney yüzü + DIP; kuzeyde dağdan 14 hücre göster
    bx0, bx1, _y0, _y1 = frame(p)
    trows = np.nonzero(p['top'].any(axis=1))[0]
    by0 = max(0, int(trows.min()) - DAG1_GERI - DAG2_GERI - DAG3_GERI - 8)
    by1 = min(CH - 1, int(trows.max()) + DUSUS_YUZ + 2 + 7)
    gw, gh = bx1 - bx0 + 1, by1 - by0 + 1
    PW, PH = gw * 16, gh * 16
    levels = [h >= k for k in range(4)]
    prng = random.Random(SEED + 55)
    colmap = {}
    xx_ = bx0 - 6
    while xx_ <= bx1 + 6:
        for c in prng.choice(FI_PIECES):
            colmap[xx_] = c
            xx_ += 1
    lips_by = [lips(S) for S in levels]

    def kind(x, y):   ## 'basamak': yüz alttaki karın üstüne oturur; 'dusus': boşluğa sarkar
        yb = y + BASAMAK_YUZ
        return 'basamak' if yb < CH and h[yb, x] >= 0 else 'dusus'
    fi_arr = np.array(fi)
    strips = {}

    def strip_tiles(c, kd):
        if (c, kd) not in strips:
            st = face_strip(fi_arr, c, ORTA_BASAMAK if kd == 'basamak' else ORTA_DUSUS, kd == 'dusus').astype(np.uint8)
            strips[(c, kd)] = [Image.fromarray(st[r * 16:r * 16 + 16], 'RGBA') for r in range(st.shape[0] // 16)]
        return strips[(c, kd)]
    codes_by = [cell_codes(vertex_mask(S)) for S in levels]

    def put(canvas, im, x, y):
        canvas.alpha_composite(im, ((x - bx0) * 16, (y - by0) * 16))

    ## boşluğa sarkan yüzlerin dibi (piksel, sütun başına; yatayda yumuşatılmış -> sis bandı basamak izlemesin)
    hang = {}
    for k, L in enumerate(lips_by):
        for x, y in L:
            if bx0 <= x <= bx1 and kind(x, y) == 'dusus':
                hang[x] = max(hang.get(x, -1), (y + DUSUS_YUZ - by0) * 16)
    bottom = np.full(PW, -1.0)
    for x, b in hang.items():
        bottom[(x - bx0) * 16:(x - bx0 + 1) * 16] = b
    has = bottom >= 0
    kk = np.exp(-0.5 * (np.arange(-24, 25) / 8.0) ** 2)
    sm = np.convolve(np.where(has, bottom, 0.0), kk, 'same') / np.maximum(np.convolve(has.astype(float), kk, 'same'), 1e-6)
    sm = np.where(has, sm, -1.0)

    def far_layer(arka, rng):
        """uçurumun "uzak aşağısı" (oyunda dünyaya sabit döşeli gök)"""
        if arka == 'bulut':
            sky = tile(fi, *FI_SKY)
            bg = Image.new('RGBA', (PW, PH))
            for y in range(gh):
                for x in range(gw):
                    bg.alpha_composite(sky, (x * 16, y * 16))
            n = int(PW * PH / 6000)
        else:
            big = Image.new('RGBA', (PW * 2, PH * 2))
            ice_var = {}
            for y in range(gh * 2):
                for x in range(gw * 2):
                    bk = (x // 2, y // 2)
                    if bk not in ice_var:
                        ice_var[bk] = rng.choice(K_ICE_FILLS)
                    ix, iy = ice_var[bk]
                    big.alpha_composite(tile(kz, ix + x % 2, iy + y % 2), (x * 16, y * 16))
            bg = big.resize((PW, PH), Image.NEAREST)     ## yarım ölçek = uzakta
            a = np.array(bg).astype(np.float32)
            a[..., :3] = a[..., :3] * 0.55 + np.array(PUS, np.float32) * 0.45
            bg = Image.fromarray(a.astype(np.uint8), 'RGBA')
            n = int(PW * PH / 30000)
        for _ in range(n):   ## seyrek bulutlar (oyunda yavaşça süzülür)
            bx_, by_, ex, ey = rng.choice(cloud_boxes)
            c = clouds_im.crop((bx_, by_, ex, ey))
            bg.alpha_composite(c, (rng.randrange(-c.width // 2, PW), rng.randrange(-c.height // 2, PH)))
        return bg

    def objects_for(k, rng, n, keys, avoid):
        """k basamağının içinde, üstteki basamağın yüzünden uzak (ağaç tepesi o yüzün altında kalmasın) birkaç süs"""
        S = levels[k]
        inner = D.cheb_dist(S, 6) >= 3
        if k + 1 < len(levels):
            inner &= D.cheb_dist(~levels[k + 1], 9) >= (7 if k == 0 else 5)
        inner[:, :bx0 + 2] = False
        inner[:, bx1 - 1:] = False
        inner[:by0 + 3, :] = False
        cand = [(x, y) for y, x in zip(*np.nonzero(inner))]
        rng.shuffle(cand)
        out = []
        for x, y in cand:
            if len(out) >= n:
                break
            if any(abs(x - a_) < (6 if k == 0 else 4) and abs(y - b_) < (5 if k == 0 else 3) for a_, b_ in out + avoid):
                continue
            out.append((x, y))
        return [(x, y, rng.choice(keys)) for x, y in out]

    def draw_objs(canvas, objs):
        for x, y, key in sorted(objs, key=lambda o: o[1]):
            o = atlas[key]
            spr = kn.crop((o['ax'] * 16, o['ay'] * 16, (o['ax'] + o['wt']) * 16, (o['ay'] + o['ht']) * 16))
            canvas.alpha_composite(spr, ((x - bx0) * 16 + 8 - spr.width // 2, (y - by0) * 16 + 16 - spr.height))

    def render_full(arka):
        rng = random.Random(SEED + 7)
        canvas = far_layer(arka, rng)
        orng = random.Random(SEED + 9)
        dag_keys = ['cam_1_s', 'cam_2_s', 'cam_3_s', 'kaya_buyuk_s', 'kaya_orta_s', 'kaya_yigin_s', 'kaya_kucuk_s']
        for k in range(4):
            codes = codes_by[k]
            foot = []
            for x, y in sorted(lips_by[k], key=lambda v: v[1]):
                if not (bx0 <= x <= bx1):
                    continue
                kd = kind(x, y)
                for r, im in enumerate(strip_tiles(colmap[x], kd)):
                    yy_ = y + r
                    if yy_ > by1 or (r > 0 and levels[k][yy_, x]):
                        break
                    if yy_ >= by0:
                        put(canvas, im, x, yy_)
                if kd == 'basamak':
                    foot.append((x, y + BASAMAK_YUZ - 1))
            for x, y in foot:     ## yüzün dibine kar yığını (alt yarısı kar olan kenar karosu)
                put(canvas, tile(kz, *K_SNOW_FOOT), x, y)
            if k == 0:
                a = np.array(canvas).astype(np.float32)
                yy = np.arange(PH, dtype=np.float32)[:, None]
                b = sm[None, :]
                t_in = np.clip((yy - (b + 4.0)) / 24.0, 0.0, 1.0)       ## yüz gövdesi açık kalır, sis sarkıt uçlarından başlar
                t_out = np.clip(1.0 - (yy - (b + 28.0)) / 90.0, 0.0, 1.0)
                alpha = np.where(yy <= b + 28.0, t_in, t_out) * (b >= 0)
                alpha = (alpha * alpha * (3 - 2 * alpha)) * (0.85 if arka == 'bulut' else 0.7)
                col = np.array(SIS if arka == 'bulut' else PUS, np.float32)
                a[..., :3] = a[..., :3] * (1 - alpha[..., None]) + col * alpha[..., None]
                canvas = Image.fromarray(a.astype(np.uint8), 'RGBA')
                if arka == 'bulut':
                    for x in range(0, PW, 34):
                        if sm[x] < 0:
                            continue
                        bx_, by_, ex, ey = rng.choice(cloud_boxes)
                        c = clouds_im.crop((bx_, by_, ex, ey))
                        canvas.alpha_composite(c, (x - c.width // 2 + rng.randrange(-8, 9), int(sm[x]) + rng.randrange(22, 40)))
            for y in range(by0, by1 + 1):
                for x in range(bx0, bx1 + 1):
                    c = int(codes[y, x])
                    if c:
                        put(canvas, tile(kz, *(K_SNOW_FILL if c == 15 else block_xy(c))), x, y)
            if k == 0:
                avoid = [(f[0], f[1]) for f in fires]
                if house_box:
                    avoid += [(x, y) for x in range(house_box[0] - 3, house_box[2] + 4, 3) for y in range(house_box[1] - 4, house_box[3] + 3, 3)]
                draw_objs(canvas, [(fx, fy, 'kamp_atesi') for fx, fy in fires] + objects_for(0, orng, 10, ['cam_1_s', 'cam_2_s', 'cam_3_s'], avoid))
                if house_box:   ## ev (Harita.tmx sanatı bu önizlemede yok): yalnız yerini göster
                    x0, y0, x1, y1 = house_box
                    ImageDraw.Draw(canvas).rectangle([(x0 - bx0) * 16, (y0 - by0) * 16, (x1 - bx0 + 1) * 16 - 1, (y1 - by0 + 1) * 16 - 1],
                                                     outline=(150, 64, 44, 255), width=3)
            else:
                draw_objs(canvas, objects_for(k, orng, (22, 16, 8)[k - 1], dag_keys, []))
        return canvas.convert('RGB')

    font = _font(14)
    panels = []
    for arka, ad in (('bulut', 'A - Bulut denizi'), ('buz', 'B - Uzak buz')):
        full = render_full(arka)
        full.save(os.path.join(OUT_DIR, 'ucurum_tam_%s.png' % arka))
        panels.append((ad, full))
    small_w = panels[0][1].width // 4
    small_h = panels[0][1].height // 4
    cw_, ch_ = 570, 250
    fx_ = [x for x, y in lips_by[0] if kind(x, y) == 'dusus' and p['top'][y, x]]
    sx = max(0, min(fx_) - bx0 + 2)
    sy = max(0, int(trows.max()) - by0 - 8)
    cx_ = (int(np.nonzero(p['top'].any(axis=0))[0].min()) + int(np.nonzero(p['top'].any(axis=0))[0].max())) // 2
    ly = min(y for x, y in lips_by[1] if x == cx_)
    nx_, ny_ = max(0, cx_ - bx0 - 17), max(0, ly - by0 - 4)
    A = panels[0][1]
    rows = [('Tüm harita (1/4)', A.resize((small_w, small_h), Image.LANCZOS)),
            ('Güney uçurumu, birebir: 8 karo yüz + sarkıtlar, dibi bulutta', A.crop((sx * 16, sy * 16, sx * 16 + cw_, sy * 16 + ch_))),
            ('Kuzey, birebir: dağ basamağı 7 karo (düzlükten bakış)', A.crop((nx_ * 16, ny_ * 16, nx_ * 16 + cw_, ny_ * 16 + ch_)))]
    small_w = cw_
    out = Image.new('RGB', (small_w, sum(im.height + 22 for _a, im in rows)), (28, 28, 30))
    dr = ImageDraw.Draw(out)
    y = 0
    for ad, im in rows:
        dr.text((6, y + 3), ad, fill=(235, 235, 235), font=_font(13))
        out.paste(im, (0, y + 22))
        y += im.height + 22
    path = os.path.join(OUT_DIR, 'ucurum_proto.png')
    out.save(path)
    print('B: yürünür %d, oyun alanı %dx%d, ev %s, ateş %s, en uzak ateşe %.0f sn, bulut parçası %d' % (
        int(p['walk'].sum()), gw, gh, house_box, fires, far / YURUME, len(cloud_boxes)))
    print('yazıldı:', path, out.size)


## ================================================================ HARİTA YAZIMI (--write)
## Kullanıcı 2026-12-05 "Olur, haritayı yaz" (3. uçurum önizlemesi onaylandı; uzak aşağısı A - bulut denizi). Tuvaldeki onaylı geometri
## (zirve B + ev + yükseklik haritası) harita hücrelerine kırpılır; karolar Kış setleri + türetilmiş uçurum yüzü seti, ev Harita.tmx'ten.
##  - Kar: her basamak ayrı katman ("Kar k"), köşe maskesi hücre maskesinin 1 köşe GENİŞLETİLMİŞİ (görünen kar hücreden yarım hücre taşar,
##    her yanda eşit) -> yüz dudaktan bir satır AŞAĞIDA başlar; basamaklı kenarlarda yüzle kar arasında gök boşluğu kalmaz.
##  - Yüz: "Uçurum k" (k basamağının güney dudaklarından sarkan şerit; aynı dudak birden çok basamağınsa en üstteki çizer), basamak yüzünün
##    dibine kar yığını "Kar ayak k". Katman sırası k-1 karı < k yüzü < k ayağı < k karı.
##  - Engel: yürünür = düzlük (h 0) eksi yüzler; oyun alanındaki yüz + dağ + düzlük artığı "Orman parçaları/Sis ormanı" (YALNIZ oyuncuya engel,
##    yaratık orada doğar ve tırmanır - bataklığın "ormandan_gelir" kuralı); boşluk + oyun alanı dışı "Orman parçaları" (herkese engel).
##  - Uzak aşağısı oyunda: gök dokusu dünyaya sabit döşenir (scripts/gok_arka.gd; paralaks "uçan ada" gibi duruyordu), uçurum dibinde sis (profil "sinir_karartma" dokusu) + bulutlar (meta).
GID_OFFSET = 50000         ## Kış setlerinin ilk firstgid'i (Harita.tmx'in en büyüğü 34768 + karo sayısı; ev karoları kendi firstgid'iyle)
RX, RY = 32, 20            ## kamera çerçevesi (scripts/map_frame.gd RING_X / RING_Y)
PAY_X, PAY_Y = 12, 12      ## yürünür alanın sınır kutusundan oyun alanı kenarına (güneyde 10 satır yüz + sis; kuzeyde 1. dağ basamağı)
DOGUS_GERI = (3, 7)        ## yaratık doğuşu: yürünür alandan bu kadar hücre geride (uçurum yüzünün ortası / dağ basamağının yüzü)
HDIR = os.path.join(ROOT, 'harita')
TMX_PATH = os.path.join(HDIR, 'kis_ada.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim.md5')
META_PATH = os.path.join(ROOT, 'scripts', 'kis_ada_meta.gd')
MINIMAP_PATH = os.path.join(ROOT, 'assets', 'ui', 'minimap_kis_ada.png')
SIS_PATH = os.path.join(ROOT, 'assets', 'map', 'kis_ada_sinir_karartma.png')
GOK_PATH = os.path.join(ROOT, 'assets', 'map', 'kis_ada_gok.png')
BULUT_PATH = os.path.join(ROOT, 'assets', 'map', 'kis_ada_bulut.png')
UCURUM_PNG = 'k_ucurum.png'
UCURUM_TSX = 'Kış uçurum.tsx'
HOUSE_GROUP = 'ev'
SIS_KATMAN = 'Sis ormanı'
SIS_PX = 4                 ## sis dokusu teksel / hücre (scripts/sinir_karartma.gd PX)
SIS_GUC = 0.85             ## A önizlemesindeki sis yoğunluğu
GOK_BOYUT = 512            ## gök dokusu (döşenir) kenarı, px
GOK_BULUT_ALAN = 6000      ## gökte bulut başına px² (önizlemedeki yoğunluk)
## BULUT KIYISI (kullanıcı 2026-12-05: "smooth bir geçiş yok kesik kesik görünüyor ve dağın zemini uçan bir kayaya benziyor ... bulutların bu
## kısımları kapatması gerekiyor smooth şekilde"): sarkıt uçları ve basamaklı yüz dipleri görünmesin -> yüzün dibi TEK, yumuşak bir örtü
## çizgisinin (C) altında opak bulut kıyısına gömülür; C'nin üstünde pus yükselir, C boyunca sık bulut tepeleri, altında katı bulut, sonra göğe söner.
ORTU_PAY = 12              ## örtü çizgisi, sarkıtların başladığı opak yüz dibinin en az bu kadar px üstünde
ORTU_EROZ = 24             ## basamaklı dipler: ± bu px'teki EN YÜKSEK dip alınır (kademe tek çizgi olur)
ORTU_YUMUSAK = 18.0        ## örtü çizgisinin yatay yumuşatması (gauss σ, px)
PUS_UST = 44               ## C'nin üstünde pusun yükseldiği px (yüz dibi yumuşakça kaybolur)
KATI_ALT = 56              ## C'nin altında tam opak px (sarkıt uçları her durumda içinde: en az uç dibi + 12)
SONUM = 160                ## katı bulutun göğe sönümü, px
KIYI_ARALIK = (22, 34)     ## C boyunca bulut tepeleri arası px
ORTU_SICRAMA = 64          ## dibi bundan fazla farklı komşu sütun başka yüz kümesi (dağdan düşen yüz / düzlüğün yüzü) - karıştırılmaz
FI_COLS = sorted(FI_INNER)  ## yüz setinin sütunları (Flying Islands sütun numarası)
DUSUS_SATIR = DUSUS_YUZ + len(FI_FACE_TIPS)   ## 10: setin 0..9. satırları düzlükten boşluğa düşen yüz, sonra dağ duvarı, sonra dağdan boşluğa
DAG_DUSUS_SATIR = DAG_DUSUS_YUZ + len(FI_FACE_TIPS)
YUZ_SATIR = {'dusus': DUSUS_SATIR, 'basamak': BASAMAK_YUZ, 'dag_dusus': DAG_DUSUS_SATIR}   ## yüz türü -> boy
YUZ_ILK = {'dusus': 0, 'basamak': DUSUS_SATIR, 'dag_dusus': DUSUS_SATIR + BASAMAK_YUZ}   ## yüz türü -> setteki ilk satır
DAG_NESNE = (30,)          ## dağın tepesinde (duvarın üstü) kaya + çam
DUZ_CAM, DUZ_KAYA = 8, 3   ## düzlükte (az engel, madde 939 dersi)

sys.path.insert(0, os.path.join(ROOT, 'tools', 'kis'))
import gen_kis as K  # noqa: E402
K.TREE_LAYERS = 12         ## çit dışı sık orman (agac_katmanlari)


def agac_katmanlari(m, trees):
    """K.assign_tree_layers gibi (güneydeki ağaç üstteki katmana), ama derinlik katman sayısını aşınca ağacı ATMAZ: hücreleri boş olan en alt
    katmana koyar (sık ormanda dikey zincir her ~12 sırada katmanı doldurup yatay boş şeritler bırakıyordu; sisli ormanda ara sıra ters
    örtüşme fark edilmez)"""
    trees = sorted(trees, key=lambda t: (t[2], t[1]))
    cell_layer = {}
    used = [set() for _ in range(K.TREE_LAYERS)]
    placed = skipped = 0
    for key, cx, by, flip in trees:
        cells = [c for c, _ in m.obj_cells(key, cx, by, flip)]
        L = 0
        for c in cells:
            if c in cell_layer:
                L = max(L, cell_layer[c] + 1)
        if L >= K.TREE_LAYERS:
            L = next((k for k in range(K.TREE_LAYERS) if not any(c in used[k] for c in cells)), -1)
            if L < 0:
                skipped += 1
                continue
        m.place(key, cx, by, 'Ağaç %d' % L, 'agac', flip)
        for c in cells:
            cell_layer[c] = L
            used[L].add(c)
        placed += 1
    return placed, skipped

KAR_KATMAN = ['Kar %d' % k for k in range(SEVIYE)]
YUZ_KATMAN = ['Uçurum %d' % k for k in range(SEVIYE)]
AYAK_KATMAN = ['Kar ayak %d' % k for k in range(SEVIYE)]
LAYERS = ([('Yer', YUZ_KATMAN[0]), ('Yer', KAR_KATMAN[0]), ('Yer', 'Leke'), ('Yer', 'Kar süsleri')]
          + [('Yer', n) for k in range(1, SEVIYE) for n in (YUZ_KATMAN[k], AYAK_KATMAN[k], KAR_KATMAN[k])]
          + [('Orman parçaları', 'Orman parçaları'), ('Orman parçaları', SIS_KATMAN),
             ('Shader Eklenecek', 'Çiçekler 1'), ('Shader Eklenecek', 'Çalılar')]
          + [('Shader Eklenecek', n) for n in K.OBJ_LAYERS] + [('Shader Eklenecek', 'Ağaç %d' % i) for i in range(K.TREE_LAYERS)]
          + [('Shader Eklenecek', 'Çalılar1')])
GIZLI = ('Orman parçaları', SIS_KATMAN)
LAYERS.insert(LAYERS.index(('Orman parçaları', 'Orman parçaları')), ('Çit', 'Çit'))

## DÜZ HARİTA (2026-12-16, kullanıcı: "dağı falan iptal et orayı dümdüz biyer yap bataklıktaki gibi çitlerle engel yap"): dağ / uçurum / gök
## arkası yok; zirve şeklindeki açıklık her yanı düz kar, çevresinde kapalı çit halkası (Sisli Bataklık madde 959 kalıbı), dışı sisli çam ormanı.
CIT_SRC = os.path.join(HDIR, 'Ev', 'Tiled_files', 'exterior.png')
CIT_KESIM = [('H', 192, 32), ('V', 184, 48), ('TL', 184, 32), ('TR', 208, 32), ('BL', 184, 64), ('BR', 208, 64), ('UL', 192, 32), ('UR', 192, 32)]
CIT_IDX = {k: i for i, (k, _, _) in enumerate(CIT_KESIM)}
CIT_PNG = 'k_cit.png'
CIT_TSX = 'Kış çit.tsx'
ORMAN_ARALIK = 2           ## çam gövdeleri arası (Chebyshev hücre); ikinci geçiş boşlukları küçük ağaçla doldurur
ORMAN_BUYUK = ['cam_1_s', 'cam_2_s', 'cam_3_s', 'cam_yuvarlak_1_s', 'cam_yuvarlak_2_s', 'cam_yuvarlak_3_s']
SIS_RENK = (222, 232, 240) ## soluk karlı sis (bataklığın 192,202,194 sisinin kış tonu)
SIS_MAX = 0.56
SIS_ADIM = 5.0


def hv_convex(C):
    """her satır / sütunda açıklık tek parça (çit halkası temiz kapalı yol olsun) - gen_bataklik_ada.hv_convex"""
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
    """açıklığa 8-komşu dış hücreler = çit (gen_bataklik_ada.fence_ring)"""
    pad = np.pad(C, 1)
    d8 = np.zeros_like(C)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            d8 |= pad[1 + dy:1 + dy + C.shape[0], 1 + dx:1 + dx + C.shape[1]]
    return d8 & ~C


def cit_atlas():
    """harita/kis/k_cit.png (8 karo) + Kış çit.tsx - bataklık / çöl yarımadasının çit kesimi (ana evin çit çerçevesi)"""
    src = Image.open(CIT_SRC).convert('RGBA')
    out = Image.new('RGBA', (16 * len(CIT_KESIM), 16), (0, 0, 0, 0))
    for i, (k, sx, sy) in enumerate(CIT_KESIM):
        t = np.array(src.crop((sx, sy, sx + 16, sy + 16)))
        if k == 'UL':
            t[:, :2] = 0
        elif k == 'UR':
            t[:, 15:] = 0
        out.paste(Image.fromarray(t, 'RGBA'), (16 * i, 0))
    png = os.path.join(KIS_DIR, CIT_PNG)
    if not os.path.exists(png) or Image.open(png).convert('RGBA').tobytes() != out.tobytes():
        out.save(png)
    tsx = ('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Kış çit" tilewidth="16" tileheight="16" '
           'tilecount="%d" columns="%d">\n <image source="%s" width="%d" height="16"/>\n</tileset>\n' % (len(CIT_KESIM), len(CIT_KESIM), CIT_PNG, 16 * len(CIT_KESIM)))
    path = os.path.join(KIS_DIR, CIT_TSX)
    if not os.path.exists(path) or open(path, encoding='utf-8').read() != tsx:
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(tsx)
    if not any(t[0] == 'cit' for t in K.TILESETS):
        K.TILESETS.append(('cit', 'kis/' + CIT_TSX, len(CIT_KESIM), len(CIT_KESIM)))
        K.TS_FILES['cit'] = CIT_PNG


def cit_karolari(cells):
    """çit hücre kümesi -> {hücre: karo adı} (gen_bataklik_ada.cit_karolari)"""
    fence = {}
    for (c, y) in cells:
        n, s_, w, e = (c, y - 1) in cells, (c, y + 1) in cells, (c - 1, y) in cells, (c + 1, y) in cells
        if w and e:
            k = 'H'
        elif e and s_:
            k = 'TL'
        elif w and s_:
            k = 'TR'
        elif e and n:
            k = 'BL'
        elif w and n:
            k = 'BR'
        elif n or s_:
            k = 'V'
        elif e:
            k = 'UL'
        elif w:
            k = 'UR'
        else:
            k = 'H'
        fence[(c, y)] = k
    return fence


def sis_dokusu(lit):
    """SİS PERDESİ (scripts/sinir_karartma.gd): açıklık + çit sınırında 0, SIS_ADIM hücrede SIS_MAX'a (smoothstep) - gen_bataklik_ada.sis_dokusu"""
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


def ucurum_seti():
    """harita/kis/k_ucurum.png + Kış uçurum.tsx: FI_COLS sütunu x (10 satır düzlükten boşluğa + 16 satır dağ duvarı + 26 satır dağdan
    boşluğa; YUZ_ILK / YUZ_SATIR); onaylı face_strip"""
    fi_arr = np.array(Image.open(os.path.join(FI_DIR, 'Ground_grass.png')).convert('RGBA'))
    rows = DUSUS_SATIR + BASAMAK_YUZ + DAG_DUSUS_SATIR
    out = np.zeros((rows * 16, len(FI_COLS) * 16, 4), np.uint8)
    for i, c in enumerate(FI_COLS):
        d = face_strip(fi_arr, c, ORTA_DUSUS, True)
        b = face_strip(fi_arr, c, ORTA_BASAMAK, False)
        dd = face_strip(fi_arr, c, ORTA_DAG_DUSUS, True)
        assert d.shape[0] == DUSUS_SATIR * 16 and b.shape[0] == BASAMAK_YUZ * 16 and dd.shape[0] == DAG_DUSUS_SATIR * 16, (d.shape, b.shape, dd.shape)
        out[:, i * 16:i * 16 + 16] = np.concatenate([d, b, dd]).astype(np.uint8)
    im = Image.fromarray(out, 'RGBA')
    png = os.path.join(KIS_DIR, UCURUM_PNG)
    if not os.path.exists(png) or Image.open(png).convert('RGBA').tobytes() != im.tobytes():
        im.save(png)
    n = rows * len(FI_COLS)
    tsx = ('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Kış uçurum" tilewidth="16" tileheight="16" '
           'tilecount="%d" columns="%d">\n <image source="%s" width="%d" height="%d"/>\n</tileset>\n' % (n, len(FI_COLS), UCURUM_PNG, im.width, im.height))
    path = os.path.join(KIS_DIR, UCURUM_TSX)
    if not os.path.exists(path) or open(path, encoding='utf-8').read() != tsx:
        with open(path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(tsx)
    if not any(t[0] == 'ucurum' for t in K.TILESETS):
        K.TILESETS.append(('ucurum', 'kis/' + UCURUM_TSX, len(FI_COLS), n))
        K.TS_FILES['ucurum'] = UCURUM_PNG


def kose_maskesi(S):
    """hücre maskesi (H, W) -> köşe maskesi (H+1, W+1): köşeye değen 4 hücreden biri doluysa dolu (görünen kar her yanda yarım hücre taşar)"""
    p = np.pad(S, 1)
    v = p[:-1, :-1] | p[:-1, 1:] | p[1:, :-1] | p[1:, 1:]
    return vertex_mask(v)


def harita_kirp(walk_c):
    """tuval -> harita: oyun alanı = yürünür alanın kutusu + PAY, çevresinde RX / RY kamera çerçevesi"""
    ys, xs = np.nonzero(walk_c)
    x0, x1 = int(xs.min()) - PAY_X, int(xs.max()) + PAY_X
    y0, y1 = int(ys.min()) - PAY_Y, int(ys.max()) + PAY_Y
    pw, ph = x1 - x0 + 1, y1 - y0 + 1
    ox, oy = x0 - RX, y0 - RY
    W, H = pw + 2 * RX, ph + 2 * RY
    assert ox >= 0 and oy >= 0 and ox + W + 1 <= CW and oy + H + 1 <= CH, ('tuval küçük', ox, oy, W, H)
    return dict(ox=ox, oy=oy, W=W, H=H, PX0=RX, PY0=RY, PW=pw, PH=ph)


def _bfs8(band, src):
    """band içinde 8 komşu adım sayısı (kaynak = src hücreleri, 0); ulaşılmayan 999"""
    dist = np.full(band.shape, 999, np.int32)
    q = deque()
    for y, x in zip(*np.nonzero(src)):
        dist[y, x] = 0
        q.append((int(x), int(y)))
    Hh, Ww = band.shape
    while q:
        x, y = q.popleft()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                nx, ny = x + dx, y + dy
                if 0 <= nx < Ww and 0 <= ny < Hh and band[ny, nx] and dist[ny, nx] > dist[y, x] + 1:
                    dist[ny, nx] = dist[y, x] + 1
                    q.append((nx, ny))
    return dist


def build(hedef=None):
    """hedef: zirve planının yürünür hedefi (None = ORAN x ada); harita() son yürünür alanı ORAN'a oturtmak için bir kez düzeltir"""
    opt = next(o for o in SECENEKLER if o['k'] == SECIM)
    _img, ada_walk = render_ada()
    p = plan_option(opt, hedef or int(round(ORAN * ada_walk)))
    house_c, spawn_c = place_house(p, opt)
    C_c = hv_convex(p['top'])
    F_c = fence_ring(C_c)
    h_c = np.zeros((CH, CW), np.int32)
    g = harita_kirp(C_c | F_c)
    ox, oy, W, H = g['ox'], g['oy'], g['W'], g['H']
    h1 = h_c[oy:oy + H + 1, ox:ox + W + 1]        ## +1 satır / sütun: köşe maskesi için
    hb = (house_c[0] - ox, house_c[1] - oy, house_c[2] - ox, house_c[3] - oy)
    spawn = (spawn_c[0] - ox, spawn_c[1] - oy)
    hb_eski = hb                                   ## süs yasağı eski kutuyla: büyürse rastgele yerleşim baştan kayar (ağaç / süs / ORAN düzeltmesi)
    hx0 = spawn[0] - AE.EXT_DOOR_COL               ## avcı kulübesi kutusu: kapı sütunu = eski kapı (doğuşun x'i), taban = eski taban
    hb = (hx0, hb[3] - AE.EXT_BOTTOM_ROW, hx0 + AE.EXT_W - 1, hb[3])
    ## basamaklar iç içe + köşegensiz (kar setinde 6 / 9 kodu yok): üstten alta, düzeltme yalnız ekler
    L = [None] * SEVIYE
    up = np.zeros(h1.shape, bool)
    for k in reversed(range(SEVIYE)):
        L[k] = vertex_mask((h1 >= k) | up)
        up = L[k]
    h = (sum(Lk.astype(np.int32) for Lk in L) - 1)[:H, :W]
    L = [Lk[:H, :W] for Lk in L]
    ## yüzler: her basamağın güney dudağından (dudak + 1)'den aşağı; aynı dudak birden çok basamağınsa en üstteki
    lipk = {}
    for k in range(SEVIYE):
        for x, y in lips(L[k]):
            lipk[(x, y)] = k
    rng_c = random.Random(SEED + 55)
    colmap = {}
    xx_ = -6
    while xx_ <= W + 6:
        for c in rng_c.choice(FI_PIECES):
            colmap[xx_] = c
            xx_ += 1
    faces = []      ## (k, x, y_dudak, tür, [(y, satır)])
    face_cell = np.zeros((H, W), bool)
    for (x, y), k in sorted(lipk.items(), key=lambda kv: (kv[1], kv[0][1], kv[0][0])):
        yb = y + 1 + BASAMAK_YUZ   ## duvarın altı karsa duvar (dibinde kar yığını), boşluksa dağdan bulutlara inen uzun yüz
        kd = 'dusus' if k == 0 else ('basamak' if yb < H and h[yb, x] >= 0 else 'dag_dusus')
        n = YUZ_SATIR[kd]
        cells = []
        for r in range(n):
            yy = y + 1 + r
            if yy >= H or L[k][yy, x]:
                break
            cells.append((yy, YUZ_ILK[kd] + r))
            face_cell[yy, x] = True
        faces.append((k, x, y, kd, cells, len(cells) == n))
    ## yürünür: düzlük eksi yüzler, en büyük parça (4 komşu)
    Cm = C_c[oy:oy + H, ox:ox + W]
    Fm = F_c[oy:oy + H, ox:ox + W]
    walk = Cm.copy()
    assert walk[spawn[1], spawn[0]], ('doğuş yürünür değil', spawn)
    ## harita durumu (gen_kis Map + yerleştirme)
    K.W, K.H, K.PX0, K.PY0 = W, H, g['PX0'], g['PY0']
    K.PLAY = max(g['PW'], g['PH'])
    K.SPAWN = (spawn[0] - g['PX0'], spawn[1] - g['PY0'])
    K.REGIONS = {'kamp': K.SPAWN}
    K.CLEARINGS = {'kamp': 0}
    K.rng = random.Random(SEED + 500)
    K.LAYERS = LAYERS
    ucurum_seti()
    cit_atlas()
    imgs = K.load_sheets()
    K.IMGS = imgs
    m = K.Map(imgs)
    m.layers['Su'] = {}               ## K.compute_blocked okur (bu haritada su yok; TMX'e yazılmaz)
    m.layers['Su ayrıntılar 2'] = {}
    for k in range(SEVIYE):
        v = kose_maskesi(L[k])
        vu = kose_maskesi(L[k + 1]) if k < SEVIYE - 1 else None
        for y in range(H):
            for x in range(W):
                code = int(v[y, x]) | (int(v[y, x + 1]) << 1) | (int(v[y + 1, x]) << 2) | (int(v[y + 1, x + 1]) << 3)
                if code == 0:
                    continue
                if vu is not None and vu[y, x] and vu[y, x + 1] and vu[y + 1, x] and vu[y + 1, x + 1]:
                    continue     ## üst basamağın tam karı örter
                assert code not in (6, 9), ('köşegen kar kodu', k, x, y)
                m.put(KAR_KATMAN[k], (x, y), *(K.SNOW_FILL if code == 15 else K.block_tile(K.BLOCK_SNOW, code)))
    for k, x, y, kd, cells, _full in faces:
        ci = FI_COLS.index(colmap[x])
        for yy, row in cells:
            m.put(YUZ_KATMAN[k], (x, yy), 'ucurum', (ci, row))
        if kd == 'basamak' and k > 0 and len(cells) == BASAMAK_YUZ:
            m.put(AYAK_KATMAN[k], (x, cells[-1][0]), 'zemin', K_SNOW_FOOT)
    for (x, y), kk in cit_karolari({(int(x), int(y)) for y, x in zip(*np.nonzero(Fm))}).items():
        m.put('Çit', (x, y), 'cit', (CIT_IDX[kk], 0))
    ## ev + kapı önü ayrılmış (nesne / süs yok)
    reserved = np.zeros((H, W), bool)
    reserved[max(0, hb_eski[1] - 4):hb_eski[3] + 7, max(0, hb_eski[0] - 3):hb_eski[2] + 4] = True
    inner3 = D.cheb_dist(walk, 4) >= 3
    ## ateşler: kapıdan en uzak yürünür noktaya (yürüme uzaklığı), ATES_SAYI kez; kenardan 3 hücre içeride
    fires = []
    src = [spawn]
    for _ in range(ATES_SAYI):
        dd = _bfs(walk, src)
        cand = np.where(inner3 & ~reserved & (dd >= 0), dd, -1)
        fy, fx = np.unravel_index(np.argmax(cand), cand.shape)
        fires.append((int(fx), int(fy)))
        src = [spawn] + fires
    far = int(_bfs(walk, [spawn] + fires).max())
    for fx, fy in fires:
        assert K.place_obj(m, 'kamp_atesi', fx, fy, flip=False) is not None, ('ateş yerleşmedi', fx, fy)
    orng = random.Random(SEED + 9)

    def spots_in(okm, n, gap, avoid):
        cand = [(int(x), int(y)) for y, x in zip(*np.nonzero(okm))]
        orng.shuffle(cand)
        out = []
        for x, y in cand:
            if len(out) >= n:
                break
            if any(abs(x - a) < gap[0] and abs(y - b) < gap[1] for a, b in out + avoid):
                continue
            out.append((x, y))
        return out
    avoid0 = [(fx, fy) for fx, fy in fires] + [spawn]
    trees = []
    ## düzlük: az çam + birkaç kaya (siper); dağ yüzünün dibinden uzak değil (ağaç tepesi yüzün önünde çizilir), ateşten / evden uzak
    duz_ok = inner3 & ~reserved
    for x, y in spots_in(duz_ok, DUZ_CAM, (7, 6), avoid0):
        trees.append((orng.choice(['cam_1_s', 'cam_2_s', 'cam_3_s']), x, y, orng.random() < 0.5))
    kaya0 = spots_in(duz_ok, DUZ_KAYA, (9, 7), avoid0 + [(t[1], t[2]) for t in trees])
    for x, y in kaya0:
        K.place_obj(m, orng.choice(['kaya_buyuk_s', 'kaya_orta_s', 'kaya_yigin_s']), x, y)
    ## dağın tepesi: kaya + çam; kökü kenardan 3 hücre içeride (ağaç duvara dikilmesin)
    for k in range(1, SEVIYE):
        okm = (D.cheb_dist(L[k], 6) >= 3)
        if k < SEVIYE - 1:
            okm &= D.cheb_dist(~L[k + 1], BASAMAK_YUZ + 3) >= BASAMAK_YUZ + 2
        okm[:3, :] = False
        okm[:, :2] = False
        okm[:, W - 2:] = False
        for x, y in spots_in(okm, DAG_NESNE[k - 1], (4, 3), []):
            key = orng.choice(['cam_1_s', 'cam_2_s', 'cam_3_s', 'kaya_buyuk_s', 'kaya_orta_s', 'kaya_yigin_s', 'kaya_kucuk_s'])
            if key.startswith('cam'):
                trees.append((key, x, y, orng.random() < 0.5))
            else:
                K.place_obj(m, key, x, y)
    ## ÇİT DIŞI: sık çam ormanı (hiçbir karosu açıklığa / çite binmez), ikinci geçiş boşlukları küçük ağaçla doldurur
    forbid = Cm | Fm
    trunk = set()
    fy, fx = np.nonzero(~forbid)
    order = list(zip(fx.tolist(), fy.tolist()))
    orng.shuffle(order)
    n_orman = 0
    for small in (False, True):
        rr = 1 if small else ORMAN_ARALIK
        for (x, y) in order:
            if any((x + dx, y + dy) in trunk for dx in range(-rr, rr + 1) for dy in range(-rr, rr + 1)):
                continue
            key = orng.choice(['cam_1_s', 'cam_2_s'] if small else ORMAN_BUYUK)
            fl = orng.random() < 0.5
            cells = [c for c, _ in m.obj_cells(key, x, y, fl)]
            if any(not (0 <= c[0] < W and 0 <= c[1] < H) or forbid[c[1], c[0]] for c in cells):
                continue
            trees.append((key, x, y, fl))
            trunk.add((x, y))
            n_orman += 1
    print('çit dışı orman: %d ağaç' % n_orman)
    placed, skipped = agac_katmanlari(m, trees)
    ## yer süsleri (yalnız düzlükte, kenardan 1 içeride, ev önünde yok)
    decor_ok = (D.cheb_dist(walk, 2) >= 2) & ~reserved

    def flat(key, x, y, flip):
        for (c, _) in m.obj_cells(key, x, y, flip):
            if not (0 <= c[0] < W and 0 <= c[1] < H) or not decor_ok[c[1], c[0]] or c in m.layers['Kar süsleri'] or c in m.base_cells:
                return False
        m.place(key, x, y, 'Kar süsleri', 'yassi', flip)
        return True
    nd = {'obek': 0, 'iz': 0, 'tas': 0, 'leke': 0, 'bitki': 0}
    cand = [(int(x), int(y)) for y, x in zip(*np.nonzero(decor_ok))]
    for _ in range(900):
        if nd['obek'] >= 45:
            break
        x, y = orng.choice(cand)
        near = any((x + dx, y + dy) in m.cover for dx in (-2, 0, 2) for dy in (-1, 1))
        if not near and orng.random() < 0.6:
            continue
        nd['obek'] += flat(orng.choice(K.DETAIL_SNOW), x, y, orng.random() < 0.5)
    for _ in range(400):
        if nd['iz'] >= 5:
            break
        x, y = orng.choice(cand)
        nd['iz'] += flat(orng.choice(K.FOOTPRINTS), x, y, False)
    for _ in range(300):
        if nd['tas'] >= 10:
            break
        x, y = orng.choice(cand)
        nd['tas'] += flat(orng.choice(['tas_1_s', 'tas_2_s', 'tas_3_s']), x, y, orng.random() < 0.5)
    leke = imgs['leke']
    snow_spots = []
    for r in range(leke.shape[0] // 16):
        for c in range(leke.shape[1] // 16):
            t = leke[r * 16:(r + 1) * 16, c * 16:(c + 1) * 16]
            a = t[..., 3] > 0
            if a.sum() < 6 or a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
                continue
            mean = t[a][:, :3].mean(axis=0)
            if mean[2] > mean[0]:
                snow_spots.append((c, r))
    for _ in range(600):
        if nd['leke'] >= 35 or not snow_spots:
            break
        x, y = orng.choice(cand)
        if (x, y) not in m.layers['Leke']:
            m.put('Leke', (x, y), 'leke', orng.choice(snow_spots))
            nd['leke'] += 1
    used = set()
    for _ in range(1500):
        if nd['bitki'] >= 20:
            break
        x, y = orng.choice(cand)
        key = orng.choice(['buz_cicek_1_s', 'buz_cicek_2_s', 'buz_cicek_3_s', 'diken_cicek_1_s', 'diken_cicek_2_s', 'diken_cicek_3_s'])
        if key not in K.ATLAS['objects']:
            continue
        cells = [c for c, _ in m.obj_cells(key, x, y)]
        if any(not (0 <= c[0] < W and 0 <= c[1] < H) or c in used or not decor_ok[c[1], c[0]] for c in cells):
            continue
        flower = K.obj(key)['kind'] == 'cicek'
        layer = K.plant_layer_for(m, cells, y)
        if layer is None or (flower and layer != 'Çalılar'):
            continue
        layer = 'Çiçekler 1' if flower else layer
        if not m.can_place(key, x, y, layer):
            continue
        m.place(key, x, y, layer, 'bitki')
        used.update(cells)
        nd['bitki'] += 1
    ## ENGELLER. Oyun alanı + PATH payı içindeki yüz / dağ / düzlük artığı = Sis ormanı (yalnız oyuncuya); kalan her şey Orman parçaları.
    play = np.zeros((H, W), bool)
    play[g['PY0']:g['PY0'] + g['PH'], g['PX0']:g['PX0'] + g['PW']] = True
    band = play & ~walk & (face_cell | (h >= 0))
    orman = ~walk & ~band
    m.forest = orman | band
    blocked, cat = K.compute_blocked(m, imgs)
    reach = K.flood(blocked, spawn)
    pocket = walk & ~blocked & ~reach
    orman |= pocket
    ## yaratık: Sis ormanı yürünür; yürünür alana yaratık yoluyla varmayan şerit hücresi -> herkese engel (orada doğan sıkışmasın)
    m.forest = orman
    cblocked, _ = K.compute_blocked(m, imgs)
    creach = K.flood(cblocked, spawn)
    dead = band & ~cblocked & ~creach
    band &= ~dead
    orman |= dead
    m.forest = orman | band
    for y, x in zip(*np.nonzero(orman)):
        m.put('Orman parçaları', (int(x), int(y)), *K.BLOCKER_TILE)
    for y, x in zip(*np.nonzero(band)):
        m.put(SIS_KATMAN, (int(x), int(y)), *K.BLOCKER_TILE)
    ## doğuş adayı (oyunun enemy_spawner._ensure_forest_points hesabı): Sis ormanında, ne şerit ne Orman olan komşudan 8 komşu adım
    dist = _bfs8(band, ~band & ~orman)
    dogus = band & (dist >= DOGUS_GERI[0]) & (dist <= DOGUS_GERI[1]) & ~cblocked
    ## ev karoları (avcı kulübesi, kendi seti)
    house = AE.load_house_avci(EV_FIRSTGID)
    assert sorted(house['ev kapı'])[0][0] == AE.EXT_DOOR_COL, sorted(house['ev kapı'])
    house_layers = {n: {} for n in D.HOUSE_LAYERS}
    for name, cells in house.items():
        for (dx, dy), gid in cells.items():
            house_layers[name][(hb[0] + dx, hb[1] + dy)] = gid
    nwalk = int((reach & walk).sum())
    print('harita %dx%d, oyun alanı %d,%d %dx%d, ev %s, doğuş %s' % (W, H, g['PX0'], g['PY0'], g['PW'], g['PH'], hb, spawn))
    print('yürünür %d (ada %d -> x%.2f), cep %d, ateş %s, en uzak ateşe %.0f sn' % (nwalk, ada_walk, nwalk / float(ada_walk), int(pocket.sum()),
                                                                                     fires, far / YURUME))
    print('yüz %d sütun (düşüş %d, duvar %d, dağdan düşüş %d, kesik %d), ağaç %d (sığmayan %d), kaya %d, süs %s, engel %s' % (
        len(faces), sum(1 for f in faces if f[3] == 'dusus'), sum(1 for f in faces if f[3] == 'basamak'),
        sum(1 for f in faces if f[3] == 'dag_dusus'),
        sum(1 for f in faces if not f[5]), placed, skipped, sum(1 for o in m.objects if o['layer'] in K.OBJ_LAYERS) - len(fires), nd, cat))
    print('Sis ormanı %d hücre (ölü %d), doğuş adayı %d' % (int(band.sum()), int(dead.sum()), int(dogus.sum())))
    return dict(m=m, imgs=imgs, g=g, W=W, H=H, h=h, L=L, faces=faces, walk=walk, reach=reach, band=band, orman=orman, blocked=blocked,
                dogus=dogus, spawn=spawn, fence=Fm, hb=hb, house_layers=house_layers, hsets=ev_tilesets(), fires=fires, nwalk=nwalk,
                ada_walk=ada_walk, plan_hedef=hedef or int(round(ORAN * ada_walk)))


def ev_tilesets():
    """avcı kulübesinin tek seti; Harita.tmx setleriyle çakışmasın"""
    import xml.etree.ElementTree as ET
    root = ET.parse(os.path.join(HDIR, 'Harita.tmx')).getroot()
    assert max(int(t.get('firstgid')) for t in root.findall('tileset')) < EV_FIRSTGID
    assert EV_FIRSTGID + 400 < GID_OFFSET
    return [(EV_FIRSTGID, AE.EXT_TSX)]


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
    out = []
    last_orman = max(i for i, (gr, _) in enumerate(LAYERS) if gr == 'Orman parçaları')
    for i, (grp, name) in enumerate(LAYERS):
        out.append((grp, name))
        if i == last_orman:
            out += [(HOUSE_GROUP, n) for n in D.HOUSE_LAYERS]
    return out


def write_tmx(b, path):
    m, W, H = b['m'], b['W'], b['H']
    first = {}
    gg = GID_OFFSET
    for key, _, cols, count in K.TILESETS:
        first[key] = (gg, cols)
        gg += count
    layers = tmx_layers()
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<map version="1.10" tiledversion="1.12.2" orientation="orthogonal" renderorder="right-down" width="%d" height="%d" '
             'tilewidth="16" tileheight="16" infinite="0" nextlayerid="%d" nextobjectid="1">' % (W, H, len(layers) + 20)]
    for fg, src in b['hsets']:
        lines.append(' <tileset firstgid="%d" source="%s"/>' % (fg, src))
    for key, src, cols, count in K.TILESETS:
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
            data = b['house_layers'][name]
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
                        v = g0 + r * cols + c
                        row.append(str(v | K.FH if fl else v))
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


## ---------------------------------------------------------------- gök + sis + etek bulutları
def bulut_parcalari():
    im = Image.open(os.path.join(FI_DIR, 'Clouds.png')).convert('RGBA')
    boxes = [bb for bb in _components(np.array(im)[..., 3]) if (bb[2] - bb[0]) >= 24 and (bb[3] - bb[1]) >= 12]
    return im, boxes


def gok_dokusu(clouds_im, boxes):
    """döşenen gök: FI 'Background' karosu + seyrek bulutlar (kenardan taşan bulut karşı kenara sarar)"""
    fi = Image.open(os.path.join(FI_DIR, 'Ground_grass.png')).convert('RGBA')
    sky = fi.crop((FI_SKY[0] * 16, FI_SKY[1] * 16, FI_SKY[0] * 16 + 16, FI_SKY[1] * 16 + 16))
    S = GOK_BOYUT
    im = Image.new('RGBA', (S, S))
    for y in range(0, S, 16):
        for x in range(0, S, 16):
            im.alpha_composite(sky, (x, y))
    r = random.Random(SEED + 7)
    big = Image.new('RGBA', (2 * S, 2 * S))
    for _ in range(int(S * S / GOK_BULUT_ALAN)):
        bx, by, ex, ey = r.choice(boxes)
        big.alpha_composite(clouds_im.crop((bx, by, ex, ey)), (r.randrange(S), r.randrange(S)))
    for dx in (0, S):     ## kenardan taşan bulut parçası karşı kenara (döşenince dikişsiz)
        for dy in (0, S):
            im.alpha_composite(big.crop((dx, dy, dx + S, dy + S)))
    return im, sky.getpixel((8, 8))


def _gauss_norm(v, w, sigma):
    """w ağırlıklı (yalnız w>0 örnekler) gauss yumuşatma; dönüş (yumuşak değer, kapsama 0..1)"""
    r = int(sigma * 3)
    kk = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    cv = np.convolve(w, kk, 'same')
    return np.convolve(v * w, kk, 'same') / np.maximum(cv, 1e-6), cv / kk.sum()


def _pencere(v, r, fn, bos_deger):
    pad = np.pad(v, r, constant_values=bos_deger)
    return fn(np.lib.stride_tricks.sliding_window_view(pad, 2 * r + 1), axis=1)


def sis_ve_etek(b, clouds_im, boxes):
    """uçurum dibindeki BULUT KIYISI: sis (sinir_karartma dokusu, SIS_PX teksel / hücre) + etek bulutları [(kaynak kutu, dünya px sol üst)].
    Her x sütununda düşen yüzün opak dibi B (altında 2 satır sarkıt ucu). Örtü çizgisi C = B'nin ±ORTU_EROZ'daki en yükseği, gauss ile
    yumuşatılmış, ORTU_PAY yukarıda (basamaklı dipler tek yumuşak çizgi). Sis: C-PUS_UST'ten yükselir, C'de tam; C+KATI_ALT'a (en az uç
    dibi + 12) kadar opak; sonra SONUM px'te göğe söner. Yalnız karın görünmediği (boşluk) piksellerde. Bulutlar: C boyunca sık tepeler
    (yarısı C'nin üstüne taşar), katı bölgede ikinci sıra, sönüm kıyısında seyrek üçüncü sıra; alttaki üstte çizilir (yakın)."""
    W, H = b['W'], b['H']
    PW, PH = W * 16, H * 16
    B = np.zeros(PW)
    has = np.zeros(PW)
    for k, x, y, kd, cells, full in b['faces']:
        if kd in ('dusus', 'dag_dusus') and full:
            bt = (y + 1 + (DUSUS_YUZ if kd == 'dusus' else DAG_DUSUS_YUZ)) * 16
            if has[x * 16] == 0 or bt > B[x * 16]:
                B[x * 16:(x + 1) * 16] = bt
                has[x * 16:(x + 1) * 16] = 1.0
    ## TUZAK (tek dik duvar, 2026-12-05): dağdan bulutlara inen uzun yüzlerin dibi düzlüğün güney yüzlerinin dibinden ~20 hücre yukarıda; pencere
    ## min / max + gauss ikisini karıştırınca düzlüğün yan kenarında yukarıdan aşağı opak sis şeridi + açıkta sarkıt kalıyordu -> yalnız dibi
    ## ORTU_SICRAMA px içindeki komşular (aynı yüz kümesi) birlikte işlenir (iki yönlü süzgeç)
    hx = np.nonzero(has > 0)[0]
    ust = np.zeros(PW)
    alt = np.zeros(PW)
    for x in hx:
        nb = np.arange(max(0, x - ORTU_EROZ), min(PW, x + ORTU_EROZ + 1))
        nb = nb[(has[nb] > 0) & (np.abs(B[nb] - B[x]) <= ORTU_SICRAMA)]
        ust[x] = B[nb].min()
        alt[x] = B[nb].max() + 32 + 12
    yakin = hx[np.clip(np.searchsorted(hx, np.arange(PW)), 0, len(hx) - 1)]
    sol = hx[np.clip(np.searchsorted(hx, np.arange(PW)) - 1, 0, len(hx) - 1)]
    yakin = np.where(np.abs(sol - np.arange(PW)) < np.abs(yakin - np.arange(PW)), sol, yakin)
    ref = ust[yakin]
    rr = int(ORTU_YUMUSAK * 3)
    sc, se, sw = np.zeros(PW), np.zeros(PW), np.zeros(PW)
    for d in range(-rr, rr + 1):
        n = np.clip(np.arange(PW) + d, 0, PW - 1)
        wgt = np.exp(-0.5 * (d / ORTU_YUMUSAK) ** 2) * (has[n] > 0) * (np.abs(ust[n] - ref) <= ORTU_SICRAMA)
        sc += wgt * ust[n]
        se += wgt * alt[n]
        sw += wgt
    C = np.where(sw > 0, sc / np.maximum(sw, 1e-9), ref) - ORTU_PAY
    E = np.maximum(np.where(sw > 0, se / np.maximum(sw, 1e-9), alt[yakin]), C + KATI_ALT)
    E = np.maximum(E, np.where(has > 0, B + 32 + 12, 0))
    _, cov = _gauss_norm(np.zeros(PW), (has > 0).astype(np.float64), ORTU_YUMUSAK)
    cov = np.clip(cov * 2.0, 0.0, 1.0)
    cov = cov * cov * (3 - 2 * cov)
    ihlal = int(((C > B - 8) & (has > 0)).sum())
    if ihlal:
        print('UYARI: örtü çizgisi %d px sütunda sarkıt başına 8 px kadar yakın' % ihlal)
    ## karın görünmediği pikseller (kar katmanlarının gerçek alfası; köşe ızgarasıyla kesince kenar karosunun saydam yerinde çizgi kalıyordu)
    kar = np.zeros((PH, PW), np.uint8)
    for name in KAR_KATMAN + AYAK_KATMAN[1:]:
        for (x, y), (ts, co, fl) in b['m'].layers[name].items():
            sl = kar[y * 16:(y + 1) * 16, x * 16:(x + 1) * 16]
            np.maximum(sl, K.tile_rgba(b['imgs'], ts, co, fl)[..., 3], out=sl)
    bos = 1.0 - kar.astype(np.float32) / 255.0
    yy = np.arange(PH, dtype=np.float32)[:, None]
    Cr, Er = C[None, :], E[None, :]
    t_up = np.clip((yy - (Cr - PUS_UST)) / float(PUS_UST), 0.0, 1.0)
    t_dn = np.clip(1.0 - (yy - Er) / float(SONUM), 0.0, 1.0)
    al = np.where(yy <= Er, t_up, t_dn)
    al = al * al * (3 - 2 * al) * cov[None, :] * bos
    small = Image.fromarray((np.clip(al, 0, 1) * 255.0).astype(np.uint8), 'L').resize((W * SIS_PX, H * SIS_PX), Image.BOX)
    rgba = np.zeros((H * SIS_PX, W * SIS_PX, 4), np.uint8)
    rgba[..., :3] = SIS
    rgba[..., 3] = np.array(small)
    sis = Image.fromarray(rgba, 'RGBA')
    ## bulutlar: pikselleri karın üstüne taşmasın; yalnız kıyının tam olduğu yerde
    r = random.Random(SEED + 8)
    alpha = {bx_: np.array(clouds_im.crop(bx_))[..., 3] > 0 for bx_ in boxes}
    etek = []

    def koy(box, cx, cy):
        bx, by, ex, ey = box
        cw_, ch_ = ex - bx, ey - by
        px, py = int(cx - cw_ // 2), int(cy)
        if px < 0 or py < 0 or px + cw_ > PW or py + ch_ > PH:
            return
        if (alpha[box] & (bos[py:py + ch_, px:px + cw_] < 0.99)).any():
            return
        etek.append(((bx, by, cw_, ch_), (px, py)))

    orta = [bb for bb in boxes if 48 <= bb[2] - bb[0] <= 150]
    hepsi = list(boxes)
    xs = np.nonzero(cov > 0.5)[0]
    if len(xs):
        x = int(xs[0])
        while x <= xs[-1]:
            if cov[x] > 0.5:
                box = r.choice(orta)
                koy(box, x, C[x] - (box[3] - box[1]) * 0.42 + r.randint(-3, 3))
            x += r.randint(*KIYI_ARALIK)
        x = int(xs[0]) + r.randint(0, 30)
        while x <= xs[-1]:
            if cov[x] > 0.5:
                box = r.choice(hepsi)
                koy(box, x, C[x] + r.randint(8, max(9, int(E[x] - C[x]) - 16)))
            x += r.randint(44, 72)
        x = int(xs[0]) + r.randint(0, 50)
        while x <= xs[-1]:
            if cov[x] > 0.5:
                box = r.choice(hepsi)
                koy(box, x, E[x] + r.randint(-10, 40))
            x += r.randint(70, 120)
    etek.sort(key=lambda e_: e_[1][1] + e_[0][3])   ## alttaki (yakın) üstte
    return sis, etek


## ---------------------------------------------------------------- önizleme / minimap
def render_map(b, gok, sis, etek, clouds_im, objects=True):
    m, imgs, W, H = b['m'], b['imgs'], b['W'], b['H']
    full = Image.new('RGBA', (W * 16, H * 16))
    for y in range(0, H * 16, gok.height):
        for x in range(0, W * 16, gok.width):
            full.alpha_composite(gok, (x, y))
    a = np.array(full)
    obj_layers = set(n for _, n in LAYERS if _ == 'Shader Eklenecek')
    for grp, name in LAYERS:
        if (grp, name) in (GIZLI,) or name == 'Orman parçaları' or name in obj_layers:
            continue
        for (x, y), (ts, co, fl) in m.layers[name].items():
            t = K.tile_rgba(imgs, ts, co, fl).astype(np.float32)
            al = t[..., 3:4] / 255.0
            dst = a[y * 16:(y + 1) * 16, x * 16:(x + 1) * 16]
            dst[..., :3] = (t[..., :3] * al + dst[..., :3] * (1 - al)).astype(np.uint8)
    full = Image.fromarray(a, 'RGBA')
    import xml.etree.ElementTree as ET
    root = ET.Element('map')
    for fg, src in b['hsets']:
        ET.SubElement(root, 'tileset', firstgid=str(fg), source=src)
    ts_ = D.tmxlib.Tilesets(root)
    for name in D.HOUSE_LAYERS:
        for (x, y), gid in sorted(b['house_layers'][name].items(), key=lambda kv: (kv[0][1], kv[0][0])):
            t = ts_.tile(gid)
            if t is not None:
                full.alpha_composite(t.convert('RGBA'), (x * 16, y * 16))
    if objects:
        for ob in sorted(m.objects, key=lambda o: (o['kind'] not in ('bitki', 'cicek'), o['root'])):
            if ob['layer'] not in obj_layers:
                continue
            for c in ob['cells']:
                tt = m.layers[ob['layer']].get(c)
                if tt is not None:
                    full.alpha_composite(Image.fromarray(np.ascontiguousarray(K.tile_rgba(imgs, *tt)), 'RGBA'), (c[0] * 16, c[1] * 16))
    full.alpha_composite(sis.resize(full.size, Image.BILINEAR))
    for (bx, by, cw_, ch_), (px, py) in etek:
        full.alpha_composite(clouds_im.crop((bx, by, bx + cw_, by + ch_)), (px, py))
    return full


def minimap_map(b, full):
    a = np.array(full.resize((b['W'], b['H']), Image.BOX).convert('RGB')).astype(np.float32)
    a = np.where(b['band'][..., None], a * 0.72, a)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB')


def write_meta(b, etek, path):
    m, g = b['m'], b['g']
    sx, sy = b['spawn']
    lines = ['extends RefCounted', '',
             '## AYAZ ZİRVESİ (kis_ada) haritasının çalışma anı verisi - tools/kis_ada/gen_kis_ada.py --write ÜRETİR (elle düzenleme; üreteç ezer).',
             '## Koordinatlar dünya pikseli (Harita (0,0)\'da). Oyun alanı = çitli düz kar açıklığı + sisli çam ormanı şeridi.', '',
             'const PLAY_CELLS := Rect2i(%d, %d, %d, %d)' % (g['PX0'], g['PY0'], g['PW'], g['PH']),
             'const SPAWN := Vector2(%d, %d)' % (sx * 16 + 8, sy * 16 + 8),
             '## Yaratık doğuşu (Sis ormanı = çit + çit dışı orman): yürünür alandan (en az, en çok) hücre geride; üreteçteki aday sayısı %d' % int(b['dogus'].sum()),
             'const SIS_DOGUS_GERI := Vector2i(%d, %d)' % DOGUS_GERI,
             '## Gece ışıkları: [tür, dünya konumu] - kis_fx.gd kurar (profil "meta")']
    lines.append('const LIGHTS := [')
    for kind, (x, y) in m.meta_lights:
        lines.append('\t["%s", Vector2(%.1f, %.1f)],' % (kind, x, y))
    lines.append(']')
    lines.append('## ISINMA NOKTALARI: [tür, dünya konumu (ateşin dibi), yarıçap px] - kis_fx.gd "isi_kaynagi" grubuna koyar, kis_soguk.gd okur.')
    lines.append('const HEAT_SOURCES := [')
    for kind, (x, y), rr in m.heat:
        lines.append('\t["%s", Vector2(%.1f, %.1f), %.1f],' % (kind, x, y, rr))
    lines.append(']')
    lines.append('## Duman tüten ateşler: alevin tepesi (dünya px)')
    lines.append('const SMOKE := [')
    for (x, y) in m.smoke:
        lines.append('\tVector2(%.1f, %.1f),' % (x, y))
    lines.append(']')
    lines.append('## Sıcak kaynak yok')
    lines.append('const STEAM := []')
    lines.append('## Uçurum dibindeki bulutlar (scripts/gok_arka.gd): [kaynak dikdörtgen (assets/map/kis_ada_bulut.png), dünya px sol üst]')
    lines.append('const ETEK_BULUT := [')
    for (bx, by, cw_, ch_), (px, py) in etek:
        lines.append('\t[Rect2(%d, %d, %d, %d), Vector2(%d, %d)],' % (bx, by, cw_, ch_, px, py))
    lines.append(']')
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')


def harita():
    import hashlib
    import shutil
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    b = build()
    hedef = int(round(ORAN * b['ada_walk']))
    if abs(b['nwalk'] - hedef) > 0.01 * hedef:   ## dudak halkası + yüz çıkarımı plan ölçüsünden farklı: plan hedefini bir kez oranla düzelt
        b = build(int(round(b['plan_hedef'] * hedef / float(b['nwalk']))))
    clouds_im, etek = None, []
    gok = Image.new('RGBA', (512, 512), (200, 214, 224, 255))
    sis = sis_dokusu(b['walk'] | b['fence'])
    full = render_map(b, gok, sis, etek, clouds_im)
    full.convert('RGB').resize((full.width // 4, full.height // 4), Image.BOX).save(os.path.join(OUT_DIR, 'harita_4.png'))
    g = b['g']
    play = full.crop((g['PX0'] * 16, g['PY0'] * 16, (g['PX0'] + g['PW']) * 16, (g['PY0'] + g['PH']) * 16))
    play.convert('RGB').save(os.path.join(OUT_DIR, 'harita_oyun_1.png'))
    ov = np.array(full.resize((b['W'] * 4, b['H'] * 4), Image.BOX).convert('RGBA'))
    for mask, col, k in ((b['orman'], (200, 30, 30), 0.5), (b['band'] & ~b['dogus'], (40, 60, 220), 0.45), (b['dogus'], (240, 220, 40), 0.6),
                         (b['blocked'] & b['walk'], (200, 30, 30), 0.6)):
        mm_ = np.kron(mask, np.ones((4, 4), bool))
        ov[mm_] = (ov[mm_] * (1 - k) + np.array(col + (255,)) * k).astype(np.uint8)
    Image.fromarray(ov, 'RGBA').save(os.path.join(OUT_DIR, 'engel_4.png'))
    mm = minimap_map(b, full)
    mm.save(os.path.join(OUT_DIR, 'minimap.png'))
    if write:
        if os.path.exists(TMX_PATH) and os.path.exists(MD5_PATH) and '--force' not in sys.argv:
            now = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
            if now != open(MD5_PATH).read().strip():
                print('DURDU: harita/kis_ada.tmx son yazımdan sonra değişmiş (Tiled?) - yazılmadı. Bilerek ezmek için --write --force.')
                sys.exit(2)
        write_tmx(b, TMX_PATH)
        mm.save(MINIMAP_PATH)
        write_meta(b, etek, META_PATH)
        sis.save(SIS_PATH)
        sys.path.insert(0, os.path.join(ROOT, 'tools', 'cit8'))
        import cit8  ## 4 yönlü çit hücreleri -> 8 yönlü çit (TMX + minimap)
        cit8.uygula('kis_ada', TMX_PATH, MINIMAP_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


def main():
    if '--siluet' in sys.argv:
        siluet()
        return
    if '--ucurum' in sys.argv:
        ucurum()
        return
    harita()


if __name__ == '__main__':
    main()
