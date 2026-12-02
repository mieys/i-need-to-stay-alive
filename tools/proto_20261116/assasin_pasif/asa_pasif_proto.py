"""Assasin pasifi "Bıçak Uzmanlığı" (yetenek sonrası 3 sn garantili kritik) - 4 yeni görsel prototipi (2026-11-16).

Kullanıcı: "assasin çocuğun pasifi aktifkenki efektin prototiplerini ... değiştiricem" -> "4 yeni prototip üretir misin".
Mevcut efekt (madde 183): tetiklenme halkası + kırmızı dış hat + yıldız parıltıları. Karşılaştırma için "Mevcut" da çizilir.
  A Kızıl Alev    : silüetin arkasından yükselen kırmızı alev dilleri (koşarken geride iz bırakır)
  B Kritik Mührü  : başın üstünde kırmızı kristal; içi 3 sn'de boşalır (süre okunur)
  C Gölge Yankısı : gövdenin iki yanında titreşen kırmızı gölge kopyaları (koşarken arkada iz)
  D Zemin Mührü   : ayak altında dönen kırmızı halka + bıçak uçları; halka 3 sn'de saat yönünde azalır
Kurallar: dither YOK (düz bantlar), 1 sanat px = karakter pikseli, gerçek oyun zemini (orman2 ekran görüntüsü, dünya birimi ~1:1).
Senaryo (4,4 sn döngü): bekle -> 0,5 sn'de yetenek (pasif açılır) -> 1,3-2,7 sn sağa koşu (kamera izler) -> 3,5 sn'de biter.
Çıktı: out/asa_pasif_karsilastirma.webp (x2 = oyun ölçeği) + out/asa_pasif_ozet.png (5 an, x3).
Kullanım (proje kökünden): python -I tools/proto_20261116/assasin_pasif/asa_pasif_proto.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, 'out')
CH = os.path.join(PROJECT, 'assets', 'characters', 'assasin', 'sheets')
FXD = os.path.join(PROJECT, 'assets', 'fx', 'assasin')
BG = Image.open(os.path.join(PROJECT, 'tools', 'proto_20261016', 'harita_renk', 'out', 'orman2_doygun_sonra.png')).convert('RGBA')
FONT = os.path.join(PROJECT, 'assets', 'fonts', 'm5x7.ttf')

SHEETS = {n: Image.open(os.path.join(CH, n + '.png')).convert('RGBA') for n in ('idle', 'run')}
## Eski pasif sayfaları madde 770'te silindi (C oyuna girdi) - varsa "Mevcut" sütunu çizilir, yoksa atlanır (git geçmişinden geri alınabilir).
_HAS_OLD = os.path.exists(os.path.join(FXD, 'passive_proc_sheet.png'))
PROC = Image.open(os.path.join(FXD, 'passive_proc_sheet.png')).convert('RGBA') if _HAS_OLD else None
GLINT = Image.open(os.path.join(FXD, 'passive_glint_sheet.png')).convert('RGBA') if _HAS_OLD else None

TW, TH = 112, 96          # karo (dünya px)
FX0, FY0 = 32, 30         # karakter karesinin karo içindeki sol üstü (oyuncu x = 56)
BGX0, BGY0 = 120, 334
DT, LOOP = 0.05, 4.4
T_ON, DUR = 0.5, 3.0
T_OFF = T_ON + DUR
BLINK = 0.6
RUN0, RUN1, SPEED = 1.3, 2.7, 85.0
BODY = (24, 21)           # kare içinde gövde merkezi (assasin_passive_fx.gd BODY_CENTER 0,-3)

OUTL = (58, 10, 16)
D1 = (112, 18, 28)
D2 = (170, 30, 36)
RED = (222, 59, 46)
ORA = (250, 116, 76)
PALE = (255, 196, 150)
CREAM = (255, 240, 214)


def clamp(v, a, b):
    return max(a, min(b, v))


def cam_x(t):
    return SPEED * clamp(t - RUN0, 0.0, RUN1 - RUN0)


def pose(t):
    if t < RUN0:
        return 'idle', 0, int(t * 4) % 4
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


def put(arr, mask, rgb, a=1.0):
    arr[mask] = (rgb[0], rgb[1], rgb[2], int(round(a * 255)))


def place(mask48, ox, oy):
    """48x48 maskeyi karo boyutunda (ox, oy) sol üstüne yerleştir."""
    m = np.zeros((TH, TW), bool)
    x0, y0 = max(0, ox), max(0, oy)
    x1, y1 = min(TW, ox + 48), min(TH, oy + 48)
    if x1 > x0 and y1 > y0:
        m[y0:y1, x0:x1] = mask48[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    return m


YY, XX = np.mgrid[0:TH, 0:TW]


def rnd(i, k=0):
    v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
    return v - math.floor(v)


# ---------------------------------------------------------------- Mevcut (madde 183, karşılaştırma)
def fx_current(t, back, front, ground):
    if not _HAS_OLD or not (T_ON <= t < T_OFF):
        return
    age, rem = t - T_ON, T_OFF - t
    im, sil = frame(t)
    if rem < BLINK and int(rem * 10 * 2) % 2 == 1:
        pass
    else:
        m = place(sil, FX0, FY0)
        edge = dil(m) & ~m
        band = -24 + ((t / 0.9) % 1.0) * 48
        row = YY - FY0 - 24
        put(front, edge, RED)
        put(front, edge & (np.abs(np.floor(row) - math.floor(band)) < 1.5), PALE)
    k = int(age * 24)
    if k < 8:
        fr = PROC.crop((k * 48, 0, k * 48 + 48, 38))
        front_im = Image.fromarray(front)
        front_im.alpha_composite(fr, (FX0 + BODY[0] - 24, FY0 + BODY[1] - 19))
        front[:] = np.array(front_im)
    # yıldız parıltıları ~0,3 sn'de bir, 5 kare 20 fps, gövdeye bağlı
    for g in range(12):
        gt = T_ON + 0.12 + g * 0.27
        ga = t - gt
        if 0 <= ga < 0.25:
            a = rnd(g, 1) * math.tau
            r = 0.5 + 0.5 * rnd(g, 2)
            gx = FX0 + BODY[0] + int(math.cos(a) * 10 * r) - 4
            gy = FY0 + BODY[1] + int(math.sin(a) * 17 * r) - 4
            fi = int(ga * 20)
            front_im = Image.fromarray(front)
            front_im.alpha_composite(GLINT.crop((fi * 9, 0, fi * 9 + 9, 9)), (gx, gy))
            front[:] = np.array(front_im)


# ---------------------------------------------------------------- A Kızıl Alev
_CONTOUR = {}


def contour_pts(t):
    key = pose(t)
    if key not in _CONTOUR:
        _, sil = frame(t)
        e = dil(sil) & ~sil
        ys, xs = np.nonzero(e)
        keep = ys <= 33
        _CONTOUR[key] = list(zip(xs[keep], ys[keep]))
    return _CONTOUR[key]


def _particles_A():
    ps = []
    # tetiklenme patlaması
    for i in range(16):
        a = i / 16 * math.tau + rnd(i, 3) * 0.3
        sp = 34 + 14 * rnd(i, 4)
        ps.append(dict(t0=T_ON, wx=BODY[0] - 24, wy=BODY[1], vx=math.cos(a) * sp, vy=math.sin(a) * sp * 0.7 - 10,
                       life=0.32 + 0.1 * rnd(i, 5), r0=3.4, heat=1.25))
    n = 0
    s = T_ON
    while s < T_OFF - 0.25:
        pts = contour_pts(s)
        j = int(rnd(n, 6) * len(pts)) % len(pts)
        px, py = pts[j]
        ps.append(dict(t0=s, wx=cam_x(s) + px - 24, wy=py, vx=(rnd(n, 7) - 0.5) * 5, vy=-(20 + 12 * rnd(n, 8)),
                       life=0.34 + 0.2 * rnd(n, 9), r0=1.7 + 1.1 * rnd(n, 10), heat=0.85 + 0.2 * rnd(n, 11), ph=rnd(n, 12)))
        n += 1
        s += 1.0 / 30.0
    return ps


PART_A = _particles_A()


def fx_flame(t, back, front, ground):
    H = np.zeros((TH, TW))
    cx = cam_x(t)
    for p in PART_A:
        a = t - p['t0']
        if a < 0 or a >= p['life']:
            continue
        u = a / p['life']
        r = p['r0'] * (1 - u) ** 0.7 + 0.4
        sway = math.sin((a * 7 + p.get('ph', 0) * 6.28)) * 1.2
        x = p['wx'] + p['vx'] * a + sway - cx + 56
        y = p['wy'] + p['vy'] * a + FY0
        # alev dili: yukarı sivrilen damla (üstte uzun + daralan, altta kısa)
        ddy = YY - y
        up = np.maximum(0.0, -ddy)
        d = np.hypot((XX - x) * (1 + 0.55 * up / r), np.where(ddy < 0, ddy * 0.4, ddy * 1.15))
        m = d < r
        if m.any():
            H[m] = np.maximum(H[m], p['heat'] * (1 - u * 0.75) * (1 - 0.45 * d[m] / r))
    if T_ON <= t < T_OFF:
        _, sil = frame(t)
        m = place(sil, FX0, FY0)
        rem = T_OFF - t
        k = min(1.0, rem / BLINK)
        breath = 0.42 + 0.1 * math.sin(math.tau * 2.2 * t)
        H[dil(m)] = np.maximum(H[dil(m)], breath * k)
    mass = H > 0.12
    if not mass.any():
        return
    put(back, dil(mass) & ~mass, OUTL, 0.9)
    put(back, mass, D1)
    put(back, H >= 0.3, D2)
    put(back, H >= 0.48, RED)
    put(back, H >= 0.66, ORA)
    put(back, H >= 0.84, PALE)
    put(back, H >= 1.02, CREAM)


# ---------------------------------------------------------------- B Kritik Mührü
def fx_sigil(t, back, front, ground):
    age, rem = t - T_ON, T_OFF - t
    cx = 56
    cy = FY0 + 3 - 12 + (1 if math.sin(math.tau * 1.3 * t) > 0 else 0)
    if 0 <= age < DUR:
        if age < 0.05:
            w, h, flash = 2, 3, True
        elif age < 0.1:
            w, h, flash = 7, 8, True
        elif age < 0.15:
            w, h, flash = 6, 7, False
        else:
            w, h, flash = 5, 6, False
        # yumuşak kırmızı ışık (ışık: düz geçiş, dither yok)
        d = np.hypot(XX - cx, (YY - cy) * 1.0)
        glow = np.clip(1 - d / 11.0, 0, 1) ** 1.6 * (0.42 + 0.1 * math.sin(math.tau * 2 * t))
        if rem < BLINK:
            glow *= rem / BLINK
        gl = np.zeros((TH, TW, 4), np.uint8)
        gl[..., 0], gl[..., 1], gl[..., 2] = RED
        gl[..., 3] = (glow * 255).astype(np.uint8)
        g_im = Image.fromarray(front)
        g_im.alpha_composite(Image.fromarray(gl))
        front[:] = np.array(g_im)
        if rem < BLINK and int(rem * 20) % 2 == 1:
            return
        dx, dy = XX - cx, YY - cy
        dia = np.abs(dx) / (w + 0.5) + np.abs(dy) / (h + 0.5) <= 1.0
        inner = np.abs(dx) / (w - 0.5) + np.abs(dy) / (h - 0.5) <= 1.0 if w > 2 else dia
        rim = dia & ~inner
        if flash:
            put(front, dil(dia) & ~dia, OUTL)
            put(front, dia, CREAM)
            return
        put(front, dil(dia) & ~dia, OUTL)
        put(front, rim, D2)
        put(front, rim & (dy < 0), RED)
        # dolum seviyesi: 3 sn'de yukarıdan aşağı boşalır
        frac = clamp(1 - (age - 0.15) / (DUR - 0.15), 0, 1)
        level = cy + h - 0.5 - frac * (2 * h - 1)
        put(front, inner, (40, 12, 18), 0.85)
        full = inner & (YY >= level)
        put(front, full, RED)
        put(front, full & (dx < 0), ORA)
        put(front, full & (YY < level + 1) & (frac < 0.999), PALE)   # sıvı yüzeyi
        put(front, (dx == -2) & (dy == -2) & inner, CREAM)            # parlama
        put(front, (dx == -1) & (dy == -3) & inner, PALE)
    elif DUR <= age < DUR + 0.3:
        # kırılma: 4 kıymık dışa savrulur
        a = age - DUR
        for i, (ux, uy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
            x = int(round(cx + ux * (2 + a * 40)))
            y = int(round(cy + uy * (2 + a * 30) + a * a * 60))
            sz = 2 if a < 0.18 else 1
            m = (XX >= x) & (XX < x + sz) & (YY >= y) & (YY < y + sz)
            put(front, dil(m) & ~m, OUTL)
            put(front, m, PALE if a < 0.1 else RED)


# ---------------------------------------------------------------- C Gölge Yankısı
def fx_echo(t, back, front, ground):
    age, rem = t - T_ON, T_OFF - t
    if not (0 <= age < DUR):
        return
    if age < 0.3:
        split = 11 - 7 * (1 - (1 - age / 0.3) ** 3)
    else:
        split = 4.0 + 1.5 * math.sin(math.tau * 1.6 * t)
    fade = 1.0
    if rem < BLINK:
        k = rem / BLINK
        split *= k
        fade = 0.35 + 0.65 * k
    cx = cam_x(t)
    # (gecikme, yan, uzaklık çarpanı, renk, alfa): yakın çift + uzak soluk çift + koşarken arkada kalan iz
    echoes = ((0.05, -1, 1.0, RED, 0.62), (0.05, 1, 1.0, RED, 0.62), (0.12, -1, 2.0, D2, 0.4), (0.12, 1, 2.0, D2, 0.4),
              (0.2, 0, 0.0, D1, 0.32))
    if age < 0.12:
        echoes = tuple((d, s, k, ORA, a) for d, s, k, _, a in echoes)
    for delay, side, mul, col, a in reversed(echoes):
        th = t - delay
        _, sil = frame(th)
        ox = int(round(cam_x(th) - cx + side * split * mul)) + FX0
        if side == 0 and abs(cam_x(th) - cx) < 1:
            continue
        m = place(sil, ox, FY0)
        lay = layer()
        put(lay, m, col, a * fade)
        b_im = Image.fromarray(back)
        b_im.alpha_composite(Image.fromarray(lay))
        back[:] = np.array(b_im)


# ---------------------------------------------------------------- D Zemin Mührü
def fx_ground(t, back, front, ground):
    age, rem = t - T_ON, T_OFF - t
    cx, cy = 56, FY0 + 40
    if 0 <= age < DUR:
        if age < 0.18:
            k = 1 - (1 - age / 0.18) ** 2
            rx, ry = 28 - 13 * k, 11 - 5 * k
        else:
            rx, ry = 15.0, 6.0
        dx, dy = XX - cx, YY - cy
        rho = np.hypot(dx / rx, dy / ry)
        # içte yumuşak kırmızı ışık
        glow = np.clip(1 - rho, 0, 1) ** 0.8 * (0.26 + 0.06 * math.sin(math.tau * 2 * t))
        if rem < BLINK:
            glow *= rem / BLINK
        gl = np.zeros((TH, TW, 4), np.uint8)
        gl[..., 0], gl[..., 1], gl[..., 2] = RED
        gl[..., 3] = (glow * 255).astype(np.uint8)
        g_im = Image.fromarray(ground)
        g_im.alpha_composite(Image.fromarray(gl))
        ground[:] = np.array(g_im)
        frac = 1.0 if age < 0.18 else clamp(1 - (age - 0.18) / (DUR - 0.18), 0, 1)
        if rem < BLINK and int(rem * 20) % 2 == 1:
            return
        ring = (rho <= 1.0) & (np.hypot(dx / (rx - 2.2), dy / (ry - 1.6)) > 1.0)
        th = (np.arctan2(dy / ry, dx / rx) + math.pi / 2) % math.tau
        arc = ring & (th <= frac * math.tau + 0.05)
        flash = age < 0.1
        put(ground, dil(arc) & ~arc & ~ring, OUTL, 0.85)
        put(ground, arc, CREAM if flash else D2)
        if not flash:
            put(ground, arc & (rho > 0.8) & (dy < 0), RED)
            put(ground, arc & (rho > 0.8) & (dy >= 0), ORA)
            # arkın ucu parlak
            head = arc & (np.abs(th - frac * math.tau) < 0.35)
            put(ground, head, PALE)
        # dönen 4 bıçak ucu (dışa bakan küçük üçgen)
        rot = math.tau * 0.4 * t
        for i in range(4):
            phi = rot + i * math.pi / 2
            if ((phi + math.pi / 2) % math.tau) > frac * math.tau + 0.05 and not flash:
                continue
            px = cx + (rx + 1.5) * math.cos(phi)
            py = cy + (ry + 1.2) * math.sin(phi)
            ux, uy = math.cos(phi), math.sin(phi) * 0.6
            m = np.zeros((TH, TW), bool)
            for s in range(4):
                w = (3 - s) * 0.55
                qx = px + ux * s
                qy = py + uy * s
                m |= (np.abs(XX - qx) <= w + 0.3) & (np.abs(YY - qy) <= max(0.5, w * 0.6))
            put(ground, dil(m) & ~m, OUTL, 0.9)
            put(ground, m, PALE)
            put(ground, m & (np.hypot(XX - px, YY - py) < 1.2), CREAM)
    elif DUR <= age < DUR + 0.12:
        m = (np.hypot((XX - cx) / 15.0, (YY - cy) / 6.0) <= 1.0) & (np.hypot((XX - cx) / 12.0, (YY - cy) / 4.5) > 1.0)
        put(ground, m, PALE, 0.7)


VARIANTS = [
    ('Mevcut', fx_current),
    ('A  Kızıl Alev', fx_flame),
    ('B  Kritik Mührü', fx_sigil),
    ('C  Gölge Yankısı', fx_echo),
    ('D  Zemin Mührü', fx_ground),
]


def render(fn, t):
    cx = cam_x(t)
    bx = int(round(BGX0 + cx))
    img = BG.crop((bx, BGY0, bx + TW, BGY0 + TH))
    back, front, ground = layer(), layer(), layer()
    fn(t, back, front, ground)
    im, _ = frame(t)
    img.alpha_composite(Image.fromarray(ground))
    img.alpha_composite(Image.fromarray(back))
    img.alpha_composite(im, (FX0, FY0))
    img.alpha_composite(Image.fromarray(front))
    return img


def phase_text(t):
    if t < T_ON:
        return 'bekliyor'
    if t < T_ON + 0.25:
        return 'YETENEK -> pasif açıldı'
    if t >= T_OFF:
        return 'pasif bitti'
    s = 'kritik penceresi %.1f sn' % (T_OFF - t)
    if RUN0 <= t < RUN1:
        s += ' (koşu)'
    return s


def compose(t, scale, font, small):
    cols, rows = 3, 2
    tw, th = TW * scale, TH * scale
    lab = 22 if scale == 2 else 30
    pad = 8
    W = pad + cols * (tw + pad)
    H = pad + rows * (th + lab + pad)
    sheet = Image.new('RGB', (W, H), (24, 20, 18))
    d = ImageDraw.Draw(sheet)
    for i, (name, fn) in enumerate(VARIANTS):
        c, r = i % cols, i // cols
        x = pad + c * (tw + pad)
        y = pad + r * (th + lab + pad)
        d.text((x, y), name, font=font, fill=(236, 226, 206))
        sheet.paste(render(fn, t).convert('RGB').resize((tw, th), Image.NEAREST), (x, y + lab))
    # 6. kutu: zaman çizelgesi
    x = pad + 2 * (tw + pad)
    y = pad + 1 * (th + lab + pad) + lab
    d.text((x, y - lab), 'Zaman', font=font, fill=(236, 226, 206))
    d.rectangle((x, y, x + tw, y + th), fill=(34, 28, 24))
    d.text((x + 10, y + 10), 't = %.2f sn' % t, font=font, fill=(236, 226, 206))
    d.text((x + 10, y + 10 + lab), phase_text(t), font=small, fill=(250, 116, 76))
    bx0, bx1, by = x + 10, x + tw - 10, y + th - 40
    d.rectangle((bx0, by, bx1, by + 10), fill=(60, 50, 44))
    sx = lambda v: bx0 + (bx1 - bx0) * v / LOOP
    d.rectangle((sx(T_ON), by, sx(T_OFF), by + 10), fill=(170, 30, 36))
    d.rectangle((sx(RUN0), by + 13, sx(RUN1), by + 17), fill=(120, 150, 90))
    d.rectangle((sx(t) - 1, by - 5, sx(t) + 1, by + 20), fill=(255, 240, 214))
    d.text((bx0, by + 20), 'kırmızı: 3 sn kritik   yeşil: koşu', font=small, fill=(180, 170, 150))
    return sheet


def main():
    os.makedirs(OUT, exist_ok=True)
    f16 = ImageFont.truetype(FONT, 16)
    f32 = ImageFont.truetype(FONT, 32)
    nf = int(round(LOOP / DT))
    frames = [compose(k * DT, 2, f16, f16) for k in range(nf)]
    path = os.path.join(OUT, 'asa_pasif_karsilastirma.webp')
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=int(DT * 1000), loop=0, lossless=True, method=4)
    print(path, os.path.getsize(path) // 1024, 'KB')
    # özet: 5 an x 5 varyant, x3
    moments = [(0.55, 'tetiklenme'), (0.75, 'tetik sonu'), (1.2, 'aktif'), (2.2, 'koşarken'), (3.2, 'son 0,6 sn')]
    S = 3
    lab = 34
    pad = 8
    W = 150 + len(moments) * (TW * S + pad)
    H = lab + len(VARIANTS) * (TH * S + pad)
    sheet = Image.new('RGB', (W, H), (24, 20, 18))
    d = ImageDraw.Draw(sheet)
    for j, (mt, mn) in enumerate(moments):
        d.text((150 + j * (TW * S + pad), 0), '%s (%.2f sn)' % (mn, mt), font=f32, fill=(236, 226, 206))
    for i, (name, fn) in enumerate(VARIANTS):
        y = lab + i * (TH * S + pad)
        d.text((4, y + 4), name.replace('  ', '\n'), font=f32, fill=(236, 226, 206))
        for j, (mt, _) in enumerate(moments):
            sheet.paste(render(fn, mt).convert('RGB').resize((TW * S, TH * S), Image.NEAREST), (150 + j * (TW * S + pad), y))
    p2 = os.path.join(OUT, 'asa_pasif_ozet.png')
    sheet.save(p2)
    print(p2, sheet.size)


if __name__ == '__main__':
    main()
