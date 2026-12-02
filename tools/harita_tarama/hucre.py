import sys, tmx_oku
r, ts, L = tmx_oku.load('../../harita/Harita.tmx')
x0, y0, x1, y1 = map(int, sys.argv[1:5])
for y in range(y0, y1 + 1):
    for x in range(x0, x1 + 1):
        hits = []
        for k, v in L.items():
            if (x, y) in v:
                src, lid = tmx_oku.tsname(ts, v[(x, y)])
                hits.append('%s=%s#%d%s' % (k.split('/')[-1], src.replace('.tsx', ''), lid, '' if v[(x,y)] < 0x20000000 else 'F'))
        print((x, y), ' | '.join(hits))
