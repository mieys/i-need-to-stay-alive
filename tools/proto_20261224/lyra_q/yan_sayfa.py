"""Yana kosu: onceki / yeni kitap konumu -> out/kos_yan.gif"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 24)
W, Z = 120, 4
def cell(d, f, i):
    return Image.open(os.path.join(O, d, "%s_%02d.png" % (f, i))).convert("RGB").crop((200, 130, 200 + W, 130 + W)).resize((W * Z, W * Z), 0)
def page(i):
    p = Image.new("RGB", (W * Z * 2 + 8, 38 + W * Z * 2 + 8), (24, 22, 20))
    d = ImageDraw.Draw(p)
    for x, (dr, ad) in enumerate((("kos_onceki", "ÖNCEKİ"), ("kos_yan", "YENİ"))):
        d.text((x * (W * Z + 8) + 8, 3), ad, font=F, fill=(240, 225, 190))
        for y, f in enumerate(("run_right", "run_left")):
            p.paste(cell(dr, f, i), (x * (W * Z + 8), 38 + y * (W * Z + 8)))
    return p
fr = [page(i) for i in range(20)]
u = {}
for f in fr:
    for n, c in f.getcolors(1 << 24): u.setdefault(tuple(v // 6 for v in c), c)
m = Image.new("RGB", (len(u), 1)); m.putdata(list(u.values()))
pal = m.quantize(255, method=Image.Quantize.MAXCOVERAGE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
q[0].save(os.path.join(O, "kos_yan.gif"), save_all=True, append_images=q[1:], duration=60, loop=0)
s = Image.new("RGB", (240 * 6, 240 * 4))
for r, (dr, f) in enumerate((("kos_onceki", "run_right"), ("kos_yan", "run_right"), ("kos_onceki", "run_left"), ("kos_yan", "run_left"))):
    for c, i in enumerate((3, 5, 7, 9, 11, 13)): s.paste(cell(dr, f, i).resize((240, 240), 0), (c * 240, r * 240))
s.save(sys.argv[1])
