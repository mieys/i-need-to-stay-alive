import sys, os
from PIL import Image
SRC, OUT, ON = sys.argv[1:4]
p = Image.open(SRC).convert("RGBA")
W, H, U = 42, 36, 12
def al(r, c):
    o = Image.new("RGBA", (W, H + U)); o.alpha_composite(p.crop((c * W, r * H, c * W + W, r * H + H)), (0, U)); return o
def esnet(f, y, n):
    y += U
    ust, alt = f.crop((0, 0, W, y)), f.crop((0, y, W, H + U))
    o = Image.new("RGBA", f.size)
    if n >= 0:
        for i in range(n): o.paste(f.crop((0, y - 1, W, y)), (0, y - 1 - i))
        o.paste(alt, (0, y)); o.paste(ust.crop((0, n, W, y)), (0, 0))
    else:
        o.paste(alt, (0, y)); o.alpha_composite(ust, (0, -n))
    return o
KES = [30, 28, 28, 25]
s = Image.new("RGBA", (W * 6, (H + U) * 4))
for r in range(4):
    a = [al(r, 0), al(r, 1), al(r, 2), esnet(al(r, 1), KES[r], 2), esnet(al(r, 1), KES[r], 4), esnet(al(r, 0), KES[r], -4)]
    for c, f in enumerate(a): s.alpha_composite(f, (c * W, r * (H + U)))
s.save(os.path.join(OUT, "fok_sheet.png"))
z = Image.new("RGBA", s.size, (60, 110, 80, 255)); z.alpha_composite(s); z.resize((s.width * 5, s.height * 5), 0).save(ON)
