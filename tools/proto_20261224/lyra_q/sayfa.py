"""Oyun cekimlerinden karsilastirma: out/karsilastirma.gif + out/kareler.png"""
import os
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 20)
FAM = [("eski", "ŞU AN (1,4 sn)"), ("a", "A: Küçük kitap (0,55 sn)"), ("b", "B: Avuçta (0,5 sn)"), ("c", "C: Yer değiştirme (0,55 sn)"), ("d", "D: Işık süzülmesi (0,4 sn)")]
W, H, Z = 190, 210, 2
def cell(f, s, i):
    im = Image.open(os.path.join(O, "oyun", "%s_%d_%02d.png" % (f, s, i))).convert("RGB")
    x, y = (im.width - W) // 2, (im.height - H) // 2 - 55
    return im.crop((x, y, x + W, y + H)).resize((W * Z, H * Z), 0)
def page(i):
    p = Image.new("RGB", (W * Z * 5 + 32, 34 + H * Z * 2 + 8), (24, 22, 20))
    d = ImageDraw.Draw(p)
    for x, (f, ad) in enumerate(FAM):
        d.text((x * (W * Z + 8) + 6, 3), ad, font=F, fill=(240, 225, 190))
        for s in (0, 1):
            p.paste(cell(f, s, i), (x * (W * Z + 8), 34 + s * (H * Z + 8)))
    return p
fr = [page(i) for i in range(32)]
uniq = {}
for f in fr:
    for n, c in f.getcolors(1 << 24):
        k = tuple(v // 6 for v in c)
        uniq.setdefault(k, c)
cols = list(uniq.values())
mix = Image.new("RGB", (len(cols), 1))
mix.putdata(cols)
pal = mix.quantize(255, method=Image.Quantize.MAXCOVERAGE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
q[0].save(os.path.join(O, "karsilastirma.gif"), save_all=True, append_images=q[1:], duration=[50] * 31 + [500], loop=0)
s = Image.new("RGB", (W * Z * 6, H * Z * 5))
for y, (f, _) in enumerate(FAM):
    for x, i in enumerate((1, 3, 5, 7, 9, 12)):
        s.paste(cell(f, 0, i), (x * W * Z, y * H * Z))
s.save(os.path.join(O, "kareler.png"))
