import sys, math
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1:3]
p = Image.open(SRC).convert("RGBA")
W, H = 26, 36
s = Image.new("RGBA", (W * 3, H * 4))
for r in range(4):
    for c in range(3):
        f = p.crop((c * W, r * H, c * W + W, r * H + 32)); s.paste(f, (c * W, r * H))
        if c == 0: print(r, f.getbbox())
s.save(OUT + "/ari_sheet.png")

K, D, A, G, C = (112, 52, 40), (206, 112, 24), (243, 164, 34), (255, 206, 74), (255, 243, 188)
PAL = {'k': K, 'd': D, 'a': A, 'g': G, 'c': C}
DAMLA = ["""
.........
.........
....k....
...kgk...
..kgcak..
..kgaak..
..kadak..
...kkk...
.........
.........
""", """
.........
....k....
...kgk...
...kgk...
..kgcgk..
.kgcgaak.
.kgcaaak.
.kgaaadk.
..kaddk..
...kkk...
""", """
....k....
....k....
...kgk...
...kgk...
..kgcak..
..kgcak..
..kgaak..
..kgadk..
...kdk...
....k....
"""]
d = Image.new("RGBA", (9 * 3, 10))
for i, t in enumerate(DAMLA):
    for y, l in enumerate(t.split()):
        for x, q in enumerate(l):
            if q != '.': d.putpixel((i * 9 + x, y), PAL[q] + (255,))
d.save(OUT + "/damla.png")

FW, FH, OX, OY, N, COL = 72, 72, 36, 40, 48, 8
def yol(u):
    a = math.radians(150) + u * math.tau * 1.55
    if u <= 0.8:
        r, k = 1.0, u / 0.8
    else:
        q = (u - 0.8) / 0.2; r, k = 1.0 - q * q * (3 - 2 * q), 1.0
    return 23 * r * math.cos(a), 14 - 13 * k + 8.5 * r * math.sin(a), math.sin(a)
