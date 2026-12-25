"""Ağaç / çalı çizimlerinin dışındaki kök çimenini siler (büyütme yok, piksel özgün)."""
import numpy as np
from PIL import Image


def cimen_sil(im, renkler):
    """dışarıdan (saydamdan) çimen renklerinin içinden taşarak ulaşılan pikselleri siler; yaprak / kök çizgisi taşmayı durdurur"""
    a = np.array(im.convert('RGBA'))
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    bos = p[..., 3] < 128
    ot = np.zeros(bos.shape, bool)
    for r in renkler:
        ot |= (p[..., :3] == r).all(-1) & ~bos
    dis = bos.copy()
    while True:
        y = dis.copy()
        y[1:] |= dis[:-1]; y[:-1] |= dis[1:]; y[:, 1:] |= dis[:, :-1]; y[:, :-1] |= dis[:, 1:]
        y &= bos | ot
        if (y == dis).all():
            break
        dis = y
    p[dis] = 0
    return Image.fromarray(p[1:-1, 1:-1], 'RGBA')
