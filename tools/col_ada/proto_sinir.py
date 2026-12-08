# Geçilmez sınır efekti PROTOTİPLERİ (madde 938 sonrası, kullanıcı "bunu beğenmedim"): gerçek oyun görüntüsü (gizli masaüstü,
# col_ada_tur.ps1 -Noktalar "sinir:78,44" -Tam -Gizle "yok:SinirKarartma,HUD|hud:HUD") üzerine farklı sınır efektleri bindirilir.
# Kamera = oyuncu (78,44 hücresi) merkezli, zoom 2 (hud görüntüsüyle ortalama hata ~1/255 doğrulandı).
# Çıktı: tools/col_ada/out/proto/sinir_<harf>.png + sinir_karsilastirma.png
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402

TUR = os.path.join(HERE, 'out', 'tur')
OUT = os.path.join(HERE, 'out', 'proto')
CAM = (78 * 16 + 8, 44 * 16 + 8)
ZOOM = 2.0
R = G.KARARTMA_PX
LIM_CELLS = 6


def fields():
    cap = {}
    orig = G.sinir_karartma

    def spy(closed, light):
        cap['c'], cap['l'] = closed, light
        return orig(closed, light)
    G.sinir_karartma = spy
    G.build()
    G.sinir_karartma = orig

    def up(a):
        return Image.fromarray((np.kron(a.astype(np.uint8), np.ones((R, R), np.uint8)) * 255), 'L')
    light = np.asarray(up(cap['l'])) > 0
    lim = LIM_CELLS * R
    d2 = np.full(light.shape, lim * lim + 1, np.int32)
    hh, ww = light.shape
    for dy in range(-lim, lim + 1):
        for dx in range(-lim, lim + 1):
            q = dx * dx + dy * dy
            if q > lim * lim:
                continue
            src = light[max(0, dy):hh + min(0, dy), max(0, dx):ww + min(0, dx)]
            dst = d2[max(0, -dy):hh + min(0, -dy), max(0, -dx):ww + min(0, -dx)]
            np.minimum(dst, np.where(src, q, dst), out=dst)
    dist = np.sqrt(d2) / R  ## hücre
    shore = np.asarray(up(cap['c']).filter(ImageFilter.GaussianBlur(0.6 * R)), np.float64) / 255.0
    shore = np.clip((shore - 0.25) / 0.5, 0.0, 1.0)
    return dist, shore


def to_screen(a, size):
    W, H = size
    w0x, w0y = CAM[0] - W / 2 / ZOOM, CAM[1] - H / 2 / ZOOM
    box = (w0x / R, w0y / R, (w0x + W / ZOOM) / R, (w0y + H / ZOOM) / R)
    im = Image.fromarray(a.astype(np.float32), 'F')
    return np.asarray(im.transform((W, H), Image.EXTENT, box, Image.BILINEAR), np.float64)


def ease_out(t):
    return 1.0 - (1.0 - t) ** 2


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def luma(img):
    return img[..., 0] * 0.3 + img[..., 1] * 0.59 + img[..., 2] * 0.11


def mix(a, b, k):
    return a + (b - a) * k[..., None]


def main():
    os.makedirs(OUT, exist_ok=True)
    yok = np.asarray(Image.open(os.path.join(TUR, 'col_ada_sinir_yok.png')).convert('RGB'), np.float64)
    size = (yok.shape[1], yok.shape[0])
    dist, shore = fields()
    D = to_screen(dist, size)
    S = to_screen(shore, size)
    gray = np.repeat(luma(yok)[..., None], 3, axis=2)
    out = {}
    ## A: şu anki (siyah, 5 hücrede 0,88)
    k = ease_out(np.clip(D / 5.0, 0, 1)) * S
    out['A'] = ('A  Şu anki: siyah, geniş', yok * (1 - 0.88 * k[..., None]))
    ## B: görüş sisi dili (vision_fog: renksizleşme + koyu mavi ton), 3 hücre
    k = smooth(np.clip(D / 3.0, 0, 1)) * S
    g = mix(yok, gray, 0.7 * k)
    out['B'] = ('B  Görüş sisi gibi: soluk + mavi-gri', mix(g, np.full_like(yok, 1.0) * np.array([10, 18, 38]), 0.5 * k))
    ## C: kısa + hafif, sıcak koyu (2 hücre, en fazla 0,5) - anakara seçilir kalır
    k = smooth(np.clip(D / 2.0, 0, 1)) * S
    out['C'] = ('C  Kısa + hafif: kenarda sıcak gölge', mix(yok, np.full_like(yok, 1.0) * np.array([40, 24, 14]), 0.5 * k))
    ## D: kum perdesi (çöl teması): renksizleşip açık kum rengine boğulur, 4 hücre
    k = smooth(np.clip(D / 4.0, 0, 1)) * S
    g = mix(yok, gray, 0.5 * k)
    out['D'] = ('D  Kum perdesi: açık toz rengi', mix(g, np.full_like(yok, 1.0) * np.array([222, 196, 150]), 0.62 * k))
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 30)
    tiles = []
    for key, (label, arr) in out.items():
        im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB')
        im.save(os.path.join(OUT, 'sinir_%s.png' % key))
        sm = im.resize((960, 540), Image.BOX)
        d = ImageDraw.Draw(sm)
        d.rectangle((0, 0, 560, 46), fill=(0, 0, 0))
        d.text((12, 7), label, font=font, fill=(255, 255, 255))
        tiles.append(sm)
    grid = Image.new('RGB', (1928, 1088), (255, 255, 255))
    for i, t in enumerate(tiles):
        grid.paste(t, ((i % 2) * 968, (i // 2) * 548))
    grid.save(os.path.join(OUT, 'sinir_karsilastirma.png'))
    print('yazıldı', OUT)


if __name__ == '__main__':
    main()
