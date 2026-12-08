# PROTOTİP (kullanıcı 2026-12-04, madde 948 sonrası: "güzel ama bunun rengi çöl ile uyumlu değil çölde çimler nasıl görünebilecekse öyle
# görünsün bu da. 4 renk prototipi sunabilirsin"). Oyuna YAZMAZ.
# Gerçek oyun görüntüsünde (col_ada_tur.ps1 çıktısı) adanın çimen rampasından geçmiş pikseller (deniz yeşili, ton 135-172) bulunur ve
# YIQ uzayında tek bir dönüşümle (ton dönüşü + doygunluk + parlaklık çarpanı) çöl çimenine taşınır. Aynı dönüşüm shader'da çimen
# stil 1 çıktısına uygulanacak (desen / V tutamlar / gölgeler aynı kalır, yalnız renk değişir).
# Dönüşüm, adanın taban çimen rengi (#237b4b, zeytin karonun rampadaki karşılığı) -> seçeneğin hedef rengi olacak şekilde hesaplanır.
# Çıktı: tools/col_ada/out/proto/cimen_renk.png (2x2: A-D)
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out', 'proto')
SRC = os.path.join(HERE, 'out', 'tur', 'col_ada_cimen_gd.png')
KESIT = (300, 110, 780, 380)   ## 480x270 oyun pikseli
ADA_TABAN = (35, 123, 75)

SECENEK = (
    ('A: kuru zeytin', (125, 138, 60)),
    ('B: adaçayı (tozlu gri yeşil)', (123, 140, 96)),
    ('C: saman yeşili (yarı kuru)', (156, 148, 66)),
    ('D: vaha yeşili (sıcak koyu)', (80, 125, 52)),
)

M = np.array([[0.299, 0.587, 0.114], [0.596, -0.274, -0.322], [0.211, -0.523, 0.312]])
MI = np.linalg.inv(M)


def yiq(rgb):
    return rgb @ M.T


def donusum(hedef):
    """ada tabanı -> hedef: (ton dönüşü derece, doygunluk çarpanı, parlaklık çarpanı)"""
    a, b = yiq(np.array(ADA_TABAN, float) / 255.0), yiq(np.array(hedef, float) / 255.0)
    aci = np.degrees(np.arctan2(b[2], b[1]) - np.arctan2(a[2], a[1]))
    return aci, np.hypot(b[1], b[2]) / np.hypot(a[1], a[2]), b[0] / a[0]


def uygula(rgb, aci, doy, parlak):
    """(..., 3) 0-1 -> 0-1. Shader'daki cd_col_ton ile aynı formül."""
    y = yiq(rgb)
    r = np.radians(aci)
    i = (y[..., 1] * np.cos(r) - y[..., 2] * np.sin(r)) * doy
    q = (y[..., 1] * np.sin(r) + y[..., 2] * np.cos(r)) * doy
    out = np.stack([y[..., 0] * parlak, i, q], -1) @ MI.T
    return np.clip(out, 0, 1)


def cimen_maske(rgb):
    f = rgb
    mx, mn = f.max(-1), f.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return (h >= 135) & (h <= 172) & (s > 0.45) & (mx > 0.15)


def main():
    os.makedirs(OUT, exist_ok=True)
    im = np.array(Image.open(SRC).convert('RGB'), float)[KESIT[1]:KESIT[3], KESIT[0]:KESIT[2]] / 255.0
    mk = cimen_maske(im)
    print('çimen pikseli', int(mk.sum()), 'oran %.2f' % mk.mean())
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 20)
    W2, H2 = KESIT[2] - KESIT[0], KESIT[3] - KESIT[1]
    sheet = Image.new('RGB', (W2 * 4 + 8, H2 * 4 + 8), (255, 255, 255))
    for k, (ad, hedef) in enumerate(SECENEK):
        aci, doy, parlak = donusum(hedef)
        print(ad, 'ton %.1f doy %.3f parlak %.3f' % (aci, doy, parlak))
        o = im.copy()
        o[mk] = uygula(im[mk], aci, doy, parlak)
        c = Image.fromarray((o * 255 + 0.5).astype(np.uint8), 'RGB').resize((W2 * 2, H2 * 2), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 16 + 11 * len(ad), 30), fill=(0, 0, 0))
        d.text((8, 4), ad, font=font, fill=(255, 255, 255))
        d.rectangle((W2 * 2 - 46, 6, W2 * 2 - 8, 26), fill=tuple(hedef), outline=(0, 0, 0))
        sheet.paste(c, ((k % 2) * (W2 * 2 + 8), (k // 2) * (H2 * 2 + 8)))
    sheet.save(os.path.join(OUT, 'cimen_renk.png'))
    print('yazıldı', os.path.join(OUT, 'cimen_renk.png'))


if __name__ == '__main__':
    sys.exit(main())
