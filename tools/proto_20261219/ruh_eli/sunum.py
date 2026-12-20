import os, glob, sys
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__)); F = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 18)
NAMES = ["ŞU AN", "RUH ELLERİ"]; BOX = (75, 85, 565, 405); W, H = 490, 320
def fr(s, m):
    return [Image.open(f).convert('RGB').crop(BOX) for ph in "abcde" for f in sorted(glob.glob(f"{here}/out/oyunda/set{s}/s{s}_m{m}_{ph}_*.png"))]
def lab(im, t):
    d = ImageDraw.Draw(im); w = d.textlength(t, font=F); d.rectangle((0, 0, w+16, 26), fill=(24, 18, 14)); d.text((8, 2), t, font=F, fill=(240, 226, 200)); return im
def gif(s):
    al = [fr(s, m) for m in range(2)]; n = min(map(len, al)); out = []
    for i in range(n):
        c = Image.new('RGB', (W*2+4, H), (24, 18, 14))
        for m in range(2): c.paste(lab(al[m][i].copy(), NAMES[m]), (m*(W+4), 0))
        out.append(c)
    pal = out[n//3].quantize(255, dither=0); q = [o.quantize(palette=pal, dither=0) for o in out]
    q[0].save(f"{here}/out/ruh_eli_set{s}.gif", save_all=True, append_images=q[1:], duration=66, loop=0, optimize=False)
    return s, n
def png():
    c = Image.new('RGB', (W*2+4, H*3+8), (24, 18, 14))
    for s in range(3):
        for m in range(2):
            f = sorted(glob.glob(f"{here}/out/oyunda/set{s}/s{s}_m{m}_b_*.png")); c.paste(lab(Image.open(f[12]).convert('RGB').crop(BOX), NAMES[m]), (m*(W+4), s*(H+4)))
    c.save(f"{here}/out/karsilastirma.png")
if sys.argv[1] == "png": png()
else: print(gif(int(sys.argv[1])))
