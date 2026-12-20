import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent / "out"
SHEET = Image.open(ROOT / "tools/acilis/halka_kaynak.png").convert("RGBA")
LOGO = Image.open(ROOT / "assets/ui/ana_menu/logo_potpourri.png").convert("RGBA")
FONT = ImageFont.truetype(str(ROOT / "assets/fonts/m5x7.ttf"), 32)

SIZE = 44
DARK = SHEET.crop((11, 1, 11 + SIZE, 1 + SIZE))
LIGHT = SHEET.crop((11 + 48 * 4, 1, 11 + 48 * 4 + SIZE, 1 + SIZE))
STEP_MS = 100
FRAMES = 80
PANEL = (640, 360)


def segments():
    todo = {(x, y) for x in range(SIZE) for y in range(SIZE) if DARK.getpixel((x, y))[3] > 0}
    parts = []
    while todo:
        stack = [todo.pop()]
        part = []
        while stack:
            x, y = stack.pop()
            part.append((x, y))
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (x + dx, y + dy)
                    if n in todo:
                        todo.remove(n)
                        stack.append(n)
        parts.append(part)

    def angle(part):
        cx = sum(p[0] for p in part) / len(part) - (SIZE - 1) / 2
        cy = sum(p[1] for p in part) / len(part) - (SIZE - 1) / 2
        return (math.atan2(cx, -cy) + 0.3) % math.tau

    return sorted(parts, key=angle)


SEGS = segments()
assert len(SEGS) == 8, len(SEGS)


def ring(levels):
    img = DARK.copy()
    for i, part in enumerate(SEGS):
        v = levels.get(i, 0.0)
        for p in part:
            a = DARK.getpixel(p)
            b = LIGHT.getpixel(p)
            img.putpixel(p, tuple(round(a[c] + (b[c] - a[c]) * v) for c in range(4)))
    return img


def lit(ids):
    return {i % 8: 1.0 for i in ids}


def git_gel(step):
    s = step % 16
    k = s if s <= 8 else 16 - s
    return lit(range(k))


def kuyruklu(step):
    head = step % 8
    return {(head - n) % 8: v for n, v in enumerate((1.0, 0.66, 0.36, 0.14))}


def yilan(step):
    s = step % 16
    if s <= 8:
        return lit(range(s))
    return lit(range(s - 8, 8))


def iki_yandan(step):
    states = [set()]
    for r in range(4):
        states.append(set(i % 8 for i in range(-r, r + 1)))
    states.append(set(range(8)))
    for r in range(4):
        states.append(set(range(8)) - set(i % 8 for i in range(-r, r + 1)))
    return lit(states[step % len(states)])


PROTOS = [
    ("A  Git-gel: dolar, aynı yoldan geri boşalır", git_gel),
    ("B  Kuyruklu parça: kısa bir yay döner", kuyruklu),
    ("C  Yılan: dolar, baştan silinerek biter", yilan),
    ("D  İki yandan: tepeden iner, alta buluşur", iki_yandan),
]


def logo_wave(t):
    widths = [8, 8, 8, 8, 8, 8, 8, 8, 2]
    k = 6
    img = Image.new("RGBA", (LOGO.width * k, (LOGO.height + 2) * k), (0, 0, 0, 0))
    big = LOGO.resize((LOGO.width * k, LOGO.height * k), Image.NEAREST)
    period = FRAMES * STEP_MS / 1000 / 3
    x = 1
    for i, w in enumerate(widths):
        off = round(math.sin(math.tau * t / period - i * 0.65) * 6 / 3) * 3
        img.alpha_composite(big.crop(((x - 1) * k, 0, (x + w + 1) * k, big.height)), ((x - 1) * k, 6 + off))
        x += w + 2
    return img


def panel(label, levels, t):
    img = Image.new("RGBA", PANEL, (0, 0, 0, 255))
    logo = logo_wave(t)
    img.alpha_composite(logo, ((PANEL[0] - logo.width) // 2, 62))
    r = ring(levels).resize((SIZE * 3, SIZE * 3), Image.NEAREST)
    img.alpha_composite(r, ((PANEL[0] - r.width) // 2, 176))
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    d.text((16, 8), label, font=FONT, fill=(231, 196, 120, 255))
    d.rectangle((0, 0, PANEL[0] - 1, PANEL[1] - 1), outline=(60, 48, 38, 255))
    return img


def main():
    OUT.mkdir(exist_ok=True)
    frames = []
    for n in range(FRAMES):
        sheet = Image.new("RGBA", (PANEL[0] * 2, PANEL[1] * 2))
        for i, (label, fn) in enumerate(PROTOS):
            sheet.paste(panel(label, fn(n), n * STEP_MS / 1000), ((i % 2) * PANEL[0], (i // 2) * PANEL[1]))
        frames.append(sheet.convert("RGB"))
    path = OUT / "halka_4_prototip.gif"
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=STEP_MS, loop=0, optimize=False)
    print(path, path.stat().st_size)
    check = Image.new("RGB", (SIZE * 3 * 17, SIZE * 3 * 4))
    for row, (_, fn) in enumerate(PROTOS):
        for n in range(17):
            check.paste(ring(fn(n)).resize((SIZE * 3, SIZE * 3), Image.NEAREST).convert("RGB"), (n * SIZE * 3, row * SIZE * 3))
    check.save(OUT.parent / "kare_kontrol.gif")


if __name__ == "__main__":
    main()
