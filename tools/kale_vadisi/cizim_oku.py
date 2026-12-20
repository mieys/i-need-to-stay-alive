import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'dort_kose'))
HERE = os.path.dirname(os.path.abspath(__file__))
a = np.array(Image.open(os.path.join(HERE, 'cizim.jpg')).convert('RGB')).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
kahve = (r - b > 45) & (r > 130) & (g > 70) & (g < 175) & (r - g > 25) & (r - g < 100) & (b > 55)
S = 5
def kucult(m):
    h, w = m.shape
    return m[:h // S * S, :w // S * S].reshape(h // S, S, w // S, S).mean(axis=(1, 3))
f = kucult(kahve)
m = f >= 0.45
lab = np.zeros(m.shape, int); n = 0; out = []
for y, x in zip(*np.nonzero(m)):
    if lab[y, x]: continue
    n += 1; st = [(y, x)]; lab[y, x] = n; c = []
    while st:
        cy, cx = st.pop(); c.append((cy, cx))
        for dy, dx in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            yy, xx = cy+dy, cx+dx
            if 0 <= yy < m.shape[0] and 0 <= xx < m.shape[1] and m[yy, xx] and not lab[yy, xx]:
                lab[yy, xx] = n; st.append((yy, xx))
    ys = [q[0] for q in c]; xs = [q[1] for q in c]
    if len(c) > 8: print(n, len(c), 'x', min(xs)*S, max(xs)*S+S, 'y', min(ys)*S, max(ys)*S+S)
Image.fromarray((m*255).astype(np.uint8)).resize((m.shape[1]*4, m.shape[0]*4), 0).crop((0, 230, 820, 640)).save(os.path.join(HERE, 'out', 'kahve.png'))
