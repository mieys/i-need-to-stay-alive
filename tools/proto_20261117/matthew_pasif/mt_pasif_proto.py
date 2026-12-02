"""Matthew pasifi "Yıldırım Hızı" - mevcut yıldırım izine hayalet hız izleri (Assasin Gölge Yankısı benzeri) karışımı, prototip (2026-11-17).

Kullanıcı: "matthewin pasifinin görünüşünü yeni bir efektle harmanlamak istiyorum, assasin çocuğun pasifinde arkasında bıraktığı ize
benzer hayaletimsi hız izleri oluşsun ve bu izin uzunluğu matthewin hareket hızına bağlı olarak artsın".
Sütunlar (görünüş):
  Mevcut          : yalnız yerdeki yıldırım izi (fx_matthew_trail.gd damgaları, trail.png / trail_max.png)
  A Hayalet Yankı : iz + gövdenin GEÇMİŞ konum/karesinden düz sarı silüet kopyaları (Assasin Gölge Yankısı'nın hareket izi kısmı)
  B Elektrik Yankı: iz + içi soluk, dış hattı titreşen (krem <-> sarı) kopyalar - şimşek gibi çıtırdar
  C Hız Çizgisi   : iz + az kopya + gövdenin arkasından uzayan yatay hız çizgileri
Satırlar (TOPLAM hareket hızı): %100 (pasif yeni başladı), %115 (pasif tavanı, iz güçlenmiş), %150 (pasif + E topu / eşya / kart).
Uzunluk kuralı: kopya sayısı = 2 + (hız - 1) x 10 (en çok 7), kopyalar arası 0,06 sn GEÇMİŞ -> uzunluk ~ hız x kopya sayısı
(%100 ~12 px, %115 ~28 px, %150 ~65 px Matthew pikseli). Durunca geçmiş konumlar gövdeye toplanır, kopyalar kendiliğinden kaybolur.
Kurallar: dither YOK, 1 px = Matthew'in sanat pikseli (dünyada WORLD_TEXEL 0,795), taban yürüme ~82 birim/sn = ~103 px/sn.
Senaryo (3,6 sn döngü): 0,3 sn bekle -> 2,4 sn sağa koşu (kamera izler) -> dur, 0,9 sn bekle.
Çıktı: out/mt_pasif_karsilastirma.webp (x2) + out/mt_pasif_ozet.png (koşarken + dururken, x3).
2. tur (kullanıcı: "elektrik izi ince olacak şekilde hayalet izinden çıksın"): out/mt_pasif_ince_iz_* - aynı A/B/C, yerdeki kalın
şimşek damgaları yerine 1 px ince yıldırım çizgisi, en uzak hayalet kopyasının içinden çıkar (thin_trail).
3. tur (kullanıcı: "izler sadece ayaklarından değil daha kısa ufak tane tane şekillerde hayalet izinin rasgele noktalarından çıksın"):
out/mt_pasif_tane_iz_* - uzun çizgi yok; hayalet kopyalarının RASTGELE pikselinden 3-6 px'lik kısa şimşek kıvılcımları (grain_trail).
4. tur (kullanıcı: "izler kesik kesik olmasın daha kısa uzun çizgiler olsun sonic gibi düşün"): out/mt_pasif_sonic_* - kesintisiz düz
yatay hız çizgileri, rastgele kopyanın rastgele satırının ARKA kenarından geriye uzanır, kopyayla birlikte ilerler (sonic_trail).
5. tur (kullanıcı: "hız çizgileri hiç elektrikimsi gibi değil önceki haliyle bunu harmanla ve çizgileri uzat"): out/mt_pasif_sonic_elektrik_*
- aynı kesintisiz çizgi ama yolu 1-2 px kırılan şimşek zikzağı (kopukluk yok, kırılmalar dikey pikselle bağlı), 0,06 sn'de bir
çıtırdar, uzunluk x2, tavanda kırılma noktalarından dal (sonic_elec_trail).
6. tur (kullanıcı: "hız çizgileri matthewdan da çıkmalı sadece hayaletten değil"): out/mt_pasif_sonic_govde_* - aynı çizgiler,
%35'i Matthew'in kendi gövdesinin arka kenarından, gerisi hayalet kopyalarından (sonic_body_trail).
7. tur (kullanıcı: "elektrik izlerinin ucu arkada kalıyor ... matthewa bağlı olmalılar"): out/mt_pasif_bagli_* - çizginin başı
çıktığı yere (gövde / kopya) BAĞLI kalır; sönerken baş geriye kaymaz, kuyruk başa doğru geri çekilir (sonic_attached_trail).
8. tur (kullanıcı: "nerden geldiği belli olmayan elektrik izleri istemiyorum", ekran görüntüsünde uzak kopyalardan çıkan, havada
asılı duran çizgiler): out/mt_pasif_govdeden_* - HER çizgi Matthew'in kendi sırtından çıkar, hayalet izinin içinden geriye uzanır;
uzunluk 0,3 x hız x çarpan (~31 / 41 / 70 px) (sonic_from_body_trail).
9. tur (kullanıcı: "çok fazla elektrik izi var, fazla göz yormayan değerlere düşürür müsün"): out/mt_pasif_sakin_* - saniyede
4 + 2 x kopya çizgi (8 / 10 / 18; önce 12 / 18 / 42), çıtırtı 0,1 sn, alfa x0,85, tavan dalı daha seyrek (sonic_calm_trail).
10. tur (kullanıcı: "A yı beğendim ama C gibi sonlara doğru hayaletin bedene daha yavaş girmesini istiyorum"): out/mt_pasif_A_yavas_*
- A + sakin çizgi; durunca kopyalar (ve çizgiler) 0,6 sn'de (1 - s)^2 ile yavaşlayarak gövdeye girer (fx_echo_slow, SLOW_IN).
Kullanım (proje kökünden): python -I tools/proto_20261117/matthew_pasif/mt_pasif_proto.py [v1|v2|v3|v4|v5|v6|v7|v8|v9|v10]  (argümansız: hepsi)
"""
import math
import sys
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, 'out')
CH = os.path.join(PROJECT, 'assets', 'characters', 'matthew', 'sheets')
FXD = os.path.join(PROJECT, 'assets', 'fx', 'matthew_lightning')
BG = Image.open(os.path.join(PROJECT, 'tools', 'proto_20261016', 'harita_renk', 'out', 'orman2_doygun_sonra.png')).convert('RGBA')
FONT = os.path.join(PROJECT, 'assets', 'fonts', 'm5x7.ttf')

