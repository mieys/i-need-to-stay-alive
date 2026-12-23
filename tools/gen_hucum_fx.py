"""Hücum Çağrısı (takım hız ruhani yeteneği) efekt dokuları -> assets/fx/ruhani/.
1 doku pikseli = 1 dünya birimi (kök scale 2, bkz. spirit_fx_util.gd). Titreşim yok: yalnız düz alfa bantları.
  hucum_orbit.png   24 kare x 2 satır (0 = arka yarı, 1 = ön yarı): ayakta dönen 2 altın rüzgâr yayı (rx 17, ry 7)
  hucum_orbit_s.png 24 kare x 2 satır: gövdede dönen küçük yaylar (rx 13, ry 5)
24 kare = yarım tur (iki yay simetrik, döngü kapanır).
Kullanım (proje kökünden): python -I tools/gen_hucum_fx.py
"""
import math
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'fx', 'ruhani')
FRAMES = 24
BANDS = [
    (0.16, (255, 246, 220), 255),
    (0.38, (252, 222, 120), 255),
    (0.60, (240, 188, 70), 205),
    (0.80, (232, 150, 44), 140),
    (1.01, (214, 116, 34), 75),
]


def orbit(name, w, h, rx, ry, head, tail_deg):
    im = Image.new('RGBA', (w * FRAMES, h * 2))
    for f in range(FRAMES):
        rot = math.pi * f / FRAMES
        for py in range(h):
            for px in range(w):
                x, y = px + 0.5 - w / 2, py + 0.5 - h / 2
                re = math.hypot(x / rx, y / ry)
                if re < 0.2:
                    continue
                grad = math.hypot(x / rx ** 2, y / ry ** 2) / re
                dist = abs(re - 1.0) / grad
                an = math.atan2(y / ry, x / rx)
                k = ((rot - an) % math.pi) / math.radians(tail_deg)
                if k > 1.0:
                    continue
                nose = min(1.0, (k + 0.02) / 0.16) ** 0.6
                if dist > max(0.55 if k > 0.05 else 0.0, head * nose * (1.0 - k) ** 0.7):
                    continue
                col, a = next((c, a) for lim, c, a in BANDS if k <= lim)
                im.putpixel((f * w + px, py + (h if y > 0 else 0)), col + (a,))
    im.save(os.path.join(OUT, name))
    print(name, im.size)


orbit('hucum_orbit.png', 44, 24, 17.0, 7.0, 1.9, 130.0)
orbit('hucum_orbit_s.png', 34, 18, 13.0, 5.0, 1.5, 120.0)
