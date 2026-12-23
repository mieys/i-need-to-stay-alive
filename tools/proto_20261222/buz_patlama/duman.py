# Soguk duman prototipleri: disa acilan, ucu kivrilan duman seritleri + alcak pus + yumusak cekirdek isigi. Duz alfa bantlari, dither yok.
# B = secilen (yavaslatan), D = B'nin donduran surumu. python duman.py <A|B|C|D> <R>   -> out/duman_<v>_<R>.png (kare seridi, N kare)
import math, os, random, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
V, R = sys.argv[1], int(sys.argv[2])
N, RY, PAD = 18, 0.62, 12
K = R / 52.0
rnd = random.Random({"A": 4, "B": 9, "C": 6, "D": 12}[V] * 100 + R)
CFG = {
    "A": dict(n=9, side=0, curl=5.6, base=0.7, w=5.0, rise=5, glow=0.42, haze=0.44, amax=0.74,
              ramp=[(48, 88, 172), (68, 122, 206), (98, 160, 230), (142, 198, 244), (196, 230, 250)]),
    "B": dict(n=9, side=1, curl=4.6, base=1.25, w=4.7, rise=6, glow=0.5, haze=0.42, amax=0.74,
              ramp=[(78, 70, 178), (82, 106, 214), (92, 152, 236), (134, 198, 246), (198, 232, 252)]),
    "C": dict(n=6, side=0, curl=5.0, base=0.8, w=4.6, rise=4, glow=0.42, haze=0.46, amax=0.74,
              ramp=[(44, 100, 164), (60, 138, 198), (92, 176, 222), (140, 210, 238), (198, 236, 248)]),
    "D": dict(n=11, side=1, curl=4.8, base=1.25, w=4.2, rise=9, glow=0.42, haze=0.46, amax=0.72,
              ramp=[(66, 72, 184), (68, 110, 216), (84, 154, 236), (122, 194, 246), (182, 226, 250)]),
}[V]
if R >= 88:
    CFG["n"] += 3
    CFG["w"] *= 0.86


def ease(t):
    t = min(1.0, max(0.0, t))
    return 1 - (1 - t) ** 3


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


S = np.linspace(0, 1, 90)
strands = []
off = rnd.random()
for k in range(CFG["n"]):
    a = 2 * math.pi * (k + off + rnd.uniform(-0.3, 0.3)) / CFG["n"]
    sg = CFG["side"] or (1 if k % 2 else -1)
    big = rnd.uniform(0.86, 1.0) if k % 3 else rnd.uniform(0.62, 0.78)
    for f in range(2):
        cur = CFG["curl"] * rnd.uniform(0.8, 1.2) * (1 if f == 0 else 0.6)
        head = a + (0 if f == 0 else rnd.uniform(-0.2, 0.2)) - sg * CFG["base"] * 0.5
        dth = sg * (CFG["base"] + cur * S ** 3.2)
        spd = 1.0 - 0.55 * S ** 2
        px = np.cumsum(np.cos(head + dth) * spd) + math.cos(a) * 14
        py = np.cumsum(np.sin(head + dth) * spd) + math.sin(a) * 14
        m = np.hypot(px, py).max()
        L = R * big * (1 if f == 0 else 0.8) - CFG["w"] * K
        strands.append(dict(x=px / m * L, y=py / m * L, w=CFG["w"] * K * (1 if f == 0 else 0.62) * rnd.uniform(0.85, 1.15), d=rnd.uniform(0, 0.09), up=0.0,
                            a=1.0 if f == 0 else 0.7, ph=rnd.uniform(0, 6.28)))
if V == "C":
    for k, (ox, hh, sg) in enumerate(((-0.62, 0.66, 1), (-0.12, 1.0, -1), (0.36, 0.8, 1), (0.8, 0.5, -1))):
        lean = np.sin(S * 5.2 + k) * 0.10 * R * S
        dth = sg * 5.4 * S ** 3.4
        px = np.cumsum(np.sin(dth) * (1 - 0.5 * S ** 2))
        py = np.cumsum(-np.cos(dth) * (1 - 0.5 * S ** 2))
        m = np.abs(py).max()
        strands.append(dict(x=ox * R * (0.75 + 0.25 * S) + px / m * hh * R * 0.9 + lean, y=py / m * hh * R * 0.95 / RY, w=4.4 * K, d=0.05 + 0.03 * k, up=1.0, a=1.0, ph=k * 1.7))
if V == "D":
    for k in range(6):
        a = 2 * math.pi * (k + 0.4 + rnd.uniform(-0.2, 0.2)) / 6
        dth = 1.1 + 4.4 * S ** 3
        px = np.cumsum(np.cos(a - 0.55 + dth) * (1 - 0.5 * S ** 2)) + math.cos(a) * 10
        py = np.cumsum(np.sin(a - 0.55 + dth) * (1 - 0.5 * S ** 2)) + math.sin(a) * 10
        m = np.hypot(px, py).max()
        strands.append(dict(x=px / m * R * 0.5, y=py / m * R * 0.5 - 7 * K * S, w=4.0 * K, d=0.12, up=0.0, a=0.9, ph=k * 1.1))