SHEETS = {n: Image.open(os.path.join(CH, n + '.png')).convert('RGBA') for n in ('idle', 'run')}
TRAIL = Image.open(os.path.join(FXD, 'trail.png')).convert('RGBA')
TRAIL_MAX = Image.open(os.path.join(FXD, 'trail_max.png')).convert('RGBA')

TW, TH = 136, 60
FX0, FY0 = 80, 6          # karakter karesinin karo içindeki sol üstü
BGX0, BGY0 = 120, 340
DT, LOOP = 0.05, 3.6
RUN0, RUN1 = 0.3, 2.7
BASE_SPEED = 103.0        # px/sn (82 birim/sn / 0,795)
TRAIL_Y = 32              # iz çizgisinin kare içindeki yüksekliği (uyluk)
TRAIL_LIFE, TRAIL_STAGES, TRAIL_STEP = 1.0, 8, 16

GHOST_GAP = 0.06         # kopyalar arası geçmiş (sn)

OUTL = (92, 54, 8)
AMB = (204, 136, 20)
YEL = (250, 208, 52)
PALE = (255, 240, 140)
CREAM = (255, 255, 232)

SPEEDS = [(1.00, 0.0, '%100 hız'), (1.15, 1.0, '%115 (tavan)'), (1.50, 1.0, '%150 (+E/eşya)')]


def clamp(v, a, b):
    return max(a, min(b, v))


def ghost_count(mult):
    return int(clamp(round(2 + (mult - 1.0) * 10), 2, 7))


def pos_x(t, speed):
    return speed * clamp(t - RUN0, 0.0, RUN1 - RUN0)


def pose(t):
    if t < RUN0:
        return 'idle', 2, int(t * 4) % 4
    if t < RUN1:
        return 'run', 2, int((t - RUN0) * 12) % 6
    return 'idle', 2, int((t - RUN1) * 4) % 4


_FR = {}


def frame(t):
    key = pose(t)
    if key not in _FR:
        a, d, i = key
        im = SHEETS[a].crop((i * 48, d * 48, i * 48 + 48, d * 48 + 48))
        _FR[key] = (im, np.array(im)[:, :, 3] > 127)
    return _FR[key]


def dil(m):
    r = m.copy()
    r[1:] |= m[:-1]
    r[:-1] |= m[1:]
    r[:, 1:] |= m[:, :-1]
    r[:, :-1] |= m[:, 1:]
    return r


def layer():
    return np.zeros((TH, TW, 4), np.uint8)


def over(dst, src):
    im = Image.fromarray(dst)
    im.alpha_composite(Image.fromarray(src))
    dst[:] = np.array(im)


def put(arr, mask, rgb, a=1.0):
    lay = layer()
    lay[mask] = (rgb[0], rgb[1], rgb[2], int(round(clamp(a, 0, 1) * 255)))
    over(arr, lay)


