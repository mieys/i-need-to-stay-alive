from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
SRC = HERE / "kaynak"
OUT = HERE / "img"

M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
               [0.2119034982, 0.6806995451, 0.1073969566],
               [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
               [1.9779984951, -2.4285922050, 0.4505937099],
               [0.0259040371, 0.7827717662, -0.8086757660]])
M1i, M2i = np.linalg.inv(M1), np.linalg.inv(M2)

VARIANTS = [
    ("koyu", "Lacivert-mor (referansa en yakın)", 0.20, 0.62, 276, 0.150),
    ("orta", "Orta mavi-mor", 0.30, 0.62, 272, 0.130),
    ("acik", "Açık mavi-mor", 0.42, 0.55, 270, 0.105),
]
ALPHA = 0.78


def to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def rgb_to_lab(rgb):
    return np.cbrt(to_lin(rgb) @ M1.T) @ M2.T


def lab_to_rgb(lab):
    return to_srgb(((lab @ M2i.T) ** 3) @ M1i.T)


def sm(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def brown_w(lab):
    L = lab[..., 0]
    C = np.hypot(lab[..., 1], lab[..., 2])
    h = np.degrees(np.arctan2(lab[..., 2], lab[..., 1])) % 360
    hue = sm(18, 32, h) * (1 - sm(95, 110, h))
    grey = 1 - sm(0.004, 0.010, C)
    dark = 1 - sm(0.16, 0.24, L)
    chroma = sm(0.006, 0.014, C) * (1 - sm(0.095, 0.12, C))
    light = 1 - sm(0.60, 0.68, L)
    return np.clip(hue * chroma * light + grey * dark * (1 - sm(0.30, 0.36, L)) * 0.0, 0, 1)


def diff_mask(a, b, thr=6 / 255):
    m = (np.abs(a - b).max(-1) > thr).astype(np.uint8) * 255
    im = Image.fromarray(m).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1))
    return np.asarray(im).astype(np.float64) / 255.0


def flatten_L(L, w):
    u8 = Image.fromarray((np.clip(L, 0, 1) * 255 + 0.5).astype(np.uint8))
    med = np.asarray(u8.filter(ImageFilter.MedianFilter(9))).astype(np.float64) / 255.0
    med = np.asarray(Image.fromarray((med * 255 + 0.5).astype(np.uint8)).filter(ImageFilter.MedianFilter(5))).astype(np.float64) / 255.0
    d = np.abs(L - med)
    keep = sm(0.045, 0.075, d)
    flat = med * (1 - keep) + L * keep
    return L * (1 - w) + flat * w


def load(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float64) / 255.0


def recolor(rgb, w, world, var):
    _k, _n, base, gain, hue, chroma = var
    lab = rgb_to_lab(rgb)
    L = flatten_L(lab[..., 0], w)
    Ln = base + (L - 0.10) * gain
    Ln = np.clip(Ln, 0.05, 0.92)
    C = chroma * sm(0.04, 0.35, Ln) * (1 - 0.45 * sm(0.55, 0.85, Ln))
    hr = np.radians(hue)
    new = lab_to_rgb(np.stack([Ln, C * np.cos(hr), C * np.sin(hr)], -1))
    if world is not None:
        new = new * ALPHA + world * (1 - ALPHA)
    m = w[..., None]
    return rgb * (1 - m) + new * m


def save(img, name):
    im = Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(OUT / f"{name}.webp", quality=92, method=6)


def lobby_world(shape):
    bg = Image.open(HERE / "a" / "menu_bg.png").convert("RGB").resize((shape[1], shape[0]), Image.NEAREST)
    bg = bg.filter(ImageFilter.GaussianBlur(14))
    return np.asarray(bg).astype(np.float64) / 255.0 * 0.45


def main():
    OUT.mkdir(exist_ok=True)
    jobs = []
    rgb = load(SRC / "lobi.webp")
    w = brown_w(rgb_to_lab(rgb))
    keep = np.ones(w.shape)
    keep[228:330, 62:160] = 0.0
    jobs.append(("lobi", rgb, w * keep, lobby_world(rgb.shape)))
    for scr in ["secim", "seviye", "pazar"]:
        rgb = load(SRC / f"{scr}.png")
        w = brown_w(rgb_to_lab(rgb))
        wp = SRC / f"{scr}_dunya.png"
        world = None
        if wp.exists():
            world = load(wp)
            w = w * diff_mask(rgb, world)
        ip = SRC / f"{scr}_ikonsuz.png"
        if ip.exists():
            w = w * (1 - diff_mask(rgb, load(ip)))
        jobs.append((scr, rgb, w, world))
    for name, rgb, w, world in jobs:
        save(rgb, f"{name}_orijinal")
        for var in VARIANTS:
            save(recolor(rgb, w, world, var), f"{name}_{var[0]}")
        print("ok", name)


main()
