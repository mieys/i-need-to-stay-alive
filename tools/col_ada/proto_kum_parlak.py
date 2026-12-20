# PROTOTİP (kullanıcı 2026-12-16: "çöl haritası aşırı parlak ve göz yoruyor"). Oyuna YAZMAZ. proto_kum.py'nin gerçek üreteç görüntüsü,
# kum ailesinin hedef turuncusu (gen_col_ada.KUM_ACIK) daha koyu / daha az doygun seçeneklerle. Dalga şeridi oranı oyundakiyle aynı
# (CD_DALGA_KOYU / KUM_ACIK). Oyunun harita_renk sıkıştırması (parlaklık > 0,7) burada yok; karşılaştırma görelidir.
# Çıktı: tools/col_ada/out/proto/kum_parlak.png
import colorsys
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402
import kum_desen as K  # noqa: E402
import proto_kum as P  # noqa: E402

C = G.C
T = 16
OUT = os.path.join(HERE, 'out', 'proto')
ESKI = np.array([210, 178, 104], float)
SIMDI = np.array([227, 158, 91], float)
DALGA_ORAN = np.array([223, 149, 91], float) / SIMDI


def hsv_ayar(rgb, v, s):
    h, s0, v0 = colorsys.rgb_to_hsv(*(np.array(rgb) / 255.0))
    return np.array(colorsys.hsv_to_rgb(h, s0 * s, v0 * v)) * 255.0


SECENEK = (
    ('ŞİMDİ', SIMDI),
    ('A: hafif (-%10 parlak, -%12 doygun)', hsv_ayar(SIMDI, 0.90, 0.88)),
    ('B: orta (-%18 parlak, -%20 doygun)', hsv_ayar(SIMDI, 0.82, 0.80)),
    ('C: koyu kum (-%26 parlak, -%25 doygun)', hsv_ayar(SIMDI, 0.74, 0.75)),
)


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
    yy, xx = np.mgrid[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float)
    serit = K.dalga(xx, yy, periyot=K.PERIYOT)
    shots = []
    P.ESKI = SIMDI
    P.kum_ailesi = G.kum_ailesi
    for name, acik in SECENEK:
        P.ACIK = acik
        use = {k: (P.boya(v) if k in P.BOYALI else v) for k, v in orig.items()}
        koyu = acik * DALGA_ORAN
        cw, ch = (rect[2] - rect[0]) * T, (rect[3] - rect[1]) * T
        can = np.zeros((ch, cw, 4), float)
        can[..., 3] = 1.0
        can[..., :3] = 30 / 255.0
        for _, lname in C.LAYERS:
            if lname == 'Orman parçaları' or lname not in m.layers:
                continue
            for (x, y), (ts, co, fl) in m.layers[lname].items():
                if not (rect[0] <= x < rect[2] and rect[1] <= y < rect[3]):
                    continue
                t = C.tile_rgba(use, ts, co, fl).astype(float)
                if lname == 'Su':
                    t = t.copy()
                    t[..., :3] = C.WATER_COLOR
                sy, sx = (y - rect[1]) * T, (x - rect[0]) * T
                if lname in P.ZEMIN_MALZ:
                    duz = (np.abs(t[..., :3] - np.round(acik)).sum(-1) < 10) & (t[..., 3] > 0)
                    st = serit[sy:sy + T, sx:sx + T] & duz
                    t[st, :3] = t[st, :3] * (koyu / acik)
                a = t[..., 3:4] / 255.0
                dst = can[sy:sy + T, sx:sx + T, :3]
                can[sy:sy + T, sx:sx + T, :3] = t[..., :3] / 255.0 * a + dst * (1 - a)
        hz = kar_full[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float) / 255.0
        hc = np.clip(hz[..., :3] * 255.0 * (acik / SIMDI), 0, 255)
        ha = hz[..., 3:4]
        can[..., :3] = hc / 255.0 * ha + can[..., :3] * (1 - ha)
        im = Image.fromarray((can[..., :3] * 255 + 0.5).astype(np.uint8), 'RGB')
        ox, oy = x0 - rect[0] * T, y0 - rect[1] * T
        c = im.crop((ox, oy, ox + W2, oy + H2)).resize((W2 * 2, H2 * 2), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 16 + 11 * len(name), 30), fill=(0, 0, 0))
        d.text((8, 4), name, font=font, fill=(255, 255, 255))
        shots.append(c)
        print(name, tuple(int(round(v)) for v in acik))
    sheet = Image.new('RGB', (W2 * 4 + 8, H2 * 4 + 8), (255, 255, 255))
    for k, s in enumerate(shots):
        sheet.paste(s, ((k % 2) * (W2 * 2 + 8), (k // 2) * (H2 * 2 + 8)))
    sheet = sheet.resize((sheet.width // 2, sheet.height // 2), Image.NEAREST)
    sheet.save(os.path.join(OUT, 'kum_parlak.png'))
    print('yazıldı', os.path.join(OUT, 'kum_parlak.png'))


if __name__ == '__main__':
    main()
