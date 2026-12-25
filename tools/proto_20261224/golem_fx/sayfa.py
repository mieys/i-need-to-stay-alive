"""Oyun cekimlerinden eski / A / B karsilastirma: out/karsilastirma.gif + out/kareler.png"""
import os
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 30)
FAM = [("eski", "ESKİ"), ("a", "A: toz dalgası"), ("b", "B: yer plakaları")]
KIND = [("slam", "Normal vuruş"), ("quake", "Q"), ("land", "E iniş")]
W, H = 660, 380
def cell(f, k, i):
    im = Image.open(os.path.join(O, "oyun", "%s_%s_%02d.png" % (f, k, i))).convert("RGB")
    x, y = (im.width - W) // 2, (im.height - H) // 2 - 10
    return im.crop((x, y, x + W, y + H))
def page(i):
    p = Image.new("RGB", (W * 3 + 20, H * 3 + 20 + 50), (24, 22, 20))
    d = ImageDraw.Draw(p)
    for x, (f, ad) in enumerate(FAM):
        d.text((x * (W + 10) + 12, 6), ad, font=F, fill=(240, 225, 190))
        for y, (k, kad) in enumerate(KIND):
            p.paste(cell(f, k, i), (x * (W + 10), 50 + y * (H + 10)))
            if x == 0:
                d.text((12, 56 + y * (H + 10)), kad, font=F, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    return p
fr = [page(i) for i in range(16)]
pal = fr[4].quantize(255, method=Image.Quantize.MEDIANCUT)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
q[0].save(os.path.join(O, "karsilastirma.gif"), save_all=True, append_images=q[1:], duration=[70] * 15 + [500], loop=0)
s = Image.new("RGB", (fr[0].width, fr[0].height * 2))
s.paste(fr[3], (0, 0)); s.paste(fr[8], (0, fr[0].height)); s.save(os.path.join(O, "kareler.png"))
