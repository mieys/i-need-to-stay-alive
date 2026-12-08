import os
from collections import deque
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
RAVEN = os.path.abspath(os.path.join(ROOT, '..', 'Genel iconlar', 'Free - Raven Fantasy Icons', 'Full Spritesheet', '16x16.png'))


def cut(rel, box, main=True):
    im = Image.open(os.path.join(ROOT, rel)).convert('RGBA').crop(box)
    a = np.asarray(im).copy()
    m = a[..., 3] > 10
    if main and m.any():
        h, w = m.shape
        lab = np.zeros((h, w), np.int32)
        best, bestn, cur = 0, 0, 0
        for y in range(h):
            for x in range(w):
                if m[y, x] and not lab[y, x]:
                    cur += 1
                    q = deque([(y, x)]); lab[y, x] = cur; n = 0
                    while q:
                        cy, cx = q.popleft(); n += 1
                        for dy in (-1, 0, 1):
                            for dx in (-1, 0, 1):
                                ny, nx = cy + dy, cx + dx
                                if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not lab[ny, nx]:
                                    lab[ny, nx] = cur; q.append((ny, nx))
                    if n > bestn:
                        best, bestn = cur, n
        a[lab != best] = 0
    im = Image.fromarray(a)
    bb = im.getbbox()
    return im.crop(bb) if bb else im


_raven = None


def raven(n):
    global _raven
    if _raven is None:
        _raven = Image.open(RAVEN).convert('RGBA')
    k = n - 1
    return _raven.crop(((k % 16) * 16, (k // 16) * 16, (k % 16) * 16 + 16, (k // 16) * 16 + 16))


SPR = {
    'kaktus_b': ('harita/col/c_kaktus.png', (136, 0, 190, 60)),
    'kaktus_k1': ('harita/col/c_kaktus.png', (96, 64, 128, 96)),
    'kaktus_k2': ('harita/col/c_kaktus.png', (144, 64, 180, 96)),
    'kaya_sutun': ('harita/col/c_nesne.png', (128, 0, 192, 100)),
    'bat_agac': ('harita/bataklik/b_nesne.png', (0, 0, 64, 120)),
    'bat_kucuk': ('harita/bataklik/b_nesne.png', (0, 1016, 56, 1090)),
    'bat_cali': ('harita/bataklik/b_nesne.png', (440, 1096, 512, 1156)),
    'bat_k': ('harita/bataklik/b_nesne.png', (120, 1208, 180, 1262)),
    'bat_k2': ('harita/bataklik/b_nesne.png', (440, 1208, 500, 1262)),
    'bat_k3': ('harita/bataklik/b_nesne.png', (248, 1208, 310, 1262)),
    'cam_b': ('harita/kis/k_nesne.png', (840, 720, 910, 805)),
    'cam_k1': ('harita/kis/k_nesne.png', (355, 1200, 395, 1240)),
    'cam_k2': ('harita/kis/k_nesne.png', (420, 1200, 460, 1240)),
    'agac_y': ('harita/Objects.png', (256, 0, 320, 70)),
    'cali_y': ('harita/Objects.png', (448, 0, 484, 34)),
    'agac_k': ('harita/Objects.png', (220, 124, 262, 166)),
    'bulut': ('assets/map/kis_ada_bulut.png', (0, 0, 496, 240)),
}


def spr(name):
    rel, box = SPR[name]
    return cut(rel, box, main=(name != 'bulut'))


if __name__ == '__main__':
    out = os.path.join(os.path.dirname(__file__), 'out', 'kesimler.png')
    ims = [(k, spr(k)) for k in SPR]
    W = sum(i.size[0] * 2 + 10 for _, i in ims if _ != 'bulut'); H = max(i.size[1] * 2 for _, i in ims if _ != 'bulut') + 10
    sheet = Image.new('RGBA', (W, H + 250), (70, 70, 80, 255)); x = 0
    for k, i in ims:
        if k == 'bulut':
            continue
        print(k, i.size)
        b = i.resize((i.size[0] * 2, i.size[1] * 2), Image.NEAREST); sheet.alpha_composite(b, (x, 0)); x += b.size[0] + 10
    bl = spr('bulut'); print('bulut', bl.size); sheet.alpha_composite(bl, (0, H))
    sheet.save(out)
