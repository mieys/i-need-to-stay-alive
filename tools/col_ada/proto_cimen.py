# PROTOTİP (kullanıcı 2026-12-04: "çölün bazı kısımlarında kendisiyle uygun yeşil yerler olmasını istiyorum sahile yakın"). Oyuna YAZMAZ.
# Üreteç SAHIL_CIMEN yamaları (gen_col_ada.py build_terrain_ada) gerçek görüntüde; turuncu kum + sakin dalga şeritleri (madde 945) de çizilir.
# İlk sürümde B/C renk seçenekleri (çimeni oranla yeşile boyama) vardı; kullanıcı: "sen yaratma assetlerimizi kullan" -> yalnız setin kendi
# çimeni. Oyunda çimenin üstünde shader'ın V ot tutamları da olur (burada yok).
# Çıktı: tools/col_ada/out/proto/cimen.png (yakın kesit, 4 panel) + cimen_genel.png (burnun tamamı, yamalar nerede)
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
ACIK = np.array(G.KUM_ACIK, float)
KOYU = np.array([223, 149, 91], float)
ZEMIN_MALZ = ('Zemin Toprak', 'Zemin Çimen', 'Su ayrıntılar 2', 'Kum süsleri', 'Filiz')


def render(m, use, rect, kar_full):
    cw, ch = (rect[2] - rect[0]) * T, (rect[3] - rect[1]) * T
    can = np.zeros((ch, cw, 3), float)
    can[...] = 30 / 255.0
    yy, xx = np.mgrid[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float)
    serit = K.dalga(xx, yy)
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
            if lname in ZEMIN_MALZ:
                duz = (np.abs(t[..., :3] - ACIK).sum(-1) < 10) & (t[..., 3] > 0)
                st = serit[sy:sy + T, sx:sx + T] & duz
                t[st, :3] = t[st, :3] * (KOYU / ACIK)
            a = t[..., 3:4] / 255.0
            can[sy:sy + T, sx:sx + T] = t[..., :3] / 255.0 * a + can[sy:sy + T, sx:sx + T] * (1 - a)
    hz = kar_full[rect[1] * T:rect[3] * T, rect[0] * T:rect[2] * T].astype(float) / 255.0
    can = hz[..., :3] * hz[..., 3:4] + can * (1 - hz[..., 3:4])
    return Image.fromarray((can * 255 + 0.5).astype(np.uint8), 'RGB')


def main():
    os.makedirs(OUT, exist_ok=True)
    m, imgs, hl, hs, spawn, blocked, reach, kar = G.build()
    kar_full = np.array(kar.resize((C.W * T, C.H * T), Image.BILINEAR))
    g = m.c_grass.astype(np.int32)
    S = np.pad(g, ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    wy, wx = 17, 30
    best, bxy = -1, (0, 0)
    for y in range(0, g.shape[0] - wy):
        for x in range(0, g.shape[1] - wx):
            v = S[y + wy, x + wx] - S[y, x + wx] - S[y + wy, x] + S[y, x]
            if v > best:
                best, bxy = v, (x, y)
    lab = np.zeros_like(g)
    n = 0
    for y, x in zip(*np.nonzero(g)):
        if lab[y, x]:
            continue
        n += 1
        st = [(y, x)]
        lab[y, x] = n
        while st:
            a, b = st.pop()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = a + dy, b + dx
                if 0 <= yy < g.shape[0] and 0 <= xx < g.shape[1] and g[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    st.append((yy, xx))
    print('çimen hücresi', int(g.sum()), 'yama', n, [int((lab == i).sum()) for i in range(1, n + 1)])
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 20)
    rect = (bxy[0], bxy[1], bxy[0] + wx, bxy[1] + wy)
    yakin = render(m, imgs, rect, kar_full).crop((0, 0, 480, 270)).resize((960, 540), Image.NEAREST)
    pr = (C.PX0, C.PY0, C.PX0 + C.PLAY, C.PY0 + C.PLAY)
    genel = render(m, imgs, pr, kar_full)
    genel.thumbnail((960, 960), Image.LANCZOS)
    dg = ImageDraw.Draw(genel)
    sc = genel.width / ((pr[2] - pr[0]) * T)
    dg.rectangle(((rect[0] - pr[0]) * T * sc, (rect[1] - pr[1]) * T * sc, (rect[2] - pr[0]) * T * sc, (rect[3] - pr[1]) * T * sc), outline=(255, 255, 255), width=2)
    sheet = Image.new('RGB', (960 + 8 + genel.width, max(540, genel.height)), (255, 255, 255))
    sheet.paste(yakin, (0, 0))
    sheet.paste(genel, (968, 0))
    d = ImageDraw.Draw(sheet)
    for x, t in ((0, 'Yakın (setin kendi çöl çimeni)'), (968, 'Burnun tamamı (beyaz kutu = yakın)')):
        d.rectangle((x, 0, x + 16 + 10 * len(t), 30), fill=(0, 0, 0))
        d.text((x + 8, 4), t, font=font, fill=(255, 255, 255))
    sheet.save(os.path.join(OUT, 'cimen.png'))
    print('yazıldı', os.path.join(OUT, 'cimen.png'))


if __name__ == '__main__':
    main()
