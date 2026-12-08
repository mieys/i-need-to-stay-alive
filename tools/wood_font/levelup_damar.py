from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT.parent / "yedek_arayuz_2026-12-08" / "levelup_orijinal"
DST = ROOT / "assets" / "ui" / "game"
TILE = ROOT / "assets" / "ui" / "panel_doku" / "ahsap_damar_paket_3x.png"
DARK = 0.75

mask = Image.open(TILE).convert("RGBA")
mp = mask.load()
tw, th = mask.size
for i in range(1, 5):
    name = f"levelup_row_{i}.png"
    im = Image.open(SRC / name).convert("RGBA")
    px = im.load()
    counts = {}
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            if c[3] == 255:
                counts[c] = counts.get(c, 0) + 1
    fill = max(counts, key=counts.get)
    ox, oy = (i * 39) % tw, (i * 21) % th
    n = 0
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y] != fill or mp[(x + ox) % tw, (y + oy) % th][3] == 0:
                continue
            r, g, b, a = px[x, y]
            px[x, y] = (round(r * DARK), round(g * DARK), round(b * DARK), a)
            n += 1
    im.save(DST / name)
    print(name, "dolgu", fill, "damar px", n)
