# Madde 831: yaprakçık (dolu eğik parça) -> küme damgaları -> cimen_yaprak2.gdshaderinc satırları + örnekle yan yana önizleme.
import os, random, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
P = {  # '/' sağa yatık DOLU yaprakçık (3 px kalın), 'ters' aynası; 1 gövde, 2 parlak üst kenar, 3 koyu dip
 '/': ["....22",
       "..2211",
       ".21111",
       "11113.",
       "113...",
       "3....."],
 '/k': ["..22",
        ".211",
        "1113",
        "13.."],
}
P['ters'] = [r[::-1] for r in P['/']]
P['tersk'] = [r[::-1] for r in P['/k']]
KUMELER = {  # (yaprakçık, x, y) - yaprakçıklar birbirine yaslanır (örnekte kümeler dolgun)
 'A': [('/', 0, 4), ('/', 3, 1), ('/k', 7, 0), ('tersk', 6, 5), ('/k', 2, 7)],
 'B': [('/', 0, 2), ('/k', 4, 0), ('tersk', 4, 4)],
 'D': [('/', 0, 3), ('/', 3, 0), ('/k', 6, 4)],
 'C': [('/k', 0, 0)],
}


def kur(parts):
    g = {}
    for name, ox, oy in parts:
        for y, r in enumerate(P[name]):
            for x, ch in enumerate(r):
                if ch != '.':
                    c = int(ch)
                    q = (ox + x, oy + y)
                    if q not in g or g[q] == 3 or (c != 3 and g[q] == 1 and c == 2):
                        g[q] = c
    w = max(p[0] for p in g) + 1
    h = max(p[1] for p in g) + 1
    rows = []
    for y in range(h):
        v = 0
        for x in range(w):
            v = (v << 2) | g.get((x, y), 0)
        rows.append(v)
    return w, h, rows, g


def main():
    st = {k: kur(v) for k, v in KUMELER.items()}
    order = ['A', 'B', 'C', 'D']
    sh = os.path.join(os.path.dirname(HERE), 'cimen_yaprak2.gdshaderinc')
    s = open(sh, encoding='utf-8').read()
    i = s.index('int yk_satir(int k, int y) {'); j = s.index('int yk_damga(')
    body = ['int yk_satir(int k, int y) {']
    for n, k in enumerate(order):
        w, h, rows, _ = st[k]
        body.append('\tif (k == %d) { int r[%d] = int[%d](%s); return r[y]; }' % (n, h, h, ', '.join(map(str, rows))))
    body.append('\treturn 0;\n}\n')
    body.append('const ivec2 YK_BOY[4] = ivec2[4](%s);\n\n' % ', '.join('ivec2(%d, %d)' % st[k][:2] for k in order))
    open(sh, 'w', encoding='utf-8', newline='\n').write(s[:i] + '\n'.join(body) + s[j:])
    print({k: st[k][:2] for k in order})
    pal = {1: (38, 137, 72), 2: (40, 155, 69), 3: (34, 100, 89)}
    base = (35, 119, 77)
    img = Image.new('RGB', (58, 65), base)
    rr = random.Random(3)

    def put(k, ox, oy, mir):
        w, h, _, g = st[k]
        for (x, y), c in g.items():
            X = ox + (w - 1 - x if mir else x)
            if 0 <= X < 58 and 0 <= oy + y < 65 and img.getpixel((X, oy + y)) == base:
                img.putpixel((X, oy + y), pal[c])
    for cy in range(0, 65, 17):
        for cx in range(0, 58, 17):
            if rr.random() < 0.85:
                k = rr.choice('AABBD'); w, h = st[k][:2]
                put(k, cx + rr.randint(0, max(0, 17 - w)), cy + rr.randint(0, max(0, 17 - h)), rr.random() < 0.3)
    for cy in range(0, 65, 8):
        for cx in range(0, 58, 8):
            if rr.random() < 0.3:
                put('C', cx + rr.randint(0, 4), cy + rr.randint(0, 4), rr.random() < 0.3)
    ref = Image.open(sys.argv[1]).convert('RGB')
    big = img.resize((58 * 27 // 10, 65 * 27 // 10), Image.NEAREST)
    can = Image.new('RGB', (ref.width + big.width + 10, max(ref.height, big.height)), (0, 0, 0))
    can.paste(ref, (0, 0)); can.paste(big, (ref.width + 10, 0))
    can.resize((can.width * 3, can.height * 3), Image.NEAREST).save(sys.argv[2])


if __name__ == '__main__':
    main()
