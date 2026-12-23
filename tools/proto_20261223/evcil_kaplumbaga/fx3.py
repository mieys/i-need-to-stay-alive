"""Ucuncu tur: F Sirt Kabugu, G Kabuk Deseni (golgelendirici, burada bos), H Suzulen Kabuk."""
import sys, math
import numpy as np
src = open(__file__.replace("fx3.py", "fx.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------- A:")])
def sirt(gen, der):
    ic, et, kn, isik, q = kabuk(gen, der, None)
    ic, et, kn = (np.rot90(z) for z in (ic, et, kn))
    n = np.zeros(ic.shape); h, w = ic.shape
    y, x = np.mgrid[0:h, 0:w]; n = 0.55 - 1.1 * (y / h) + 0.35 * (1 - x / w)
    return ic, kn, boya(ic, et, kn, n, q, 0.1)
def f_kare(f):
    t = f / 30.0; on, ar = bos(), bos()
    if t <= 0 or t > 1.25: return on, ar
    b = 0.45 + 0.67 * ease(t / 0.1) - 0.12 * sm(0.1, 0.2, t)
    ic, kn, r = sirt(13.5 * b, 11.0 * b); h, w = ic.shape
    c = PAL[r].copy(); a = np.full(ic.shape, int(255 * (1 - sm(1.0, 1.25, t))), np.uint8)
    k = (t - 0.3) / 0.35
    if 0 < k < 1:
        y, x = np.mgrid[0:h, 0:w]; u = (y + x * 0.5) - k * (h + w * 0.5 + 6)
        l = ic & (u > -6) & (u < 0) & (r > 1); c[l] = K[5]
    koy(ar, c, ic, FX - 3 - w, FY - 17 - h // 2, a)
    return on, ar
def h_kare(f):
    t = f / 30.0; on, ar = bos(), bos()
    if t <= 0 or t > 0.72: return on, ar
    k = sm(0, 0.5, t); x = FX - 26 + 26 * k; y = FY - 1 - 15 * k - math.sin(math.pi * k) * 13
    b = (0.75 + 0.25 * ease(t / 0.15)) * (1 - 0.75 * sm(0.5, 0.7, t))
    rx, ry = 9.0 * b, 11.0 * b
    ic, et, kn, isik, q = kabuk(rx, ry, None); r = boya(ic, et, kn, isik, q, 0.1); h, w = ic.shape
    koy(on, PAL[r], ic, int(round(x - w / 2)), int(round(y - h / 2)), int(255 * (1 - 0.6 * sm(0.55, 0.72, t))))
    return on, ar
for ad, fn in (("F", f_kare), ("G", lambda f: (bos(), bos())), ("H", h_kare)):
    k = [fn(f) for f in range(40)]; yaz(ad, [z[0] for z in k], [z[1] for z in k])
