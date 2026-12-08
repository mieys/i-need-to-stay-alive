# Çöl kumu ÇAPRAZ DALGA deseni - shaders/col_desen.gdshaderinc cd_dalga'nın Python eşi (prototip / önizleme için; aynı hash ve gürültü).
# Kullanıcı 2026-12-04 (referans görsel: turuncu kum, sağa yükselen dalgalı iki tonlu çapraz lekeler): "çölün kumları için buna benzer bir
# shader hazırlar mısın renkleri de dahil buna benzemeli".
import numpy as np


def fract(x):
    return x - np.floor(x)


def h2(x, y):
    """cd_hash (vec2) - GLSL ile aynı formül"""
    p3x, p3y, p3z = fract(x * 0.1031), fract(y * 0.1031), fract(x * 0.1031)
    d = p3x * (p3y + 33.33) + p3y * (p3z + 33.33) + p3z * (p3x + 33.33)
    p3x, p3y, p3z = p3x + d, p3y + d, p3z + d
    return fract((p3x + p3y) * p3z)


def vnoise(x, y):
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    a, b = h2(ix, iy), h2(ix + 1, iy)
    c, d = h2(ix, iy + 1), h2(ix + 1, iy + 1)
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


## desen sabitleri (GLSL'de aynı adlarla). Desen = rüzgâr yönünde PERİYODİK şeritler (kaplan çizgisi gibi düzenli aralık), şeritler gürültüyle
## dalgalanır, eşik gürültüsüyle kesik kesik parçalara ayrılır / birleşir, kenarda ince pürüz (tek adım, dither yok).
EGIM = 0.70        ## şerit yönü: x'te 1 px sağa -> y'de EGIM px yukarı
PERIYOT = 10.0     ## şeritlere dik aralık (dünya px)
KIVRIM = 3.2       ## şeridin dalgalanması (radyan)
KESIK = 0.85       ## eşik gürültüsü genliği (büyük = daha çok kopuk / birleşik)
PURUZ = 0.48       ## kenar pürüzü genliği
ESIK = 0.12        ## temel eşik (büyük = az koyu)


def dalga(px, py, olcek=1.0, esik=ESIK, periyot=PERIYOT):
    """dünya pikseli (tam sayı) -> True = koyu şerit"""
    x, y = px / olcek, py / olcek
    n = np.hypot(1.0, EGIM)
    u = (x - y * EGIM) / n   ## boyunca
    v = (x * EGIM + y) / n   ## dik
    faz = v * (6.2831853 / periyot) + (vnoise(u * 0.045 + 3.1, v * 0.045 + 7.7) - 0.5) * 2.0 * KIVRIM         + (vnoise(u * 0.13 + 5.9, v * 0.11 + 1.3) - 0.5) * 2.0 * KIVRIM * 0.4
    t = esik + (vnoise(u * 0.10 + 11.3, v * 0.14 + 2.9) - 0.5) * 2.0 * KESIK
    r = (vnoise(x * 0.42 + 3.3, y * 0.42 + 8.1) - 0.5) * 2.0 * PURUZ
    return np.sin(faz) + r > t
