# HARİTA CANLILIĞI asset'leri (2026-12-16): kullanıcının paketlerinden küçük kuş / kurbağa + akbaba gölgesi siluetini assets/canlilik/'e yazar.
# Kullanıcı: "kuş assetleri ve kurbağa assetleri ... ufak olmalılar, oyundaki pet kuşlar gibi olmamalılar" -> 2 kat küçültülür
# (32 px kuş karesi -> 16, 48 px kurbağa karesi -> 24); her 2x2 blok: yarısı doluysa dolu, renk = bloğun en koyu (kontur) ya da en sık rengi.
# Kullanım: python -I tools/canlilik/hazirla.py  (kaynak: Desktop/I need to stay alive/Kuş + ToxicFrog.zip)
import io
import os
import sys
import zipfile

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.dirname(ROOT)
OUT = os.path.join(ROOT, 'assets', 'canlilik')
KUS = os.path.join(SRC, 'Kuş')
FROG_ZIP = os.path.join(SRC, 'ToxicFrog.zip')
FROG = 'GreenBrown/ToxicFrogGreenBrown_%s.png'


def kucult(a):
    """RGBA (H, W) -> (H/2, W/2): kontur korunur"""
    h, w = a.shape[0] // 2, a.shape[1] // 2
    out = np.zeros((h, w, 4), np.uint8)
    lum = a[..., :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114], np.float32)
    for y in range(h):
        for x in range(w):
            blk = a[2 * y:2 * y + 2, 2 * x:2 * x + 2].reshape(4, 4)
            lb = lum[2 * y:2 * y + 2, 2 * x:2 * x + 2].reshape(4)
            op = blk[:, 3] > 127
            if op.sum() < 2:
                continue
            cols = blk[op]
            ls = lb[op]
            if ls.min() < 60:
                c = cols[int(np.argmin(ls))]
            else:
                keys = [tuple(c) for c in cols]
                c = np.array(max(set(keys), key=keys.count))
            out[y, x] = (c[0], c[1], c[2], 255)
    return out


def kus(ad):
    a = np.array(Image.open(os.path.join(KUS, ad)).convert('RGBA'))
    return kucult(a)


def siluet(ad, satir):
    """kartalın kanat açık uçuş satırı (önden) -> düz siyah silüet şeridi (3 kare, 32 px; akbaba gölgesi, küçültülmez: gökteki büyük kuş)"""
    a = np.array(Image.open(os.path.join(KUS, ad)).convert('RGBA'))[satir * 32:satir * 32 + 32]
    out = np.zeros_like(a)
    out[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(kus('bird_3_sparrow.png'), 'RGBA').save(os.path.join(OUT, 'serce.png'))
    Image.fromarray(kus('bird_2_white.png'), 'RGBA').save(os.path.join(OUT, 'serce_beyaz.png'))
    Image.fromarray(siluet('bird_2_eagle.png', 1), 'RGBA').save(os.path.join(OUT, 'akbaba_golge.png'))
    z = zipfile.ZipFile(FROG_ZIP)
    rows = []
    for anim in ('Idle', 'Hop'):
        a = np.array(Image.open(io.BytesIO(z.read(FROG % anim))).convert('RGBA'))
        k = kucult(a)
        pad = np.zeros((k.shape[0], 8 * 24, 4), np.uint8)
        pad[:, :k.shape[1]] = k
        rows.append(pad)
    Image.fromarray(np.concatenate(rows), 'RGBA').save(os.path.join(OUT, 'kurbaga.png'))
    print('yazıldı:', sorted(os.listdir(OUT)))


if __name__ == '__main__':
    sys.exit(main())
