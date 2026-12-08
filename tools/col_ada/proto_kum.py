# PROTOTİP (kullanıcı 2026-12-04, turuncu kum referansıyla: "çölün kumları için buna benzer bir shader hazırlar mısın renkleri de dahil buna
# benzemeli"). Oyuna YAZMAZ. Gerçek üreteç görüntüsünde:
#   1) çöl karo setlerinin KUM AİLESİ pikselleri (ton 15-52 derece, doygunluk > 0,25: kum, kum gölgesi, kıyı kumu, kum tümseği, kaya / nesne
#      altındaki kum) referans turuncusuna ORANLA kaydırılır (düz kum #d2b268 -> referansın açık tonu 227,158,91) - kemik / su / yeşil değişmez;
#   2) zemin malzemeli katmanlarda (zemin, kıyı, leke, kum süsü, filiz) düz kum pikselleri kum_desen.dalga şeritleriyle referansın koyu tonunu alır;
#   3) kum perdesi rengi aynı oranla.
# Seçenekler: A referans birebir / B iri şerit / C sakin (koyu ton yarı yolda). Çıktı: tools/col_ada/out/proto/kum.png
import colorsys  # noqa: F401
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402
import kum_desen as K  # noqa: E402

C = G.C
T = 16
OUT = os.path.join(HERE, 'out', 'proto')
ESKI = np.array([210, 178, 104], float)
ACIK = np.array([227, 158, 91], float)
KOYU = np.array([219, 139, 90], float)
BOYALI = ('zemin', 'leke', 'kiyi', 'filiz', 'nesne', 'kaktus', 'calilik')
ZEMIN_MALZ = ('Zemin Toprak', 'Zemin Çimen', 'Su ayrıntılar 2', 'Leke', 'Kum süsleri', 'Filiz')


def kum_ailesi(rgb):
    """(..., 3) 0-255 -> bool: kum ailesi (ton 15-52 derece, doygunluk > 0,25, parlaklık > 0,12)"""
    f = rgb.astype(float) / 255.0
    mx, mn = f.max(-1), f.min(-1)
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    d = np.maximum(mx - mn, 1e-6)
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return (h >= 15) & (h <= 52) & (s > 0.25) & (mx > 0.12)


def boya(sheet):
    out = sheet.copy()
    a = out[..., 3] > 0
    k = kum_ailesi(out[..., :3]) & a
    out[k, :3] = np.clip(out[k, :3] * (ACIK / ESKI) + 0.5, 0, 255).astype(np.uint8)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    m, imgs, hl, hs, spawn, blocked, reach, kar = G.build()
    kanat = list(m.layers['Kapı'])
    gx = (min(x for x, _ in kanat) + max(x for x, _ in kanat) + 1) * T // 2
    gy = max(y for _, y in kanat) * T + 120
    x0, y0, W2, H2 = gx - 240, gy - 135, 480, 270
    rect = (x0 // T - 1, y0 // T - 1, (x0 + W2) // T + 2, (y0 + H2) // T + 2)
    kar_full = np.array(kar.resize((C.W * T, C.H * T), Image.BILINEAR))
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 20)
    orig = {k: v.copy() for k, v in imgs.items()}
    boyali = {k: (boya(v) if k in BOYALI else v) for k, v in orig.items()}
    shots = []
    for name, mode in (('ŞİMDİ', None), ('A: referans birebir', 'A'), ('B: iri şerit', 'B'), ('C: sakin (az kontrast)', 'C')):
        use = orig if mode is None else boyali
        cw, ch = (rect[2] - rect[0]) * T, (rect[3] - rect[1]) * T
        can = np.zeros((ch, cw, 4), float)
        can[..., 3] = 1.0
        can[..., :3] = 30 / 255.0
        if mode:
            yy, xx = np.mgrid[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float)
            per = 14.0 if mode == 'B' else K.PERIYOT
            serit = K.dalga(xx, yy, periyot=per)
            koyu = KOYU if mode != 'C' else (ACIK + KOYU) / 2
        for _, lname in C.LAYERS:
            if lname == 'Orman parçaları':
                continue
            for (x, y), (ts, co, fl) in m.layers[lname].items():
                if not (rect[0] <= x < rect[2] and rect[1] <= y < rect[3]):
                    continue
                t = C.tile_rgba(use, ts, co, fl).astype(float)
                if lname == 'Su':
                    t = t.copy()
                    t[..., :3] = C.WATER_COLOR
                sy, sx = (y - rect[1]) * T, (x - rect[0]) * T
                if mode and lname in ZEMIN_MALZ:
                    duz = (np.abs(t[..., :3] - ACIK).sum(-1) < 10) & (t[..., 3] > 0)
                    st = serit[sy:sy + T, sx:sx + T] & duz
                    t[st, :3] = t[st, :3] * (koyu / ACIK)
                a = t[..., 3:4] / 255.0
                dst = can[sy:sy + T, sx:sx + T, :3]
                can[sy:sy + T, sx:sx + T, :3] = t[..., :3] / 255.0 * a + dst * (1 - a)
        hz = kar_full[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float) / 255.0
        hc = hz[..., :3] * 255.0
        if mode:
            hc = np.clip(hc * (ACIK / ESKI), 0, 255)
        ha = hz[..., 3:4]
        can[..., :3] = hc / 255.0 * ha + can[..., :3] * (1 - ha)
        im = Image.fromarray((can[..., :3] * 255 + 0.5).astype(np.uint8), 'RGB')
        ox, oy = x0 - rect[0] * T, y0 - rect[1] * T
        c = im.crop((ox, oy, ox + W2, oy + H2)).resize((W2 * 2, H2 * 2), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 16 + 11 * len(name), 30), fill=(0, 0, 0))
        d.text((8, 4), name, font=font, fill=(255, 255, 255))
        shots.append(c)
    sheet = Image.new('RGB', (W2 * 4 + 8, H2 * 4 + 8), (255, 255, 255))
    for k, s in enumerate(shots):
        sheet.paste(s, ((k % 2) * (W2 * 2 + 8), (k // 2) * (H2 * 2 + 8)))
    sheet.save(os.path.join(OUT, 'kum.png'))
    print('yazıldı', os.path.join(OUT, 'kum.png'))


if __name__ == '__main__':
    main()
