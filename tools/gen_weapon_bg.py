# SILAH KARTI "KADIFE VITRIN" ARKA PLANI (madde 1132-1133, 2026-12-10). Kullanici prototipte B'yi secti ("B muhtesem"),
# sonra "ton diger panellerle uyusmuyor" + "pixel sanati gibi gorunmuyor" -> A Panel kahvesi (panel tonu ~24 derece), 5 duz isik basamagi,
# ust-sol kenarda 1 px koyu kenar; dither yok. Oyunda NEAREST ile 1 sanat px = 3 ekran px: her kuyu boyu icin ayri dosya
# (vitrin_<n>.png, n = kuyu kenari / 3): secim karosu 88 -> 29, oyuncu karti 64 -> 21, yukleme ekrani 56 -> 19.
# madde C (2026-12-10, "biraz karmasik"): 15 kartta 5 halka kalabalik -> secili OLMAYAN karo duz (vitrin_duz_<n>.png, FLAT),
# isik yalniz secili karoda (vitrin_<n>.png).
#   python -I tools/gen_weapon_bg.py   (sonra Godot --headless --import)
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "ui", "weapon_bg")
SIZES = [19, 21, 29]
TOP = (140, 94, 62)
BOT = (46, 32, 23)
LEVELS = 5
FLAT = (54, 39, 28)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def vitrin(n, flat=False):
    k = n / 29.0
    im = Image.new("RGBA", (n, n))
    for y in range(n):
        for x in range(n):
            d = (((x - (n - 1) / 2) / (15.5 * k)) ** 2 + ((y - 7.0 * k) / (17.5 * k)) ** 2) ** 0.5
            t = max(0.0, min(1.0, d))
            q = min(LEVELS - 1, int(t * LEVELS)) / (LEVELS - 1)
            im.putpixel((x, y), (FLAT if flat else lerp(TOP, BOT, q)) + (255,))
    edge = tuple(int(c * 0.8) for c in BOT) + (255,)
    for i in range(n):
        im.putpixel((i, 0), edge)
        im.putpixel((0, i), edge)
    return im


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for n in SIZES:
        p = os.path.join(OUT_DIR, "vitrin_%d.png" % n)
        vitrin(n).save(p)
        vitrin(n, True).save(os.path.join(OUT_DIR, "vitrin_duz_%d.png" % n))
        print(p)
