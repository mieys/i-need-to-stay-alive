"""Kareleri numaralı paftaya dizer: python tools/hikaye/pafta.py <kosu adi> <cikti.png> [sutun] [en]"""
import sys, os, glob
from PIL import Image, ImageDraw
ad, cikti = sys.argv[1], sys.argv[2]; sut = int(sys.argv[3]) if len(sys.argv) > 3 else 3; en = int(sys.argv[4]) if len(sys.argv) > 4 else 640
f = sorted(glob.glob(os.path.join(os.environ['TEMP'], 'hikaye', ad, 'out', 'k_*.jpg')))
if len(sys.argv) > 5: a, b = map(int, sys.argv[5].split('-')); f = f[a:b]
by = en * 9 // 16; sat = (len(f) + sut - 1) // sut
o = Image.new('RGB', (sut * en, max(1, sat) * by))
for i, p in enumerate(f):
    k = Image.open(p).convert('RGB').resize((en, by), Image.LANCZOS); ImageDraw.Draw(k).text((4, 2), os.path.basename(p)[2:5], fill=(255, 255, 0)); o.paste(k, ((i % sut) * en, (i // sut) * by))
o.save(cikti); print(len(f), o.size)
