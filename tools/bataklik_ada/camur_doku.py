# ÇAMUR DOKUSU PROTOTİPİ (kullanıcı 2026-12-04, kendi verdiği referans: "bu texture'u dene çamur için"). Referans büyütülmüş + JPEG (piksel
# ızgarası birebir çıkmıyor) -> kutu ortalamasıyla GENISLIK px'e iner, RENK tona sadeleşir (median cut), kenarlar yarım kaydırılmış kopyayla harmanlanır (dikişsiz döşeme).
# Oyunun dokusu: --tonlar SECILEN -> assets/map/bataklik_ada_camur.png. Çıktı out/proto/doku/: a = asıl renk, b = bataklık tonu (YIQ ton dönüşü, parlaklık aynı), c = bataklık tonu + parlaklık çamur karosuna eşit.
# Kullanım: python tools/bataklik_ada/camur_doku.py <referans.jpg> [GENISLIK]   |   --tonlar (a'dan ton seçenekleri, TONLAR)
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out', 'proto', 'doku')
RENK = 7
TABAN = np.array([124, 117, 56], float)  ## bataklık çamur karosu #7c7538
YW = np.array([0.299, 0.587, 0.114])
IW = np.array([0.596, -0.274, -0.322])
QW = np.array([0.211, -0.523, 0.312])


def yiq(c):
    return c @ YW, c @ IW, c @ QW


def rgb(y, i, q):
    return np.clip(np.stack([y + 0.956 * i + 0.621 * q, y - 0.272 * i - 0.647 * q, y - 1.106 * i + 1.703 * q], -1), 0, 255)


## TONLAR: camur_doku_a'dan YIQ'te (parlaklık çarpanı, açık piksellerin ton dönüşü, koyu piksellerin ton dönüşü - derece, eksi = sarıya /
## zeytine, kroma çarpanı). Ölçüm (oyun): çamur L 61, çimen G2 L 96 / G3 L 80.
## 1. tur a1..a3 (açık kahve / sarıya yakın toprak / kil-haki, parlaklık x1,4-1,65): kullanıcı "bunlar çok solgun ... şu anki hali iyiymiş ...
## çamur biraz uyumsuz" -> 2. tur PARLAKLIK AYNI (yalnız ton, kroma az): kırmızıya çalan kahve zeytin çimenle çatışıyordu.
##  u1 hafif umbra, u2 zeytin kahvesi, u3 ortak gölge (koyu çatlaklar çimenin koyu zeytinine döner, açık kesek tepeleri sıcak kalır).
TONLAR = {'u1': (1.0, -12.0, -12.0, 0.95), 'u2': (1.0, -22.0, -22.0, 0.9), 'u3': (1.0, -8.0, -40.0, 0.92)}
## SEÇİLEN (kullanıcı 2026-12-04: "g3-u1"): u1 -> oyunun dokusu (bake_bataklik_ada.gd MUD_TEXTURE)
SECILEN = 'u1'
OYUN_DOKUSU = os.path.join(HERE, '..', '..', 'assets', 'map', 'bataklik_ada_camur.png')


def tonlar():
    a = np.asarray(Image.open(os.path.join(OUT, 'camur_doku_a.png')).convert('RGB')).astype(float)
    y, i, q = yiq(a)
    t = (y - y.min()) / max(1e-6, y.max() - y.min())  ## 0 en koyu, 1 en açık
    for ad, (ky, d_acik, d_koyu, kc) in TONLAR.items():
        r = np.radians(d_koyu + (d_acik - d_koyu) * t)
        i2 = (i * np.cos(r) - q * np.sin(r)) * kc
        q2 = (i * np.sin(r) + q * np.cos(r)) * kc
        c = rgb(y * ky, i2, q2)
        Image.fromarray(np.rint(c).astype(np.uint8)).save(os.path.join(OUT, 'camur_doku_%s.png' % ad))
        if ad == SECILEN:
            Image.fromarray(np.rint(c).astype(np.uint8)).save(OYUN_DOKUSU)
            print('oyun dokusu:', os.path.normpath(OYUN_DOKUSU))
        print(ad, c.reshape(-1, 3).mean(0).round(), 'L', round(float((c @ YW).mean()), 1))


def main():
    if '--tonlar' in sys.argv:
        return tonlar()
    src = sys.argv[1]
    gen = int(sys.argv[2]) if len(sys.argv) > 2 else 64
    im = Image.open(src).convert('RGB')
    h = round(im.height * gen / im.width)
    f = np.asarray(im.resize((gen, h), Image.BOX)).astype(float)
    ## dikişsiz: kenara yakın yerde yarım kaydırılmış kopya (onun dikişi ortada) ağır basar; aynalama duvar kağıdı simetrisi veriyordu
    yy, xx = np.mgrid[0:h, 0:gen]
    dx = np.minimum(xx + 0.5, gen - xx - 0.5) / (gen * 0.3)
    dy = np.minimum(yy + 0.5, h - yy - 0.5) / (h * 0.3)
    w = np.clip(1.0 - np.minimum(dx, dy), 0.0, 1.0)[..., None]
    f = f * (1.0 - w) + np.roll(f, (h // 2, gen // 2), (0, 1)) * w
    k = Image.fromarray(np.clip(f, 0, 255).astype(np.uint8)).quantize(RENK, method=Image.Quantize.MEDIANCUT).convert('RGB')
    a = np.asarray(k).astype(float)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, 'camur_doku_a.png'))
    y, i, q = yiq(a)
    m = np.hypot(i, q)
    ty, ti, tq = yiq(TABAN)
    ang = np.arctan2(tq, ti)
    b = rgb(y, m * np.cos(ang), m * np.sin(ang))
    Image.fromarray(b.astype(np.uint8)).save(os.path.join(OUT, 'camur_doku_b.png'))
    s = ty / y.mean()
    c = rgb(y * s, m * s * 0.8 * np.cos(ang), m * s * 0.8 * np.sin(ang))
    Image.fromarray(c.astype(np.uint8)).save(os.path.join(OUT, 'camur_doku_c.png'))
    print('doku %dx%d (dikişsiz), renk %d, ort a %s b %s c %s' % (a.shape[1], a.shape[0], RENK, a.reshape(-1, 3).mean(0).round(), b.reshape(-1, 3).mean(0).round(),
                                                           c.reshape(-1, 3).mean(0).round()))


if __name__ == '__main__':
    main()
