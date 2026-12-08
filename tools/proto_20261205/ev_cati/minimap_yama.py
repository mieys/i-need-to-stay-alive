"""minimap_dort_kose.png'de evin hücrelerini yeni sprite'a göre düzeltir (harita yeniden üretilmeden). Minimap = tam görüntünün 16x16
BOX ortalaması (gen_dort_kose.py minimap()); hücre başına fark = (yeni karo - eski karo) * alfa ortalaması, hücrenin her katmanı için toplanır.
Kullanım: python -I minimap_yama.py <tmx> <eski_sayfa.png> <yeni_sayfa.png> <minimap.png>"""
import sys
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

TMX, OLD, NEW, MM = sys.argv[1:5]
T, FIRST, COLS = 16, 42000, 12
old = np.array(Image.open(OLD).convert('RGBA')).astype(np.float64)
new = np.array(Image.open(NEW).convert('RGBA')).astype(np.float64)
mm = np.array(Image.open(MM).convert('RGB')).astype(np.float64)
root = ET.parse(TMX).getroot()
W = int(root.get('width'))
delta = {}
for layer in root.iter('layer'):
    data = layer.find('data')
    if data is None or data.get('encoding') != 'csv':
        continue
    gids = [int(v) for v in data.text.replace('\n', '').split(',') if v.strip()]
    for i, g in enumerate(gids):
        g &= 0x1FFFFFFF
        if not (FIRST <= g < FIRST + 12 * 26):
            continue
        idx = g - FIRST
        c, r = idx % COLS, idx // COLS
        o = old[r * T:(r + 1) * T, c * T:(c + 1) * T]
        n = new[r * T:(r + 1) * T, c * T:(c + 1) * T]
        d = ((n[..., :3] - o[..., :3]) * (o[..., 3:] / 255.0)).reshape(-1, 3).mean(0)
        if np.abs(d).max() > 0:
            x, y = i % W, i // W
            delta[(x, y)] = delta.get((x, y), 0) + d
for (x, y), d in delta.items():
    mm[y, x] = np.clip(mm[y, x] + d, 0, 255)
Image.fromarray(np.round(mm).astype(np.uint8), 'RGB').save(MM)
print('düzeltilen minimap hücresi:', len(delta))
