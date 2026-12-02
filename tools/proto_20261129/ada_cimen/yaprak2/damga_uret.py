# Çimen "Yaprak Kümeleri" 2. tur damga üreteci (madde 831): kullanıcının 2. örneğindeki gibi EĞİK İNCE YAPRAK çizgileri (2 px kalın, 4-6 px
# uzun, çoğu sağa yatık "/"), 4-6 yapraklık yelpaze kümeleri. Her yaprak: uç pikseli parlak (2), gövde (1), alt-sağ kenarında koyu teal (3).
# Çıktı: damgalar.json (satır başına 2 bit int) + onizleme.png (örnekle aynı ölçek: dünya pikseli 2x).
# Kullanım: python -I tools/proto_20261129/ada_cimen/yaprak2/damga_uret.py [ornek.png]
import json, math, os, random, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
R = random.Random(31)
W = 15  # damga en çok 15 px (2 bit x 15 = 30 bit, int sığar)


def leaf(g, x0, y0, ang, L):
    """x0,y0 dip; ang derece (0 = sağ, 90 = yukarı); örnekteki gibi 2-3 px kalın eğik yaprak, ucu 2 px parlak, dibi koyu"""
    dx, dy = math.cos(math.radians(ang)), -math.sin(math.radians(ang))
    pts = [(round(x0 + dx * i), round(y0 + dy * i)) for i in range(L)]
    body = set()
    for k, (x, y) in enumerate(pts):
        body.add((x, y)); body.add((x + 1, y))
        if 1 <= k <= L - 3:
            body.add((x + 1, y + 1))  # orta kısım daha dolgun
    for p in body:
        g[p] = 1
    for x, y in pts[-2:]:
        g[(x, y)] = 2
    bx, by = pts[0]
    for q in ((bx - 1, by + 1), (bx, by + 1), (bx + 1, by + 1)):  # dip gölgesi
        if q not in body and R.random() < 0.7:
            g[q] = 3


def cluster(n, spread):
    """örnekteki gibi: yapraklar kümede hemen hemen PARALEL (tarak / yelpaze), dipleri 3 px arayla ve her biri bir öncekinden biraz
    yukarıda (eğik yelpaze), boylar 5-7"""
    g = {}
    base = R.uniform(spread[0], spread[1])
    for i in range(n):
        ang = base + R.uniform(-7, 7)
        L = R.randint(5, 7)
        ox = i * 3 + R.randint(0, 1)
        oy = -i + R.randint(0, 1)
        leaf(g, ox, oy, ang, L)
    xs = [p[0] for p in g]; ys = [p[1] for p in g]
    x0, y0 = min(xs), min(ys)
    w, h = max(xs) - x0 + 1, max(ys) - y0 + 1
    if w > W:
        return None
    rows = []
    for y in range(h):
        v = 0
        for x in range(w):
            v = (v << 2) | g.get((x + x0, y + y0), 0)
        rows.append(v)
    return {'w': w, 'h': h, 'rows': rows, 'pix': {(x - x0, y - y0): c for (x, y), c in g.items()}}


def main():
    stamps = []
    tries = 0
    while len(stamps) < 6 and tries < 200:
        tries += 1
        kind = len(stamps)
        if kind < 3:
            s = cluster(R.randint(3, 4), (45, 62))      # iri küme, sağa yatık
        elif kind < 5:
            s = cluster(2, (45, 62))                    # küçük küme
        else:
            s = cluster(1, (45, 60))                    # tek yaprak
        if s:
            stamps.append(s)
    json.dump([{k: v for k, v in s.items() if k != 'pix'} for s in stamps], open(os.path.join(HERE, 'damgalar.json'), 'w'))
    # önizleme: 80x88 dünya pikseli, 20 px hücre %80 küme / 10 px %20 tek yaprak, 2x
    pal = {1: (38, 137, 72), 2: (40, 155, 69), 3: (34, 100, 89)}
    img = Image.new('RGB', (80, 88), (35, 119, 77))
    rr = random.Random(5)
    for cy in range(0, 88, 20):
        for cx in range(0, 80, 20):
            if rr.random() < 0.85:
                s = stamps[rr.randint(0, 4)]
                ox, oy = cx + rr.randint(0, max(0, 20 - s['w'])), cy + rr.randint(0, max(0, 20 - s['h']))
                mir = rr.random() < 0.3
                for (x, y), c in s['pix'].items():
                    X = ox + (s['w'] - 1 - x if mir else x)
                    if 0 <= X < 80 and 0 <= oy + y < 88:
                        img.putpixel((X, oy + y), pal[c])
    big = img.resize((160, 176), Image.NEAREST)
    if len(sys.argv) > 1:
        ref = Image.open(sys.argv[1]).convert('RGB')
        can = Image.new('RGB', (ref.width + 170, max(ref.height, 176)), (0, 0, 0))
        can.paste(ref, (0, 0)); can.paste(big, (ref.width + 10, 0))
        big = can
    big.resize((big.width * 3, big.height * 3), Image.NEAREST).save(os.path.join(HERE, 'onizleme.png'))
    print([(s['w'], s['h']) for s in stamps])


if __name__ == '__main__':
    main()