def place(mask48, ox, oy):
    m = np.zeros((TH, TW), bool)
    x0, y0 = max(0, ox), max(0, oy)
    x1, y1 = min(TW, ox + 48), min(TH, oy + 48)
    if x1 > x0 and y1 > y0:
        m[y0:y1, x0:x1] = mask48[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    return m


def rnd(i, k=0):
    v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
    return v - math.floor(v)


# ---------------------------------------------------------------- yerdeki yıldırım izi (oyundaki fx_matthew_trail.gd'nin aynısı)
def lightning_trail(t, speed, momentum, ground, mult=1.0):
    strong = momentum >= 1.0
    sheet = TRAIL_MAX if strong else TRAIL
    alpha = 1.0 if strong else 0.6 + 0.4 * momentum
    cx = pos_x(t, speed)
    total = pos_x(RUN1, speed)
    s = 1
    im = Image.fromarray(ground)
    while s * TRAIL_STEP <= total:
        wx = s * TRAIL_STEP
        born = RUN0 + wx / speed
        age = t - born
        if 0 <= age < TRAIL_LIFE:
            stage = min(TRAIL_STAGES - 1, int(age / TRAIL_LIFE * TRAIL_STAGES))
            var = (s - 1) % 3
            tile = sheet.crop((stage * 16, var * 32, stage * 16 + 16, var * 32 + 32))
            if alpha < 1.0:
                a = np.array(tile)
                a[:, :, 3] = (a[:, :, 3] * alpha).astype(np.uint8)
                tile = Image.fromarray(a)
            x = int(round(wx - cx)) + FX0 + 24 - 8
            im.alpha_composite(tile, (x, FY0 + TRAIL_Y - 16)) if -16 < x < TW else None
        s += 1
    ground[:] = np.array(im)


def thin_trail(t, speed, momentum, ground, mult=1.0):
    """İnce (1 px) yıldırım izi - en uzak hayalet kopyasının içinden çıkar (kullanıcı 2026-11-17: "elektrik izi ince olacak şekilde
    hayalet izinden çıksın"). Noktalar Matthew geçtikçe doğar (1 sn ömür), zikzak 0,1 sn'de bir çıtırdar; yaşlanınca kesik kesik incelip söner.
    Tam hızda (güçlenmiş) çekirdek krem + küçük dallar."""
    strong = momentum >= 1.0
    cx = pos_x(t, speed)
    total = pos_x(min(t, RUN1), speed)
    tail = pos_x(t - ghost_count(mult) * GHOST_GAP, speed)
    base_a = 1.0 if strong else 0.6 + 0.4 * momentum
    core, halo = layer(), layer()
    step = 3

    def plot(arr, x, y, rgb, a):
        if 0 <= x < TW and 0 <= y < TH and a * 255 > arr[y, x, 3]:
            arr[y, x] = (rgb[0], rgb[1], rgb[2], int(a * 255))

    prev = None
    i = 0
    while i * step <= total:
        wx = i * step
        age = t - (RUN0 + wx / speed) - ghost_count(mult) * GHOST_GAP   # ömür hayaletin içinden çıkınca başlar
        jy = int(round((rnd(i, int(t * 10 + rnd(i, 5) * 3)) - 0.5) * 4))
        pt = (int(round(wx - cx)) + FX0 + 24, FY0 + TRAIL_Y + jy)
        if prev is not None and 0 <= age < TRAIL_LIFE and wx <= tail:
            k = clamp((tail - wx) / 8.0, 0.0, 1.0)            # hayaletin içinden yumuşak çıkış
            broken = age > 0.5 and rnd(i, 9) < (age - 0.5) / 0.5 * 0.9
            if k > 0 and not broken:
                col = (CREAM if strong else PALE) if age < 0.2 else (YEL if age < 0.55 else AMB)
                a = base_a * k * (1.0 - max(0.0, age - 0.6) / 0.4)
                x0, y0, x1, y1 = prev[0], prev[1], pt[0], pt[1]
                n = max(abs(x1 - x0), abs(y1 - y0), 1)
                for q in range(n + 1):
                    x = int(round(x0 + (x1 - x0) * q / n))
                    y = int(round(y0 + (y1 - y0) * q / n))
                    plot(core, x, y, col, a)
                    for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        plot(halo, x + ox, y + oy, YEL, a * 0.3)
                if strong and age < 0.45 and rnd(i, 11) > 0.8:   # güçlenmiş: kısa dal
                    sgn = 1 if rnd(i, 12) > 0.5 else -1
                    for q in range(1, 4):
                        plot(core, pt[0] - (q // 2), pt[1] + sgn * q, PALE, a * 0.8)
        prev = pt
        i += 1
    over(ground, halo)
    over(ground, core)


_SP = {}


def sil_pts(t):
    key = pose(t)
    if key not in _SP:
        _, sil = frame(t)
        ys, xs = np.nonzero(sil)
        _SP[key] = (xs, ys)
    return _SP[key]


GRAIN_LIFE = 0.35
POST = []   # hayaletlerin ÜSTÜNE (gövdenin arkasına) çizilecek katmanlar - render() birleştirir


def grain_trail(t, speed, momentum, ground, mult=1.0):
    """Hayalet kopyalarının rastgele noktalarından çıkan kısa (3-6 px) ince şimşek kıvılcımları. Saniyede 8 x kopya sayısı kıvılcım
    (hız arttıkça kopya da kıvılcım da artar); kıvılcım doğduğu yerde (dünyada) kalır, geriye doğru uzanır, 0,35 sn'de parça parça söner."""
    strong = momentum >= 1.0
    n = ghost_count(mult)
    iv = 1.0 / (8.0 * n)
    cx = pos_x(t, speed)
    base_a = 1.0 if strong else 0.6 + 0.4 * momentum
    core, halo = layer(), layer()

    def plot(arr, x, y, rgb, a):
        if 0 <= x < TW and 0 <= y < TH and a * 255 > arr[y, x, 3]:
            arr[y, x] = (rgb[0], rgb[1], rgb[2], int(a * 255))

    k0 = max(0, int(math.floor((t - GRAIN_LIFE - RUN0) / iv)))
    k1 = int(math.floor((t - RUN0) / iv))
    for k in range(k0, k1 + 1):
        ts = RUN0 + k * iv
        age = t - ts
        if age < 0 or age >= GRAIN_LIFE:
            continue
        j = 1 + int(rnd(k, 22) * n) % n
        tg = ts - j * GHOST_GAP
        gx = pos_x(tg, speed)
        if abs(pos_x(ts, speed) - gx) < 1.0:      # o anda kopya yok (duruyor)
            continue
        xs, ys = sil_pts(tg)
        idx = int(rnd(k, 23) * len(xs)) % len(xs)
        ox = gx - cx + FX0 + xs[idx] - 6.0 * age   # hafif geriye süzülür
        oy = FY0 + ys[idx]
        L = 3 + int(rnd(k, 24) * 4)
        ang = math.pi + (rnd(k, 25) - 0.5) * 1.4
        dx, dy = math.cos(ang), math.sin(ang)
        crack = int(age / 0.07)
        pts = [(ox, oy)]
        for q in range(1, 4):
            jit = (rnd(k * 5 + q, 26 + crack) - 0.5) * 2.4
            pts.append((ox + dx * L * q / 3 - dy * jit, oy + dy * L * q / 3 + dx * jit))
        if age < 0.08:
            col = CREAM if strong else PALE
        elif age < 0.2:
            col = YEL
        else:
            col = AMB
        a = base_a * (1.0 - max(0.0, age - 0.2) / (GRAIN_LIFE - 0.2))
        nseg = 1 if age < 0.03 else (2 if age < 0.06 else 3)   # çıkarken uzar
        first = 1 if age > 0.22 else 0                          # sönerken baştan kısalır
        for sgi in range(first, nseg):
            (x0, y0), (x1, y1) = pts[sgi], pts[sgi + 1]
            m = max(abs(x1 - x0), abs(y1 - y0), 1.0)
            steps = int(math.ceil(m))
            for q in range(steps + 1):
                x = int(round(x0 + (x1 - x0) * q / steps))
                y = int(round(y0 + (y1 - y0) * q / steps))
                plot(core, x, y, col, a)
                for hx, hy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    plot(halo, x + hx, y + hy, YEL, a * 0.28)
        if strong and age < 0.15 and rnd(k, 27) > 0.6:          # tavanda: tek piksellik dal
            bx, by = pts[2]
            plot(core, int(round(bx)), int(round(by + (1 if rnd(k, 28) > 0.5 else -1))), PALE, a * 0.8)
    POST.append(halo)
    POST.append(core)


_ROWS = {}


def sil_rows(t):
    """Silüetin her satırı için arka (sol) kenar x'i: [(satır, x), ...]."""
    key = pose(t)
    if key not in _ROWS:
        _, sil = frame(t)
        out = []
        for y in range(sil.shape[0]):
            xs = np.nonzero(sil[y])[0]
            if xs.size >= 2:
                out.append((y, int(xs.min())))
        _ROWS[key] = out
    return _ROWS[key]


SONIC_LIFE = 0.3


def sonic_trail(t, speed, momentum, ground, mult=1.0):
    """Sonic tarzı hız çizgileri: KESİNTİSİZ, düz, 1 px yatay çizgiler. Her biri rastgele bir hayalet kopyasının rastgele satırının arka
    kenarından geriye uzanır ve o kopyayla BİRLİKTE ilerler (dünyada kalmaz). Ömür 0,3 sn: ilk %35'te uzar, sonra arkadan öne kısalır.
    Uzunluk hıza bağlı: en çok 0,12 x hız(px/sn) x çarpan (~12 / 16 / 28 px). Saniyede 6 x kopya sayısı çizgi."""
    strong = momentum >= 1.0
    n = ghost_count(mult)
    iv = 1.0 / (6.0 * n)
    cx = pos_x(t, speed)
    base_a = 1.0 if strong else 0.6 + 0.4 * momentum
    lmax = 0.12 * speed * mult
    core, halo = layer(), layer()

    def plot(arr, x, y, rgb, a):
        if 0 <= x < TW and 0 <= y < TH and a * 255 > arr[y, x, 3]:
            arr[y, x] = (rgb[0], rgb[1], rgb[2], int(a * 255))

    k0 = max(0, int(math.floor((t - SONIC_LIFE - RUN0) / iv)))
    k1 = int(math.floor((t - RUN0) / iv))
    for k in range(k0, k1 + 1):
        ts = RUN0 + k * iv
        age = t - ts
        if age < 0 or age >= SONIC_LIFE:
            continue
        j = 1 + int(rnd(k, 32) * n) % n
        tg = t - j * GHOST_GAP                    # kopya şu anki konumunda (çizgi onunla gider)
        gx = pos_x(tg, speed)
        if abs(cx - gx) < 1.0:
            continue
        rows = sil_rows(tg)
        y, bx = rows[int(rnd(k, 33) * len(rows)) % len(rows)]
        head = int(round(gx - cx)) + FX0 + bx - 1  # satırın arka kenarı
        L = lmax * (0.55 + 0.45 * rnd(k, 34))
        u = age / SONIC_LIFE
        if u < 0.35:
            front, back = 0.0, L * (u / 0.35)               # uzar
        else:
            front, back = L * (u - 0.35) / 0.65, L          # arkadan öne kısalır (baş geriye kayar)
        a_life = base_a * (1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3)
        yy = FY0 + y
        for d in range(int(front), int(math.ceil(back))):
            f = d / max(L, 1.0)                     # 0 baş (kopyaya yakın) .. 1 kuyruk
            if f < 0.3:
                col = CREAM if strong else PALE
            elif f < 0.7:
                col = YEL
            else:
                col = AMB
            a = a_life * (1.0 - 0.65 * f)
            plot(core, head - d, yy, col, a)
            if f < 0.4:
                plot(halo, head - d, yy - 1, YEL, a * 0.2)
                plot(halo, head - d, yy + 1, YEL, a * 0.2)
    POST.append(halo)
    POST.append(core)


def sonic_elec_trail(t, speed, momentum, ground, mult=1.0, body=False, retract=False, only_body=False, len_k=0.24, calm=False):
    """Sonic çizgisi + şimşek: kesintisiz çizgi, yolu her 3-5 px'te bir 1-2 px yukarı/aşağı kırılır (kırılma dikey pikselle bağlanır ->
    kopukluk yok), desen 0,06 sn'de bir yeniden çıtırdar; kuyruğa doğru kırılma genliği artar. Uzunluk sonic_trail'in 2 katı
    (en çok 0,24 x hız x çarpan: ~25 / 33 / 56 px), ömür 0,35 sn. Tavanda kırılma noktalarından 2 px'lik dallar."""
    strong = momentum >= 1.0
    n = ghost_count(mult)
    iv = 1.0 / (6.0 * n)
    if calm:                                        # 9. tur: göz yormasın - saniyede 4 + 2 x kopya (8 / 10 / 18), ekranda ~3 / 3-4 / 6
        iv = 1.0 / (4.0 + 2.0 * n)
    life = 0.35
    cx = pos_x(t, speed)
    base_a = 1.0 if strong else 0.6 + 0.4 * momentum
    lmax = len_k * speed * mult
    core, halo = layer(), layer()

    def plot(arr, x, y, rgb, a):
        if 0 <= x < TW and 0 <= y < TH and a * 255 > arr[y, x, 3]:
            arr[y, x] = (rgb[0], rgb[1], rgb[2], int(a * 255))

    def colour(f):
        if f < 0.3:
            return CREAM if strong else PALE
        return YEL if f < 0.7 else AMB

    k0 = max(0, int(math.floor((t - life - RUN0) / iv)))
    k1 = int(math.floor((t - RUN0) / iv))
    for k in range(k0, k1 + 1):
        ts = RUN0 + k * iv
        age = t - ts
        if age < 0 or age >= life:
            continue
        j = 1 + int(rnd(k, 32) * n) % n
        if body and rnd(k, 35) < 0.35:              # %35'i Matthew'in kendisinden
            j = 0
        if only_body:                               # 8. tur: hepsi Matthew'den
            j = 0
        tg = t - j * GHOST_GAP
        gx = pos_x(tg, speed)
        if only_body:                               # doğduğu anda koşuyor muydu (durunca aniden kesilmesin)
            if abs(pos_x(ts, speed) - pos_x(ts - GHOST_GAP, speed)) < 1.0:
                continue
        elif abs(cx - pos_x(t - max(j, 1) * GHOST_GAP, speed)) < 1.0:   # duruyor: kopya yok, gövdeden de çıkmaz
            continue
        rows = sil_rows(tg)
        y0, bx = rows[int(rnd(k, 33) * len(rows)) % len(rows)]
        head = int(round(gx - cx)) + FX0 + bx - 1
        L = lmax * (0.55 + 0.45 * rnd(k, 34))
        u = age / life
        if u < 0.3:
            front, back = 0.0, L * (u / 0.3)
        elif retract:                               # baş bağlı kalır, kuyruk başa doğru geri çekilir
            front, back = 0.0, L * (1.0 - (u - 0.3) / 0.7)
        else:
            front, back = L * (u - 0.3) / 0.7, L
        if only_body and t > RUN1:                  # durunca 0,12 sn'de Matthew'in içine çekilir
            if SLOW_IN[0]:                          # kopyalarla birlikte yavaşlayarak çekilir
                back *= (1.0 - slow_in_s(t)) ** 2
            else:
                back *= max(0.0, 1.0 - (t - RUN1) / 0.12)
        a_life = base_a * (1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3)
        if retract:
            a_life = base_a * (1.0 if u < 0.85 else 1.0 - (u - 0.85) / 0.15)
        if calm:
            a_life *= 0.85
        crack = int(t / (0.1 if calm else 0.06))   # sakin: saniyede 10 çıtırtı
        # zikzak profili: her parça 3-5 px, ofset -amp..amp (amp kuyrukta 2)
        offs = []
        d, seg = 0, 0
        while d < L + 6:
            ln = 3 + int(rnd(k * 31 + seg, 40 + crack) * 3)
            amp = 1 if d < L * 0.45 else 2
            o = 0 if seg == 0 else int(round((rnd(k * 31 + seg, 50 + crack) - 0.5) * 2 * amp))
            offs.extend([o] * ln)
            d += ln
            seg += 1
        prev_y = None
        for d in range(int(front), int(math.ceil(back))):
            f = d / max(L, 1.0)
            a = a_life * (1.0 - 0.6 * f)
            col = colour(f)
            x = head - d
            y = FY0 + y0 + offs[d]
            if prev_y is not None and prev_y != y:          # kırılma: dikey bağ (kesintisiz)
                step = 1 if y > prev_y else -1
                for yy in range(prev_y + step, y, step):
                    plot(core, x + 1, yy, col, a)
                if strong and f < 0.6 and rnd(k * 7 + d, 60 + crack) > (0.8 if calm else 0.55):   # tavanda dal
                    plot(core, x, y - step, PALE, a * 0.75)
                    plot(core, x - 1, y - 2 * step, YEL, a * 0.55)
            plot(core, x, y, col, a)
            if f < 0.45:
                plot(halo, x, y - 1, YEL, a * 0.22)
                plot(halo, x, y + 1, YEL, a * 0.22)
            prev_y = y
    POST.append(halo)
    POST.append(core)


def sonic_body_trail(t, speed, momentum, ground, mult=1.0):
    sonic_elec_trail(t, speed, momentum, ground, mult, body=True)


def sonic_attached_trail(t, speed, momentum, ground, mult=1.0):
    sonic_elec_trail(t, speed, momentum, ground, mult, body=True, retract=True)


def sonic_from_body_trail(t, speed, momentum, ground, mult=1.0):
    sonic_elec_trail(t, speed, momentum, ground, mult, retract=True, only_body=True, len_k=0.3)


def sonic_calm_trail(t, speed, momentum, ground, mult=1.0):
    sonic_elec_trail(t, speed, momentum, ground, mult, retract=True, only_body=True, len_k=0.3, calm=True)


def fx_echo_slow(t, speed, mult, momentum, back, front, ground):
    SLOW_IN[0] = True
    try:
        fx_echo(t, speed, mult, momentum, back, front, ground)
    finally:
        SLOW_IN[0] = False


TRAIL_FN = [lightning_trail]


SLOW_IN = [False]   # 10. tur: durunca kopyalar gövdeye yavaşlayarak girer
SLOW_IN_TIME = 0.6


def slow_in_s(t):
    """Durduktan sonra 0..1 ilerleme (SLOW_IN kapalıysa / koşuyorsa 0)."""
    if not SLOW_IN[0] or t <= RUN1:
        return 0.0
    return clamp((t - RUN1) / SLOW_IN_TIME, 0.0, 1.0)


def ghosts(t, speed, mult):
    """Geçmiş konum/kare kopyaları: (maske, sıra 0..1 yakın->uzak), uzaktan yakına.
    SLOW_IN: Matthew durunca kopyalar geçmişi izleyip koşu hızıyla gövdeye çarpmak yerine, durma anındaki uzaklıklarından
    (1 - s)^2 ile YAVAŞLAYARAK girer (0,6 sn), koşu karelerinde donar, girerken yarıya kadar solar."""
    n = ghost_count(mult)
    cx = pos_x(t, speed)
    out = []
    s_in = slow_in_s(t)
    for i in range(n, 0, -1):
        th = t - i * GHOST_GAP
        dx = pos_x(th, speed) - cx
        if s_in > 0.0:
            th = min(th, RUN1 - 0.001)
            dx = (pos_x(RUN1 - i * GHOST_GAP, speed) - pos_x(RUN1, speed)) * (1.0 - s_in) ** 2
        if abs(dx) < 1.0:
            continue
        _, sil = frame(th)
        out.append((place(sil, int(round(dx)) + FX0, FY0), (i - 1) / max(1, n - 1), i))
    return out


def ramp(u):
    """yakın -> uzak renk"""
    return PALE if u < 0.34 else (YEL if u < 0.67 else AMB)


# ---------------------------------------------------------------- sütunlar
def fx_current(t, speed, mult, momentum, back, front, ground):
    TRAIL_FN[0](t, speed, momentum, ground, mult)


def fx_echo(t, speed, mult, momentum, back, front, ground):
    TRAIL_FN[0](t, speed, momentum, ground, mult)
    fade = 1.0 - 0.5 * slow_in_s(t)
    for m, u, _ in ghosts(t, speed, mult):
        a = (0.55 - 0.4 * u) * fade
        put(back, dil(m) & ~m, YEL, a * 0.35)     # hafif hale (oyunda fx_pixel_glow)
        put(back, m, ramp(u), a)


def fx_electric(t, speed, mult, momentum, back, front, ground):
    TRAIL_FN[0](t, speed, momentum, ground, mult)
    tick = int(t * 20)
    for m, u, i in ghosts(t, speed, mult):
        a = 0.75 - 0.5 * u
        edge = dil(m) & ~m
        put(back, m, YEL, 0.14 * (1 - u * 0.6))
        hot = rnd(i * 7 + tick, 3) > 0.55
        put(back, edge, CREAM if hot else ramp(u), a)


def fx_streak(t, speed, mult, momentum, back, front, ground):
    TRAIL_FN[0](t, speed, momentum, ground, mult)
    gs = ghosts(t, speed, mult)
    for m, u, _ in gs[-2:]:                      # yalnız en yakın 2 kopya
        put(back, m, PALE, 0.4 - 0.15 * u)
    if not gs:
        return
    _, sil = frame(t)
    body = place(sil, FX0, FY0)
    length = abs(pos_x(t, speed) - pos_x(t - ghost_count(mult) * GHOST_GAP, speed)) + 6
    tick = int(t * 15)
    for k, row in enumerate((14, 20, 27, 34)):   # baş / göğüs / el / bacak hizası
        y = FY0 + row
        xs = np.nonzero(body[y])[0]
        if xs.size == 0:
            continue
        x_back = xs.min() - 1
        ln = length * (0.65 + 0.35 * rnd(k, tick))
        for j in range(int(ln)):
            x = x_back - j
            if x < 0:
                break
            f = j / ln
            col = CREAM if f < 0.25 else (PALE if f < 0.6 else YEL)
            mm = np.zeros((TH, TW), bool)
            mm[y, x] = True
            put(back, mm, col, 0.8 * (1 - f))


VARIANTS_V1 = [
    ('Mevcut (yalnız iz)', fx_current),
    ('A  Hayalet Yankı', fx_echo),
    ('B  Elektrik Yankı', fx_electric),
    ('C  Hız Çizgisi', fx_streak),
]


VARIANTS_V2 = [
    ('A  Hayalet + ince iz', fx_echo),
    ('B  Elektrik + ince iz', fx_electric),
    ('C  Çizgi + ince iz', fx_streak),
]
VARIANTS_V3 = [
    ('A  Hayalet + taneli', fx_echo),
    ('B  Elektrik + taneli', fx_electric),
    ('C  Çizgi + taneli', fx_streak),
]
VARIANTS_V4 = [
    ('A  Hayalet + Sonic', fx_echo),
    ('B  Elektrik + Sonic', fx_electric),
    ('C  Çizgi + Sonic', fx_streak),
]
VARIANTS_V5 = [
    ('A  Hayalet + şimşek çizgi', fx_echo),
    ('B  Elektrik + şimşek çizgi', fx_electric),
    ('C  Çizgi + şimşek çizgi', fx_streak),
]
VARIANTS_V6 = [
    ('A  Hayalet + gövde çizgi', fx_echo),
    ('B  Elektrik + gövde çizgi', fx_electric),
    ('C  Çizgi + gövde çizgi', fx_streak),
]
VARIANTS_V7 = [
    ('A  Hayalet + bağlı çizgi', fx_echo),
    ('B  Elektrik + bağlı çizgi', fx_electric),
    ('C  Çizgi + bağlı çizgi', fx_streak),
]
VARIANTS_V8 = [
    ('A  Hayalet + gövdeden çizgi', fx_echo),
    ('B  Elektrik + gövdeden çizgi', fx_electric),
    ('C  Çizgi + gövdeden çizgi', fx_streak),
]
VARIANTS_V9 = [
    ('A  Hayalet + sakin çizgi', fx_echo),
    ('B  Elektrik + sakin çizgi', fx_electric),
    ('C  Çizgi + sakin çizgi', fx_streak),
]
VARIANTS_V10 = [
    ('A  önceki (sakin)', fx_echo),
    ('A  yavaş giriş', fx_echo_slow),
]
VARIANTS = VARIANTS_V1


def render(fn, t, mult, momentum):
    speed = BASE_SPEED * mult
    cx = pos_x(t, speed)
    bx = int(round(BGX0 + cx))
    img = BG.crop((bx, BGY0, bx + TW, BGY0 + TH))
    back, front, ground = layer(), layer(), layer()
    fn(t, speed, mult, momentum, back, front, ground)
    im, _ = frame(t)
    img.alpha_composite(Image.fromarray(ground))
    img.alpha_composite(Image.fromarray(back))
    for lay in POST:
        img.alpha_composite(Image.fromarray(lay))
    POST.clear()
    img.alpha_composite(im, (FX0, FY0))
    img.alpha_composite(Image.fromarray(front))
    return img


def compose(t, scale, font, times=None):
    cols, rows = len(VARIANTS), len(SPEEDS)
    tw, th = TW * scale, TH * scale
    lab, side, pad = 8 * scale + 6, 52 * scale, 6
    W = side + cols * (tw + pad)
    H = lab + rows * (th + pad) + (lab if times is None else 0)
    sheet = Image.new('RGB', (W, H), (24, 20, 18))
    d = ImageDraw.Draw(sheet)
    for c, (name, _) in enumerate(VARIANTS):
        d.text((side + c * (tw + pad), 2), name, font=font, fill=(236, 226, 206))
    for r, (mult, mom, sname) in enumerate(SPEEDS):
        y = lab + r * (th + pad)
        d.text((4, y + 4), sname, font=font, fill=(250, 208, 52))
        d.text((4, y + 4 + 9 * scale), '%d kopya' % ghost_count(mult), font=font, fill=(170, 160, 140))
        for c, (_, fn) in enumerate(VARIANTS):
            sheet.paste(render(fn, t, mult, mom).convert('RGB').resize((tw, th), Image.NEAREST), (side + c * (tw + pad), y))
    if times is None:
        state = 'bekliyor' if t < RUN0 else ('koşuyor' if t < RUN1 else 'durdu')
        d.text((4, H - lab + 2), 't = %.2f sn  %s' % (t, state), font=font, fill=(236, 226, 206))
    return sheet


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else None
    if only:
        sets = {'v1': ('mt_pasif', VARIANTS_V1, lightning_trail), 'v2': ('mt_pasif_ince_iz', VARIANTS_V2, thin_trail),
                'v3': ('mt_pasif_tane_iz', VARIANTS_V3, grain_trail), 'v4': ('mt_pasif_sonic', VARIANTS_V4, sonic_trail),
                'v5': ('mt_pasif_sonic_elektrik', VARIANTS_V5, sonic_elec_trail),
                'v6': ('mt_pasif_sonic_govde', VARIANTS_V6, sonic_body_trail),
                'v7': ('mt_pasif_bagli', VARIANTS_V7, sonic_attached_trail),
                'v8': ('mt_pasif_govdeden', VARIANTS_V8, sonic_from_body_trail),
                'v9': ('mt_pasif_sakin', VARIANTS_V9, sonic_calm_trail),
                'v10': ('mt_pasif_A_yavas', VARIANTS_V10, sonic_calm_trail, (0.12, 0.3, 0.5))}
        run_set(*sets[only])
        return
    run_set('mt_pasif', VARIANTS_V1, lightning_trail)
    run_set('mt_pasif_ince_iz', VARIANTS_V2, thin_trail)
    run_set('mt_pasif_tane_iz', VARIANTS_V3, grain_trail)
    run_set('mt_pasif_sonic', VARIANTS_V4, sonic_trail)
    run_set('mt_pasif_sonic_elektrik', VARIANTS_V5, sonic_elec_trail)
    run_set('mt_pasif_sonic_govde', VARIANTS_V6, sonic_body_trail)
    run_set('mt_pasif_bagli', VARIANTS_V7, sonic_attached_trail)
    run_set('mt_pasif_govdeden', VARIANTS_V8, sonic_from_body_trail)
    run_set('mt_pasif_sakin', VARIANTS_V9, sonic_calm_trail)
    run_set('mt_pasif_A_yavas', VARIANTS_V10, sonic_calm_trail, stops=(0.12, 0.3, 0.5))


def run_set(name, variants, trail, stops=(0.12,)):
    global VARIANTS
    VARIANTS = variants
    TRAIL_FN[0] = trail
    os.makedirs(OUT, exist_ok=True)
    gdi = os.path.join(OUT, '.gdignore')
    if not os.path.exists(gdi):
        open(gdi, 'w').close()
    f16 = ImageFont.truetype(FONT, 16)
    f32 = ImageFont.truetype(FONT, 32)
    nf = int(round(LOOP / DT))
    frames = [compose(k * DT, 2, f16) for k in range(nf)]
    path = os.path.join(OUT, name + '_karsilastirma.webp')
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=int(DT * 1000), loop=0, lossless=True, method=4)
    print(path, os.path.getsize(path) // 1024, 'KB', frames[0].size)
    a = compose(2.0, 3, f32, times=True)
    bs = [compose(RUN1 + st, 3, f32, times=True) for st in stops]
    sheet = Image.new('RGB', (a.width, a.height + len(bs) * (bs[0].height + 50)), (24, 20, 18))
    sheet.paste(a, (0, 0))
    y = a.height
    for st, b in zip(stops, bs):
        ImageDraw.Draw(sheet).text((8, y + 8), ('durduktan %.2f sn sonra (kopyalar gövdeye giriyor):' % st).replace('.', ','),
                                   font=f32, fill=(250, 208, 52))
        sheet.paste(b, (0, y + 50))
        y += b.height + 50
    p2 = os.path.join(OUT, name + '_ozet.png')
    sheet.save(p2)
    print(p2, sheet.size)


if __name__ == '__main__':
    main()
