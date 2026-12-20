"""Mavi Küre (Yin Yang Kitabı'nın yerine geçen küre) efekt prototipleri - oyuna bağlı DEĞİL.

kure_mor.png (kullanıcının mor küresi, Masaüstü/yinyang yeni.png kopyası) -> out/kure_mavi.png (mavi tonlar, yapraklar aynı)
template.html + gerçek sprite'lar (Oakley / Elara / Goblin 1) + gerçek harita yakalaması -> index.html
"""
import base64, colorsys, io, json, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(HERE, "out")
SRC = {
    "oidle": "assets/characters/oakley/sheets/idle.png",
    "eidle": "assets/characters/elara/sheets/idle.png",
    "gob": "visuals/Yaratıklar/Tüm Yaratıklar/Goblin 1/PNG/Goblin1/With_shadow/Walk0_with_shadow.png",
}
BG = "tools/dort_kose/out/tur/dogus_disarida.png"
BG_BOX = (545, 222, 845, 372)
# Mavi rampa: koyu gövde 222° (lacivert) -> açık gövde 190° (camgöbeği); pembe parlama -> buz beyazı
HUE_DARK, HUE_LIGHT, SAT = 222.0, 190.0, 0.95


def mavi(src):
    im = src.copy()
    p = im.load()
    govde = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            hd = h * 360
            if not (240 <= hd <= 305 and s > 0.15 and v > 0.3):
                continue
            pembe = hd >= 285
            t = 1.0 if pembe else max(0.0, min(1.0, (v - 0.34) / 0.66))
            ns = s * 0.9 if pembe else min(1.0, s * SAT)
            nr, ng, nb = colorsys.hsv_to_rgb((HUE_DARK + (HUE_LIGHT - HUE_DARK) * t) / 360, ns, v)
            p[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
            govde[(x, y)] = v
    return im, govde


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


os.makedirs(OUT, exist_ok=True)
mor = Image.open(os.path.join(HERE, "kure_mor.png")).convert("RGBA")
blue, govde = mavi(mor)
blue.save(os.path.join(OUT, "kure_mavi.png"))
cmp = Image.new("RGBA", (32 * 8 * 2 + 32, 32 * 8 + 16), (43, 58, 38, 255))
for i, im in enumerate((mor, blue)):
    big = im.resize((256, 256), Image.NEAREST)
    cmp.paste(big, (8 + i * 272, 8), big)
cmp.save(os.path.join(OUT, "kure_mor_mavi_x8.png"))

# gövde maskesi: [piksel indeksi, x, y, parlaklık, üst kenar mı]
mask = [[(y * 32 + x) * 4, x, y, round(v, 3), 0 if (x, y - 1) in govde else 1] for (x, y), v in sorted(govde.items(), key=lambda kv: (kv[0][1], kv[0][0]))]
A = {k: uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
A["bg"] = uri(Image.open(os.path.join(ROOT, BG)).convert("RGB").crop(BG_BOX))
A["orb"] = uri(blue)
A["mor"] = uri(mor)
A["mask"] = mask
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read().replace("__ASSETS__", json.dumps(A))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(html)
print(len(html), "bayt,", len(mask), "gövde pikseli")
