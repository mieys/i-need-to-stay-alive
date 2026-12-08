"""Zehirli Gonca / Filiz tohumu: Raven Fantasy Icons tohumlarinin (fa449 / fa460 / fa462) dili, kahverengi damla.

  python tools/gen_gonca_tohum.py [onizleme.png]

Cikti assets/fx/gonca: seed_loop.png (20 px kare x 11: 0-7 takla, 8 yerde, 9-10 filiz verir), seed_end.png (28 px kare x 4: kabuk parcalari).
"""
import math
import os
import sys

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fx", "gonca")
CELL = 20
END_CELL = 28
OUTLINE = (46, 28, 44, 255)


PAL = {"W": (255, 220, 153, 255), "L": (217, 140, 78, 255), "M": (163, 92, 52, 255), "D": (112, 58, 42, 255),
       "g": (128, 226, 72, 255), "G": (46, 150, 72, 255)}
FLAT = """
....MMMM....
.MMMLLLLMM..
MMLLWWLLLMMM
MLLLLLLMMMMM
DMMLMMMMMMD.
.DDMMMMDD...
...DDDD.....
"""
DIAG = """
........MM
.....MMMLM
...MMLLLMM
..MLLWLLM.
.MLLWLLMM.
MMLWLLMMD.
MLLLLMMMD.
MMLLMMMD..
DMMMMDD...
.DDDDD....
"""
SPROUTS = ["""
.g
G.
G.
""", """
gg..gg
.gGgG.
..G...
..G...
..G...
"""]


def art(text):
    rows = text.strip("\n").split("\n")
    im = Image.new("RGBA", (max(len(r) for r in rows), len(rows)))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != ".":
                im.putpixel((x, y), PAL[ch])
    return im


def outlined(im, color):
    out = im.copy()
    src, dst = im.load(), out.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and src[nx, ny][3]:
                    dst[x, y] = color
                    break
    return out


def centered(im, cell):
    box = im.getbbox()
    c = im.crop(box)
    out = Image.new("RGBA", (cell, cell))
    out.paste(c, ((cell - c.width) // 2, (cell - c.height) // 2))
    return out


def main():
    dark = OUTLINE
    diag = centered(art(DIAG), CELL)
    flat = centered(art(FLAT), CELL)
    frames = []
    for q in range(4):
        frames.append(outlined(flat.rotate(-90 * q), dark))
        frames.append(outlined(diag.rotate(-90 * (q + 1)), dark))
    lying = flat
    frames.append(outlined(lying, dark))
    top = lying.getbbox()[1]
    for text in SPROUTS:
        sprig = art(text)
        f = Image.new("RGBA", (CELL, CELL))
        f.alpha_composite(sprig, (CELL // 2 - sprig.width // 2, top - sprig.height + 1))
        f.alpha_composite(lying)
        frames.append(outlined(f, dark))

    sheet = Image.new("RGBA", (CELL * len(frames), CELL))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * CELL, 0))
    sheet.save(os.path.join(ROOT, "seed_loop.png"))

    cx = cy = (CELL - 1) / 2.0
    parts = {}
    for y in range(CELL):
        for x in range(CELL):
            p = lying.getpixel((x, y))
            if p[3]:
                col = 0 if x < cx - 2 else (2 if x > cx + 2 else 1)
                parts.setdefault((col, 0 if y < cy else 1), []).append((x - cx, y - cy, p))
    end = Image.new("RGBA", (END_CELL * 4, END_CELL))
    mid = (END_CELL - 1) / 2.0
    for fi, (spread, keep) in enumerate(((1.5, 1.0), (4.0, 0.8), (6.5, 0.5), (8.0, 0.22))):
        f = Image.new("RGBA", (END_CELL, END_CELL))
        for (col, row), pts in parts.items():
            a = math.atan2(-1.0 if row == 0 else 0.55, (col - 1) * 1.4 + (0.2 if row else -0.2))
            ox, oy = math.cos(a) * spread, math.sin(a) * spread * 0.8 + (fi * fi) * 0.35
            mx = sum(q[0] for q in pts) / len(pts)
            my = sum(q[1] for q in pts) / len(pts)
            near = sorted(pts, key=lambda q: (q[0] - mx) ** 2 + (q[1] - my) ** 2)
            for x, y, p in near[:max(1, round(len(near) * keep))]:
                px, py = round(mid + x + ox), round(mid + y + oy)
                if 1 <= px < END_CELL - 1 and 1 <= py < END_CELL - 1:
                    f.putpixel((px, py), p)
        end.paste(outlined(f, dark), (fi * END_CELL, 0))
    end.save(os.path.join(ROOT, "seed_end.png"))

    if len(sys.argv) > 1:
        z = 8
        prev = Image.new("RGBA", (6 * CELL * z, (CELL * 2 + END_CELL) * z), (48, 58, 48, 255))
        for i, f in enumerate(frames):
            prev.alpha_composite(f.resize((CELL * z, CELL * z), Image.NEAREST), ((i % 6) * CELL * z, (i // 6) * CELL * z))
        prev.alpha_composite(end.resize((end.width * z, end.height * z), Image.NEAREST), (0, 2 * CELL * z))
        prev.save(sys.argv[1])
    print(sheet.size, end.size)


if __name__ == "__main__":
    main()
