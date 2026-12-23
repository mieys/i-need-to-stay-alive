"""Kabuk Kubbe yumusak surum: dogrudan yari saydam kahverengi; yerden tepeye belirir, durur, tepeden ayaga iner. D biraz belirgin, E daha solgun."""
import sys, re, math
import numpy as np
src = open(__file__.replace("fx2.py", "fx.py"), encoding="utf-8").read()
exec(src[:src.index("# ---------- A:")])
def yumusak(guc):
    ic, et, kn, isik, q = kabuk(RX, RY, None)
    r = boya(ic, et, kn, isik, q); h, w = ic.shape
    dis, ek, bev, ac_ = sil(ic), ic & (kn < 0.075), ic & (kn < 0.19), ic & (r >= 4)
    def katman(*ks):
        c = np.zeros((h, w, 3), np.uint8); a = np.zeros((h, w), float)
        for m, renk, al in ks: c[m] = renk; a[m] = al * guc
        return c, a
    arka = katman((ic, (212, 116, 60), 158), (ac_, (238, 152, 88), 164), (bev, (176, 88, 52), 166), (ek, (112, 56, 50), 176), (dis, (92, 46, 50), 196))
    onde = katman((ic, (226, 130, 72), 34), (bev, (176, 88, 52), 52), (ek, (112, 56, 50), 120), (dis, (92, 46, 50), 0))
    y, x = np.mgrid[0:h, 0:w]
    def kare(f):
        t = f / 30.0; on, ar = bos(), bos()
        ac, kap = sm(-0.02, 0.2, t), sm(0.75, 1.15, t)
        if t <= 0 or kap >= 1: return on, ar
        m = ic
        if kap > 0:
            kes = 1.02 * kap * (h - 4); yer = kes / RY; en = RX * math.sqrt(max(0.02, 1 - max(0, 1 - yer) ** 2))
            m = ic & (y >= kes + en * ALT * np.sqrt(np.clip(1 - ((x - w / 2 + .5) / en) ** 2, 0, 1)) - 2)
        for im, (c, a) in ((ar, arka), (on, onde)):
            koy(im, c, m, FX - w // 2, FY + 4 - h, np.clip(a * ac * (1 - 0.5 * kap), 0, 255).astype(np.uint8))
        return on, ar
    return kare
for ad, g in (("D", 1.0), ("E", 0.82)):
    fn = yumusak(g); k = [fn(f) for f in range(40)]; yaz(ad, [z[0] for z in k], [z[1] for z in k])
