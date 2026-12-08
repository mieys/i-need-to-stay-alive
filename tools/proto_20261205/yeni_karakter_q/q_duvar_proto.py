"""Yeni karakter (adı henüz yok, pembe kıyafetli kız) Q "pembe cam duvar" - görünüş prototipi (2026-12-05).

Kullanıcı: "Hareket ettiği yöne doğru pembe cama benzer sihirli bir duvar oluşturur (ellerinden ileri doğru büyüyen bir duvar,
ellerinden uzaklaşıp büyüyünce büyümeyi kesip 10 saniye boyunca veya kırılana kadar sabit durur) duvar isabet ettiği tüm
düşmanları geri iter ... yaratıklar ileri yürümek için duvarı kırmak zorundadır".
Önce görünüş (Q -> E -> R sırasıyla); mekanik görünüş onaylanınca bağlanır.

Sütunlar (görünüş):
  A Pembe Cam   : pürüzsüz yarı saydam pembe cam pano, açık kenar + üst kenar parıltısı, kayan çapraz yansıma çizgileri,
                  çatlak = beyaz kırık çizgiler, kırılma = büyük üçgenimsi cam parçaları
  B Petek Kalkan: aynı pano, içi altıgen petek hücreleri; hücrelerde dolaşan ışık dalgası, vurulan hücre söner,
                  kırılma = hücreler zincirleme patlar
  C Kristal     : yüzeyli (faset) pembe kristal levha, üstü sivri kristal uçları, koyu gül kontur, köşelerde parıltı,
                  çatlak = koyu çizgi, kırılma = fasetler parça parça düşer
Satırlar: sağa bakarken (duvar ekranda dikey şerit - kuzey/güney uzanır) ve aşağı bakarken (duvarın yüzü görünür).
Senaryo (4,6 sn döngü): 0,3 sn bekle -> itme pozu, duvar elinden küçük çıkar, 0,45 sn'de ileri giderek büyür ve yere oturur,
yolundaki 2 yaratığı geri iter (beyaz parlama) -> yaratıklar dönüp duvara vurur (her vuruşta parlama + çatlak) ->
6. vuruşta kırılır -> yaratıklar yürümeye devam eder. Özet resminde ayrıca "süre doldu" (10 sn) sönüşü.
Kurallar: dither YOK (düz alfa bantları), 1 px = karakterin sanat pikseli, karakter sayfası 6x büyütülmüş 48x48
(Desktop/yeni karakter/yeni karakter.png; yön sırası aşağı, yukarı, sol, sağ). İtme pozu = sayfadaki 140-155 kareleri.
Yaratık temsilidir (oyundaki sprite değil - ölçek ve isabet için).
Çıktı: out/q_karsilastirma.webp (x2) + out/q_ozet.png (x3).
Kullanım (proje kökünden): python -I tools/proto_20261205/yeni_karakter_q/q_duvar_proto.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, 'out')
SHEET_PATH = os.path.join(os.path.expanduser('~'), 'Desktop', 'yeni karakter', 'yeni karakter.png')
BG = Image.open(os.path.join(PROJECT, 'tools', 'proto_20261016', 'harita_renk', 'out', 'orman2_doygun_sonra.png')).convert('RGBA')
FONT = os.path.join(PROJECT, 'assets', 'fonts', 'm5x7.ttf')

_big = Image.open(SHEET_PATH).convert('RGBA')
SHEET = _big.resize((_big.width // 6, _big.height // 6), Image.NEAREST)  ## 6x -> 48x48 hücre, 8 sütun
DOWN, UP, LEFT, RIGHT = 0, 1, 2, 3
ANIM = {'idle': (0, 4), 'push': (140, 4)}
FEET = 40

TW, TH = 220, 150
DT, LOOP = 0.05, 4.6
T_CAST, T_TRAVEL = 0.30, 0.45
T0 = 0.35
D0, D1 = 10.0, 44.0      ## duvar merkezi: karakterden (yer düzleminde) uzaklık
HL0, HL1 = 5.0, 48.0     ## yarı uzunluk
H0, H1 = 8.0, 26.0       ## yükseklik
ZB0 = 13.0               ## el yüksekliği (başlangıçta havada)
THICK = 7.0
HITS = [1.30, 1.65, 2.00, 2.35, 2.70, 3.05]
T_BREAK = HITS[-1]
SHARD_LIFE = 0.65

GLASS_RAMP = [(178, 52, 128), (232, 104, 182), (250, 150, 210), (255, 204, 234)]
PINK = {
    'deep': (200, 70, 145), 'mid': (240, 120, 190), 'lite': (252, 168, 216), 'pale': (255, 210, 236), 'white': (255, 244, 251),
    'rose': (150, 40, 100),
}


def frame(i):
    return SHEET.crop(((i % 8) * 48, (i // 8) * 48, (i % 8) * 48 + 48, (i // 8) * 48 + 48))


def anim_frame(name, dirn, k):
    s, n = ANIM[name]
    return frame(s + dirn * n + (k % n))


def font(sz):
    return ImageFont.truetype(FONT, sz)


def ease_out(s):
    s = min(1.0, max(0.0, s))
    return 1.0 - (1.0 - s) ** 3


def band(a, levels=4):
    """Alfa düz bantlara (dither yok)."""
    return np.round(np.clip(a, 0, 1) * levels) / levels


class Canvas:
    def __init__(self, img):
        self.img = img

    def over(self, rgb, alpha, mask=None):
        """rgb: (H,W,3) ya da tek renk; alpha: (H,W) float."""
        a = np.clip(alpha, 0, 1)
        if mask is not None:
            a = a * mask
        if not np.any(a > 0):
            return
        arr = np.zeros((TH, TW, 4), np.uint8)
        col = np.broadcast_to(np.array(rgb, np.float32), (TH, TW, 3)) if not isinstance(rgb, np.ndarray) else rgb
        arr[:, :, :3] = np.clip(col, 0, 255).astype(np.uint8)
        arr[:, :, 3] = (a * 255).astype(np.uint8)
        self.img.alpha_composite(Image.fromarray(arr, 'RGBA'))

    def tint(self, mask, k, shift=0.0, levels=4):
        """Renkli cam: arkadaki zeminin parlaklığı pembe rampaya çevrilir (yarı saydam pembe yeşil çimende grileşiyordu).
        shift: rampada açığa (+) / koyuya (-) kaydırma. Parlaklık düz bantlara (dither yok)."""
        a = np.clip(k, 0, 1) * mask
        if not np.any(a > 0):
            return
        arr = np.asarray(self.img).astype(np.float32)
        lum = (0.30 * arr[:, :, 0] + 0.59 * arr[:, :, 1] + 0.11 * arr[:, :, 2]) / 255.0
        l2 = np.clip((lum - 0.30) / 0.45 + shift, 0, 1)
        l2 = np.round(l2 * levels) / levels
        stops = np.array(GLASS_RAMP, np.float32)
        x = l2 * (len(stops) - 1)
        i0 = np.clip(np.floor(x).astype(int), 0, len(stops) - 2)
        fr = (x - i0)[:, :, None]
        col = stops[i0] * (1 - fr) + stops[i0 + 1] * fr
        self.over(col, a)

    def sprite(self, im, x, y):
        x, y = int(round(x)), int(round(y))
        sx0, sy0 = max(0, -x), max(0, -y)
        sx1, sy1 = min(im.width, TW - x), min(im.height, TH - y)
        if sx1 > sx0 and sy1 > sy0:
            self.img.alpha_composite(im.crop((sx0, sy0, sx1, sy1)), (x + sx0, y + sy0))


YY, XX = np.mgrid[0:TH, 0:TW].astype(np.float32)
XC, YC = XX + 0.5, YY + 0.5


def ellipse(cx, cy, rx, ry):
    return ((XC - cx) / rx) ** 2 + ((YC - cy) / ry) ** 2 <= 1.0


def ground_shadow(cv, cx, feet, rx=9.0, ry=3.0, a=0.35):
    cv.over((30, 46, 24), np.where(ellipse(cx, feet - 0.5, rx, ry), a, 0.0))


# ------------------------------------------------------------------ duvar geometrisi (eğik izdüşüm: (x, y, z) -> (x, y - z))
def wall_geom(cx, cy, d, hl, h, zb, thick=THICK):
    """Yer düzlemindeki dikdörtgen taban (d boyunca thick, n boyunca 2*hl) zb..zb+h yükseklikte. Görünen yüzey: ışın boyunca en
    güneydeki (kameraya en yakın) nokta. Dönüş: cov, top (üst yüz), v (0 alt..1 üst), u (-1..1 uzunlamasına), outline."""
    n = (-d[1], d[0])
    if n[0] < 0 or (abs(n[0]) < 1e-6 and n[1] < 0):
        n = (-n[0], -n[1])
    g0 = np.full(TW, -1e9, np.float32)
    g1 = np.full(TW, 1e9, np.float32)
    xs = np.arange(TW, dtype=np.float32) + 0.5
    ok = np.ones(TW, bool)
    for a, w in ((d, thick * 0.5), (n, hl)):
        if abs(a[1]) > 1e-4:
            lo = cy + (-w - a[0] * (xs - cx)) / a[1]
            hi = cy + (w - a[0] * (xs - cx)) / a[1]
            g0 = np.maximum(g0, np.minimum(lo, hi))
            g1 = np.minimum(g1, np.maximum(lo, hi))
        else:
            ok &= np.abs(a[0] * (xs - cx)) <= w
    G0 = g0[None, :] - YC
    G1 = g1[None, :] - YC
    z0 = np.maximum(G0, zb)
    z1 = np.minimum(G1, zb + h)
    cov = (z1 >= z0) & ok[None, :] & (G1 >= G0)
    top = cov & (G1 >= zb + h)
    zvis = np.where(cov, z1, 0)
    v = np.where(cov, (zvis - zb) / max(h, 1e-3), 0)
    gy = YC + zvis
    u = np.where(cov, ((XC - cx) * n[0] + (gy - cy) * n[1]) / max(hl, 1e-3), 0)
    pad = np.pad(cov, 1)
    inner = pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1]
    outline = cov & ~inner
    return {'cov': cov, 'top': top, 'v': v, 'u': u, 'outline': outline, 'n': n, 'h': h, 'hl': hl, 'zb': zb,
            'c': (cx, cy), 'd': d}


def dilate(m, r=1):
    out = m.copy()
    for _ in range(r):
        p = np.pad(out, 1)
        out = out | p[1:-1, 2:] | p[1:-1, :-2] | p[2:, 1:-1] | p[:-2, 1:-1]
    return out


def bresenham(x0, y0, x1, y1):
    x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    pts = []
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            return pts
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def crack_mask(hx, hy, seed, size=1.0):
    rng = random.Random(seed)
    m = np.zeros((TH, TW), bool)
    nb = rng.randint(3, 5)
    a0 = rng.random() * math.tau
    for b in range(nb):
        ang = a0 + b * math.tau / nb + rng.uniform(-0.4, 0.4)
        x, y = hx, hy
        ln = rng.uniform(5, 11) * size
        steps = int(ln / 2.0) + 1
        for s in range(steps):
            ang += rng.uniform(-0.55, 0.55)
            nx, ny = x + math.cos(ang) * 2.2, y + math.sin(ang) * 2.2
            for px, py in bresenham(x, y, nx, ny):
                if 0 <= px < TW and 0 <= py < TH:
                    m[py, px] = True
            if s == steps // 2 and rng.random() < 0.6:
                ba = ang + rng.choice((-1, 1)) * rng.uniform(0.6, 1.1)
                bx, by = nx + math.cos(ba) * 4, ny + math.sin(ba) * 4
                for px, py in bresenham(nx, ny, bx, by):
                    if 0 <= px < TW and 0 <= py < TH:
                        m[py, px] = True
            x, y = nx, ny
    return m


def sparkle(cv, x, y, r, col=PINK['white'], a=1.0):
    """4 kollu yıldız (r = kol boyu)."""
    m = np.zeros((TH, TW), bool)
    xi, yi = int(round(x)), int(round(y))
    for k in range(-r, r + 1):
        for px, py in ((xi + k, yi), (xi, yi + k)):
            if 0 <= px < TW and 0 <= py < TH:
                m[py, px] = True
    if r >= 2:
        for px, py in ((xi + 1, yi + 1), (xi - 1, yi - 1), (xi + 1, yi - 1), (xi - 1, yi + 1)):
            if 0 <= px < TW and 0 <= py < TH:
                cv.over(PINK['pale'], np.where((XX == px) & (YY == py), 0.7 * a, 0.0))
    cv.over(col, np.where(m, a, 0.0))


# ------------------------------------------------------------------ hücre bölmeleri
def voronoi_ids(seeds):
    best = np.full((TH, TW), 1e9, np.float32)
    ids = np.zeros((TH, TW), np.int32)
    for i, (sx, sy) in enumerate(seeds):
        dd = (XC - sx) ** 2 + ((YC - sy) * 1.15) ** 2
        upd = dd < best
        best = np.where(upd, dd, best)
        ids = np.where(upd, i, ids)
    return ids


def hex_ids(size=4.2):
    q = (XC * math.sqrt(3) / 3 - YC / 3) / size
    r = (YC * 2 / 3) / size
    x, z = q, r
    y = -x - z
    rx, ry, rz = np.round(x), np.round(y), np.round(z)
    dx, dy, dz = np.abs(rx - x), np.abs(ry - y), np.abs(rz - z)
    c1 = (dx > dy) & (dx > dz)
    c2 = ~c1 & (dy > dz)
    rx = np.where(c1, -ry - rz, rx)
    rz = np.where(~c1 & ~c2, -rx - ry, rz)
    return (rx.astype(np.int32) * 1000 + rz.astype(np.int32)), rx, rz, size


def cell_edges(ids, cov):
    p = np.pad(ids, 1, mode='edge')
    e = (p[1:-1, 2:] != ids) | (p[2:, 1:-1] != ids)
    return e & cov


# ------------------------------------------------------------------ çizim: üç stil
def render_wall(cv, g, style, t, hits_done, hit_pts, flash, alpha_k=1.0):
    cov, top, v, u, outl = g['cov'], g['top'], g['v'], g['u'], g['outline']
    if not cov.any():
        return
    h = g['h']
    breathe = 1.0 + 0.07 * math.sin(t * math.tau / 1.4)
    bottom = cov & ~top & (v * h < 1.0) & ~outl | (outl & ~top & (v * h < 1.0))
    ends = cov & (np.abs(u) * g['hl'] >= g['hl'] - 1.0)
    face = cov & ~outl
    # dış ışıma (soluk içten renkliye 2 halka)
    ring1 = dilate(cov, 1) & ~cov
    ring2 = dilate(cov, 2) & ~dilate(cov, 1)
    cv.tint(ring1, 0.55 * alpha_k, 0.25)
    cv.tint(ring2, 0.28 * alpha_k, 0.0)
    if style == 'A':
        cv.tint(face & ~top, 0.80 * breathe * alpha_k, 0.0)
        cv.tint(face & ~top & (v > 0.62), 0.55 * alpha_k, 0.45)
        cv.tint(face & top, 0.85 * alpha_k, 0.6)
        # kayan çapraz yansıma çizgileri
        q = XX + YY * 0.9
        qs = np.where(cov, q, 1e9)
        qmin = float(qs.min()) if cov.any() else 0
        ph = (t * 46.0) % 150.0 - 20.0
        s1 = face & (q - qmin - ph >= 0) & (q - qmin - ph < 2)
        s2 = face & (q - qmin - ph >= 5) & (q - qmin - ph < 6)
        cv.over(PINK['white'], np.where(s1, 0.50, 0.0) * alpha_k)
        cv.over(PINK['white'], np.where(s2, 0.32, 0.0) * alpha_k)
        cv.over(PINK['pale'], np.where(ends & ~outl, 0.75, 0.0) * alpha_k)
        cv.over(PINK['white'], np.where(outl, 0.92, 0.0) * alpha_k)
        cv.over(PINK['deep'], np.where(bottom, 0.85, 0.0) * alpha_k)
        cracks_col, crack_shadow = PINK['white'], PINK['deep']
    elif style == 'B':
        ids, rx, rz, size = HEX
        edges = cell_edges(ids, cov)
        cx_cell = (rx * size * math.sqrt(3) + rz * size * math.sqrt(3) / 2)
        wave = 0.5 + 0.5 * np.cos((cx_cell * 0.09 + (rz * size * 1.5) * 0.05) - t * 4.0)
        broken = np.zeros((TH, TW), bool)
        for i in range(hits_done):
            hx, hy = hit_pts[i]
            cell_d = ((XC - hx) ** 2 + (YC - hy) ** 2)
            hit_ids = np.unique(ids[(cell_d < (3.2 + i * 0.4) ** 2) & cov])
            broken |= np.isin(ids, hit_ids) & cov
        inner = face & ~edges
        ia = np.where(inner, 0.45 + 0.30 * band(wave, 3), 0.0)
        ia = np.where(broken, 0.12, ia)
        cv.tint(np.ones((TH, TW)), ia * breathe * alpha_k, -0.05)
        ea = np.where(edges & face, 0.62 + 0.25 * band(wave, 2), 0.0)
        ea = np.where(broken & edges, 0.30, ea)
        cv.over(np.where(broken[:, :, None], np.array(PINK['deep'], np.float32), np.array(PINK['pale'], np.float32)), ea * alpha_k)
        cv.over(PINK['white'], np.where(outl, 0.90, 0.0) * alpha_k)
        cv.over(PINK['deep'], np.where(bottom, 0.80, 0.0) * alpha_k)
        cracks_col, crack_shadow = None, None
    else:  # 'C' kristal
        ids = CRYS
        edges = cell_edges(ids, cov)
        tone = (ids * 7 + 3) % 4
        ramp = np.array([PINK['deep'], PINK['mid'], PINK['lite'], PINK['pale']], np.float32)
        for k_t in range(4):
            cv.tint(face & (tone == k_t), 0.82 * breathe * alpha_k, -0.25 + 0.22 * k_t)
        cv.over(PINK['white'], np.where(edges & face, 0.55, 0.0) * alpha_k)
        cv.over(PINK['rose'], np.where(outl, 0.90, 0.0) * alpha_k)
        cracks_col, crack_shadow = PINK['rose'], PINK['white']
    # parıltılar (üst kenarda büyüyüp küçülen 2 yıldız)
    if alpha_k > 0.5:
        ys, xs = np.nonzero(outl & (top | (v * h > h - 1.5)))
        if len(xs):
            order = np.argsort(xs * 1000 + ys)
            for k, ph in ((0.23, 0.0), (0.71, 0.45)):
                cyc = ((t + ph) % 0.9) / 0.9
                r = int(round(math.sin(cyc * math.pi) * 2.4))
                if r >= 1:
                    j = order[int(k * (len(order) - 1))]
                    sparkle(cv, xs[j], ys[j], r, a=0.95)
    # çatlaklar
    if cracks_col is not None and hits_done > 0:
        cm = np.zeros((TH, TW), bool)
        for i in range(hits_done):
            hx, hy = hit_pts[i]
            cm |= crack_mask(hx, hy, 900 + i * 31 + (7 if style == 'C' else 0), 1.0 + 0.15 * i)
        cm &= cov & ~outl
        sh = np.zeros_like(cm)
        sh[1:, 1:] = cm[:-1, :-1]
        cv.over(crack_shadow, np.where(sh & ~cm & cov & ~outl, 0.55, 0.0) * alpha_k)
        cv.over(cracks_col, np.where(cm, 0.95, 0.0) * alpha_k)
    if flash > 0:
        cv.over(PINK['white'], np.where(cov, 0.45 * flash, 0.0))


def ground_glow(cv, g, a=1.0):
    cx, cy = g['c']
    d, n = g['d'], g['n']
    du = (XC - cx) * n[0] + (YC - cy) * n[1]
    dv = (XC - cx) * d[0] + (YC - cy) * d[1]
    hl = g['hl']
    e1 = (du / (hl + 4)) ** 2 + (dv / 5.5) ** 2 <= 1.0
    e2 = (du / (hl + 8)) ** 2 + (dv / 9.0) ** 2 <= 1.0
    cv.tint(e2 & ~e1, 0.22 * a, 0.0)
    cv.tint(e1, 0.40 * a, 0.2)


# ------------------------------------------------------------------ yaratık (temsili)
def creature_img(flash=False, squash=0.0):
    W, H = 22, 18
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
    cx, base = 11.0, 16.0
    rx, ry = 8.0 + 2.0 * squash, 7.0 - 2.0 * squash
    m = (((xx - cx) / rx) ** 2 + ((yy - (base - ry * 0.8)) / ry) ** 2 <= 1.0) & (yy <= base)
    p = np.pad(m, 1)
    edge = (p[1:-1, 2:] | p[1:-1, :-2] | p[2:, 1:-1] | p[:-2, 1:-1]) & ~m
    arr = np.zeros((H, W, 4), np.uint8)
    arr[edge] = (30, 20, 54, 255)
    arr[m] = (60, 44, 104, 255)
    hi = m & (((xx - cx + 1) / (rx - 1.5)) ** 2 + ((yy - (base - ry * 0.95)) / (ry - 1.5)) ** 2 <= 1.0)
    arr[hi] = (96, 72, 150, 255)
    hi2 = m & (((xx - cx + 3) / (rx * 0.4)) ** 2 + ((yy - (base - ry * 1.25)) / (ry * 0.3)) ** 2 <= 1.0)
    arr[hi2] = (140, 112, 196, 255)
    for ex in (-3, 3):
        ey = int(base - ry * 0.75)
        arr[ey:ey + 2, int(cx + ex)] = (20, 12, 36, 255)
    if flash:
        arr[m] = (255, 244, 251, 255)
    return Image.fromarray(arr, 'RGBA')


# ------------------------------------------------------------------ sahne
class Scene:
    def __init__(self, dirn, style):
        self.dirn, self.style = dirn, style
        if dirn == RIGHT:
            self.cpos = (40.0, 80.0)
            self.d = (1.0, 0.0)
            self.bg_off = (150, 285)
        else:
            self.cpos = (110.0, 42.0)
            self.d = (0.0, 1.0)
            self.bg_off = (520, 300)
        d, (px, py) = self.d, self.cpos
        n = (-d[1], d[0])
        self.n = n if n[0] >= 0 and not (abs(n[0]) < 1e-6 and n[1] < 0) else (-n[0], -n[1])
        self.wall_final = (px + d[0] * D1, py + d[1] * D1)
        # yaratıklar: (başlangıç d mesafesi, n kaydırması). İlk ikisi duvarın yolunda.
        self.crs = [
            {'a': 30.0, 'b': -16.0, 'hits': [HITS[0], HITS[2], HITS[4]]},
            {'a': 38.0, 'b': 14.0, 'hits': [HITS[1], HITS[3]]},
            {'a': 100.0, 'b': -32.0, 'hits': [HITS[5]]},
            {'a': 118.0, 'b': 34.0, 'hits': []},
        ]
        self.contact = D1 + 9.0
        for c in self.crs:
            c['hit_by_wall'] = None
            # duvarın ön yüzünün yaratığa yetiştiği an
            for k in range(200):
                tt = T0 + k * 0.005
                if self.wall_d(tt) + THICK * 0.5 >= c['a'] - 7.0 and abs(c['b']) <= self.wall_hl(tt) + 6:
                    c['hit_by_wall'] = tt
                    break
        self.hit_pts = []
        for i, th in enumerate(HITS):
            c = next(c for c in self.crs if th in c['hits'])
            b = c['b']
            wx, wy = self.wall_final
            gx, gy = wx + self.n[0] * b + self.d[0] * (THICK * 0.5), wy + self.n[1] * b + self.d[1] * (THICK * 0.5)
            zz = 7.0 + (i % 3) * 3.0
            if self.dirn == RIGHT:
                self.hit_pts.append((gx - 1.0, gy - zz))
            else:
                self.hit_pts.append((gx + (i % 2) * 3 - 1, gy - zz))
        g = self.geom(1.0)
        self.final_geom = g
        self.shards = self.make_shards(g)

    def wall_d(self, t):
        return D0 + (D1 - D0) * ease_out((t - T0) / T_TRAVEL)

    def wall_hl(self, t):
        return HL0 + (HL1 - HL0) * ease_out((t - T0) / T_TRAVEL)

    def geom(self, e):
        px, py = self.cpos
        dist = D0 + (D1 - D0) * e
        hl = HL0 + (HL1 - HL0) * e
        h = H0 + (H1 - H0) * e
        zb = ZB0 * (1 - e)
        cx, cy = px + self.d[0] * dist, py + self.d[1] * dist
        g = wall_geom(cx, cy, self.d, hl, h, zb)
        if self.style == 'C' and g['cov'].any():
            # sivri kristal uçları: ön yüzde üst kenar u'ya göre testere dişi
            u, v, top = g['u'], g['v'], g['top']
            tri = np.abs(((u + 1.0) * 3.5) % 1.0 - 0.5) * 2.0
            prof = 0.70 + 0.30 * tri
            cut = g['cov'] & ~top & (v > prof)
            if self.dirn != RIGHT:
                cut |= top
            cov = g['cov'] & ~cut
            pad = np.pad(cov, 1)
            inner = pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1]
            g['cov'], g['outline'], g['top'] = cov, cov & ~inner, g['top'] & cov
        return g

    def make_shards(self, g):
        rng = random.Random(77 + self.dirn * 5 + ord(self.style))
        cov = g['cov']
        ys, xs = np.nonzero(cov)
        if self.style == 'B':
            ids = HEX[0]
        elif self.style == 'C':
            ids = CRYS
        else:
            seeds = [(float(x), float(y)) for (x, y) in self.hit_pts]
            for _ in range(14):
                j = rng.randrange(len(xs))
                seeds.append((xs[j] + rng.uniform(-1, 1), ys[j] + rng.uniform(-1, 1)))
            ids = voronoi_ids(seeds)
        shards = []
        wx, wy = g['c']
        hit_c = np.mean(np.array(self.hit_pts), axis=0)
        for sid in np.unique(ids[cov]):
            m = cov & (ids == sid)
            sy, sx = np.nonzero(m)
            if len(sx) < 2:
                continue
            cxs, cys = sx.mean(), sy.mean()
            side = -1.0 if rng.random() < 0.65 else 1.0  ## çoğu karaktere doğru (vuruşlar öbür yandan)
            if self.style == 'B':
                dist = math.hypot(cxs - hit_c[0], cys - hit_c[1])
                delay = dist * 0.006
                vx = (cxs - hit_c[0]) * 1.6 + self.d[0] * side * 20
                vy = (cys - hit_c[1]) * 1.2 - rng.uniform(10, 30) + self.d[1] * side * 20
            else:
                delay = 0.0
                vx = self.d[0] * side * rng.uniform(18, 46) + self.n[0] * rng.uniform(-22, 22) + (cxs - wx) * 0.4
                vy = self.d[1] * side * rng.uniform(18, 46) + self.n[1] * rng.uniform(-22, 22) - rng.uniform(25, 60)
            # yere iniş: parçanın altı, tabanın o noktadaki y'sine
            ground = (wy + self.n[1] * ((cxs - wx) * self.n[0] + (cys - wy) * self.n[1])) if self.dirn == RIGHT else wy
            fall = max(1.0, ground - sy.max() + rng.uniform(0, 4) + (3.0 if self.d[1] * side > 0 else 0.0))
            shards.append({'m': m, 'x0': sx.min(), 'y0': sy.min(), 'vx': vx, 'vy': vy, 'fall': fall, 'delay': delay})
        return shards

    def render(self, t, wall_alpha=1.0, expire=None):
        bx, by = self.bg_off
        img = BG.crop((bx, by, bx + TW, by + TH)).copy()
        cv = Canvas(img)
        px, py = self.cpos
        # --- duvar durumu
        broke = t >= T_BREAK
        e = ease_out((t - T0) / T_TRAVEL) if t >= T0 else None
        g = None
        if e is not None and not broke:
            g = self.geom(e) if e < 1.0 else self.final_geom
        hits_done = sum(1 for th in HITS if t >= th)
        flash = 0.0
        for th in HITS[:-1]:
            if 0 <= t - th < 0.1:
                flash = 1.0
        if e is not None and e < 1.0 and t - T0 < 0.08:
            flash = 0.8
        if g is not None and e > 0.55:
            ground_glow(cv, g, ((e - 0.55) / 0.45) * wall_alpha)
        # --- karakter
        ground_shadow(cv, px, py)
        if T_CAST <= t < T_CAST + 0.55:
            fr = anim_frame('push', self.dirn, 0)
        else:
            fr = anim_frame('idle', self.dirn, int(t / 0.25))
        cv.sprite(fr, px - 24, py - FEET)
        # --- yaratıklar (duvardan önce mi sonra mı: sağa bakarken duvar yanlarında, aşağı bakarken önlerinde)
        crs_draw = []
        for c in self.crs:
            a = c['a']
            fl = False
            sq = 0.0
            hb = c['hit_by_wall']
            if hb is not None and t >= hb:
                k = ease_out((t - hb) / 0.22)
                back_to = D1 + 22.0
                a = a + (back_to - a) * k
                fl = t - hb < 0.09
                sq = 0.5 if t - hb < 0.15 else 0.0
                if t - hb > 0.3:
                    a = max(self.contact, back_to - (t - hb - 0.3) * 20.0)
            elif hb is None:
                a = max(self.contact, c['a'] - t * 20.0)
            if broke:
                a = a - (t - T_BREAK) * 22.0
            for th in c['hits']:
                if 0 <= t - th < 0.18 and t < T_BREAK + 0.01:
                    a -= 3.0 * math.sin((t - th) / 0.18 * math.pi)
                    if t - th < 0.06:
                        sq = 0.35
            cx = px + self.d[0] * a + self.n[0] * c['b']
            cy = py + self.d[1] * a + self.n[1] * c['b']
            crs_draw.append((cy, cx, fl, sq))
        if g is not None and expire is not None:
            ## süre doldu: duvar yukarıdan aşağı ışığa çözülür (renk soluklaşmaz - soluk pembe çimende griye döner)
            keep = g['cov'] & ~g['top'] & (g['v'] <= 1.0 - expire)
            pad = np.pad(keep, 1)
            inner = pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1]
            g = dict(g, cov=keep, outline=keep & ~inner, top=np.zeros_like(keep))
        if g is not None:
            render_wall(cv, g, self.style, t, hits_done, self.hit_pts, flash, wall_alpha)
            if expire is not None:
                self.expire_motes(cv, g, expire)
        for cy, cx, fl, sq in sorted(crs_draw):
            ground_shadow(cv, cx, cy, 8, 2.5, 0.3)
            cv.sprite(creature_img(fl, sq), cx - 11, cy - 16)
        # vuruş noktasında yıldız
        for i, th in enumerate(HITS):
            if 0 <= t - th < 0.12:
                hx, hy = self.hit_pts[i]
                sparkle(cv, hx, hy, 3 if t - th < 0.06 else 2)
        # kırılma
        if broke:
            self.render_shards(cv, t - T_BREAK)
        return img

    def render_shards(self, cv, dt):
        if dt < 0.06:
            cv.over(PINK['white'], np.where(dilate(self.final_geom['cov'], 1), 0.75, 0.0))
            return
        for s in self.shards:
            tt = dt - 0.06 - s['delay']
            if tt < 0:
                # henüz patlamadı (B: zincirleme) - yerinde parlak dursun
                pad = np.pad(s['m'], 1)
                inner_m = pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1]
                cv.tint(s['m'] & inner_m, 0.7, 0.3)
                cv.over(PINK['white'], np.where(s['m'] & ~inner_m, 0.9, 0.0))
                continue
            if tt > SHARD_LIFE:
                continue
            g = 300.0
            dx = s['vx'] * tt * 0.8
            dy_free = s['vy'] * tt + 0.5 * g * tt * tt
            dy = min(dy_free, s['fall'])
            if self.style == 'B':
                a = 0.9 if tt < 0.12 else (0.6 if tt < 0.22 else (0.3 if tt < 0.3 else 0.0))
                if tt > 0.3:
                    continue
            else:
                a = 0.9 if tt < SHARD_LIFE * 0.55 else (0.6 if tt < SHARD_LIFE * 0.8 else 0.3)
            sh = np.zeros((TH, TW), bool)
            ys, xs = np.nonzero(s['m'])
            nx, ny = (xs + int(round(dx))), (ys + int(round(dy)))
            ok = (nx >= 0) & (nx < TW) & (ny >= 0) & (ny < TH)
            sh[ny[ok], nx[ok]] = True
            pad = np.pad(sh, 1)
            inner = pad[1:-1, 2:] & pad[1:-1, :-2] & pad[2:, 1:-1] & pad[:-2, 1:-1]
            cv.tint(sh & inner, 0.85 * a, 0.15 if self.style != 'C' else 0.0)
            cv.over(PINK['white'] if self.style != 'C' else PINK['rose'], np.where(sh & ~inner, 0.95 * a, 0.0))
        # birkaç parıltı
        if dt < 0.4:
            rng = random.Random(5)
            ys, xs = np.nonzero(self.final_geom['outline'])
            for k in range(4):
                j = rng.randrange(len(xs))
                r = int(round(math.sin(min(1.0, dt / 0.4) * math.pi) * 3))
                if r > 0:
                    sparkle(cv, xs[j] + (rng.uniform(-6, 6)), ys[j] - dt * 20, r)

    def expire_motes(self, cv, g, k):
        rng = random.Random(11)
        ys, xs = np.nonzero(g['outline'])
        if not len(xs):
            return
        top_y = ys.min()
        sel = ys <= top_y + 1
        ys, xs = ys[sel], xs[sel]
        for i in range(6):
            j = rng.randrange(len(xs))
            r = int(round(math.sin(min(1.0, k) * math.pi) * 2.0))
            if r > 0:
                sparkle(cv, xs[j], ys[j] - k * 14 - rng.uniform(0, 4), r, a=0.9)


HEX = hex_ids()
_rng = random.Random(3)
CRYS = voronoi_ids([(x + _rng.uniform(-3, 3), y + _rng.uniform(-3, 3)) for x in range(0, TW, 9) for y in range(0, TH, 8)])

STYLES = [('A', 'A Pembe Cam'), ('B', 'B Petek Kalkan'), ('C', 'C Kristal')]
DIRS = [(RIGHT, 'sağa bakarken'), (DOWN, 'aşağı bakarken')]


def label(im, text, x, y, sz=16, col=(255, 240, 220)):
    d = ImageDraw.Draw(im)
    f = font(sz)
    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1)):
        d.text((x + ox, y + oy), text, font=f, fill=(20, 14, 10))
    d.text((x, y), text, font=f, fill=col)


def main():
    os.makedirs(OUT, exist_ok=True)
    scenes = {(dn, st): Scene(dn, st) for dn, _ in DIRS for st, _ in STYLES}
    SC = 2
    HEAD = 28
    frames = []
    nfr = int(LOOP / DT)
    for fi in range(nfr):
        t = fi * DT
        W = len(STYLES) * TW * SC + (len(STYLES) - 1) * 6
        H = HEAD + len(DIRS) * (TH * SC + 6)
        out = Image.new('RGB', (W, H), (24, 20, 26))
        for ci, (st, sname) in enumerate(STYLES):
            label(out, sname, ci * (TW * SC + 6) + 8, 4, 32)
            for ri, (dn, dname) in enumerate(DIRS):
                im = scenes[(dn, st)].render(t).convert('RGB').resize((TW * SC, TH * SC), Image.NEAREST)
                x0, y0 = ci * (TW * SC + 6), HEAD + ri * (TH * SC + 6)
                out.paste(im, (x0, y0))
                if ci == 0:
                    label(out, dname, x0 + 6, y0 + 4, 16)
        frames.append(out)
        if fi % 10 == 0:
            print('kare', fi, '/', nfr)
    frames[0].save(os.path.join(OUT, 'q_karsilastirma.webp'), save_all=True, append_images=frames[1:],
                   duration=int(DT * 1000), loop=0, lossless=True)
    # özet: anlar x3 (aşağı bakarken), + süre doldu
    moments = [(0.50, 'çıkış'), (0.95, 'oturdu'), (2.45, '4 vuruş'), (3.20, 'kırılma'), (None, 'süre doldu')]
    SC2 = 3
    cw, chh = 140, 110
    W = len(moments) * cw * SC2 + (len(moments) - 1) * 6
    H = 30 + len(STYLES) * (chh * SC2 + 6)
    summ = Image.new('RGB', (W, H), (24, 20, 26))
    for ri, (st, sname) in enumerate(STYLES):
        sc = scenes[(DOWN, st)]
        for mi, (tm, mname) in enumerate(moments):
            if tm is None:
                im = sc.render(1.0, expire=0.55)
            else:
                im = sc.render(tm)
            im = im.crop((40, 0, 40 + cw, chh)).convert('RGB').resize((cw * SC2, chh * SC2), Image.NEAREST)
            x0, y0 = mi * (cw * SC2 + 6), 30 + ri * (chh * SC2 + 6)
            summ.paste(im, (x0, y0))
            if ri == 0:
                label(summ, mname, x0 + 8, 2, 32)
            if mi == 0:
                label(summ, sname, x0 + 6, y0 + 4, 32)
    summ.save(os.path.join(OUT, 'q_ozet.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
