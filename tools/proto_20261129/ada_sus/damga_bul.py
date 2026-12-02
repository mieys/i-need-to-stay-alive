# Dört Köşe adası SÜS SERPİŞTİRME prototipi (2026-11-29): tileset görsellerinde tek başına duran küçük nesneleri ("damga") bulur.
# Damga = alfa bileşeninin kapladığı karo dikdörtgeni; o karolara başka bileşen taşmıyorsa geçerli. Çıktı: damgalar.json + damgalar.png (gözden geçirme).
# Kullanım: python -I tools/proto_20261129/ada_sus/damga_bul.py
import json
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
H = os.path.join(ROOT, 'harita')
SETS = [  # (tsx, png, ilk satır, son satır, en çok w, h)
    ('Flowers.tsx', 'köy insalar/Tiled_files/Flowers.png', 0, 99, 2, 2),
    ('spots_lianas.tsx', 'orman tileset/PNG/spots_lianas.png', 21, 99, 2, 2),
    ('Objects.tsx', 'Objects.png', 3, 23, 2, 2),
]


def comps(im):
    w, h = im.size
    a = im.split()[3].load()
    lab = [[-1] * w for _ in range(h)]
    out = []
    for y in range(h):
        for x in range(w):
            if a[x, y] > 0 and lab[y][x] < 0:
                k = len(out)
                st = [(x, y)]
                lab[y][x] = k
                px = []
                while st:
                    cx, cy = st.pop()
                    px.append((cx, cy))
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and a[nx, ny] > 0 and lab[ny][nx] < 0:
                                lab[ny][nx] = k
                                st.append((nx, ny))
                out.append(px)
    return out, lab


def main():
    res = []
    for tsx, png, r0, r1, mw, mh in SETS:
        im = Image.open(os.path.join(H, png)).convert('RGBA')
        cols = im.width // 16
        cs, lab = comps(im)
        # karo -> içindeki bileşenler
        tile_c = {}
        for k, px in enumerate(cs):
            for x, y in px:
                tile_c.setdefault((x // 16, y // 16), set()).add(k)
        seen = set()
        for k, px in enumerate(cs):
            if len(px) < 6:
                continue
            tx0 = min(p[0] for p in px) // 16
            tx1 = max(p[0] for p in px) // 16
            ty0 = min(p[1] for p in px) // 16
            ty1 = max(p[1] for p in px) // 16
            if ty0 < r0 or ty1 > r1 or tx1 - tx0 + 1 > mw or ty1 - ty0 + 1 > mh:
                continue
            tiles = [(x, y) for y in range(ty0, ty1 + 1) for x in range(tx0, tx1 + 1)]
            ks = set()
            for t in tiles:
                ks |= tile_c.get(t, set())
            # aynı karolardaki küçük kırıntılar (gölge, yaprak) aynı damgaya dahil; büyük yabancı bileşen varsa reddet
            if any(len(cs[o]) >= 6 and o != k and not all((p[0] // 16, p[1] // 16) in tiles for p in cs[o]) for o in ks):
                continue
            key = (tsx, tuple(tiles))
            if key in seen:
                continue
            seen.add(key)
            res.append({'tsx': tsx, 'x': tx0, 'y': ty0, 'w': tx1 - tx0 + 1, 'h': ty1 - ty0 + 1, 'cols': cols,
                         'id': ty0 * cols + tx0, 'px': sum(len(cs[o]) for o in ks)})
    json.dump(res, open(os.path.join(HERE, 'damgalar.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    # gözden geçirme sayfası
    cell = 40 * 2 + 14
    per = 24
    rows = (len(res) + per - 1) // per
    can = Image.new('RGBA', (per * cell, rows * cell), (122, 173, 85, 255))
    d = ImageDraw.Draw(can)
    cache = {}
    for i, s in enumerate(res):
        png = [p for t, p, *_ in SETS if t == s['tsx']][0]
        im = cache.setdefault(png, Image.open(os.path.join(H, png)).convert('RGBA'))
        cr = im.crop((s['x'] * 16, s['y'] * 16, (s['x'] + s['w']) * 16, (s['y'] + s['h']) * 16))
        cr = cr.resize((cr.width * 2, cr.height * 2), Image.NEAREST)
        X, Y = (i % per) * cell, (i // per) * cell
        can.alpha_composite(cr, (X + 2, Y + 12))
        d.text((X + 2, Y), '%d %s%d' % (i, s['tsx'][0], s['id']), fill=(255, 255, 255, 255))
    can.save(os.path.join(HERE, 'damgalar.png'))
    print(len(res), 'damga')


if __name__ == '__main__':
    main()
