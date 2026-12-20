import os, glob, sys
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); W, H = 300, 250
c = Image.new('RGB', (W*4+12, H*len(sys.argv[2:])+4*len(sys.argv[2:])), (24, 18, 14))
for r, s in enumerate(sys.argv[2:]):
    for k in range(4):
        f = sorted(glob.glob(f"{here}/out/oyunda/set{s}/s{s}_yon{k}_*.png"))[-1]; c.paste(Image.open(f).convert('RGB').crop((170, 115, 170+W, 115+H)), (k*(W+4), r*(H+4)))
c.save(sys.argv[1])
