"""Ada evi çatısı -> "C Arduvaz" (kullanıcı seçimi 2026-12-05, prototip ev_cati_prototip.png). Kaynak sprite'a uygular:
harita/Hamam ev/Exterrior_objects.png. Parlaklık korunur (OKLab L aynı), yalnız ton + doygunluk değişir; ev gövdesi ahşabı
doygunluk x0.85 (prototiptekiyle aynı). Orijinal: tools/proto_20261205/ev_cati/Exterrior_objects_orijinal.png (geri dönmek için
onu geri kopyala). Kullanım: python -I tools/hamam_ev/cati_arduvaz.py <orijinal.png> <çıktı.png>"""
import colorsys
import sys

import numpy as np
from PIL import Image

ROOF_H0 = 9.5      # ekran görüntüsündeki çatının ortalama OKLCh tonu (prototip betiği ev_renk.py ile aynı)
HUE, C_MUL, L_MUL, SPREAD = 235.0, 0.30, 1.0, 0.5
WALL_C_MUL = 0.85
HOUSE_BOX = (0, 0, 144, 304)   # x0, y0, x1, y1: sayfadaki üç ev (çatılı, çatılı, çatısız); odunluk (x>=144) ve kuyu dışarıda
ROOF_Y1 = 200                  # çatılar bu satırın üstünde

M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
               [0.2119034982, 0.6806995451, 0.1073969566],
               [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
               [1.9779984951, -2.4285922050, 0.4505937099],
               [0.0259040371, 0.7827717662, -0.8086757660]])


def to_oklab(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    return np.cbrt(lin @ M1.T) @ M2.T


def from_oklab(lab):
    lin = np.clip(((lab @ np.linalg.inv(M2).T) ** 3) @ np.linalg.inv(M1).T, 0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)


def map_color(rgb255, roof):
    lab = to_oklab(np.array(rgb255, float) / 255.0)
    L, a, b = lab
    C = np.hypot(a, b)
    if roof:
        h = np.degrees(np.arctan2(b, a)) % 360
        dh = ((h - ROOF_H0 + 180) % 360) - 180
        nh = np.radians(HUE + dh * SPREAD)
        lab = np.array([L * L_MUL, C * C_MUL * np.cos(nh), C * C_MUL * np.sin(nh)])
    else:
        lab = np.array([L, a * WALL_C_MUL, b * WALL_C_MUL])
    return tuple(int(v) for v in np.round(from_oklab(lab) * 255))


def main():
    SRC, OUT = sys.argv[1], sys.argv[2]
    img = np.array(Image.open(SRC).convert("RGBA"))
    out = img.copy()
    x0, y0, x1, y1 = HOUSE_BOX
    n_roof = n_wall = 0
    cache = {}
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, a = img[y, x]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h *= 360
            roof = y < ROOF_Y1 and s > 0.5 and v >= 0.2 and (h >= 318 or (h < 8 and s > 0.58))
            wall = (not roof) and h < 32 and s > 0.3
            if not (roof or wall):
                continue
            key = (int(r), int(g), int(b), roof)
            if key not in cache:
                cache[key] = map_color((r, g, b), roof)
            out[y, x, :3] = cache[key]
            n_roof += roof
            n_wall += wall
    Image.fromarray(out).save(OUT)
    print("çatı px", n_roof, "ahşap px", n_wall, "farklı renk", len(cache))


if __name__ == "__main__":
    main()
