import sys, os
from PIL import Image
SRC, OUT, ON = sys.argv[1:4]
C = {'G':(100,116,122),'W':(228,232,218),'O':(72,69,98),'w':(183,200,194),'o':(53,64,72),'g':(80,85,88),'R':(104,60,72),'E':(232,104,40),'e':(248,159,73),'b':(161,86,48)}
YAN1 = """
...........OOO...
..........OGGGO..
.........OGGGGG..
...OOOOOOOGGWWWg.
.bOwWWWWWWGwWoWg.
beGWWOOOWWgGWWEER
EeGWOwWWOWWgwwRRR
.EoGOWwOWWWWWwgO.
.beoOOOwwwwwwGo..
....oooGGGGGoo...
"""
YAN2 = """
...........OOO...
..........OGGGO..
...OO....OGGGGG..
..OWwOOOOOGGWWWg.
..OWWwOWWWGwWoWg.
beoOWWwOWWgGWWEER
EeGwOOOWWWWgwwRRR
bEoGwWWWWWWWWwgO.
.b.oGwwwwwwwwGo..
....oooGGGGGoo...
"""
ON1 = """
....be..eb....
....EOooOE....
...OGwwwwGO...
..OwWWWWWWwO..
.OwWWOOOOWWwO.
OwWWOGGGGOWWwO
gWGogGGGGgoGWg
gGOoGWGGWGoOGg
oO.oWoWWoWo.Oo
...OGwEEwGO...
....OgRRgO....
.....oooo.....
"""
ON2 = """
.....be.eb....
....EOooOE....
gO.OGwwwwGO.Og
WGOwWWWWWWwOGW
gWWWWOOOOWWWWg
.OwWOGGGGOWwO.
..OogGGGGgoO..
...oGWGGWGo...
...oWoWWoWo...
...OGwEEwGO...
....OgRRgO....
.....oooo.....
"""
ARK1 = """
.....OOOO.....
....OGGGGO....
...ogGGGGgo...
...oggGGggo...
...oggggggo...
..OOgGGGGgOO..
.OwGwWWWWwGwO.
OwWWWWWWWWWWwO
gWGOWWWWWWOGWg
gGOOwWWWWwOOGg
oo.oGwWWwGo.oo
....oGwwGo....
...eEOooOEe...
...be....eb...
"""
ARK2 = """
.....OOOO.....
....OGGGGO....
...ogGGGGgo...
...oggGGggo...
gO.oggggggo.Og
WGOOgGGGGgOOGW
gWWGwWWWWwGWWg
.OwWWWWWWWWwO.
..OwWWWWWWwO..
...OwWWWWwO...
...oGwWWwGo...
....oGwwGo....
...EeOooOeE...
....eb..be....
"""
W = 24
def harf(t):
    r = t.strip("\n").split("\n"); assert len({len(x) for x in r}) == 1, [len(x) for x in r]
    f = Image.new("RGBA", (len(r[0]), len(r)))
    for y, s in enumerate(r):
        for x, c in enumerate(s):
            if c != '.': f.putpixel((x, y), C[c] + (255,))
    return f
def koy(f, alt=20):
    o = Image.new("RGBA", (W, W)); o.alpha_composite(f, ((W - f.width) // 2, alt - f.height)); return o
def egim(f, k):
    o = Image.new("RGBA", (f.width, f.height + 8))
    for x in range(f.width):
        o.paste(f.crop((x, 0, x + 1, f.height)), (x, 4 + round((x - f.width / 2) * k)))
    return o.crop(o.getbbox())
p = Image.open(SRC).convert("RGBA")
def yuru(r, c):
    f = p.crop((c * 42, r * 36, (c + 1) * 42, (r + 1) * 36)); return koy(f.crop(f.getbbox()))
T = 0
L = []
for a, b, c in ((YAN1, ON1, ARK1), (YAN2, ON2, ARK2)):
    y, o, u = harf(a), harf(b), harf(c)
    yon = [y, egim(y, .34), o, egim(y, .34).transpose(0), y.transpose(0), egim(y, -.34).transpose(0), u, egim(y, -.34)]
    L += [koy(f) for f in yon]
s = Image.new("RGBA", (W * 8, W * 2))
for i, f in enumerate(L): s.alpha_composite(f, (i % 8 * W, i // 8 * W))
s.save(os.path.join(OUT, "kay_sheet.png"))
y = Image.new("RGBA", (W * 3, W * 4))
for r in range(4):
    for c in range(3): y.alpha_composite(yuru(r, c), (c * W, r * W))
y.save(os.path.join(OUT, "yuru_sheet.png"))
z = Image.new("RGBA", (1240, 330), (93, 127, 69, 255)); z.alpha_composite(s.resize((s.width * 6, s.height * 6), 0), (0, 10)); z.save(ON)
