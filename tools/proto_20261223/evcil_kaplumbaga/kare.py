import sys, os
from PIL import Image
SRC, OUT, ON = sys.argv[1:4]
p = Image.open(SRC).convert("RGBA")
W, H = 42, 36
KABUK = {(157, 95, 62), (179, 117, 75), (108, 60, 74), (125, 86, 67)}
KOYU = (41, 60, 66, 255)
SIRA = [0, 2, 1, 3]
BAS = {0: (0, 1), 1: (-1, 0), 2: (1, 0), 3: (0, -1)}
def al(r, c): return p.crop((c * W, SIRA[r] * H, c * W + W, SIRA[r] * H + H))
def ayir(f):
    k, g = Image.new("RGBA", (W, H)), Image.new("RGBA", (W, H))
    for y in range(H):
        for x in range(W):
            q = f.getpixel((x, y))
            if q[3]: (k if q[:3] in KABUK else g).putpixel((x, y), q)
    return k, g
def cek(f, r, n):
    k, g = ayir(f)
    x0, y0, x1, y1 = k.getbbox()
    o = Image.new("RGBA", (W, H))
    dx, dy = BAS[r]
    for y in range(H):
        for x in range(W):
            q = g.getpixel((x, y))
            if not q[3]: continue
            onde = (dy > 0 and y >= y1) or (dy < 0 and y < y0) or (dx > 0 and x >= x1) or (dx < 0 and x < x0)
            if onde:
                nx, ny = x - dx * n, y - dy * n
                if n < 5: o.putpixel((nx, ny), q)
            elif n < 5: o.putpixel((x, y), q)
    if n >= 5:
        yan = r in (1, 2)
        dip = 31 if yan else y1
        for y in range(H):
            xs = [x for x in range(W) if k.getpixel((x, y))[3]]
            if not xs or y >= dip: continue
            for x in range(xs[0], xs[-1] + 1):
                if k.getpixel((x, y))[3]: o.putpixel((x, y), k.getpixel((x, y)))
                else: o.putpixel((x, y), KOYU)
        a, b = (x0, x1) if yan else (x0 + 2, x1 - 2)
        if r != 3:
            for x in range(a, b): o.putpixel((x, dip), KOYU)
        if yan:
            for x in range(a + 1, b - 1): o.putpixel((x, dip + 1), KOYU)
        return o
    o.alpha_composite(k)
    return o
s = Image.new("RGBA", (W * 5, H * 4))
for r in range(4):
    for c, f in enumerate([al(r, 0), al(r, 1), al(r, 2), cek(al(r, 0), r, 2), cek(al(r, 0), r, 9)]): s.paste(f, (c * W, r * H))
s.save(os.path.join(OUT, "kaplumbaga_sheet.png"))
z = Image.new("RGBA", s.size, (60, 110, 80, 255)); z.alpha_composite(s); z.resize((s.width * 6, s.height * 6), 0).save(ON)
print([[s.crop((c * W, r * H, c * W + W, r * H + H)).getbbox() for c in range(5)] for r in range(4)])
