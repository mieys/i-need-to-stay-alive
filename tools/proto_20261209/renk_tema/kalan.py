import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
_src = (HERE / "renklendir.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(HERE / "renklendir.py")}
exec(_src, G)
rgb_to_lab, brown_mask, ui_mask = G["rgb_to_lab"], G["brown_mask"], G["ui_mask"]

D = HERE / (sys.argv[1] if len(sys.argv) > 1 else "out_mor")
OUTP = Path(sys.argv[2]) if len(sys.argv) > 2 else HERE / "kalan.png"


def load(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float64) / 255.0


tiles = []
for scr in ["ana_menu", "secim", "seviye", "pazar", "sandik", "envanter", "duraklat"]:
    f = D / f"{scr}.png"
    if not f.exists():
        continue
    full = load(f)
    m = np.ones(full.shape[:2])
    if (D / f"{scr}_dunya.png").exists():
        m = ui_mask(full, load(D / f"{scr}_dunya.png"))
    if (D / f"{scr}_ikonsuz.png").exists():
        m = m * (1 - ui_mask(full, load(D / f"{scr}_ikonsuz.png")))
    b = brown_mask(rgb_to_lab(full)) * m
    hit = b > 0.5
    print(f"{scr:10s} kalan kahve px: {int(hit.sum()):7d}")
    vis = full * 0.45
    vis[hit] = [1.0, 0.1, 0.9]
    tiles.append(Image.fromarray((vis * 255).astype(np.uint8)).resize((960, 540), Image.NEAREST))
sheet = Image.new("RGB", (1920, 540 * ((len(tiles) + 1) // 2)))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % 2) * 960, (i // 2) * 540))
sheet.save(OUTP)
