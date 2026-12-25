"""Kosarken Q: out/kos.gif"""
import os
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 24)
SC = [("run_right", "Koşarken sağa"), ("run_down", "Koşarken aşağı"), ("run_left", "Koşarken sola"), ("run_up", "Koşarken yukarı"), ("walk_right", "Yürürken"), ("idle_down", "Dururken")]
W, Z = 120, 4
def page(i):
    p = Image.new("RGB", (W * Z * 3 + 16, (W * Z + 42) * 2), (24, 22, 20))
    d = ImageDraw.Draw(p)
    for k, (f, ad) in enumerate(SC):
        im = Image.open(os.path.join(O, "kos", "%s_%02d.png" % (f, i))).convert("RGB")
        x, y = k % 3 * (W * Z + 8), k // 3 * (W * Z + 42)
        d.text((x + 8, y + 3), ad, font=F, fill=(240, 225, 190))
        p.paste(im.crop((200, 130, 200 + W, 130 + W)).resize((W * Z, W * Z), 0), (x, y + 38))
    return p
fr = [page(i) for i in range(20)]
u = {}
for f in fr:
    for n, c in f.getcolors(1 << 24): u.setdefault(tuple(v // 6 for v in c), c)
m = Image.new("RGB", (len(u), 1)); m.putdata(list(u.values()))
pal = m.quantize(255, method=Image.Quantize.MAXCOVERAGE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
q[0].save(os.path.join(O, "kos.gif"), save_all=True, append_images=q[1:], duration=60, loop=0)
s = Image.new("RGB", (240 * 7, 240 * 6))
for r, (f, _) in enumerate(SC):
    for c, i in enumerate((3, 5, 7, 9, 11, 13, 17)):
        im = Image.open(os.path.join(O, "kos", "%s_%02d.png" % (f, i))).convert("RGB")
        s.paste(im.crop((200, 130, 320, 250)).resize((240, 240), 0), (c * 240, r * 240))
s.save(os.path.join(O, "kos_kareler.png"))
