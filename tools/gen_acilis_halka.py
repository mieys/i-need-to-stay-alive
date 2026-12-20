import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools/acilis/halka_kaynak.png"
OUT = ROOT / "assets/ui/acilis/yukleme_halkasi.png"
SIZE = 44
LEVELS = (1.0, 0.66, 0.36, 0.14)


def main():
    sheet = Image.open(SOURCE).convert("RGBA")
    dark = sheet.crop((11, 1, 11 + SIZE, 1 + SIZE))
    light = sheet.crop((11 + 48 * 4, 1, 11 + 48 * 4 + SIZE, 1 + SIZE))

    todo = {(x, y) for x in range(SIZE) for y in range(SIZE) if dark.getpixel((x, y))[3] > 0}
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

    parts.sort(key=angle)
    assert len(parts) == 8, len(parts)

    out = Image.new("RGBA", (SIZE * len(parts), SIZE))
    for head in range(len(parts)):
        frame = dark.copy()
        for behind, level in enumerate(LEVELS):
            for p in parts[(head - behind) % len(parts)]:
                a = dark.getpixel(p)
                b = light.getpixel(p)
                frame.putpixel(p, tuple(round(a[c] + (b[c] - a[c]) * level) for c in range(4)))
        out.paste(frame, (head * SIZE, 0))
    out.save(OUT)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
