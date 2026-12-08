"""Ada evine doğal ayrıntılar (madde 977, kullanıcı 2026-12-05: "eve biraz daha doğal ayrıntılar ekle çatıda asset paketlerinden
yapraklar falan olsun ... evin duvarında ufak bitki lekeleri olabilir. pencereler kapalı olsun"). harita/Hamam ev/Exterrior_objects.png'nin
1. evine (x < 144, y < 128; oyunda kullanılan tek ev, gen_dort_kose.py HAMAM_BLOCKS) paket parçaları basar:
  - pencereler: hamam paketinin KAPALI cam penceresi (Doors_windows.png) evin açık (karanlık içli) penceresinin yerine; alt çerçeve evinki;
    yapıştırılan ahşap cati_arduvaz.py'nin ahşap ayarından geçer (çerçeve evin geri kalanıyla aynı doygunlukta);
  - çatı: sarmaşık (harita/lianas.png: bacadan / mahyadan / saçaktan sarkan kollar + kalçalarda dikey kol) + spots.png yosun lekeleri;
    (ilk sürümdeki zemin yaprakları - ground_grass_details.png - kullanıcı isteğiyle kaldırıldı: "yere koyduğun yapraklardan koyma");
  - duvar: duvar dibinde / köşelerde küçük yosun lekeleri + saçak köşelerinden sarkan kısa sarmaşık (harita/lianas.png).
Oyunda harita_renk.gdshaderinc yeşil uyumu yaprak/sarmaşık yeşilini zemin tonuna çeker (haritanın diğer bitkileri gibi).
Parçalar yalnız evin KULLANILAN karolarına düşmeli (boş karo damgalanmaz): y < 16 yalnız baca karosu (x 96..111), sol/sağ alt köşe karosu boş.
Sıra: paketin ham sayfası -> cati_arduvaz.py -> bu betik. Kullanım: python -I tools/hamam_ev/ev_suslemesi.py <giriş.png> <çıktı.png>"""
import colorsys
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cati_arduvaz  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
H = os.path.join(ROOT, "harita")
MOSS = os.path.join(H, "spots.png")
VINE = os.path.join(H, "lianas.png")
WIN = os.path.join(H, "Hamam ev", "Doors_windows.png")

## Kapalı pencere: paket sayfasındaki pencere kutusu (x0, y0) -> evdeki pencere kutuları; satır 4..20, sütun 2..15 (çerçeve + cam)
WIN_SRC = (2, 8)
WIN_DST = [(34, 88), (92, 88)]
WIN_ROWS, WIN_COLS = (4, 21), (2, 16)

## (kaynak, kırpma kutusu (x0, y0, x1, y1), hedef sol üst (x, y))
PIECES = [
    # çatı: sarmaşık (kullanıcı 2026-12-05: "yere koyduğun yapraklardan koyma ... sarmaşık tarzı")
    (VINE, (20, 22, 28, 43), (102, 16)),       # bacadan sarkan
    (VINE, (166, 22, 187, 48), (24, 32)),      # mahyadan sarkan kemer (sol)
    (VINE, (339, 119, 356, 144), (110, 32)),   # mahyadan sarkan tek kol (sağ)
    (VINE, (113, 52, 127, 65), (52, 79)),      # saçaktan sarkan küçük kemer (kapı solu)
    (VINE, (103, 132, 117, 145), (84, 79)),    # saçaktan sarkan küçük kemer (kapı sağı)
    (VINE, (36, 22, 44, 51), (9, 42)),         # sol kalça
    (VINE, (32, 86, 40, 115), (128, 44)),      # sağ kalça
    # çatı: yosun
    (MOSS, (296, 9, 304, 16), (60, 50)),
    (MOSS, (308, 8, 312, 12), (71, 58)),
    (MOSS, (238, 5, 242, 9), (97, 45)),
    (MOSS, (139, 13, 143, 16), (115, 61)),
    (MOSS, (106, 17, 112, 22), (30, 47)),
    # duvar: dipte / köşelerde yosun
    (MOSS, (108, 10, 115, 17), (25, 114)),
    (MOSS, (169, 10, 172, 14), (34, 118)),
    (MOSS, (82, 13, 86, 18), (52, 116)),
    (MOSS, (181, 10, 185, 14), (88, 118)),
    (MOSS, (143, 15, 147, 19), (108, 116)),
    (MOSS, (238, 5, 242, 9), (13, 97)),
    (MOSS, (308, 8, 312, 12), (128, 94)),
    # duvar: saçak köşelerinden sarkan sarmaşık
    (VINE, (20, 22, 28, 43), (25, 80)),
    (VINE, (16, 86, 24, 107), (113, 80)),
]


def decorate(img: np.ndarray) -> np.ndarray:
    out = Image.fromarray(img.copy())
    win = np.array(Image.open(WIN).convert("RGBA"))
    arr = np.array(out)
    r0, r1 = WIN_ROWS
    c0, c1 = WIN_COLS
    sx, sy = WIN_SRC
    patch = win[sy + r0:sy + r1, sx + c0:sx + c1].copy()
    for y in range(patch.shape[0]):
        for x in range(patch.shape[1]):
            r, g, b, a = patch[y, x]
            if a == 0:
                continue
            h, s, _v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if h * 360 < 32 and s > 0.3:  # ahşap çerçeve -> cati_arduvaz ahşap ayarı
                patch[y, x, :3] = cati_arduvaz.map_color((r, g, b), False)
    for dx, dy in WIN_DST:
        arr[dy + r0:dy + r1, dx + c0:dx + c1] = patch
    out = Image.fromarray(arr)
    used = [[img[ty * 16:ty * 16 + 16, tx * 16:tx * 16 + 16, 3].max() > 0 for tx in range(9)] for ty in range(8)]
    cache = {}
    for src, box, (tx, ty) in PIECES:
        if src not in cache:
            cache[src] = Image.open(src).convert("RGBA")
        piece = cache[src].crop(box)
        assert tx >= 0 and ty >= 0 and tx + piece.width <= 144 and ty + piece.height <= 128, (src, box, tx, ty)
        for py, px in zip(*np.nonzero(np.array(piece)[..., 3])):  # boş (oyunda çizilmeyen) karoya taşma yok
            assert used[(ty + py) // 16][(tx + px) // 16], (src, box, tx, ty)
        out.alpha_composite(piece, (tx, ty))
    return np.array(out)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    img = np.array(Image.open(src).convert("RGBA"))
    res = decorate(img)
    Image.fromarray(res).save(dst)
    print("değişen piksel:", int(np.any(res != img, axis=-1).sum()))


if __name__ == "__main__":
    main()
