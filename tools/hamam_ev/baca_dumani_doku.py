"""Baca dumanı dokusu (madde 977): "Ev" paketinin Smoke_animation.png'sinden (6 kare 48x48, baca + kırmızı çatı ile birlikte çizili) YALNIZ
dumanı ayırır. Sabit arka plan = her pikselin 6 karedeki en sık değeri; duman = ondan farklı VE duman paletinde (ağzın üstündeki
y < 28 bölgesinde görülen renkler) olan pikseller; ağız çizgisinin altı (y > MOUTH_Y) kesilir (hamam bacası daha geniş, gövdesine taşmasın).
Çıktı assets/map/baca_dumani.png: 6 kare yan yana, her biri CROP boyutunda; ağız noktası karede (MOUTH_X - CROP[0], MOUTH_Y - CROP[1]).
Kullanım: python -I tools/hamam_ev/baca_dumani_doku.py"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SRC = os.path.join(ROOT, "harita", "Ev", "Tiled_files", "Smoke_animation.png")
OUT = os.path.join(ROOT, "assets", "map", "baca_dumani.png")
N, F = 6, 48
MOUTH_X, MOUTH_Y = 22, 34
CROP = (4, 0, 36, 36)  # x0, y0, x1, y1 (karede)

sm = np.array(Image.open(SRC).convert("RGBA")).astype(np.int64)
st = np.stack([sm[:, i * F:(i + 1) * F] for i in range(N)])
key = (st[..., 0] << 24) | (st[..., 1] << 16) | (st[..., 2] << 8) | st[..., 3]
bg = np.zeros((F, F), np.int64)
for y in range(F):
    for x in range(F):
        v, c = np.unique(key[:, y, x], return_counts=True)
        bg[y, x] = v[np.argmax(c)]
diff = (key != bg[None]) & (st[..., 3] > 0)
pal = set(np.unique(key[:, :28][diff[:, :28]]).tolist())
frames = []
for i in range(N):
    f = st[i].copy()
    ## en sık değeri zaten duman rengi olan piksel (duman çoğu karede orada) de duman: yoksa bulutların içi delik kalır
    m = (diff[i] | np.isin(bg, list(pal))) & np.isin(key[i], list(pal)) & (st[i][..., 3] > 0)
    m[MOUTH_Y + 1:] = False
    f[~m] = 0
    frames.append(f[CROP[1]:CROP[3], CROP[0]:CROP[2]])
strip = np.concatenate(frames, axis=1).astype(np.uint8)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
Image.fromarray(strip).save(OUT)
print("yazıldı", OUT, strip.shape[1], "x", strip.shape[0], "palet", len(pal), "ağız", (MOUTH_X - CROP[0], MOUTH_Y - CROP[1]))
