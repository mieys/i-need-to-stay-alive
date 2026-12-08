"""Yeni karakter PASİF: Pembe Zırh - görsel prototip (2026-12-05, madde 975).

Kullanıcı tarifi: 45 sn'de bir vücut pembe SAYDAM zırhla kaplanır; baş / gövde / iki kol / bacaklar AYRI zırh parçası gibi.
Zırh = saldırı gücü x %200 soğurma; zırha gelen hasar %60 az (75'lik vuruş zırhtan 30 düşer). Kalkan çubuğunun İÇİNDE mavi
kalkanın SONUNA eklenen pembe dilim (kalkan doluyken de eklenir: çubuk LoL gibi toplamı sığdırmak için ölçeklenir); kalkan olsun
olmasın hasar ÖNCE zırhtan düşer. Burada yalnız görünüş: üç zırh stili (A Cam Zırh, B Kristal Plaka, C Işık Kabuğu), üst sıra
gündüz parıltısı (FxPixelGlow), alt sıra gece ışığı (gunduz_gece.py); her panelde oyundaki baş üstü can/kalkan çubuğu
(overhead_bar.gd taklidi, 1 yerel birim = 0,5 dünya px), altta oyuncu panelindeki kalkan çubuğu (hud_pixel_bar.gd "Pirinç Kapaklı").

Parça haritası (part_map): satırlar karenin üstünden (yt): baş yt <= 13, gövde+kollar 14..23, bacak (etek + bacak) 24+;
önden/arkadan gövde bandında merkezden |dx| > 4 = kol; yandan yakın kol = merkezde 4 px şerit. Zırh 1 px dışarı taşar (kabuk),
parçalar arası 1 px derz (ayrı parça okunsun). Oyunda aynı kural shader'da kare-içi koordinatla yapılabilir (karar sonra).
Çıktı: out/zirh_karsilastirma.webp + out/zirh_ozet.png
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'yeni_karakter_q'))
sys.path.insert(0, os.path.join(HERE, '..'))
import q_duvar_proto as Q  # noqa: E402
import gunduz_gece as GG  # noqa: E402

OUT = os.path.join(HERE, 'out')
os.makedirs(OUT, exist_ok=True)
PIX_FONT = os.path.join(Q.PROJECT, 'assets', 'fonts', 'PixeloidSans-Bold.ttf')

DT, LOOP = 0.05, 7.0
PW, PH = 72, 76            ## panel (dünya px)
FEET = (36, 66)            ## karakterin ayak noktası panelde
S = 4                      ## büyütme
WALK0 = {Q.DOWN: 16, Q.UP: 22, Q.LEFT: 28, Q.RIGHT: 34}   ## 6'şar kare
DIRV = {Q.DOWN: (0, 1), Q.UP: (0, -1), Q.LEFT: (-1, 0), Q.RIGHT: (1, 0)}
WALK_SPEED = 82.0
SEGS = [(0.0, 1.2, Q.DOWN, False), (1.2, 2.0, Q.DOWN, True), (2.0, 3.2, Q.RIGHT, True),
        (3.2, 4.4, Q.UP, False), (4.4, LOOP, Q.DOWN, False)]
BG_BASE = (140, 320)   ## yürüyüş boyunca başka karakter girmeyen çimen

## zaman çizelgesi + sayılar (yalnız gösterim için örnek değerler)
T_FORM = 0.50
PIECE_T = {5: 0.0, 2: 0.10, 3: 0.18, 4: 0.26, 1: 0.36}   ## bacak -> gövde -> kollar -> baş
T_REVEAL = 0.14
HITS = [2.4, 3.0, 3.6, 4.2]
T_BREAK = HITS[-1]
T_SHIELD_HIT = 5.2
ATK = 60.0
ARMOR_MAX = ATK * 2.0
HIT_RAW = 75.0
ARMOR_TAKEN = 0.4
SHIELD_MAX = 100.0
HP_MAX = 200.0
TRAIL_HOLD, TRAIL_MELT = 0.5, 0.3

RA = np.array(Q.GLASS_RAMP, np.float32)
PK = {k: np.array(v, np.float32) for k, v in Q.PINK.items()}
WHITE = np.array((255, 250, 253), np.float32)

STYLES = [('A', 'A Cam Zırh'), ('B', 'B Kristal Plaka'), ('C', 'C Işık Kabuğu')]
NB4 = ((0, -1), (0, 1), (-1, 0), (1, 0))

## HudTheme renkleri
OUTLINE = (32, 21, 13)
DEEP = (20, 14, 9)
INSET = (39, 26, 17)
PLATE_ON = (62, 43, 28)
HP_GREEN = (63, 154, 60)
SHIELD_BAR = (61, 150, 232)
ARMOR_BAR = (232, 104, 182)    ## öneri: HudTheme'e yeni rol ARMOR_BAR (GLASS_RAMP[1])
DOCK_INSET = (28, 18, 11)
TEXT = (243, 230, 204)
DIM = (196, 176, 144)
BRASS, BRASS_DK, BRASS_HI = (192, 128, 58), (106, 68, 22), (240, 192, 112)


def lighten(c, a):
    return tuple(int(round(v + (255 - v) * a)) for v in c[:3])


def darken(c, a):
    return tuple(int(round(v * (1 - a))) for v in c[:3])


def mix(c0, c1, k):
    return tuple(int(round(a + (b - a) * k)) for a, b in zip(c0[:3], c1[:3]))


## ---------------------------------------------------------------- zaman / durum

def pose(t):
    for t0, t1, d, w in SEGS:
        if t0 <= t < t1:
            return d, w, t - t0
    return Q.DOWN, False, 0.0


def sprite_frame(t):
    d, w, lt = pose(t)
    if w:
        return Q.frame(WALK0[d] + int(lt / 0.1) % 6), d
    return Q.frame(d * 4 + int(t / 0.2) % 4), d


def cam_offset(t):
    ox = oy = 0.0
    for t0, t1, d, w in SEGS:
        if not w:
            continue
        dt = min(max(t - t0, 0.0), t1 - t0)
        ox += DIRV[d][0] * WALK_SPEED * dt
        oy += DIRV[d][1] * WALK_SPEED * dt
    return ox, oy


def armor_at(t):
    if t < T_FORM:
        return 0.0
    v = ARMOR_MAX * min(1.0, (t - T_FORM) / 0.5)
    for h in HITS:
        if t >= h:
            v = max(0.0, v - HIT_RAW * ARMOR_TAKEN)
    return v


def shield_at(t):
    return SHIELD_MAX - HIT_RAW if t >= T_SHIELD_HIT else SHIELD_MAX


def trail_total(t):
    """LoL hasar parçası: son vuruştan önceki toplam (kalkan + zırh) TRAIL_HOLD bekler, sonra erir."""
    cur = shield_at(t) + armor_at(t)
    for h in sorted(HITS + [T_SHIELD_HIT], reverse=True):
        if t >= h:
            prev = shield_at(h - 1e-4) + armor_at(h - 1e-4)
            dt = t - h
            if dt < TRAIL_HOLD:
                return prev
            if dt < TRAIL_HOLD + TRAIL_MELT:
                return prev + (cur - prev) * (dt - TRAIL_HOLD) / TRAIL_MELT
            return cur
    return cur


def state(t):
    rev = {}
    if T_FORM <= t < T_BREAK:
        for p, o in PIECE_T.items():
            rev[p] = float(np.clip((t - T_FORM - o) / T_REVEAL, 0.0, 1.0))
    flash = 0.0
    for h in HITS[:-1]:
        if 0 <= t - h < 0.15:
            flash = max(flash, 1.0 - (t - h) / 0.15)
    ratio = armor_at(t) / ARMOR_MAX
    crack = 0 if ratio > 0.5 else (1 if ratio > 0.25 else 2)
    ph = (t - T_FORM - 0.6) % 1.6
    shine = (18 + ph / 0.7 * 64) if (t > T_FORM + 0.6 and ph < 0.7) else None
    return {'reveal': rev, 'flash': flash, 'crack': crack, 'shine': shine}


def jitter(t):
    for h in HITS + [T_SHIELD_HIT]:
        if 0 <= t - h < 0.08:
            return -1 if pose(t)[0] != Q.LEFT else 1
    return 0


## ---------------------------------------------------------------- parça haritası + zırh

def part_map(a8, dirn):
    al = a8[:, :, 3] > 128
    ys, xs = np.nonzero(al)
    top = ys.min()
    Y, X = np.mgrid[0:48, 0:48]
    yt = Y - top
    L = np.zeros((48, 48), np.int8)
    band = al & (yt > 13) & (yt < 24)
    cx = X[band].mean() + 0.5
    L[al & (yt <= 13)] = 1
    L[al & (yt >= 24)] = 5
    L[band] = 2
    dx = X + 0.5 - cx
    if dirn in (Q.DOWN, Q.UP):
        L[band & (dx < -4)] = 3
        L[band & (dx > 4)] = 4
    else:
        s = 1.0 if dirn == Q.RIGHT else -1.0
        L[band & (yt >= 15) & (dx * s >= -1.5) & (dx * s < 2.5)] = 3
    return L, al


def labels(L):
    lab = L.copy()
    for dx, dy in NB4:
        n = GG._shift(L, dx, dy)
        m = (lab == 0) & (n > 0)
        lab[m] = n[m]
    seam = np.zeros(L.shape, bool)
    for dx, dy in NB4:
        n = GG._shift(lab, dx, dy)
        seam |= (lab > 0) & (n > 0) & (n < lab)
    return lab, seam


def line_px(x0, y0, x1, y1):
    pts = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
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


CRACKS = {1: [[(0.78, 0.05), (0.62, 0.3), (0.7, 0.45)]],
          2: [[(0.35, 0.0), (0.52, 0.4), (0.38, 0.7), (0.55, 1.0)]],
          3: [[(0.5, 0.0), (0.2, 0.5), (0.6, 0.95)]],
          4: [[(0.5, 0.0), (0.8, 0.5), (0.4, 0.95)]],
          5: [[(0.25, 0.0), (0.42, 0.5), (0.28, 1.0)], [(0.8, 0.15), (0.64, 0.7)]]}
STAGE_PIECES = {1: (1, 2), 2: (3, 4, 5)}


def armored_sprite(style, fr, dirn, t, st):
    """Zırhlı kare (RGBA) + görünür zırh maskesi + etiket haritası."""
    a8 = np.asarray(fr)
    a = a8.astype(np.float32)
    L, al = part_map(a8, dirn)
    lab, seam = labels(L)
    H, W = lab.shape
    Y, X = np.mgrid[0:H, 0:W]
    vis = np.zeros((H, W), bool)
    lead = np.zeros((H, W), bool)
    for p in range(1, 6):
        k = st['reveal'].get(p, 0.0)
        m = lab == p
        if k <= 0 or not m.any():
            continue
        if k >= 1:
            vis |= m
            continue
        y0, y1 = Y[m].min(), Y[m].max()
        cut = y1 + 1 - k * (y1 - y0 + 1)
        mv = m & (Y >= cut)
        vis |= mv
        lead |= mv & (Y < math.floor(cut) + 1)
    if not vis.any():
        return fr, vis, lab
    rgb = a[:, :, :3]
    out = a.copy()
    lum = (rgb @ np.array([0.299, 0.587, 0.114], np.float32)) / 255.0
    idx = np.digitize(lum, [0.30, 0.48, 0.70])
    inside = vis & al
    ring = vis & ~al
    skin = (a[:, :, 0] > 190) & (a[:, :, 1] > 140) & (a[:, :, 2] > 110)
    eye = (a[:, :, 1] > a[:, :, 0]) & (a[:, :, 1] > a[:, :, 2])
    face = (lab == 1) & al & (skin | eye)
    eyes = (lab == 1) & al & eye
    up, lf = GG._shift(lab, 0, -1), GG._shift(lab, -1, 0)
    tl = vis & ((up != lab) | (lf != lab))
    sm = seam & vis
    if style == 'A':          ## pembe cam: gövde camın ardından seçilir, dış kabuk açık pembe, sol-üst kenar parlak
        G = RA[np.where(tl, np.minimum(idx + 1, 3), idx)]
        k = np.full((H, W), 0.62, np.float32)
        k[face] = 0.30
        k[eyes] = 0.12
        col = rgb + (G - rgb) * k[:, :, None]
        out[inside, :3] = col[inside]
        out[ring, :3] = np.where(tl[ring][:, None], PK['pale'], PK['lite'])
        out[ring, 3] = 225
        out[sm, :3] = out[sm, :3] + (PK['rose'] - out[sm, :3]) * 0.9
    elif style == 'B':        ## kristal plaka: iki yüzlü (facet) daha dolu plaka, koyu pembe kenar, derz gül
        F = np.zeros((H, W, 3), np.float32)
        for p in range(1, 6):
            m = (lab == p) & vis
            if not m.any():
                continue
            cxp, cyp = X[m].mean(), Y[m].mean()
            light = ((X - cxp) + (Y - cyp) * 0.8) < 0
            Fp = np.where(light[:, :, None], RA[2], RA[1])
            Fp = np.where(((lum < 0.30) & ~light)[:, :, None], RA[0], Fp)
            F[m] = Fp[m]
        k = np.full((H, W), 0.82, np.float32)
        k[face] = 0.35
        k[eyes] = 0.10
        col = rgb + (F - rgb) * k[:, :, None]
        out[inside, :3] = col[inside]
        out[ring, :3] = PK['deep']
        out[ring, 3] = 255
        out[sm, :3] = PK['rose']
        for p in range(1, 6):   ## sol-üst parlama beneği
            m = (lab == p) & inside & ~seam & ~face
            if m.sum() < 4:
                continue
            ys, xs = np.nonzero(m)
            i = np.argmin(xs + ys)
            for ox in (0, 1):
                if 0 <= xs[i] + ox < W and m[ys[i], xs[i] + ox]:
                    out[ys[i], xs[i] + ox, :3] = PK['pale']
    else:                     ## ışık kabuğu: içi çok hafif pembe, parçanın dış hattı nefes alan açık pembe çizgi
        k = np.full((H, W), 0.22, np.float32)
        k[face] = 0.08
        k[eyes] = 0.0
        col = rgb + (PK['mid'] - rgb) * k[:, :, None]
        out[inside, :3] = col[inside]
        pulse = 0.5 + 0.5 * math.sin(2 * math.pi * t / 1.2)
        out[ring, :3] = PK['lite'] + (PK['pale'] - PK['lite']) * pulse
        out[ring, 3] = 240
        out[sm, :3] = out[sm, :3] + (PK['deep'] - out[sm, :3]) * 0.85
        out[sm & ring, 3] = 220
    notch = sm & ring          ## kabuk hattında derz = boşluk (çentik): parçalar tek kapsül değil, ayrı plaka okunur
    out[notch] = a[notch]
    if st['shine'] is not None:
        sh = vis & (np.abs((X + Y) - st['shine']) < 1.5)
        out[sh, :3] = out[sh, :3] + (PK['pale'] - out[sh, :3]) * 0.55
    for s in (1, 2):
        if st['crack'] < s:
            continue
        for p in STAGE_PIECES[s]:
            m = (lab == p) & vis
            if not m.any():
                continue
            ys, xs = np.nonzero(m)
            x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
            for poly in CRACKS[p]:
                pts = [(int(round(x0 + u * (x1 - x0))), int(round(y0 + v * (y1 - y0)))) for u, v in poly]
                for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                    for x, y in line_px(ax, ay, bx, by):
                        if m[y, x] and not eyes[y, x]:
                            out[y, x, :3] = WHITE if style != 'C' else PK['pale']
    out[lead, :3] = WHITE
    if st['flash'] > 0:
        out[vis, :3] = out[vis, :3] + (255 - out[vis, :3]) * 0.6 * st['flash']
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), 'RGBA'), vis, lab


## ---------------------------------------------------------------- kırılma parçaları

_SHARDS = {}


def shards_for(style):
    if style in _SHARDS:
        return _SHARDS[style]
    tb = T_BREAK - 1e-3
    fr, dirn = sprite_frame(tb)
    st = state(tb)
    st['flash'] = 0.0
    img, vis, lab = armored_sprite(style, fr, dirn, tb, st)
    arr = np.asarray(img).astype(np.float32)
    ## kıymık rengi SAF pembe (gövdenin saç/ten rengi kıymıkta kalırsa karakter ikiye bölünmüş görünüyordu)
    lum = (arr[:, :, :3] @ np.array([0.299, 0.587, 0.114], np.float32)) / 255.0
    pink = RA[np.minimum(np.digitize(lum, [0.30, 0.48, 0.70]) + 1, 3)]
    rng = random.Random({'A': 1, 'B': 2, 'C': 3}[style])
    groups = {}
    for y, x in zip(*np.nonzero(vis)):   ## parça başına 4x4 hücre = büyük, az kıymık (2x2 toz gibi kumlanıyordu)
        groups.setdefault((int(lab[y, x]), x // 4, y // 4), []).append((x, y, tuple(int(v) for v in pink[y, x])))
    ox0, oy0 = FEET[0] - 24, FEET[1] - 40
    out = []
    for (_, gx, gy), pix in groups.items():
        if len(pix) < 3:
            continue
        cx, cy = gx * 4 + 2, gy * 4 + 2
        d = np.array([cx - 24.0, cy - 26.0])
        n = d / (np.linalg.norm(d) + 1e-3)
        sp = rng.uniform(22, 46)
        v = (n[0] * sp + rng.uniform(-5, 5), n[1] * sp * 0.6 - rng.uniform(12, 28))
        out.append({'pix': [(x + ox0, y + oy0, c) for x, y, c in pix], 'v': v, 'life': rng.uniform(0.3, 0.5)})
    _SHARDS[style] = out
    return out


def draw_shards(arr, style, t):
    dt = t - T_BREAK
    if dt < 0 or dt > 0.62:
        return
    for sh in shards_for(style):
        if dt > sh['life']:
            continue
        a = 1.0 if dt < sh['life'] * 0.65 else 1.0 - (dt - sh['life'] * 0.65) / (sh['life'] * 0.35)
        ox = sh['v'][0] * dt
        oy = sh['v'][1] * dt + 0.5 * 150 * dt * dt
        for x, y, c in sh['pix']:
            px, py = int(round(x + ox)), int(round(y + oy))
            if 0 <= px < PW and 0 <= py < PH:
                arr[py, px] = arr[py, px] + (np.array(c, np.float32) - arr[py, px]) * a
    if dt < 0.25:   ## kırılma halkası
        r = 4 + 12 * dt / 0.25
        yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32) + 0.5
        d = np.hypot(xx - FEET[0], (yy - (FEET[1] - 16)) / 0.85)
        m = np.abs(d - r) < 0.55
        arr[m] = arr[m] + (PK['lite'] - arr[m]) * 0.9 * (1 - dt / 0.25)


def draw_sparkles(arr, lab_vis_world, t):
    """Parça yerine oturunca kısa yıldız (0,2 sn): parçanın en üst pikselinin sağında."""
    for p, o in PIECE_T.items():
        te = T_FORM + o + T_REVEAL
        dt = t - te
        if not (0 <= dt < 0.2) or p not in lab_vis_world:
            continue
        x, y = lab_vis_world[p]
        r = 2 if dt < 0.1 else 1
        for i in range(-r, r + 1):
            for px, py in ((x + i, y), (x, y + i)):
                if 0 <= px < PW and 0 <= py < PH:
                    arr[py, px] = PK['pale'] if i else WHITE


## ---------------------------------------------------------------- sahne

def background(t):
    ox, oy = cam_offset(t)
    x, y = int(round(BG_BASE[0] + ox)), int(round(BG_BASE[1] + oy))
    return np.asarray(Q.BG.crop((x, y, x + PW, y + PH)).convert('RGB')).astype(np.float32)


def scene(style, t, armor=True):
    arr = background(t)
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32) + 0.5
    sh = ((xx - FEET[0]) / 8.0) ** 2 + ((yy - FEET[1]) / 3.0) ** 2 <= 1.0
    arr[sh] *= 0.65
    fr, dirn = sprite_frame(t)
    st = state(t)
    tops = {}
    if armor and st['reveal']:
        fr, vis, lab = armored_sprite(style, fr, dirn, t, st)
        for p in PIECE_T:
            m = (lab == p) & vis
            if m.any():
                ys, xs = np.nonzero(m)
                i = np.argmin(ys * 100 - xs)
                tops[p] = (int(xs[i]) + FEET[0] - 24 + 1, int(ys[i]) + FEET[1] - 40)
    img = Image.fromarray(np.clip(arr + 0.5, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    img.alpha_composite(fr, (FEET[0] - 24 + jitter(t), FEET[1] - 40))
    arr = np.asarray(img.convert('RGB')).astype(np.float32)
    if armor:
        draw_sparkles(arr, tops, t)
        draw_shards(arr, style, t)
    return Image.fromarray(np.clip(arr + 0.5, 0, 255).astype(np.uint8), 'RGB'), st


def lights(t, st):
    out = [GG.player_light(FEET[0], FEET[1] - 14)]
    if st['reveal']:
        v = sum(st['reveal'].values()) / 5.0
        ## e 0,85 + tavan 0,5 (Q duvarı gibi): 0,4 tavanında gece zırhı mora kayıyordu
        out.append(GG.fx_light('p', (FEET[0], FEET[1] - 16), (1.0, 0.62, 0.88), 40.0, 0.85 * v * (1 + 0.4 * st['flash']), cap=0.5))
    if 0 <= t - T_BREAK < 0.5:
        out.append(GG.fx_light('p', (FEET[0], FEET[1] - 16), (1.0, 0.6, 0.86), 60.0, 0.9 * (1 - (t - T_BREAK) / 0.5)))
    return out


## ---------------------------------------------------------------- çubuklar

def overhead_bar(img, cx, top, t):
    """overhead_bar.gd _draw_carved_bar taklidi; u = ekran px / yerel birim (S x 0,5). Kalkan şeridi: mavi + SONUNA pembe zırh."""
    u = S // 2
    ov = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)

    def P(x, y, w, h, col):
        if w > 0 and h > 0:
            d.rectangle((cx + x * u, top + y * u, cx + (x + w) * u - 1, top + (y + h) * u - 1), fill=col)

    def carved(x0, y0, w, h, fills, cuts_in):
        P(x0 - 1, y0 + h + 2, w + 2, 1, (0, 0, 0, 90))
        P(x0 - 1, y0 - 2, w + 2, h + 4, OUTLINE)
        P(x0 - 2, y0 - 1, w + 4, h + 2, OUTLINE)
        P(x0, y0, w, h, DEEP)
        cuts = [0] + cuts_in + [w]
        fw = sum(b - a for a, b, _ in fills)
        for i in range(len(cuts) - 1):
            a, b = cuts[i] + (1 if i > 0 else 0), cuts[i + 1]
            if b - a <= 0:
                continue
            P(x0 + a, y0, b - a, h, INSET)
            P(x0 + a, y0, b - a, 1, DEEP)
            P(x0 + a, y0 + h - 1, b - a, 1, PLATE_ON)
            for fa, fb, col in fills:
                s, e = max(a, fa), min(b, fb)
                if e <= s:
                    continue
                P(x0 + s, y0, e - s, h, col)
                P(x0 + s, y0, e - s, 1, lighten(col, 0.35))
                P(x0 + s, y0 + h - 1, e - s, 1, darken(col, 0.35))
                if s == a and b - a >= 4:
                    P(x0 + s, y0 + 1, 1, h - 2, lighten(col, 0.35))
            if a < fw < b and fw - a >= 2:
                last = [c for fa, fb, c in fills if fb == fw][0]
                P(x0 + fw - 1, y0 + 1, 1, h - 2, lighten(last, 0.5))
        for c in cuts_in:
            P(x0 + c, y0, 1, h, darken(HP_GREEN, 0.4))

    W_, H_, GAP = 44, 7, 2
    x0 = -22
    carved(x0, 0, W_, H_, [(0, W_, HP_GREEN)], [9, 18, 27, 36])
    sh, ar = shield_at(t), armor_at(t)
    span = max(SHIELD_MAX, sh + ar)
    fb = int(round(W_ * sh / span))
    fp = max(1, int(round(W_ * ar / span))) if ar > 0 else 0
    fp = min(fp, W_ - fb)
    fills = [(0, fb, SHIELD_BAR)] + ([(fb, fb + fp, ARMOR_BAR)] if fp else [])
    carved(x0, H_ + GAP, W_, 5, fills, [])
    img.alpha_composite(ov)


def dock_bar(img, x, y, w, h, t):
    """hud_pixel_bar.gd _draw_round_bar ("Pirinç Kapaklı") taklidi: mavi kalkan, SONUNA pembe zırh, LoL hasar parçası."""
    d = ImageDraw.Draw(img)
    p = 2

    def R(x0, y0, ww, hh, col):
        if ww > 0 and hh > 0:
            d.rectangle((x0, y0, x0 + ww - 1, y0 + hh - 1), fill=col)

    cap_w = 4 * p
    chx, chy, chw, chh = x + cap_w - p, y + p, w - 2 * cap_w + 2 * p, h - 2 * p
    R(chx, chy, chw, chh, OUTLINE)
    ix, iy, iw, ih = chx + p, chy + p, chw - 2 * p, chh - 2 * p
    R(ix, iy, iw, ih, DOCK_INSET)
    band = (ih // 3 // p) * p
    sh, ar = shield_at(t), armor_at(t)
    tr = trail_total(t)
    span = max(SHIELD_MAX, sh + ar, tr)
    q = lambda v: int(iw * v / span / p) * p
    fb, fe, te = q(sh), q(sh + ar), q(tr)
    if te > fe:
        base = ARMOR_BAR if (sh + ar) >= SHIELD_MAX - 1e-3 and t < T_SHIELD_HIT else SHIELD_BAR
        tc = mix(base, TEXT, 0.6)
        R(ix + fe, iy, te - fe, ih, tc)
        R(ix + fe, iy + ih - band, te - fe, band, darken(tc, 0.15))
    for a, b, col in ((0, fb, SHIELD_BAR), (fb, fe, ARMOR_BAR)):
        if b <= a:
            continue
        R(ix + a, iy, b - a, ih, col)
        R(ix + a, iy, b - a, band, lighten(col, 0.22))
        R(ix + a, iy + ih - band, b - a, band, darken(col, 0.25))
    if 0 < fe < iw:
        R(ix + fe - p, iy, p, ih, lighten(ARMOR_BAR if fe > fb else SHIELD_BAR, 0.35))
    for side in (0, 1):
        cx = x if side == 0 else x + w - cap_w
        R(cx + p, y, cap_w - 2 * p, h, BRASS_DK)
        R(cx, y + p, cap_w, h - 2 * p, BRASS_DK)
        R(cx + p, y + p, cap_w - 2 * p, h - 2 * p, BRASS)
        R(cx + p, y + p, cap_w - 2 * p, p, BRASS_HI)
        R(cx + p, y + h - 2 * p, cap_w - 2 * p, p, darken(BRASS, 0.3))
    ## değer yazısı: "100" + pembe "+120" + soluk "/100"
    f = ImageFont.truetype(PIX_FONT, 18)
    parts = [(f'{int(sh)}', TEXT)]
    if ar > 0:
        parts.append((f'+{int(round(ar))}', lighten(ARMOR_BAR, 0.45)))
    parts.append((f'/{int(SHIELD_MAX)}', DIM))
    tw = sum(d.textlength(s, font=f) for s, _ in parts)
    tx = x + (w - tw) / 2
    for s, c in parts:
        d.text((tx, y + 1), s, font=f, fill=c, stroke_width=2, stroke_fill=OUTLINE)
        tx += d.textlength(s, font=f)


def caption(t):
    if t < T_FORM:
        return 'kalkan 100/100 dolu'
    if t < 1.6:
        return '45 sn: zırh geldi = saldırı gücü 60 x %200 = 120 (kalkan doluyken de eklenir)'
    if t < HITS[0]:
        return 'zırh parçaları: baş / gövde / iki kol / bacaklar ayrı'
    if t < T_BREAK:
        return 'vuruş 75 -> zırh yalnız 30 kaybeder (%60 az); kalkan ve can yerinde'
    if t < T_SHIELD_HIT:
        return 'zırh kırıldı'
    if t < 6.2:
        return 'zırh yokken vuruş 75 -> kalkan 100 -> 25'
    return '45 sn sonra zırh yeniden gelir'


## ---------------------------------------------------------------- çıktı

def panel(style, t, night):
    full, st = scene(style, t, True)
    base, _ = scene(style, t, False)
    day = GG.day_glow(full, base, t)
    im = GG.night(day, lights(t, st)) if night else day
    big = im.resize((PW * S, PH * S), Image.NEAREST).convert('RGBA')
    overhead_bar(big, FEET[0] * S, (FEET[1] - 32) * S - 44, t)
    return big.convert('RGB')


def main():
    PWS, PHS = PW * S, PH * S
    HEAD, FOOT = 30, 78
    WW = 3 * PWS + 12
    HH = HEAD + 2 * PHS + 6 + FOOT
    frames = []
    n = int(LOOP / DT)
    for fi in range(n):
        t = fi * DT
        out = Image.new('RGB', (WW, HH), (24, 20, 26))
        for ci, (sid, name) in enumerate(STYLES):
            Q.label(out, name, ci * (PWS + 6) + 8, 2, 32)
            for ri, night in enumerate((False, True)):
                im = panel(sid, t, night)
                Q.label(im, 'gece' if night else 'gündüz', 6, 4, 16)
                out.paste(im, (ci * (PWS + 6), HEAD + ri * (PHS + 6)))
        fy = HEAD + 2 * PHS + 12
        out_rgba = out.convert('RGBA')
        dock_bar(out_rgba, 150, fy + 4, 300, 22, t)
        out = out_rgba.convert('RGB')
        Q.label(out, 'oyuncu paneli:', 8, fy + 4, 16)
        Q.label(out, caption(t), 8, fy + 34, 32)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', n)
    frames[0].save(os.path.join(OUT, 'zirh_karsilastirma.webp'), save_all=True, append_images=frames[1:],
                   duration=int(DT * 1000), loop=0, lossless=True)
    ## özet: 4 an x 3 stil (gündüz), karakter çevresi
    rows = [(0.95, 'yeni geldi'), (2.55, '1. vuruş'), (3.75, 'çatlak (%25)'), (4.30, 'kırılış')]
    cw, ch = 220, 236
    summ = Image.new('RGB', (3 * (cw + 6) - 6 + 110, 30 + len(rows) * (ch + 6) - 6), (24, 20, 26))
    for ci, (sid, name) in enumerate(STYLES):
        Q.label(summ, name, 110 + ci * (cw + 6) + 6, 2, 32)
    for ri, (t, nm) in enumerate(rows):
        Q.label(summ, nm, 6, 30 + ri * (ch + 6) + ch // 2 - 10, 16)
        for ci, (sid, _) in enumerate(STYLES):
            im = panel(sid, t, False)
            x0 = FEET[0] * S - cw // 2
            y0 = (FEET[1] - 32) * S - 70
            summ.paste(im.crop((x0, y0, x0 + cw, y0 + ch)), (110 + ci * (cw + 6), 30 + ri * (ch + 6)))
    summ.save(os.path.join(OUT, 'zirh_ozet.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
