# PROTOTİP (kullanıcı 2026-12-04: "ama yol at arabası yolu gibi görünmüyor taşlı bir yol falan eklemeyi dener misin"). Oyuna / TMX'e YAZMAZ.
# Kuzey yolunun (madde 942) çitli koridorunda, yol ekseni boyunca yumuşak kıvrılan TAŞ ŞERİT: ana haritanın yol paketinin
# (Harita içerikleri/Yollar/PNG_Tiled, Road5 = ana haritada kullanılan arnavut kaldırımı) kesintisiz orta karosu döşenir, şeridin içinde
# merkezi kalan TAŞLAR tutulur (kenar taş taş girintili - paketin kendi blok kenarları gibi), kenara paketin "_ground" sürümünün koyu toprak
# çizgisi. Kapının güneyinde birkaç hücre burna taşar (yol kapıya bağlansın).
# Çıktı: tools/col_ada/out/proto/yol_*.png
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import gen_col_ada as G  # noqa: E402

C = G.C
OUT = os.path.join(HERE, 'out', 'proto')
PACK = os.path.normpath(os.path.join(ROOT, '..', 'Harita içerikleri', 'Yollar', 'PNG_Tiled'))
T = 16
SECENEK = [  ## (ad, dosya, orta karo, yarı genişlik px)
    ('A: Road5 yuvarlak taş', 'Road5_ground.png', (2, 2), 42),
    ('B: Road5 kare taş', 'Road5_ground.png', (7, 7), 42),
    ('C: Road2 kum rengi tuğla', 'Road2_ground.png', (2, 2), 42),
]
UZANTI = 6  ## kapının güneyinde burna taşan satır


def rim_color(fname):
    """paketin _ground sürümünde düz sürümde olmayan (kenar) piksellerin en sık rengi"""
    g = np.array(Image.open(os.path.join(PACK, fname)).convert('RGBA'))[16:64, 16:64]
    p = np.array(Image.open(os.path.join(PACK, fname.replace('_ground', ''))).convert('RGBA'))[16:64, 16:64]
    sel = (g[..., 3] > 200) & (p[..., 3] < 50)
    cols, n = np.unique(g[sel][:, :3], axis=0, return_counts=True)
    return tuple(int(v) for v in cols[np.argmax(n)])


def components(mask):
    """4-komşu bağlı bileşen etiketleri (scipy yok)"""
    H, W = mask.shape
    lab = np.zeros((H, W), np.int32)
    cur = 0
    for y in range(H):
        for x in range(W):
            if mask[y, x] and lab[y, x] == 0:
                cur += 1
                st = [(y, x)]
                lab[y, x] = cur
                while st:
                    a, b = st.pop()
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        yy, xx = a + dy, b + dx
                        if 0 <= yy < H and 0 <= xx < W and mask[yy, xx] and lab[yy, xx] == 0:
                            lab[yy, xx] = cur
                            st.append((yy, xx))
    return lab, cur


def dil(m, n=1):
    for _ in range(n):
        g = m.copy()
        g[1:] |= m[:-1]
        g[:-1] |= m[1:]
        g[:, 1:] |= m[:, :-1]
        g[:, :-1] |= m[:, 1:]
        m = g
    return m


def ero(m, n=1):
    return ~dil(~m, n)


def lane_center(yol, b, gl, gr):
    """satır başına koridor ortası (hücre), yumuşatılmış; kapının güneyinde kapı ortası"""
    H = yol.shape[0]
    c = np.full(H, np.nan)
    for y in range(H):
        xs = np.nonzero(yol[y])[0]
        if len(xs):
            c[y] = (xs.min() + xs.max() + 1) / 2.0
    for y in range(b, min(H, b + UZANTI + 1)):
        c[y] = (gl + gr + 1) / 2.0
    ys = np.nonzero(~np.isnan(c))[0]
    sm = c.copy()
    for y in ys:
        w = np.exp(-0.5 * ((ys - y) / 2.5) ** 2)
        sm[y] = float((c[ys] * w).sum() / w.sum())
    return sm, ys.min(), ys.max()


