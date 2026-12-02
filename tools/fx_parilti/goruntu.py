# oncesi_sonrasi.gd karelerinden onay-red sayfasının görselleri: arka plan = tüm karelerin piksel medyanı (oyuncu/kamera/saat sabit),
# her efektin arka plandan en çok ayrılan karesi seçilir; sol (bugün) + sağ (parıltılı) kopya yan yana, yarı boy -> out/sayfa/img/<id>.png
# + out/sayfa/goruntu.json (id -> görsel var mı, skor). Kullanım: python goruntu.py
import glob, json, os
import numpy as np
from PIL import Image
CX, CY, HW, HH, OFF = 1280, 560, 190, 170, 216
L = json.load(open('out/liste.json', encoding='utf-8'))
os.makedirs('out/sayfa/img', exist_ok=True)
def crops(p):
    a = np.asarray(Image.open(p).convert('RGB'))
    l = a[CY - HH:CY + HH, CX - OFF - HW:CX - OFF + HW]
    r = a[CY - HH:CY + HH, CX + OFF - HW:CX + OFF + HW]
    return l, r
frames = {}
for o in L:
    b = o['dosya'][:-5]
    frames[o['id']] = [crops(p) for p in sorted(glob.glob('out/kare/%s_*.png' % b))]
allL = np.stack([f[0] for v in frames.values() for f in v])
allR = np.stack([f[1] for v in frames.values() for f in v])
bgL = np.median(allL, axis=0); bgR = np.median(allR, axis=0)
meta = {}
for o in L:
    best = None
    for l, r in frames[o['id']]:
        s = float(np.abs(l.astype(float) - bgL).mean() + np.abs(r.astype(float) - bgR).mean())
        if best is None or s > best[0]:
            best = (s, l, r)
    if best is None:
        meta[o['id']] = {'gorsel': False, 'skor': 0}
        continue
    s, l, r = best
    gap = np.full((2 * HH, 6, 3), 28, np.uint8)
    im = Image.fromarray(np.concatenate([l, gap, r], axis=1)).resize(((4 * HW + 6) // 2, HH), Image.NEAREST)
    im.save('out/sayfa/img/%s.png' % o['id'], optimize=True)
    meta[o['id']] = {'gorsel': s > 2.0, 'skor': round(s, 2)}
json.dump(meta, open('out/sayfa/goruntu.json', 'w', encoding='utf-8'), indent=1)
print('gorsel var', sum(1 for m in meta.values() if m['gorsel']), '/', len(meta))
print('yok:', [k for k, m in meta.items() if not m['gorsel']])
