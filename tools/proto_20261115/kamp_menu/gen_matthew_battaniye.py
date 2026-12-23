import os
import sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SHEET = os.path.join(ROOT, "assets", "characters", "matthew", "sheets", "death.png")
OUT = os.path.join(ROOT, "assets", "ui", "ana_menu", "matthew_battaniye.png")
FRAME = (96, 48, 144, 96)
X0 = 18
HANG = 5
OUTLINE = (24, 14, 18, 255)
RED = (196, 40, 44, 255)
RED_HI = (226, 74, 66, 255)
MIX = (120, 24, 30, 255)
BLACK = (38, 22, 26, 255)
SIDE = 0.72


def plaid(x: int, y: int) -> tuple:
    a = (x // 2) % 2
    b = (y // 2) % 2
    if a and b:
        return BLACK
    if not a and not b:
        return RED
    return MIX


def shade(c: tuple, k: float) -> tuple:
    return (int(c[0] * k), int(c[1] * k), int(c[2] * k), 255)


def main() -> None:
    fr = Image.open(SHEET).convert("RGBA").crop(FRAME)
    w, h = fr.size
    bb = fr.getbbox()
    x1 = bb[2]
    bottom = bb[3] - 1
    tops = {}
    for x in range(X0, x1):
        for y in range(h):
            if fr.getpixel((x, y))[3] > 0:
                tops[x] = y
                break
    sm = {}
    for x in tops:
        sm[x] = min(tops.get(x + d, tops[x]) for d in (-2, -1, 0, 1, 2)) - 1
    xe = x1 + 1
    for x in range(x1, xe + 1):
        sm[x] = sm[x1 - 1] + 1 + (x - x1)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for x in range(X0, xe + 1):
        t = sm[x]
        hang = HANG + (1 if (x // 3) % 2 else 0)
        if x <= X0 + 1:
            hang = 2 + (x - X0)
        if x >= xe - 1:
            hang += 1
        end = min(h - 1, bottom + hang)
        for y in range(t, end + 1):
            edge = y == t or y == end or x == X0 or x == xe
            if edge:
                c = OUTLINE
            elif y <= bottom:
                c = RED_HI if y == t + 1 and plaid(x, y) == RED else plaid(x, y)
            elif y == bottom + 1:
                c = shade(plaid(x, y), 0.5)
            else:
                c = shade(plaid(x, y), SIDE)
            out.putpixel((x, y), c)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    print("yazildi", OUT, "x", X0, "-", xe, "y", min(sm.values()), "-", bottom + HANG + 2)


if __name__ == "__main__":
    sys.exit(main())
