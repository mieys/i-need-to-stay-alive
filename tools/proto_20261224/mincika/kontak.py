"""python kontak.py KLASOR STIL ILK ADIM ADET SUTUN CIKTI [x0 y0 x1 y1]"""
import sys
from PIL import Image, ImageDraw
d, s, a, st, n, c, o = sys.argv[1:8]; a, st, n, c = map(int, (a, st, n, c))
box = tuple(map(int, sys.argv[8:12])) or None
W = None
for i in range(n):
    im = Image.open(f"{d}/{s}_{a + i * st:04d}.png").convert("RGB")
    if box: im = im.crop(box)
    ImageDraw.Draw(im).text((4, 4), str(a + i * st), fill="yellow")
    if W is None: W = Image.new("RGB", (im.width * c, im.height * ((n + c - 1) // c)))
    W.paste(im, (i % c * im.width, i // c * im.height))
W.save(o)
