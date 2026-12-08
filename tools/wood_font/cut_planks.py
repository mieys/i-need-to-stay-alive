import argparse
import colorsys
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "ui" / "wood_plank"
K = 2
RECTS = {
    "pill": (289, 1057, 383, 1088),
    "pill_dark": (289, 1089, 383, 1120),
    "sq": (418, 1057, 510, 1088),
    "sq_dark": (418, 1089, 510, 1120),
}
TONES = {
    "orijinal": None,
    "panel": (30.0, 1.0),
    "ceviz": (30.0, 0.7),
    "mese": (36.0, 0.9),
    "canli1": (30.0, 1.3),
    "canli2": (30.0, 1.6),
    "sicak": (24.0, 1.4),
}


def luma(r, g, b):
    return 0.299 * r + 0.587 * g + 0.114 * b


def recolor(img, hue_deg, sat_k):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s < 0.06:
                continue
            nr, ng, nb = colorsys.hsv_to_rgb(hue_deg / 360.0, min(1.0, s * sat_k), v)
            y0, y1 = luma(r, g, b) / 255, luma(nr, ng, nb)
            k = y0 / y1 if y1 > 0 else 1.0
            px[x, y] = tuple(max(0, min(255, round(c * k * 255))) for c in (nr, ng, nb)) + (a,)
    return img


ap = argparse.ArgumentParser()
ap.add_argument("--src", default=r"C:/Users/perva/Desktop/Wooden Pixel Art GUI 32x32.png")
ap.add_argument("--tone", default="sicak", choices=list(TONES))
ap.add_argument("--koyu", type=float, default=0.6)
args = ap.parse_args()

OUT.mkdir(parents=True, exist_ok=True)
im = Image.open(args.src).convert("RGBA")
for name, r in RECTS.items():
    c = im.crop(r)
    if TONES[args.tone]:
        c = recolor(c, *TONES[args.tone])
    if args.koyu != 1.0:
        cp = c.load()
        for y in range(c.height):
            for x in range(c.width):
                r0, g0, b0, a0 = cp[x, y]
                cp[x, y] = (round(r0 * args.koyu), round(g0 * args.koyu), round(b0 * args.koyu), a0)
    c.resize((c.width * K, c.height * K), Image.NEAREST).save(OUT / f"{name}.png")

GRAIN_RECT = (459, 658, 491, 690)
GRAIN_LINE = (125, 67, 61)
GRAIN_INK = (20, 14, 9, 110)
GRAIN_INK_LIGHT = (62, 43, 27, 77)
g = im.crop(GRAIN_RECT)
gp = g.load()
tile = Image.new("RGBA", g.size, (0, 0, 0, 0))
tp = tile.load()
for y in range(g.height):
    for x in range(g.width):
        if gp[x, y][:3] == GRAIN_LINE:
            tp[x, y] = GRAIN_INK
grain_out = OUT.parent / "panel_doku" / "ahsap_damar_paket.png"
tile.resize((tile.width * K, tile.height * K), Image.NEAREST).save(grain_out)
tile.resize((tile.width * 3, tile.height * 3), Image.NEAREST).save(grain_out.with_name("ahsap_damar_paket_3x.png"))
light = Image.new("RGBA", g.size, (0, 0, 0, 0))
light.putdata([GRAIN_INK_LIGHT if px[3] else (0, 0, 0, 0) for px in tile.getdata()])
light.resize((light.width * 3, light.height * 3), Image.NEAREST).save(grain_out.with_name("ahsap_damar_paket_acik_3x.png"))
print("damar", grain_out.name, tile.size)
