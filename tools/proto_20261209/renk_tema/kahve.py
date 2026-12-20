import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
_src = (HERE / "renklendir.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(HERE / "renklendir.py")}
exec(_src, G)
rgb_to_lab, lab_to_rgb, brown_mask, ui_mask = G["rgb_to_lab"], G["lab_to_rgb"], G["brown_mask"], G["ui_mask"]

OUT = HERE / "out"
SITE = HERE / "site_kahve" / "img"

VARIANTS = [
    ("orijinal", "Şu anki", 0, 1.0, 1.0),
    ("ceviz", "Sıcak ceviz", 6, 1.45, 1.0),
    ("cikolata", "Koyu çikolata", -2, 1.1, 0.86),
    ("maun", "Kızıl maun", -14, 1.3, 0.97),
    ("mese", "Bal meşesi", 12, 1.15, 1.08),
    ("toprak", "Toprak (umber)", 20, 0.9, 1.0),
    ("vizon", "Vizon (gri-kahve)", 8, 0.55, 1.0),
    ("espresso", "Espresso", 0, 0.8, 0.8),
]


def shift(rgb, mask, dh, ck, lk):
    lab = rgb_to_lab(rgb)
    L = lab[..., 0]
    C = np.hypot(lab[..., 1], lab[..., 2])
    h = np.arctan2(lab[..., 2], lab[..., 1]) + np.radians(dh)
    new = np.stack([L * lk, C * ck * np.cos(h), C * ck * np.sin(h)], -1)
    out = lab_to_rgb(new)
    m = (mask * brown_mask(lab))[..., None]
    return rgb * (1 - m) + out * m


def load(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float64) / 255.0


def main():
    SITE.mkdir(parents=True, exist_ok=True)
    for scr in ["secim", "seviye", "pazar"]:
        full = load(OUT / f"{scr}.png")
        mask = np.ones(full.shape[:2])
        if (OUT / f"{scr}_dunya.png").exists():
            mask = ui_mask(full, load(OUT / f"{scr}_dunya.png"))
        if (OUT / f"{scr}_ikonsuz.png").exists():
            mask = mask * (1.0 - ui_mask(full, load(OUT / f"{scr}_ikonsuz.png")))
        for key, _n, dh, ck, lk in VARIANTS:
            img = full if key == "orijinal" else shift(full, mask, dh, ck, lk)
            im = Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8))
            im.save(SITE / f"{scr}_{key}.webp", quality=90, method=6)
            im.resize((480, 270), Image.LANCZOS).save(SITE / f"{scr}_{key}_k.webp", quality=85, method=6)
        print("ok", scr)
    base = np.array([[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for h in ["#271a11", "#4b3320", "#86623f"]])
    sw = []
    for key, n, dh, ck, lk in VARIANTS:
        c = shift(base[None], np.ones((1, 3)), dh, ck, lk)[0]
        sw.append([key, n, ["#%02x%02x%02x" % tuple((np.clip(x, 0, 1) * 255 + 0.5).astype(int)) for x in c]])
    (HERE / "site_kahve" / "renkler.json").write_text(json.dumps(sw, ensure_ascii=False), encoding="utf8")
    print(json.dumps(sw, ensure_ascii=False))


main()
