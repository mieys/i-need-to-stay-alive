"""Basit RotSprite: Scale2x (EPX) x3 = 8x büyüt, en yakın komşuyla döndür, 8x'ten hücre merkezinden örnekleyerek küçült.
Piksel sanatını 90'ın katı olmayan açılarla döndürürken yeni renk üretmez (yalnız kaynak renkler)."""
import numpy as np
from PIL import Image


def _scale2x(a):
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode='edge')
    B = p[0:h, 1:w + 1]
    D = p[1:h + 1, 0:w]
    E = p[1:h + 1, 1:w + 1]
    F = p[1:h + 1, 2:w + 2]
    H = p[2:h + 2, 1:w + 1]

    def eq(x, y):
        return np.all(x == y, axis=2)
    c = ~eq(B, H) & ~eq(D, F)
    e0 = np.where((c & eq(D, B))[..., None], D, E)
    e1 = np.where((c & eq(B, F))[..., None], F, E)
    e2 = np.where((c & eq(D, H))[..., None], D, E)
    e3 = np.where((c & eq(H, F))[..., None], F, E)
    out = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    out[0::2, 0::2] = e0
    out[0::2, 1::2] = e1
    out[1::2, 0::2] = e2
    out[1::2, 1::2] = e3
    return out


def rotate(img, deg, pivot=None):
    """deg: saat yönünün TERSİ pozitif (PIL gibi). pivot: (x, y) kaynak koordinatında; çıktı aynı boyut, pivot yerinde kalır."""
    a = np.array(img.convert('RGBA'))
    a[a[:, :, 3] == 0] = 0
    for _ in range(3):
        a = _scale2x(a)
    big = Image.fromarray(a, 'RGBA')
    c = None if pivot is None else (pivot[0] * 8 + 4, pivot[1] * 8 + 4)
    r = big.rotate(deg, resample=Image.NEAREST, center=c)
    ra = np.array(r)
    small = ra[4::8, 4::8]
    return Image.fromarray(small, 'RGBA')