W = int(2 * (R + PAD))
TOP = R * (1.25 if V == "C" else RY) + CFG["rise"] * K + PAD
H = int(2 * TOP)
WOB = 0.0
cx, cy = W / 2.0, H / 2.0
gy, gx = np.mgrid[0:H, 0:W]
gx, gy = gx + 0.5 - cx, gy + 0.5 - cy
gl = [dict(a=2 * math.pi * (k + rnd.uniform(-0.3, 0.3)) / 6, r=rnd.uniform(0.35, 0.8), b=rnd.randint(2, 7), n=rnd.randint(7, 10)) for k in range(6)]
frames = []
for i in range(N):
    q = i / (N - 1.0)
    keep = np.ones((H, W))
    ridge = np.zeros((H, W))
    for s in strands:
        t = max(0.0, q - s["d"] * 0.6)
        hd = 0.24 + 0.76 * ease(t / 0.42)
        tl = 1.1 * max(0.0, (t - 0.12) / 0.80) ** 1.1
        env = sm(tl - 0.02, tl + 0.3, S + (0.3 if tl <= 0 else 0.0)) * (1 - sm(hd - 0.16, hd + 0.02, S))
        if tl <= 0:
            env = 1 - sm(hd - 0.16, hd + 0.02, S)
        age = 1 + 0.55 * t
        w = s["w"] * (0.62 + 0.62 * np.sin(np.pi * np.clip(S * 0.72 + 0.02, 0, 1))) * age * (0.45 + 0.55 * np.sqrt(np.clip(env, 0, 1)))
        den = env * s["a"] / age ** 1.1 * (1 - 0.95 * sm(0.45, 0.88, np.array(t)))
        sway = np.sin(S * 6 + s["ph"] + i * 0.28) * 2.2 * K * S * min(1.0, t * 3)
        grow = 0.42 + 0.58 * ease(t / 0.4) if not s["up"] else 0.5 + 0.5 * ease(t / 0.5)
        X = s["x"] * grow + sway
        Y = s["y"] * grow * RY - CFG["rise"] * K * q * S - 3 * K
        dd = np.zeros((H, W))
        for x_, y_, w_, e_ in zip(X, Y, w, den):
            if e_ < 0.02:
                continue
            r2 = ((gx - x_) ** 2 + ((gy - y_) / (0.86 if not s["up"] else 1.0)) ** 2) / (w_ * w_)
            dd = np.maximum(dd, e_ * np.exp(-r2 * 1.1))
        keep *= 1 - 0.5 * dd
        ridge = np.maximum(ridge, dd)
    d = 0.72 * ridge + 0.28 * (1 - keep)
    rr = np.hypot(gx, gy / RY) / (R * (0.4 + 0.58 * ease(q / 0.4)))
    ang = np.arctan2(gy / RY, gx)
    edge = 1 + 0.06 * np.sin(ang * 5 + 1.3) + 0.05 * np.sin(ang * 8 + 0.4)
    hz = CFG["haze"] * (1 - sm(0.45, 1.0, rr / edge)) * (1 - sm(0.3, 0.95, np.array(q)))
    d = 1 - (1 - d) * (1 - hz)
    up = np.pad(d, 3)
    light = d - 0.55 * up[0:H, 2:W + 2]
    lev = np.digitize(d, [0.10, 0.22, 0.36, 0.52, 0.70])
    alpha = np.array([0, 0.18, 0.34, 0.50, 0.63, CFG["amax"]])[lev]
    tone = np.clip(np.digitize(0.72 * d + 0.55 * light, [0.20, 0.40, 0.62, 0.84]), 0, 4)
    rgb = np.array(CFG["ramp"], float)[tone]
    gr = np.hypot(gx, (gy + 3 * K) / 0.74) / (R * (0.34 + 0.34 * min(1, q * 3)))
    ga = CFG["glow"] * np.clip(1 - gr, 0, 1) ** 1.5 * max(0.0, 1 - q / 0.5)
    na = ga + alpha * (1 - ga)
    gc = np.array((186, 230, 248) if V != "D" else (150, 208, 246), float)
    out = np.zeros((H, W, 4))
    out[..., :3] = (gc * ga[..., None] + rgb * (alpha * (1 - ga))[..., None]) / np.maximum(na, 1e-6)[..., None]
    out[..., 3] = np.where(na > 0.015, na, 0)
    for g in gl:
        l = (i - g["b"]) / g["n"]
        if not 0 <= l < 1:
            continue
        rg = g["r"] * R * (0.6 + 0.4 * ease(l * 1.4))
        sx, sy = int(cx + math.cos(g["a"]) * rg), int(cy + math.sin(g["a"]) * rg * RY - (4 + 8 * l) * K)
        a = 0.8 * math.sin(math.pi * (0.12 + 0.88 * l))
        pts = [(0, 0, 1.0)] + [(o * dx, o * dy, 0.62 if o == 1 else 0.32) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) for o in ((1, 2) if 0.2 < l < 0.7 else (1,))]
        if V == "D" and 0.12 < l < 0.85:
            pts = [(0, 0, 1.0)] + [(dx * o, dy * o, 0.85 if o == 1 else 0.6) for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)) for o in (1, 2)] + [(0, 2, 0.6), (0, -2, 0.6), (0, 1, 0.85), (0, -1, 0.85)]
        for ox, oy, f in pts:
            if 0 <= sy + oy < H and 0 <= sx + ox < W:
                k = a * f
                c = out[sy + oy, sx + ox]
                c[:3] = np.array((222, 246, 252)) if c[3] < 0.05 else np.array((222, 246, 252)) * k + c[:3] * (1 - k)
                c[3] = max(c[3], k)
    out[..., 3] *= 255
    frames.append(np.clip(out, 0, 255).astype(np.uint8))
Image.fromarray(np.concatenate(frames, 1)).save(os.path.join(HERE, "out", "duman_%s_%d.png" % (V, R)))
print(V, R, frames[0].shape, "kenar", max(int(q[0, :, 3].max()) + int(q[-1, :, 3].max()) + int(q[:, 0, 3].max()) + int(q[:, -1, 3].max()) for q in frames))
