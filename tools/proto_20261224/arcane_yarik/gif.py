"""python gif.py arcane | yay -> out/<ad>.gif + out/<ad>_kontak.png"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); O = os.path.join(H, 'out')
F = ImageFont.truetype('arialbd.ttf', 22)
SET = {'arcane': [('simdi', 'ŞİMDİKİ'), ('A', 'A  Kara Güneş'), ('B', 'B  Boşluk Girdabı'), ('C', 'C  Kaos Çiçeği')],
       'arcane_son': [('arc_temel', 'ARCANE  temel (her vuruş)'), ('arc_final', 'ARCANE  final: Kara Güneş')],
       'yay': [('yay_temel', 'YAY  temel'), ('yay_tam', 'YAY  tüm geliştirmeler + final')]}[sys.argv[1]]
box = (90, 60, 810, 500)
seqs = []
for nm, title in SET:
    fr = []
    for f in sorted(glob.glob(os.path.join(O, os.environ.get('KLASOR', 'oyun'), nm + '_[0-9]*.png'))):
        im = Image.open(f).convert('RGB').crop(box); d = ImageDraw.Draw(im)
        d.text((12, 10), title, font=F, fill=(255, 255, 255), stroke_width=3, stroke_fill=(20, 12, 30)); fr.append(im)
    seqs.append(fr)
w, h = seqs[0][0].size; n = max(map(len, seqs)); cols = 2; rows = (len(seqs) + 1) // 2
out = []
for k in range(n):
    c = Image.new('RGB', (w * cols + 6, h * rows + 6 * (rows - 1)))
    for i, s in enumerate(seqs): c.paste(s[k % len(s)], ((i % 2) * (w + 6), (i // 2) * (h + 6)))
    out.append(c)
pal = out[n // 2].quantize(255, dither=Image.Dither.NONE)
g = [c.quantize(palette=pal, dither=Image.Dither.NONE) for c in out]
g[0].save(os.path.join(O, sys.argv[1] + '.gif'), save_all=True, append_images=g[1:], duration=50, loop=0)
pick = [int(n * x) for x in (.12, .28, .42, .56, .7, .85)]
k = Image.new('RGB', (360 * 6, 220 * len(seqs)))
for r, s in enumerate(seqs):
    for c, i in enumerate(pick): k.paste(s[i % len(s)].resize((360, 220)), (c * 360, r * 220))
k.save(os.path.join(O, sys.argv[1] + '_kontak.png'))
