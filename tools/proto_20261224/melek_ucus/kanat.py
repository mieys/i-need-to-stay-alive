"""python kanat.py CIKTI -> kanat pozlarini (on/arka ve yan) oyunun kanat paletiyle cizer"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw
LIGHT, MID, RIM, UNDER = (0xe5, 0xde, 0xef, 255), (0xd3, 0xcb, 0xf2, 255), (0x9e, 0x97, 0xb6, 255), (0x5c, 0x57, 0x64, 255)
SS = 8


def _feather(d, base, ang, length, width, label):
    c, s = math.cos(ang), math.sin(ang)
    pts = []
    prof = [(0.0, 0.6), (0.3, 1.0), (0.62, 1.0), (0.84, 0.72), (0.96, 0.3), (1.0, 0.0)]
    for t, w in prof:
        pts.append((t * length, w * width / 2))
    for t, w in reversed(prof):
        pts.append((t * length, -w * width / 2))
    d.polygon([((base[0] + x * c - y * s) * SS, (base[1] + x * s + y * c) * SS) for x, y in pts], fill=label)


def wing(size, root, arm_a, arm_l, prim_a, sec_a, prim_l, sec_l, n_prim=5, n_sec=3, width=3.9):
    """Acilar derece, 0 = disa (sag), - = yukari. root: omuz pikseli. Sag kanat cizilir."""
    W, H = size
    im = Image.new("L", (W * SS, H * SS), 0)
    d = ImageDraw.Draw(im)
    a = math.radians(arm_a)
    wrist = (root[0] + math.cos(a) * arm_l, root[1] + math.sin(a) * arm_l)
    lab = 1
    n = n_sec + n_prim
    for i in range(n):
        u = i / (n - 1)
        k = min(1.0, u * n / n_sec) if n_sec else 1.0
        bx = (root[0] + (wrist[0] - root[0]) * k, root[1] + (wrist[1] - root[1]) * k)
        e = u * u * (3 - 2 * u)
        ang = sec_a + (prim_a - sec_a) * (0.35 * u + 0.65 * e)
        ln = sec_l + (prim_l - sec_l) * math.sin(math.pi / 2 * min(1.0, u * 1.15))
        _feather(d, bx, math.radians(ang), ln, width, lab)
        lab += 1
    nx, ny = -math.sin(a) * 1.5, math.cos(a) * 1.5
    d.polygon([(p[0] * SS, p[1] * SS) for p in ((root[0] - nx, root[1] - ny), (wrist[0] - nx, wrist[1] - ny), (wrist[0] + nx, wrist[1] + ny), (root[0] + nx, root[1] + ny))], fill=lab)
    r = 1.6
    d.ellipse([(wrist[0] - r) * SS, (wrist[1] - r) * SS, (wrist[0] + r) * SS, (wrist[1] + r) * SS], fill=lab)
    g = np.array(im)
    out = np.zeros((H, W), int)
    for y in range(H):
        for x in range(W):
            b = g[y * SS:(y + 1) * SS, x * SS:(x + 1) * SS].ravel()
            if (b > 0).mean() >= 0.5:
                out[y, x] = np.bincount(b[b > 0]).argmax()
    for _ in range(2):
        P = np.pad(out > 0, 1).astype(int)
        nb = P[:-2, 1:-1] + P[2:, 1:-1] + P[1:-1, :-2] + P[1:-1, 2:]
        out[nb <= 1] = 0
    return shade(out)


def shade(lab):
    H, W = lab.shape
    P = np.pad(lab, 1)
    top, arm = lab.max(), lab == lab.max()
    m = np.zeros((H, W), int)
    for y in range(H):
        for x in range(W):
            v = lab[y, x]
            if v:
                m[y, x] = 2 if v != top and v % 2 == 1 else 1
    for _ in range(3):
        Q = np.pad(m, 1)
        n = m.copy()
        for y in range(H):
            for x in range(W):
                if not m[y, x]:
                    continue
                o = 3 - m[y, x]
                four = [Q[y, x + 1], Q[y + 2, x + 1], Q[y + 1, x], Q[y + 1, x + 2]]
                eight = [Q[y + j, x + i] for j in range(3) for i in range(3) if (i, j) != (1, 1)]
                if four.count(m[y, x]) == 0 or eight.count(m[y, x]) <= 1 or (four.count(m[y, x]) == 1 and eight.count(o) >= 5):
                    n[y, x] = o
        m = n
    img = np.zeros((H, W, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            if not lab[y, x]:
                continue
            up, dn, lf, rt = P[y, x + 1], P[y + 2, x + 1], P[y + 1, x], P[y + 1, x + 2]
            c = MID if m[y, x] == 2 else LIGHT
            if not up:
                c = RIM
            if not dn:
                c = UNDER if lf or rt else RIM
            elif not rt and up:
                c = RIM
            img[y, x] = c
    return Image.fromarray(img)


# --- on / arka gorunus: 8 karelik cirpma (0 = en yukarida, 4 = en asagida)
SZ = (30, 60)
ROOT = (3.0, 30.0)
FLAP = [
    dict(arm_a=-66, arm_l=7.5, prim_a=-78, sec_a=18, prim_l=16.0, sec_l=7.0),
    dict(arm_a=-46, arm_l=8.0, prim_a=-44, sec_a=48, prim_l=16.5, sec_l=7.5),
    dict(arm_a=-20, arm_l=8.5, prim_a=-4, sec_a=82, prim_l=16.0, sec_l=7.5),
    dict(arm_a=4, arm_l=8.0, prim_a=32, sec_a=104, prim_l=15.0, sec_l=7.5),
    dict(arm_a=20, arm_l=7.0, prim_a=60, sec_a=118, prim_l=14.0, sec_l=7.0),
    dict(arm_a=-20, arm_l=6.0, prim_a=58, sec_a=116, prim_l=13.0, sec_l=7.0),
    dict(arm_a=-50, arm_l=6.5, prim_a=30, sec_a=106, prim_l=13.0, sec_l=7.0),
    dict(arm_a=-70, arm_l=7.0, prim_a=-26, sec_a=70, prim_l=14.5, sec_l=7.0),
]
FLAP_S = [
    dict(arm_a=-84, arm_l=7.0, prim_a=-64, sec_a=22, prim_l=15.5, sec_l=7.0),
    dict(arm_a=-60, arm_l=7.5, prim_a=-36, sec_a=34, prim_l=16.0, sec_l=7.0),
    dict(arm_a=-28, arm_l=7.5, prim_a=-4, sec_a=52, prim_l=15.5, sec_l=7.0),
    dict(arm_a=6, arm_l=7.0, prim_a=24, sec_a=66, prim_l=14.5, sec_l=7.0),
    dict(arm_a=34, arm_l=6.0, prim_a=52, sec_a=78, prim_l=13.5, sec_l=7.0),
    dict(arm_a=0, arm_l=5.5, prim_a=52, sec_a=88, prim_l=12.5, sec_l=7.0),
    dict(arm_a=-44, arm_l=6.0, prim_a=26, sec_a=78, prim_l=12.5, sec_l=7.0),
    dict(arm_a=-76, arm_l=6.5, prim_a=-20, sec_a=52, prim_l=14.0, sec_l=7.0),
]


def flap_s(i):
    return wing(SZ, ROOT, **FLAP_S[i % 8])


def flap(i):
    return wing(SZ, ROOT, **FLAP[i % 8])


if __name__ == "__main__":
    O = sys.argv[1]
    Z = 8
    sh = Image.new("RGBA", (SZ[0] * Z * 8, SZ[1] * Z * 2), (96, 120, 72, 255))
    for i in range(8):
        sh.alpha_composite(flap(i).resize((SZ[0] * Z, SZ[1] * Z), 0), (i * SZ[0] * Z, 0))
        sh.alpha_composite(flap_s(i).resize((SZ[0] * Z, SZ[1] * Z), 0), (i * SZ[0] * Z, SZ[1] * Z))
    sh.save(O + "/kanat.png")
