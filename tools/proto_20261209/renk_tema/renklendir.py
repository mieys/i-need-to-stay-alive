import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

HERE = Path(__file__).parent
OUT = HERE / "out"
SITE = HERE / "site" / "img"

VARIANTS = [
    ("orijinal", "Şu anki (kahve)", None, 1.0, 1.0),
    ("yosun", "Yosun yeşili", 128, 0.85, 1.0),
    ("orman", "Orman yeşili", 150, 0.95, 1.0),
    ("zumrut", "Zümrüt", 168, 1.0, 1.0),
    ("deniz", "Deniz (petrol)", 195, 1.0, 1.0),
    ("celik", "Çelik mavisi", 235, 0.75, 1.0),
    ("gece", "Gece mavisi", 262, 1.05, 1.0),
    ("mor", "Mor", 295, 1.0, 1.0),
    ("erik", "Erik", 325, 1.0, 1.0),
    ("gul", "Gül pembesi", 350, 1.05, 1.0),
    ("arduvaz", "Arduvaz (mavi-gri)", 245, 0.35, 1.0),
    ("tas", "Taş grisi", 0, 0.0, 1.0),
    ("komur", "Kömür (koyu gri)", 0, 0.0, 0.82),
]

M1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
               [0.2119034982, 0.6806995451, 0.1073969566],
               [0.0883024619, 0.2817188376, 0.6299787005]])
M2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
               [1.9779984951, -2.4285922050, 0.4505937099],
               [0.0259040371, 0.7827717662, -0.8086757660]])
M1i = np.linalg.inv(M1)
M2i = np.linalg.inv(M2)


def to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def to_srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def rgb_to_lab(rgb):
    lms = to_lin(rgb) @ M1.T
    return np.cbrt(lms) @ M2.T


def lab_to_rgb(lab):
    lms = (lab @ M2i.T) ** 3
    return to_srgb(lms @ M1i.T)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def brown_mask(lab):
    L = lab[..., 0]
    C = np.hypot(lab[..., 1], lab[..., 2])
    h = np.degrees(np.arctan2(lab[..., 2], lab[..., 1])) % 360
    hue_w = smooth(22, 36, h) * (1 - smooth(92, 108, h))
    chroma_w = smooth(0.006, 0.016, C)
    light_w = 1 - smooth(0.62, 0.70, L)
    return hue_w * chroma_w * light_w


def recolor(rgb, mask, hue, ck, lk):
    lab = rgb_to_lab(rgb)
    L = lab[..., 0]
    C = np.hypot(lab[..., 1], lab[..., 2])
    hr = np.radians(hue)
    C2 = C * ck
    new = np.stack([L * lk, C2 * np.cos(hr), C2 * np.sin(hr)], -1)
    out = lab_to_rgb(new)
    m = (mask * brown_mask(lab))[..., None]
    return rgb * (1 - m) + out * m


def ui_mask(full, world):
    d = np.abs(full - world).max(-1)
    m = (d > 6 / 255).astype(np.uint8) * 255
    im = Image.fromarray(m).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1))
    return np.asarray(im).astype(np.float64) / 255.0


def main():
    if "--probe" in sys.argv:
        for hx in ["#140e09", "#1a110a", "#20150d", "#271a11", "#342316", "#3e2b1c", "#4b3320", "#553623",
                   "#5a4734", "#6a4a30", "#86623f", "#ad8550", "#c4b090", "#f0c070", "#6a4416", "#f3e6cc"]:
            c = np.array([int(hx[i:i + 2], 16) / 255 for i in (1, 3, 5)])
            lab = rgb_to_lab(c[None])[0]
            print(hx, "L=%.2f C=%.3f h=%.0f w=%.2f" % (lab[0], np.hypot(lab[1], lab[2]),
                  np.degrees(np.arctan2(lab[2], lab[1])) % 360, brown_mask(lab[None])[0]))
        return
    SITE.mkdir(parents=True, exist_ok=True)
    for scr in ["secim", "seviye", "pazar"]:
        full = np.asarray(Image.open(OUT / f"{scr}.png").convert("RGB")).astype(np.float64) / 255.0
        wpath = OUT / f"{scr}_dunya.png"
        mask = ui_mask(full, np.asarray(Image.open(wpath).convert("RGB")).astype(np.float64) / 255.0) if wpath.exists() else np.ones(full.shape[:2])
        ipath = OUT / f"{scr}_ikonsuz.png"
        if ipath.exists():
            mask = mask * (1.0 - ui_mask(full, np.asarray(Image.open(ipath).convert("RGB")).astype(np.float64) / 255.0))
        for key, _name, hue, ck, lk in VARIANTS:
            img = full if hue is None else recolor(full, mask, hue, ck, lk)
            Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(SITE / f"{scr}_{key}.webp", quality=90, method=6)
            small = Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).resize((480, 270), Image.LANCZOS)
            small.save(SITE / f"{scr}_{key}_k.webp", quality=85, method=6)
        print("ok", scr)


main()
