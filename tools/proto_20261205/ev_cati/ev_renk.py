"""Ada evi çatı renk prototipleri: oyun içi ekran görüntüsünde yalnız çatı piksellerini OKLCh'de yeniden renklendirir.
Parlaklık (L) korunur -> gölge/kontur/desen aynı kalır; ton ve doygunluk değişir."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SRC = sys.argv[1]
OUT = sys.argv[2]

im = np.array(Image.open(SRC).convert("RGB")).astype(np.float64) / 255.0


def srgb_to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin_to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
               [0.2119034982, 0.6806995451, 0.1073969566],
               [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
               [1.9779984951, -2.4285922050, 0.4505937099],
               [0.0259040371, 0.7827717662, -0.8086757660]])


def to_oklab(rgb):
    lms = srgb_to_lin(rgb) @ M1.T
    return np.cbrt(lms) @ M2.T


def from_oklab(lab):
    lms = (lab @ np.linalg.inv(M2).T) ** 3
    return lin_to_srgb(lms @ np.linalg.inv(M1).T)


lab = to_oklab(im)
L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
C = np.hypot(a, b)
H = np.degrees(np.arctan2(b, a)) % 360

# Çatı maskesi: ev kutusu içinde kızıl-bordo pikseller (HSV ton 318-360, doygun). Duvar kahvesi (ton 2-30) dışarıda kalır.
import colorsys
hsv = np.zeros_like(im)
flat = im.reshape(-1, 3)
hv = np.array([colorsys.rgb_to_hsv(*p) for p in map(tuple, np.unique(flat, axis=0))])
uniq = np.unique(flat, axis=0)
lut = {tuple(np.round(u * 255).astype(int)): h for u, h in zip(uniq, hv)}
keys = np.round(im * 255).astype(int)
HSV = np.array([lut[tuple(k)] for k in keys.reshape(-1, 3)]).reshape(im.shape)
hh, ss = HSV[..., 0] * 360, HSV[..., 1]
box = np.zeros(im.shape[:2], bool)
box[80:392, 280:650] = True
roof = box & ((hh >= 318) | ((hh < 8) & (ss > 0.58))) & (ss > 0.3)
# Duvar (ahşap) maskesi - ortak hafif uyum ayarı için
wall = box & (hh < 32) & (ss > 0.3) & ~roof
print("çatı px:", roof.sum(), "duvar px:", wall.sum())

roof_h0 = np.degrees(np.arctan2(b[roof].mean(), a[roof].mean())) % 360
print("çatı ort. OKLCh ton:", round(roof_h0, 1), "C:", round(C[roof].mean(), 3))


def recolor(mask, hue, c_mul, l_mul=1.0, hue_spread=0.5, l_add=0.0):
    out = lab.copy()
    dh = ((H - roof_h0 + 180) % 360) - 180
    nh = np.radians(hue + dh * hue_spread)
    nc = C * c_mul
    nl = L * l_mul + l_add
    out[..., 0] = np.where(mask, nl, L)
    out[..., 1] = np.where(mask, nc * np.cos(nh), a)
    out[..., 2] = np.where(mask, nc * np.sin(nh), b)
    return out


def wall_tune(lab_in, mask):
    """Duvar: turuncu ahşabı hafif söndür (doygunluk x0.85) - bütün seçeneklerde aynı."""
    out = lab_in.copy()
    out[..., 1] = np.where(mask, lab_in[..., 1] * 0.85, lab_in[..., 1])
    out[..., 2] = np.where(mask, lab_in[..., 2] * 0.85, lab_in[..., 2])
    return out


VARIANTS = [
    ("A  Sönük Bordo", "aynı ton, doygunluk yarıya - en az değişiklik", dict(hue=roof_h0, c_mul=0.52, l_mul=0.95)),
    ("B  Pas Kiremit", "toprak/kiremit, ahşapla aynı aile", dict(hue=42, c_mul=0.62, l_mul=0.97)),
    ("C  Arduvaz", "soğuk mavi-gri taş, kuyuyla eş", dict(hue=235, c_mul=0.30, l_mul=1.0)),
    ("D  Yosunlu Şindıra", "koyu yosun yeşili, adaya gömülür", dict(hue=150, c_mul=0.50, l_mul=0.92)),
]

crop = (190, 70, 770, 400)  # x0, y0, x1, y1
cw, ch = crop[2] - crop[0], crop[3] - crop[1]
pad, lab_h = 10, 34
cols, rows = 3, 2
sheet = Image.new("RGB", (cols * cw + (cols + 1) * pad, rows * (ch + lab_h) + (rows + 1) * pad), (24, 26, 30))
dr = ImageDraw.Draw(sheet)
try:
    fb = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 17)
    fs = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 13)
except OSError:
    fb = fs = ImageFont.load_default()

panels = [("Şu an", "parlak kızıl-bordo", im)]
for name, desc, kw in VARIANTS:
    o = wall_tune(recolor(roof, **kw), wall)
    panels.append((name, desc, from_oklab(o)))
    Image.fromarray((np.clip(from_oklab(o), 0, 1) * 255).round().astype(np.uint8)).save(OUT.replace(".png", "_" + name[0] + ".png"))

for i, (name, desc, arr) in enumerate(panels):
    cx, cy = i % cols, i // cols
    x = pad + cx * (cw + pad)
    y = pad + cy * (ch + lab_h + pad)
    tile = Image.fromarray((np.clip(arr, 0, 1) * 255).round().astype(np.uint8)).crop(crop)
    sheet.paste(tile, (x, y + lab_h))
    dr.text((x + 2, y + 1), name, fill=(240, 232, 214), font=fb)
    dr.text((x + 2, y + 19), desc, fill=(170, 170, 160), font=fs)

# 6. hücre: renk şeritleri (çatının ışık->gölge rampası)
x = pad + 2 * (cw + pad)
y = pad + 1 * (ch + lab_h + pad)
dr.text((x + 2, y + 1), "Çatı rampaları (açık -> koyu)", fill=(240, 232, 214), font=fb)
rl = np.unique(np.round(im[roof] * 255).astype(int), axis=0)
order = np.argsort(-(rl @ [0.3, 0.59, 0.11]))
rl = rl[order][:8]
for j, (name, desc, arr) in enumerate(panels):
    yy = y + lab_h + 8 + j * 56
    dr.text((x + 2, yy + 14), name.split("  ")[0], fill=(220, 220, 210), font=fb)
    vals = []
    for r in rl:
        m = roof & np.all(np.round(im * 255).astype(int) == r, axis=-1)
        vals.append(arr[m][0])
    for k, v in enumerate(vals):
        c = tuple((np.clip(v, 0, 1) * 255).round().astype(int))
        dr.rectangle([x + 64 + k * 60, yy, x + 64 + k * 60 + 56, yy + 46], fill=c)
sheet.save(OUT)
print("kaydedildi", OUT, sheet.size)