def bas(t): return 1.0 * min(1.0, max(0.0, t / 1.0)) ** 0.9
def kuyruk(t): return min(1.0, max(0.0, (t - 0.34) / 1.0)) ** 1.05
M = 700
Y = [yol(i / M) for i in range(M + 1)]
def serit(tip):
    on, ar = [Image.new("RGBA", (FW * COL, FH * math.ceil(N / COL))) for _ in range(2)]
    for f in range(N):
        t = f / 30.0; a, b = kuyruk(t), bas(t)
        if b - a < 0.004: continue
        hedef = {0: {}, 1: {}}
        for i in range(int(a * M), int(b * M) + 1):
            x, y, z = Y[i]; u = max(0.0, (i / M - a) / (b - a))
            w = 3.1 * min(1.0, u * 1.7) ** 0.8 * (1.0 if u < 0.94 else 0.8) * (0.86 + 0.14 * math.sin(u * 9 + t * 7))
            kat = 0 if z >= 0 or i / M > 0.86 else 1
            for py in range(math.floor(y - w - 1), math.ceil(y + w + 2)):
                for px in range(math.floor(x - w - 1), math.ceil(x + w + 2)):
                    m = math.hypot(px + .5 - x, py + .5 - y)
                    if m < w:
                        v = (w - m, (py + .5 - y) / w, (px + .5 - x) / w, u, w)
                        if (px, py) not in hedef[kat] or hedef[kat][(px, py)][0] < v[0]: hedef[kat][(px, py)] = v
        if tip:
            for q in hedef[0]: hedef[1].pop(q, None)
        for kat, im in ((0, on), (1, ar)):
            for (px, py), v in hedef[kat].items():
                n = v[1] + v[2] * 0.25
                if tip == 0:
                    if v[4] < 1.2: c = G if n < 0 else A
                    else: c = C if -0.62 < n < -0.22 and v[3] > 0.3 else G if n < 0.05 else A if n < 0.55 else D
                    if kat: c = {C: G, G: A, A: D, D: (172, 88, 24)}[c]
                    al = 255
                else:
                    parlak = v[4] > 1.2 and -0.62 < n < -0.2 and v[3] > 0.3
                    ton = ((245, 205, 150, .70), (236, 158, 52, .60), (226, 124, 30, .56)) if tip == 1 else ((214, 146, 78, .42), (190, 104, 20, .33), (176, 78, 6, .29))
                    q = ton[0] if parlak else ton[1] if n < 0.4 else ton[2]
                    son = v[3] < 0.3
                    c = (int(q[0] * .9), int(q[1] * .8), int(q[2] * .7)) if son else q[:3]
                    al = int(255 * q[3] * (0.85 if son else 1.0))
                X, Yy = px + OX, py + OY
                if 0 <= X < FW and 0 <= Yy < FH: im.putpixel((f % COL * FW + X, f // COL * FH + Yy), c + (al,))
    on.save(f"{OUT}/serit{tip}_on.png"); ar.save(f"{OUT}/serit{tip}_arka.png")
    return on, ar
for tip in (0, 1, 2): on, ar = serit(tip)

HW, HH = 64, 44
R, SQ = 7.4, 0.58
def cek(k, dol, par):
    g = np.zeros((HH, HW, 4), np.uint8)
    merkez = [(0, 0)] + [(R * 1.76 * math.cos(math.radians(30 + 60 * i)), R * 1.76 * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    for (mx, my), b, e in zip(merkez, k, par):
        if b <= 0.05: continue
        for y in range(HH):
            for x in range(HW):
                qx, qy = x + .5 - HW / 2 - mx, (y + .5 - HH / 2) / SQ - my
                h = max(abs(qy), abs(qy) * 0.5 + abs(qx) * 0.8660254)
                i = R * 0.8660254 * 0.93 * b
                if h > i: continue
                ken = i - h
                v = qy / i
                if ken < 1.3: c = (C if e > 0.5 else G) if v < -0.1 else (G if e > 0.5 else D)
                elif v > 0.45: c = A if e < 0.5 else G
                elif v < -0.3 and qx < i * 0.1: c = C if e > 0.12 else (255, 222, 120)
                else: c = G if e > 0.5 else (248, 184, 54)
                g[y, x] = c + (int(255 * dol),)
    return Image.fromarray(g)
def ease(x):
    x = min(1, max(0, x)); q = 1.70158; return 1 + (q + 1) * (x - 1) ** 3 + q * (x - 1) ** 2
def kare(t, sure):
    k, e = [], []
    for i in range(7):
        ac = 0.0 if i == 0 else 0.10 + 0.05 * (i - 1)
        b = ease((t - ac) / 0.22) if t > ac else 0
        kap = sure * (7 - i) / 7.0
        if t > kap - 0.2: b *= max(0, (kap - t) / 0.2)
        k.append(max(0, b))
        par = max(0.0, 1.0 - max(0, t - ac - 0.12) / 0.45)
        e.append(par)
    return k, e
SURE = 8.0
NC = int(SURE * 30) + 1
pet = Image.new("RGBA", (HW * 16, HH * 16))
for f in range(NC):
    k, e = kare(f / 30.0, SURE)
    pet.paste(cek(k, 0.9, e), (f % 16 * HW, f // 16 * HH))
pet.save(OUT + "/petek.png")
z = Image.new("RGBA", (FW * 6, FH * 2 + HH * 2), (34, 102, 76, 255))
for i, f in enumerate((6, 14, 22, 29, 35, 40)):
    for im in (ar, on): z.alpha_composite(im.crop((f % COL * FW, f // COL * FH, f % COL * FW + FW, f // COL * FH + FH)), (i * FW, 0))
for i, f in enumerate((3, 6, 10, 26, 110, 215)):
    z.alpha_composite(pet.crop((f % 16 * HW, f // 16 * HH, f % 16 * HW + HW, f // 16 * HH + HH)), (i * FW, FH + 4))
z.alpha_composite(d, (4, FH + HH + 20))
z.resize((z.width * 4, z.height * 4), 0).save(sys.argv[3])
