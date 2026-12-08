# PROTOTİP (kullanıcı 2026-12-04: "çitler bu biyoma hiç uymuyor çöl biyomuna uygun olacak şekilde shader ekler misin çitlere"). Oyuna YAZMAZ.
# Çit karoları (harita/col/c_cit.png = ana evin exterior.png çiti: kırmızımsı ahşap + MAVİ-GRİ ray ve kontur) çöl için yeniden renklenir;
# buradaki renk hesabı shaders/col_cit.gdshader'ın AYNISI (seçilen seçenek oraya taşınır). Yarı saydam gölge pikselleri (a < 0,9) değişmez.
#   A ağarmış ahşap : güneşte ağarmış, açık gri-bej ahşap (koyu kontur korunur), ray / kontur maviden sıcak tona
#   B kum tonu      : YALNIZ TON döner (parlaklık aynı): ahşap kumlu kahve, mavi ray / kontur sıcak kahve
#   C A + kum tozu  : A + kazık diplerinde kum tozu (kazığın bittiği yerden 4 piksel yukarı, satır satır düz bant, dither yok)
# Çıktı: tools/col_ada/out/proto/cit_renk.png
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402

C = G.C
T = 16
OUT = os.path.join(HERE, 'out', 'proto')
YW = np.array([0.299, 0.587, 0.114])
IW = np.array([0.596, -0.274, -0.322])
QW = np.array([0.211, -0.523, 0.312])


def yiq(rgb):
    return rgb @ YW, rgb @ IW, rgb @ QW


def rgb_of(y, i, q):
    return np.stack([y + 0.956 * i + 0.621 * q, y - 0.272 * i - 0.647 * q, y - 1.106 * i + 1.703 * q], -1).clip(0, 1)


def yon(rgb255):
    _, i, q = yiq(np.array(rgb255, float) / 255.0)
    m = np.hypot(i, q)
    return i / m, q / m


def recolor(a, mode):
    """a: (h, w, 4) uint8 çit atlası (karo içi satır = y % 16) -> yeniden renklenmiş kopya"""
    f = a.astype(float) / 255.0
    rgb, al = f[..., :3], f[..., 3]
    y, i, q = yiq(rgb)
    m = np.hypot(i, q)
    if mode == 'B':
        di, dq = yon((176, 128, 82))
        ny, nm = y, m
    else:
        di, dq = yon((205, 176, 134))
        lift = 1.0 - (1.0 - y) ** 1.7
        k = np.clip((y - 0.15) / 0.25, 0, 1)
        k = k * k * (3 - 2 * k)  ## smoothstep: koyu kontur koyu kalır
        ny = y + (lift - y) * k
        nm = 0.5 * m + 0.025
    out = rgb_of(ny, nm * di, nm * dq)
    if mode == 'C':
        dust = np.array([214, 188, 140]) / 255.0
        h = a.shape[0]
        row = np.arange(h) % T
        dist = np.full(a.shape[:2], 99)
        solid = al >= 0.9
        for k in range(1, 5):  ## alttaki ilk saydam / gölge pikseline uzaklık, karonun içinde
            below = np.zeros_like(solid)
            below[:-k] = ~solid[k:]
            ok = (row[:, None] + k < T) & below & (dist == 99)
            dist[ok] = k
        amt = np.select([dist == 1, dist == 2, dist == 3, dist == 4], [0.55, 0.42, 0.28, 0.14], 0.0)
        out = out * (1 - amt[..., None]) + dust * amt[..., None]
    res = a.copy()
    keep = al >= 0.9
    res[keep, :3] = (out[keep] * 255 + 0.5).astype(np.uint8)
    return res


def main():
    os.makedirs(OUT, exist_ok=True)
    m, imgs, hl, hs, spawn, blocked, reach, kar = G.build()
    kanat = [c for c in m.layers['Kapı']]
    gx = (min(x for x, _ in kanat) + max(x for x, _ in kanat) + 1) * T // 2
    gy = min(y for _, y in kanat) * T
    x0, y0 = gx - 300, gy - 180
    rect = (x0 // T, y0 // T, (x0 + 600) // T + 1, (y0 + 340) // T + 1)
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 20)
    orig = imgs['cit'].copy()
    kar_full = kar.resize((C.W * T, C.H * T), Image.BILINEAR)
    shots = []
    for name, mode in (('ŞİMDİ', None), ('A: ağarmış ahşap', 'A'), ('B: kum tonu (yalnız ton)', 'B'), ('C: ağarmış + dipte kum tozu', 'C')):
        imgs['cit'] = orig if mode is None else recolor(orig, mode)
        im = C.render(m, imgs, rect=rect).convert('RGBA')
        hz = kar_full.crop((rect[0] * T, rect[1] * T, rect[2] * T, rect[3] * T))  ## ev bu kesitte yok
        im.alpha_composite(hz)
        c = im.crop((x0 - rect[0] * T, y0 - rect[1] * T, x0 - rect[0] * T + 600, y0 - rect[1] * T + 340)).convert('RGB')
        c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 16 + 11 * len(name), 30), fill=(0, 0, 0))
        d.text((8, 4), name, font=font, fill=(255, 255, 255))
        shots.append(c)
    W2, H2 = shots[0].size
    sheet = Image.new('RGB', (W2 * 2 + 8, H2 * 2 + 8), (255, 255, 255))
    for k, s in enumerate(shots):
        sheet.paste(s, ((k % 2) * (W2 + 8), (k // 2) * (H2 + 8)))
    sheet.save(os.path.join(OUT, 'cit_renk.png'))
    ## yakın: atlasın 8 karosu x6
    row = [orig] + [recolor(orig, k) for k in 'ABC']
    z = np.concatenate([np.pad(r, ((2, 2), (0, 0), (0, 0))) for r in row], 0)
    Image.fromarray(z, 'RGBA').resize((z.shape[1] * 6, z.shape[0] * 6), Image.NEAREST).save(os.path.join(OUT, 'cit_renk_karolar.png'))
    print('yazıldı', os.path.join(OUT, 'cit_renk.png'))


if __name__ == '__main__':
    main()
