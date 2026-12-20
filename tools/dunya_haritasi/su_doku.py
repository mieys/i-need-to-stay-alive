"""Dünya haritası suyu için oyundaki su shader'ının (su_dalgacik.gdshaderinc) dokuları, d_kara.png'den.
  d_su_mesafe.png  r = (karaya uzaklık + 1) / 64  (kiyi(px) = r * 64 - 1)
  d_su_akis.png    rg = akış yönü (0.5 = durgun), b = dalgacık doğabilir (su + kıyıdan uzak)
  derin_basamak(): derin su gölgesini noktasız basamaklara böler (d_harita.py kara katmanını kaydetmeden önce çağırır)
  python -I tools/dunya_haritasi/su_doku.py   (d_harita.py main de çağırır)
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DST = os.path.normpath(os.path.join(HERE, '..', '..', 'assets', 'ui', 'dunya_haritasi'))
AKIS = (0.35, 0.12)
DOGUM_MESAFE = 6


def mesafe(kara):
    d = np.where(kara, 0, 64).astype(np.int32)
    on = kara.copy()
    for k in range(1, 64):
        g = on.copy()
        g[1:, :] |= on[:-1, :]
        g[:-1, :] |= on[1:, :]
        g[:, 1:] |= on[:, :-1]
        g[:, :-1] |= on[:, 1:]
        yeni = g & ~on
        if not yeni.any():
            break
        d[yeni] = k
        on = g
    return d


DERIN_RGB = (0, 12, 24)
DERIN_ALFA = 86
DERIN_BASAMAK = (0, 29, 58, 86)
DERIN_YARICAP = 3


def _kutu(x, r):
    p = np.pad(x, r, mode='edge')
    c = np.pad(p.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    k = 2 * r + 1
    h, w = x.shape
    return (c[k:k + h, k:k + w] - c[0:h, k:k + w] - c[k:k + h, 0:w] + c[0:h, 0:w]) / (k * k)


def derin_basamak(img):
    """Paketin derin su gölgesi kenarı noktalı / damalı (kullanıcı 2026-12-16: "parazitli"): gölgeyi yumuşatıp
    temiz basamaklara böler (0 / 29 / 58 / 86 alfa). Paketten yeni üretilmiş kara katmanına BİR kez uygulanır."""
    a = np.asarray(img.convert('RGBA')).copy()
    al = a[..., 3].astype(float)
    su = (al < 250) & (al != 127)
    b = _kutu(np.where(su, np.clip(al / DERIN_ALFA, 0, 1), 0.0), DERIN_YARICAP)
    n = len(DERIN_BASAMAK) - 1
    q = np.zeros(b.shape, int)
    for t in np.linspace(0, 1, n + 2)[1:-1]:
        q += b >= t
    a[su, 0], a[su, 1], a[su, 2] = DERIN_RGB
    a[su, 3] = np.array(DERIN_BASAMAK, np.uint8)[q][su]
    return Image.fromarray(a, 'RGBA')


def main():
    a = np.asarray(Image.open(os.path.join(DST, 'd_kara.png')).convert('RGBA'))
    kara = a[..., 3] >= 250
    d = mesafe(kara)
    h, w = kara.shape
    r = np.clip((d + 1) * 4, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([r, r, r, np.full_like(r, 255)]), 'RGBA').save(os.path.join(DST, 'd_su_mesafe.png'))
    ak = np.zeros((h, w, 4), np.uint8)
    ak[..., 0] = int(round((AKIS[0] * 0.5 + 0.5) * 255))
    ak[..., 1] = int(round((AKIS[1] * 0.5 + 0.5) * 255))
    ak[..., 2] = np.where(d >= DOGUM_MESAFE, 255, 0)
    ak[..., 3] = 255
    Image.fromarray(ak, 'RGBA').save(os.path.join(DST, 'd_su_akis.png'))
    print('su dokulari', w, 'x', h, 'su px', int((~kara).sum()), 'dogum px', int((d >= DOGUM_MESAFE).sum()))


if __name__ == '__main__':
    main()