def build_road(yol, b, gl, gr, fname, tile, hw):
    H, W = yol.shape
    sm, y0, y1 = lane_center(yol, b, gl, gr)
    ## piksel maskesi: satır içi doğrusal ara değerli eksen, koridorun içinde kalacak şekilde yarı genişlik kırpılır
    py = np.arange(y0 * T, (y1 + 1) * T)
    cy = np.interp(py / T - 0.5, np.arange(H), np.nan_to_num(sm, nan=sm[y0])) * T
    M = np.zeros((H * T, W * T), bool)
    xs = np.arange(W * T)
    end_y = (y1 + 1) * T
    for i, p in enumerate(py):
        y = p // T
        h = float(hw)
        row = np.nonzero(yol[y])[0]
        if len(row):
            lo, hi = row.min() * T + 6, (row.max() + 1) * T - 6
            h = min(h, cy[i] - lo, hi - cy[i])
        ## güney ucu yuvarlak kapak
        if p > end_y - hw:
            dy = (p - (end_y - hw)) / float(hw)
            h *= float(np.sqrt(max(0.0, 1.0 - dy * dy)))
        M[p, (xs >= cy[i] - h) & (xs <= cy[i] + h)] = True
    ## doku: kesintisiz orta karo, dünya ızgarasına hizalı
    src = Image.open(os.path.join(PACK, fname)).convert('RGBA')
    t = np.array(src.crop((tile[0] * T, tile[1] * T, tile[0] * T + T, tile[1] * T + T)))
    ys_, xs_ = np.nonzero(M)
    by0, by1, bx0, bx1 = max(0, ys_.min() - 4), min(H * T, ys_.max() + 5), max(0, xs_.min() - 4), min(W * T, xs_.max() + 5)
    tex = np.tile(t, ((by1 - by0) // T + 2, (bx1 - bx0) // T + 2, 1))
    oy, ox = by0 % T, bx0 % T
    tex = tex[oy:oy + by1 - by0, ox:ox + bx1 - bx0]
    lum = tex[..., :3].astype(np.float32) @ np.array([0.3, 0.59, 0.11], np.float32)
    thr = (lum.min() + lum.max()) / 2.0
    stone = lum > thr
    lab, n = components(stone)
    Ml = M[by0:by1, bx0:bx1]
    keep = np.zeros(n + 1, bool)
    for i in range(1, n + 1):
        yy, xx = np.nonzero(lab == i)
        if Ml[int(yy.mean()), int(xx.mean())]:
            keep[i] = True
    K = keep[lab]
    L = ero(dil(K, 2), 2) | K
    rim = dil(L, 1) & ~L
    out = np.zeros((by1 - by0, bx1 - bx0, 4), np.uint8)
    out[L] = tex[L]
    out[L, 3] = 255
    rc = rim_color(fname)
    out[rim, :3] = rc
    out[rim, 3] = 255
    return Image.fromarray(out, 'RGBA'), (bx0, by0)


ZEMIN = ('Zemin Toprak', 'Zemin Çimen', 'Leke')
SUS = ('Kum süsleri', 'Filiz', 'Çiçekler 1', 'Çalılar', 'Çalılar1')


def draw_layers(im, m, imgs, names, road, off, rect):
    """C.render gibi ama var olan tuvalin üstüne; SUS katmanlarında yol şeridine değen karo atlanır"""
    ra = np.array(road)[..., 3] > 0
    ox, oy = off
    for _, name in C.LAYERS:
        if name not in names or name == 'Orman parçaları':
            continue
        for (x, y), (ts, co, fl) in m.layers[name].items():
            if not (rect[0] <= x < rect[2] and rect[1] <= y < rect[3]):
                continue
            if name in SUS:
                sy0, sx0 = y * T - oy, x * T - ox
                if 0 <= sy0 < ra.shape[0] and 0 <= sx0 < ra.shape[1] and ra[max(0, sy0):sy0 + T, max(0, sx0):sx0 + T].any():
                    continue
            t = C.tile_rgba(imgs, ts, co, fl)
            im.alpha_composite(Image.fromarray(np.ascontiguousarray(t), 'RGBA'), (x * T, y * T))


def main():
    os.makedirs(OUT, exist_ok=True)
    cap = {}
    orig = G.plan_road

    def spy(*a):
        r = orig(*a)
        cap['r'] = r
        return r
    G.plan_road = spy
    m, imgs, hl, hs, spawn, blocked, reach, kar = G.build()
    G.plan_road = orig
    closed2, fence, kapi, yol, kanat = cap['r']
    b = min(y for _, y in kanat)
    gl, gr = min(x for x, _ in kanat), max(x for x, _ in kanat)
    base = C.render(m, imgs).convert('RGBA')
    G.render_house(base, hl, hs)
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)
    gx, gy = (gl + gr + 1) * T // 2, b * T

    def crop(im, label):
        c = im.crop((gx - 240, gy - 230, gx + 240, gy + 40)).convert('RGB').resize((960, 540), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 14 + 12 * len(label), 34), fill=(0, 0, 0))
        d.text((8, 5), label, font=font, fill=(255, 255, 255))
        return c
    rect = ((gx - 260) // T, (gy - 250) // T, (gx + 260) // T + 1, (gy + 60) // T + 1)
    shots = []
    now = base.copy()
    now.alpha_composite(kar.resize(now.size, Image.BILINEAR))
    shots.append(crop(now, 'ŞİMDİ'))
    for name, fname, tile, hw in SECENEK:
        road, (ox, oy) = build_road(yol, b, gl, gr, fname, tile, hw)
        ## yol yer katmanı: zeminden sonra, yer süsü / çit / nesneler üstünde (prototipte: zemin üzerine yol, sonra çit + nesneler yeniden)
        im = C.render(m, imgs, layers=ZEMIN).convert('RGBA')
        im.alpha_composite(road, (ox, oy))
        ## şeridin üstündeki yer süsü / bitki silinir (gerçek üreteçte de silinecek)
        draw_layers(im, m, imgs, [n for _, n in C.LAYERS if n not in ZEMIN], road, (ox, oy), rect)
        G.render_house(im, hl, hs)
        im.alpha_composite(kar.resize(im.size, Image.BILINEAR))
        shots.append(crop(im, name))
    sheet = Image.new('RGB', (1928, 1088), (255, 255, 255))
    for i, s in enumerate(shots):
        sheet.paste(s, ((i % 2) * 968, (i // 2) * 548))
    sheet.save(os.path.join(OUT, 'yol_karsilastirma.png'))
    print('yazıldı', os.path.join(OUT, 'yol_karsilastirma.png'))


if __name__ == '__main__':
    main()
