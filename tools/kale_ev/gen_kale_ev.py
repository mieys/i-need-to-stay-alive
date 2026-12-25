import os
import re
import xml.etree.ElementTree as ET

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
HARITA = os.path.join(ROOT, "harita")
EVI = os.path.join(HARITA, "Ev içi")
OUT_DIR = os.path.join(EVI, "kale")
SRC_TMX = os.path.join(HERE, "hamam_ev_ici_kaynak.xml")
OUT_TMX = os.path.join(HARITA, "kale_ev_ici.tmx")
T = 16
DESK_CELL = (27, 6)
DESK_SIZE = (96, 64)
CANDLE_CELL = (31, 7)
CANDLE_GID_IN_SHEET = 0
ARMCHAIR_CELLS = [(x, y) for x in (26, 27) for y in (8, 9, 10)]
ARMCHAIR_TILES = {10 * 14 + 1, 10 * 14 + 2, 11 * 14 + 1, 11 * 14 + 2, 12 * 14 + 1, 12 * 14 + 2}


def sheet(name):
    return Image.open(os.path.join(EVI, name)).convert("RGBA")


def cut(name, box):
    im = sheet(name).crop(box)
    return im.crop(im.getbbox())


def biggest_part(im):
    px = im.load()
    left = {(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3] > 0}
    parts = []
    while left:
        stack = [left.pop()]
        part = [stack[0]]
        while stack:
            x, y = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy)
                    if n in left:
                        left.remove(n)
                        stack.append(n)
                        part.append(n)
        parts.append(part)

    def blue(part):
        return sum(1 for p in part if px[p][2] > px[p][0] + 30)

    best = max(parts, key=blue)
    out = Image.new("RGBA", im.size)
    for p in best:
        out.putpixel(p, px[p])
    return out.crop(out.getbbox())


def counter():
    u = sheet("Taverna_esyalari.png").crop((128, 34, 290, 92))
    u = u.crop(u.getbbox())
    u.paste((0, 0, 0, 0), (14, 0, u.width - 14, 29))
    out = Image.new("RGBA", (90, u.height))
    out.alpha_composite(u.crop((0, 0, 45, u.height)), (0, 0))
    out.alpha_composite(u.crop((u.width - 45, 0, u.width, u.height)), (45, 0))
    cap = out.crop((0, 0, 14, 4))
    out.paste((0, 0, 0, 0), (0, 0, 14, 16))
    out.alpha_composite(cap, (0, 12))
    return out


def desk_sheet():
    out = Image.new("RGBA", DESK_SIZE)
    out.alpha_composite(counter(), (4, 2))

    def put(im, x, bottom):
        out.alpha_composite(im, (x, bottom - im.height))

    scrolls = cut("Taverna_esyalari.png", (4, 247, 50, 268)).crop((0, 0, 30, 19))
    put(scrolls, 17, 47)
    long_sword = cut("Interior.png", (100, 386, 140, 397))
    put(long_sword, 47, 39)
    short_sword = cut("Interior.png", (100, 370, 126, 381))
    put(short_sword.transpose(Image.FLIP_LEFT_RIGHT), 53, 47)
    put(cut("Avci_esyalari.png", (133, 197, 142, 236)), 84, 38)
    put(cut("Taverna_esyalari.png", (212, 272, 228, 300)), 5, 40)
    return out


def tsx(path, name, image, w, h):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<tileset version="1.10" tiledversion="1.12.2" name="{name}" tilewidth="16" tileheight="16" '
                f'tilecount="{(w // T) * (h // T)}" columns="{w // T}">\n'
                f' <image source="{image}" width="{w}" height="{h}"/>\n</tileset>\n')


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    desk = desk_sheet()
    desk.save(os.path.join(OUT_DIR, "Komuta_tezgahi.png"))
    tsx(os.path.join(OUT_DIR, "Komuta_tezgahi.tsx"), "Komuta_tezgahi", "Komuta_tezgahi.png", *DESK_SIZE)

    text = open(SRC_TMX, encoding="utf-8").read()
    root = ET.fromstring(text.encode("utf-8"))
    width = int(root.get("width"))
    sets = [(int(t.get("firstgid")), t.get("source")) for t in root.findall("tileset")]
    gid_of = {src: first for first, src in sets}
    last_first, last_src = max(sets)
    last_count = int(ET.parse(os.path.join(HARITA, last_src)).getroot().get("tilecount"))
    desk_first = last_first + last_count
    interior_first = gid_of["Ev içi/Interior.tsx"]
    candle = gid_of["Ev içi/Candles.tsx"] + CANDLE_GID_IN_SHEET

    layers = {}
    for lay in root.findall("layer"):
        layers[lay.get("name")] = [int(v) for v in lay.find("data").text.replace("\n", "").split(",") if v]

    removed = 0
    for x, y in ARMCHAIR_CELLS:
        for name, data in layers.items():
            if data[y * width + x] - interior_first in ARMCHAIR_TILES:
                data[y * width + x] = 0
                removed += 1
    assert removed == 6, "koltuk karoları bulunamadı: %d" % removed

    cols = DESK_SIZE[0] // T
    cells = []
    for j in range(DESK_SIZE[1] // T):
        for i in range(cols):
            if desk.crop((i * T, j * T, i * T + T, j * T + T)).getbbox():
                cells.append(((DESK_CELL[1] + j) * width + DESK_CELL[0] + i, desk_first + j * cols + i))
    desk_layer = next(n for n in ("ekstra", "ekstra 2") if all(layers[n][at] == 0 for at, _ in cells))
    for at, gid in cells:
        layers[desk_layer][at] = gid

    for j in range(2):
        for i in range(2):
            at = (CANDLE_CELL[1] + j) * width + CANDLE_CELL[0] + i
            assert layers["Eşya üst"][at] == 0, "mum hücresi dolu"
            layers["Eşya üst"][at] = candle + j * 12 + i

    def csv(data):
        return ",\n".join(",".join(str(v) for v in data[r:r + width]) for r in range(0, len(data), width))

    for name, data in layers.items():
        pat = r'(<layer id="\d+" name="%s"[^>]*>\s*<data encoding="csv">\n).*?(\n</data>)' % re.escape(name)
        text, n = re.subn(pat, lambda m: m.group(1) + csv(data) + m.group(2), text, count=1, flags=re.S)
        assert n == 1, "katman yazılamadı: " + name
    line = ' <tileset firstgid="%d" source="Ev içi/kale/Komuta_tezgahi.tsx"/>\n' % desk_first
    text = text.replace(" <layer ", line + " <layer ", 1)
    with open(OUT_TMX, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("yazildi:", OUT_TMX, "tezgah katmani:", desk_layer, "firstgid:", desk_first)


if __name__ == "__main__":
    build()
