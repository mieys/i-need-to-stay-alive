"""Ninja Civisi: Icon17 (kullanicinin paketi) -> ikon + 3 civi x 4 yon tek sayfa (piksel sanati 90 derece dondurulur)."""
import os
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "..", "Genel iconlar", "ıvır zıvır", "PNG", "Transperent", "Icon17.png")
OUT = os.path.join(ROOT, "assets", "weapons", "civi")
CELL = 20
im = Image.open(SRC).convert("RGBA")
im.save(os.path.join(OUT, "ikon.png"))
p, seen, parts = im.load(), set(), []
for y in range(32):
    for x in range(32):
        if (x, y) in seen or p[x, y][3] == 0:
            continue
        st, q = [(x, y)], []
        seen.add((x, y))
        while st:
            a, b = st.pop()
            q.append((a, b))
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    n = (a + i, b + j)
                    if 0 <= n[0] < 32 and 0 <= n[1] < 32 and n not in seen and p[n][3]:
                        seen.add(n)
                        st.append(n)
        parts.append(q)
assert len(parts) == 3
sheet = Image.new("RGBA", (CELL * 4, CELL * 3))
for r, q in enumerate(parts):
    x0, y0 = min(a for a, _ in q), min(b for _, b in q)
    c = Image.new("RGBA", (max(a for a, _ in q) - x0 + 1, max(b for _, b in q) - y0 + 1))
    for a, b in q:
        c.putpixel((a - x0, b - y0), p[a, b])
    for k in range(4):
        t = c.rotate(-90 * k, expand=True)
        sheet.paste(t, (k * CELL + (CELL - t.width) // 2, r * CELL + (CELL - t.height) // 2))
sheet.save(os.path.join(OUT, "civi_sheet.png"))
print(sheet.size)
