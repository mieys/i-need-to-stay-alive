import sys
from pathlib import Path
from PIL import Image

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else r"C:/Users/perva/Desktop/Wooden font v1")
OUT = Path(__file__).resolve().parents[2] / "assets" / "fonts" / "wood"
PREVIEW = Path(sys.argv[2]) if len(sys.argv) > 2 else None

CW, CH, PAD = 15, 25, 5
NCH = CH + PAD
ROWS = ["ABCDEFGHIJKL", "MNOPQRSTUVWX", "YZ1234567890", "abcdefghijkl", "mnopqrstuvwx", "yz:"]

DOTS = ["x11xx11x", "12411241", "15511551", "x66xx66x"]
DOT = ["x11x", "1241", "1551", "x66x"]
BREVE = ["11xxxx11", "131xx131", "13311331", "15555551", "61111116", "x666666x"]
CEDILLA = ["xx1231", "xx1241", "111551", "155516", "61116x", "x666xx"]

EXTRA = {
    "Ç": ("C", [(CEDILLA, 3, 19 + PAD)]),
    "Ş": ("S", [(CEDILLA, 3, 19 + PAD)]),
    "ç": ("c", [(CEDILLA, 3, 19 + PAD)]),
    "ş": ("s", [(CEDILLA, 3, 19 + PAD)]),
    "Ğ": ("G", [(BREVE, 3, 0)]),
    "ğ": ("g", [(BREVE, 3, 4)]),
    "Ö": ("O", [(DOTS, 3, 2)]),
    "Ü": ("U", [(DOTS, 3, 2)]),
    "ö": ("o", [(DOTS, 3, 6)]),
    "ü": ("u", [(DOTS, 3, 6)]),
    "İ": ("I", [(DOT, 4, 2)]),
}

PUNCT = {
    "-": ["x1111111x", "123444321", "155555551", "x6111116x", "xx66666xx"],
    ".": ["x11x", "1221", "1241", "1551", "6116", "x66x"],
    ",": ["x11x", "1221", "1241", "1551", "6151", "x116", "x66x"],
    "!": ["x11x", "1221", "1231", "1241", "1231", "1231", "1241", "1231", "1551", "6116",
          "x66x", "x11x", "1241", "1551", "6116", "x66x"],
    "?": ["xx111111x", "x12222221", "123344431", "155511551", "6111x1241", "x666x1231",
          "xxxx12351", "xxx12351x", "xxx1241xx", "xxx1551xx", "xxx6116xx", "xxxx66xxx",
          "xxx111xxx", "xxx1241xx", "xxx1551xx", "xxx6116xx", "xxxx66xxx"],
    "'": ["x11x", "1221", "1241", "1551", "6116", "x66x"],
    "(": ["xxx111", "xx1221", "x12416", "x1231x", "1231xx", "1241xx", "1231xx", "1231xx",
          "1241xx", "1231xx", "x1231x", "x15511", "xx6551", "xxx611", "xxxx66"],
    ")": ["111xxx", "1221xx", "61421x", "x1231x", "xx1231", "xx1241", "xx1231", "xx1231",
          "xx1241", "xx1231", "x1231x", "11551x", "1556xx", "116xxx", "66xxxx"],
    "/": ["xxxxx111", "xxxx1231", "xxxx1241", "xxx1231x", "xxx1241x", "xx1231xx", "xx1241xx",
          "x1231xxx", "x1241xxx", "1231xxxx", "1551xxxx", "6116xxxx", "x66xxxxx"],
    "·": DOT,
}
PUNCT_TOP = {"-": 10, ".": 14, ",": 14, "!": 4, "?": 3, "'": 2, "(": 3, ")": 3, "/": 7, "·": 11}


def stamp(cell, pat, ox, oy):
    for j, row in enumerate(pat):
        for i, ch in enumerate(row):
            x, y = ox + i, oy + j
            if not (0 <= x < CW and 0 <= y < NCH):
                continue
            if ch == "x":
                continue
            cell[y][x] = int(ch)


def build(src_name):
    im = Image.open(SRC / src_name)
    px = im.load()
    glyphs = {}
    for r, chars in enumerate(ROWS):
        for c, ch in enumerate(chars):
            cell = [[0] * CW for _ in range(NCH)]
            for y in range(CH):
                for x in range(CW):
                    cell[y + PAD][x] = px[c * CW + x, r * CH + y]
            glyphs[ch] = cell
    i_cell = [row[:] for row in glyphs["i"]]
    for y in range(PAD, PAD + 8):
        i_cell[y] = [0] * CW
    stamp(i_cell, ["x11x"], 1, PAD + 8)
    glyphs["ı"] = i_cell
    for ch, (base, marks) in EXTRA.items():
        cell = [row[:] for row in glyphs[base]]
        for pat, ox, oy in marks:
            stamp(cell, pat, ox, oy)
        glyphs[ch] = cell
    for ch, pat in PUNCT.items():
        cell = [[0] * CW for _ in range(NCH)]
        stamp(cell, pat, 1, PUNCT_TOP[ch] + PAD)
        glyphs[ch] = cell
    return im, glyphs


PALETTES = {
    "cream": ["20150d", "f3e6cc", "f3e6cc", "e6d4b2", "c4b090", "140e09", "140e09"],
    "gold": ["20150d", "f6d27e", "f0c070", "f0c070", "c0803a", "140e09", "140e09"],
    "red": ["20150d", "f09a80", "f09a80", "e08872", "b0604c", "140e09", "140e09"],
    "dark": ["24160a", "3a2614", "24160a", "24160a", "24160a", "b07a32", "b07a32"],
}


def palette(hexes, k):
    pal = [0, 0, 0]
    for n, h in enumerate(hexes):
        c = [int(h[j:j + 2], 16) for j in (0, 2, 4)]
        if 1 <= n <= 4:
            c = [int(v * k) for v in c]
        pal += c
    return pal + [0] * (768 - len(pal))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    im, glyphs = build("Wood.png")
    order = "".join(glyphs.keys())
    cols = 16
    rows = (len(order) + cols - 1) // cols
    sheet = Image.new("P", (cols * CW, rows * NCH), 0)
    sp = sheet.load()
    for k, ch in enumerate(order):
        cx, cy = (k % cols) * CW, (k // cols) * NCH
        cell = glyphs[ch]
        for y in range(NCH):
            for x in range(CW):
                sp[cx + x, cy + y] = cell[y][x]
    sheet.info["transparency"] = 0
    for name, hexes in PALETTES.items():
        for suffix, k in (("", 1.0), ("_pressed", 0.85)):
            sheet.putpalette(palette(hexes, k))
            sheet.convert("RGBA").save(OUT / f"{name}{suffix}.png")
    if PREVIEW:
        prev = Image.new("RGBA", (sheet.width, sheet.height * 4), (58, 40, 28, 255))
        for n, name in enumerate(PALETTES):
            sheet.putpalette(palette(PALETTES[name], 1.0))
            prev.alpha_composite(sheet.convert("RGBA"), (0, n * sheet.height))
        prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(PREVIEW)
    print(order, len(order))


main()
