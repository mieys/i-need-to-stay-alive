"""Kitap karsilastirmasi: out/kitap_karsilastirma.gif"""
import os
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 24)
FAM = [("oyun", "a", "ÖNCEKİ KİTAP"), ("kitap", "k1", "A1: Elindeki kitap"), ("kitap", "k2", "A2: Havadaki kitap")]
W, H, Z = 130, 130, 4
def cell(d, f, s, i):
    im = Image.open(os.path.join(O, d, "%s_%d_%02d.png" % (f, s, i))).convert("RGB")
    x, y = 195, 125
    return im.crop((x, y, x + W, y + H)).resize((W * Z, H * Z), 0)
def page(i):
    p = Image.new("RGB", (W * Z * 3 + 16, 38 + H * Z * 2 + 8), (24, 22, 20))
    d = ImageDraw.Draw(p)
    for x, (dr, f, ad) in enumerate(FAM):
        d.text((x * (W * Z + 8) + 8, 3), ad, font=F, fill=(240, 225, 190))
        for s in (0, 1):
            p.paste(cell(dr, f, s, i), (x * (W * Z + 8), 38 + s * (H * Z + 8)))
    return p
fr = [page(i) for i in range(18)]
uniq = {}
for f in fr:
    for n, c in f.getcolors(1 << 24):
        uniq.setdefault(tuple(v // 6 for v in c), c)
mix = Image.new("RGB", (len(uniq), 1))
mix.putdata(list(uniq.values()))
pal = mix.quantize(255, method=Image.Quantize.MAXCOVERAGE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
q[0].save(os.path.join(O, "kitap_karsilastirma.gif"), save_all=True, append_images=q[1:], duration=[70] * 17 + [600], loop=0)
