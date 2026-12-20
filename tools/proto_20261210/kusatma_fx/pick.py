import sys, glob
from PIL import Image
clip, a, b, step = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
cols = int(sys.argv[5]) if len(sys.argv) > 5 else 4
files = sorted(glob.glob('out/oyun/%s_*.png' % clip))[a:b:step]
ims = [Image.open(f).convert('RGB') for f in files]
w, h = ims[0].size
rows = (len(ims) + cols - 1) // cols
s = Image.new('RGB', (cols * (w + 4) + 4, rows * (h + 4) + 4), (20, 20, 24))
for k, im in enumerate(ims):
    s.paste(im, (4 + (k % cols) * (w + 4), 4 + (k // cols) * (h + 4)))
s.save('out/pick_%s.png' % clip)
print(len(files), s.size)
