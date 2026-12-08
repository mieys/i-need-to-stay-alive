"""Prototiplerde OYUNDAKİ gündüz / gece parıltısının birebir taklidi (2026-12-05, madde 975; yeni karakter Q/R).

GÜNDÜZ = FxPixelGlow (shaders/fx_pixel_glow.gdshader, scripts/fx_pixel_glow.gd; madde 723/800/806): efektin KENDİ rengi,
sanat pikseli ızgarasında 8 yönde 2 px (0,09) ve 4 px (0,035) uzaklıktan örneklenen hale, glow 0,55 x nefes (0,85 + 0,15 sin 5t),
opak efekt piksellerine hale payı 0,22. Oyunda yalnız kullanıcının seçim sayfasında onayladığı parçalara takılır
(fx_glow_secim.gd); gece de durur (malzemenin parçası).
GECE = night_glow (scripts/night_glow_catalog.gd + atmosphere_overlay.gd + shaders/atmosphere_grade.gdshader): gece yarısı
ortamı (0,37 0,41 0,63), doygunluk 0,64, lift (0 0,012 0,042); ışık haritası = yumuşak lekeler (1 - d^2)^2, efekt ışığı
r x 0,65, e x 0,56 (tavan 0,4 ya da kendi "cap"), karakterin kendi ışığı r 125 / e 0,2; light_gain 0,8, yumuşak tavan
(diz 0,4 / tavan 0,56), eşik 0,2 üstü bloom x 0,4.

Kullanım: base = fx'siz kare, full = fx'li kare -> day_glow(full, base, t); gece: night(day_glow(...), lights).
"""
import math

import numpy as np
from PIL import Image

GLOW, CORE, BREATH = 0.55, 0.22, 5.0
AMB = np.array([0.37, 0.41, 0.63], np.float32)
SAT = 0.64
LIFT = np.array([0.0, 0.012, 0.042], np.float32)
LIGHT_GAIN, GLOW_GAIN, BLOOM_T = 0.8, 0.4, 0.2
KNEE, CEIL = 0.4, 0.56
GLOW_RADIUS_SCALE, GLOW_ENERGY_SCALE, GLOW_ENERGY_CAP = 0.65, 0.56, 0.4


def _shift(a, ox, oy):
    """out[y, x] = a[y + oy, x + ox] (dışarısı 0)."""
    H, W = a.shape[:2]
    out = np.zeros_like(a)
    ys0, ys1 = max(0, -oy), min(H, H - oy)
    xs0, xs1 = max(0, -ox), min(W, W - ox)
    if ys1 > ys0 and xs1 > xs0:
        out[ys0:ys1, xs0:xs1] = a[ys0 + oy:ys1 + oy, xs0 + ox:xs1 + ox]
    return out


def day_glow(full, base, t, strength=1.0):
    F = np.asarray(full.convert('RGB')).astype(np.float32) / 255.0
    B = np.asarray(base.convert('RGB')).astype(np.float32) / 255.0
    m = (np.abs(F - B).max(axis=2) > 3.0 / 255.0).astype(np.float32)
    src = F * m[:, :, None]
    halo = np.zeros_like(F)
    for k in range(8):
        ang = k * 0.785398
        dx, dy = math.cos(ang), math.sin(ang)
        for r, w in ((2.0, 0.09), (4.0, 0.035)):
            halo += _shift(src, int(math.floor(dx * r + 0.5)), int(math.floor(dy * r + 0.5))) * w
    halo *= GLOW * strength * (0.85 + 0.15 * math.sin(t * BREATH))
    out = F + halo * (1.0 - m * (1.0 - CORE))[:, :, None]
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB')


def player_light(px, py):
    return ('p', (px, py + 6.0), 125.0, (1.0, 0.97, 0.92), 0.2)


def fx_light(kind, geom, color, r_cat, e_cat, cap=None):
    """Katalog değeri (r, e) -> overlay'in çizdiği (r x 0,65, min(e x 0,56, tavan))."""
    return (kind, geom, r_cat * GLOW_RADIUS_SCALE, color, min(e_cat * GLOW_ENERGY_SCALE, cap if cap else GLOW_ENERGY_CAP))


def light_map(H, W, lights):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
    L = np.zeros((H, W, 3), np.float32)
    for kind, geom, r, col, e in lights:
        if e <= 0 or r <= 0.5:
            continue
        if kind == 'p':
            d = np.hypot(xx - geom[0], yy - geom[1]) / r
        else:
            x0, y0, x1, y1 = geom
            vx, vy = x1 - x0, y1 - y0
            L2 = vx * vx + vy * vy
            s = np.clip(((xx - x0) * vx + (yy - y0) * vy) / L2, 0, 1) if L2 > 1e-6 else 0.0
            d = np.hypot(xx - (x0 + vx * s), yy - (y0 + vy * s)) / r
        k = np.clip(1.0 - d * d, 0, 1) ** 2
        L += k[:, :, None] * np.array(col, np.float32) * e
    return L


def night(img, lights):
    S = np.asarray(img.convert('RGB')).astype(np.float32) / 255.0
    H, W = S.shape[:2]
    raw = light_map(H, W, lights) * LIGHT_GAIN
    m0 = raw.max(axis=2)
    room = CEIL - KNEE
    capd = np.where(m0 <= KNEE, m0, KNEE + room * (1.0 - np.exp(-(m0 - KNEE) / room)))
    raw *= np.where(m0 > 1e-6, capd / np.maximum(m0, 1e-6), 0.0)[:, :, None]
    lit = np.clip(raw.max(axis=2), 0, 1)
    luma = S @ np.array([0.299, 0.587, 0.114], np.float32)
    k = SAT + (1.0 - SAT) * lit
    col = luma[:, :, None] + (S - luma[:, :, None]) * k[:, :, None]
    illum = np.maximum(AMB, np.minimum(AMB + raw, 1.0))
    bloom = np.maximum(raw - BLOOM_T, 0.0) / (1.0 - BLOOM_T)
    col = col * illum + LIFT * (1.0 - lit)[:, :, None] + bloom * bloom * GLOW_GAIN
    return Image.fromarray((np.clip(col, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB')
