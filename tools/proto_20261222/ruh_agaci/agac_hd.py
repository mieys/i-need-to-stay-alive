import math, os
import numpy as np, cv2
from PIL import Image

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BU = os.path.dirname(os.path.abspath(__file__))
N, S = 12, 2
TOPLAR = [(47, 27, 20), (20, 53, 13), (45, 98, 25), (113, 14, 14), (147, 58, 12), (137, 83, 17), (101, 106, 12)]
ODUN = [(76, 48, 45), (117, 78, 71), (141, 99, 86), (166, 123, 100), (191, 151, 118), (217, 182, 138), (236, 201, 149)]
YAP = [(47, 79, 76), (62, 104, 99), (80, 128, 120), (97, 151, 140), (107, 168, 151), (128, 196, 169), (146, 222, 182), (169, 246, 191), (204, 252, 187)]
OT = [(45, 78, 84), (57, 96, 101), (69, 113, 118), (81, 142, 142), (96, 170, 162), (128, 200, 184)]
MAVI = [(95, 182, 198), (87, 147, 171), (51, 75, 97), (103, 214, 217), (80, 129, 153), (59, 91, 100), (108, 240, 228), (70, 108, 133), (61, 91, 115)]
TAS = [(95, 114, 134), (68, 77, 94), (44, 47, 53), (116, 147, 167)]
KR = [(34, 50, 74), (51, 75, 97), (61, 91, 115), (70, 108, 133), (80, 129, 153), (87, 147, 171), (95, 182, 198), (103, 214, 217), (108, 240, 228), (196, 255, 246)]

a = np.array(Image.open(KOK + "/assets/fx/mission_tree/tree_active.png").convert("RGBA")).astype(int)
def eş(f, renkler):
    m = np.zeros(f.shape[:2], bool)
    for c in renkler: m |= np.all(f[..., :3] == c, axis=2) & (f[..., 3] > 0)
    return m
kare = [a[:, k * 160:k * 160 + 160] for k in range(6)]
gizli = np.stack([eş(f, MAVI) | eş(f, TAS) for f in kare])
kod = np.stack([f[..., 0] * 65536 + f[..., 1] * 256 + f[..., 2] + np.where(f[..., 3] > 0, 1 << 24, 0) for f in kare])
taban = np.zeros((160, 160), int); hic = gizli.all(0)
for y in range(160):
    for x in range(160):
        v = kod[~gizli[:, y, x], y, x]
        if len(v):
            u, c = np.unique(v, return_counts=True); taban[y, x] = u[c.argmax()]
kodla = lambda c: (1 << 24) + c[0] * 65536 + c[1] * 256 + c[2]
sev = np.full((160, 160), -1.0)
for i, c in enumerate(ODUN): sev[taban == kodla(c)] = i
ot = np.zeros((160, 160), bool)
for c in [(96, 170, 162), (81, 142, 142), (69, 113, 118)]: ot |= taban == kodla(c)
yy, xx = np.mgrid[0:160, 0:160]
ot &= yy > 110
yap = (taban > 0) & (sev < 0) & ~ot
dolgu = (yap | hic)
for _ in range(4):
    y2 = sev.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        k = np.roll(sev, (dy, dx), (0, 1)); q = (y2 < 0) & (k >= 0) & dolgu; y2[q] = np.maximum(k[q], 2)
    sev = y2

H = 160 * S
rs = np.random.RandomState(7)
def buyut(m, sg=.42): return cv2.GaussianBlur(cv2.resize(m.astype("float32"), (H, H), interpolation=cv2.INTER_CUBIC), (0, 0), sg * S)
om = buyut(sev >= 0) > .5
# seviye alani: disariya tasirip kubik buyut
ic = sev.copy(); 
for _ in range(3):
    y2 = ic.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        k = np.roll(ic, (dy, dx), (0, 1)); q = (y2 < 0) & (k >= 0); y2[q] = k[q]
    ic = y2
ic[ic < 0] = 0
L = cv2.resize(ic.astype("float32"), (H, H), interpolation=cv2.INTER_CUBIC)
gs = cv2.GaussianBlur(L, (0, 0), 1.2)
gx, gy = cv2.Sobel(gs, cv2.CV_32F, 1, 0), cv2.Sobel(gs, cv2.CV_32F, 0, 1)
b = lambda v: cv2.GaussianBlur(v, (0, 0), 3.2)
ang = .5 * np.arctan2(2 * b(gx * gy), b(gx * gx - gy * gy)) + math.pi / 2
vx, vy = np.cos(ang).astype("float32"), np.sin(ang).astype("float32")
Y, X = np.mgrid[0:H, 0:H].astype("float32")
golge = np.zeros((H, H), "float32")
for cx, cy, r in TOPLAR: cv2.circle(golge, (cx * S, int((cy + r * .35) * S)), int(r * S * .98), 1, -1)
golge = cv2.GaussianBlur(golge, (0, 0), 5)
genis = cv2.distanceTransform(om.astype("uint8"), cv2.DIST_L2, 5)
def epx(m):
    p = np.pad(m, 1, mode="edge"); c = p[1:-1, 1:-1]; U, D, Lf, R = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    o = np.repeat(np.repeat(c, 2, 0), 2, 1); k = (U != D) & (Lf != R)
    o[::2, ::2] = np.where(k & (Lf == U), U, c); o[::2, 1::2] = np.where(k & (U == R), U, c)
    o[1::2, ::2] = np.where(k & (Lf == D), D, c); o[1::2, 1::2] = np.where(k & (D == R), D, c)
    return o
hm = epx(np.where(sev >= 0, sev, -1).astype(int)); om = hm >= 0
genis = cv2.distanceTransform(om.astype("uint8"), cv2.DIST_L2, 5)
Lw = hm.copy()
# dis cizgi tek piksel: ikinci sirayi icteki tonla doldur
for _ in range(2):
    y2 = Lw.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        k = np.roll(Lw, (dy, dx), (0, 1)); q = (genis > 1) & (genis <= 2.3) & (Lw == 0) & (k > 0) & (y2 == 0); y2[q] = np.maximum(k[q] - 1, 1)
    Lw = y2
def cizgi(x, y, boy):
    yol = []
    for yon in (1, -1):
        px, py = float(x), float(y); lx, ly = vx[y, x] * yon, vy[y, x] * yon; par = []
        for _ in range(boy):
            px += lx; py += ly; a_, b_ = int(round(px)), int(round(py))
            if not (0 <= a_ < H and 0 <= b_ < H) or genis[b_, a_] < 2.5: break
            if not par or par[-1] != (a_, b_): par.append((a_, b_))
            qx, qy = vx[b_, a_], vy[b_, a_]; sg = -1 if qx * lx + qy * ly < 0 else 1; lx, ly = qx * sg, qy * sg
        yol = yol + par if yon == 1 else par[::-1] + [(x, y)] + yol
    t = []
    for k, p in enumerate(yol):
        if t and 0 < k < len(yol) - 1 and (yol[k - 1][0] == p[0] or yol[k - 1][1] == p[1]) and (yol[k + 1][0] == p[0] or yol[k + 1][1] == p[1]) and yol[k - 1][0] != yol[k + 1][0] and yol[k - 1][1] != yol[k + 1][1] and t[-1] == yol[k - 1]: continue
        t.append(p)
    return t
dolu = np.zeros((H, H), "uint8"); temel = Lw.copy()
ad = np.argwhere(om & (genis > 4)); ad = ad[rs.permutation(len(ad))]
for y, x in ad:
    if dolu[y, x] or not 2 <= temel[y, x] <= 5: continue
    yol = [p for p in cizgi(x, y, int(rs.randint(7, 17))) if 2 <= temel[p[1], p[0]] <= 5]
    if len(yol) < 7 or sum(dolu[p[1], p[0]] for p in yol) > 0: continue
    d_ = -1 if rs.rand() < .62 else 1
    for a_, b_ in yol: Lw[b_, a_] = np.clip(temel[b_, a_] + d_, 1, 6)
    for a_, b_ in yol: cv2.circle(dolu, (a_, b_), 4, 1, -1)
Lw = Lw - (golge > .55).astype(int)
Lw[(genis <= 1.0) & om] = 0
govde = np.zeros((H, H, 4), "uint8")
govde[om, :3] = np.array(ODUN, "uint8")[np.clip(Lw, 0, 6)][om]; govde[om, 3] = 255

# cim
OT3 = [(45, 78, 84), (69, 113, 118), (81, 142, 142), (96, 170, 162)]
ol = np.full((160, 160), -1)
for i, c in enumerate([(69, 113, 118), (81, 142, 142), (96, 170, 162)]): ol[(taban == kodla(c)) & ot] = i + 1
oh = epx(ol); gm = oh >= 0
gg = cv2.distanceTransform(gm.astype("uint8"), cv2.DIST_L2, 5)
cim_alt = np.zeros((H, H, 4), "uint8"); cim_alt[gm, :3] = np.array(OT3, "uint8")[np.clip(oh, 0, 3)][gm]; cim_alt[gm, 3] = 255
OTLAR = []
kul = np.zeros((H, H), "uint8")
ks = np.argwhere(gm & (gg > 2)); 
for y, x in ks[rs.permutation(len(ks))]:
    if kul[y, x]: continue
    cv2.circle(kul, (int(x), int(y)), 4, 1, -1); OTLAR.append((x, y))
OTLAR.sort(key=lambda p: p[1])
def ot_ciz(im):
    for k, (x, y) in enumerate(OTLAR):
        eg = (-1, 0, 1)[k % 3]; b_ = 4 + k * 7 % 3
        for h in range(b_):
            xx_ = x + (eg if h >= b_ - 2 else 0); yy_ = y - h
            if 0 <= yy_ < H and 0 <= xx_ < H - 1:
                im[yy_, xx_] = OT3[3 if h >= b_ - 3 else 2] + (255,)
                if h < b_ - 2: im[yy_, xx_ + 1] = OT3[1] + (255,)

# yapraklar: ozgun toplar, en yakin top sahiplenir, 5 tona iner, kenari yumusatilip 2 kat incelir
YTON = {(47, 79, 76): 0, (95, 141, 133): 1, (97, 151, 140): 1, (107, 168, 151): 1, (128, 196, 169): 2, (146, 222, 182): 3, (169, 246, 191): 4, (204, 252, 187): 5}
yl = np.full((160, 160), -1)
for c, i in YTON.items(): yl[taban == kodla(c)] = i
yl[yy > 122] = -1
uz_ = np.stack([np.hypot(xx - x, yy - y) - r for x, y, r in TOPLAR]); sahip = uz_.argmin(0); yl[uz_.min(0) > 5] = -1
Y6 = [(47, 79, 76), (97, 151, 140), (128, 196, 169), (146, 222, 182), (169, 246, 191), (204, 252, 187)]
TOPH = []
for no in range(7):
    t = epx(np.where(sahip == no, yl, -1)); m = t >= 0
    o = t.copy()
    # her yaprak ucuna tek piksellik golge: acik tonun hemen altindaki koyu komsu bir kademe daha iner
    ustt = np.roll(t, 1, 0); g = m & (ustt - t >= 1) & (np.roll(t, 2, 0) - t >= 1) & (t > 1); o[g] = t[g] - 1
    altt = np.roll(t, -1, 0); g = m & (t - ustt >= 1) & (altt == t) & (t < 5) & (ustt >= 0); o[g] = t[g] + 1
    TOPH.append((m, o))

def kristal(im, id_, f):
    fi0 = 2 * math.pi / 3 * f / N; bob = 1.6 * math.sin(2 * math.pi * f / N)
    cx = 83 * S; ty, dy = 11.5 * S + bob, 72.8 * S + bob; n = 6
    aci = [fi0 + i * math.pi / 3 for i in range(n)]
    ha = [(cx + 9.6 * S * math.cos(t), (31 if i % 2 else 36) * S + bob + 2.0 * S * math.sin(t)) for i, t in enumerate(aci)]
    hb = [(cx + 11.8 * S * math.cos(t), (50 if i % 2 else 46) * S + bob + 2.4 * S * math.sin(t)) for i, t in enumerate(aci)]
    P = []
    for i in range(n):
        j = (i + 1) % n; ort = aci[i] + math.pi / 6
        if math.sin(ort) <= -.02: continue
        lx = -math.cos(ort) * .8 + math.sin(ort) * .35
        P += [([(cx - .5 * S, ty), ha[i], ha[j]], 6.4 + 1.9 * lx), ([ha[i], ha[j], hb[j], hb[i]], 4.7 + 2.3 * lx), ([hb[i], hb[j], (cx - .5 * S, dy)], 3.3 + 2.2 * lx)]
    m = np.zeros((H, H), "uint8"); l = np.zeros((H, H), "float32")
    for p, sv in P:
        t = np.zeros((H, H), "uint8"); q = np.array([[int(round(c * 16)) for c in v] for v in p], "int32")
        cv2.fillPoly(t, [q], 1, shift=4); ys, xs = np.where(t > 0)
        if not len(ys): continue
        y0, y1 = ys.min(), ys.max(); l[ys, xs] = sv + 1.5 * (.5 - (ys + (xs - xs.min()) * .9 - y0) / max(1, y1 - y0 + (xs.max() - xs.min()) * .9)); m |= t
    for p, sv in P:
        t = np.zeros((H, H), "uint8")
        for e in range(len(p)):
            A, B = p[e], p[(e + 1) % len(p)]; cv2.line(t, (int(round(A[0])), int(round(A[1]))), (int(round(B[0])), int(round(B[1]))), 1, 1)
        l = np.where((t > 0) & (m > 0), np.maximum(l, sv + 1.15), l)
    mb = m > 0
    # icte suzulen parilti seridi
    l[mb] += 0.9 * (np.abs(((X + Y * .55 + f * (H / 5) / N) % (H / 5)) - 6) < 1.6)[mb]
    ice = cv2.erode(m, np.ones((3, 3), "uint8")) > 0
    l = np.where(mb & ~ice, .6, l)
    im[mb, :3] = np.array(KR, "uint8")[np.clip(l.round().astype(int), 0, len(KR) - 1)][mb]; im[mb, 3] = 255; id_[mb] = 9

sayfa = np.zeros((H, H * N, 4), "uint8"); sid = np.zeros((H, H * N), "uint8")
for f in range(N):
    im = np.zeros((H, H, 4), "uint8"); id_ = np.zeros((H, H), "uint8")
    im[gm] = cim_alt[gm]; im[om] = govde[om]
    ot_ciz(im)
    def top_ciz(no):
        k = int(round(.9 * math.sin(2 * math.pi * f / N + no * 1.9))); m, o = TOPH[no]; m, o = np.roll(m, k, 1), np.roll(o, k, 1)
        im[m, :3] = np.array(Y6, "uint8")[o[m]]; im[m, 3] = 255; id_[m] = no + 1
    for no in (3, 0, 1, 4, 5, 6): top_ciz(no)
    kristal(im, id_, f); top_ciz(2)
    sayfa[:, f * H:f * H + H] = im; sid[:, f * H:f * H + H] = id_
Image.fromarray(sayfa).save(BU + "/agac_hd.png", optimize=True)
s2 = np.zeros((H, H * N, 4), "uint8"); s2[..., 0] = sid * 20; s2[..., 3] = 255
Image.fromarray(s2).save(BU + "/agac_hd_i.png", optimize=True)

# ucan taslar: 4 boy, duz yuzlu
T = [(30, 33, 42), (44, 47, 53), (68, 77, 94), (95, 114, 134), (116, 147, 167), (156, 186, 200)]
kay = np.zeros((20, 80, 4), "uint8")
for i, (rx, ry) in enumerate([(5.6, 7.6), (4.8, 6.2), (3.6, 4.4), (2.2, 2.4)]):
    qy, qx = np.mgrid[0:20, 0:20]; u, v = qx - 9.5, qy - 9.5; u, v = u * .92 + v * .38, v * .92 - u * .38
    tt = np.arctan2(v, u); kn = 7; dl = 2 * math.pi / kn; f0 = i * .5
    yuz = np.floor((tt - f0) / dl); ort = f0 + (yuz + .5) * dl
    d = np.hypot(u / rx, v / ry) * np.cos(tt - ort) / math.cos(dl / 2) * .97
    l = np.where(d < .48, 3.6, 2.6 + 1.7 * (-np.cos(ort) * .45 - np.sin(ort) * .8)); l = np.where(d > .84, np.minimum(l, 1), l)
    mm = d <= 1; kay[:, i * 20:i * 20 + 20][mm, :3] = np.array(T, "uint8")[np.clip(l.round().astype(int), 0, 5)][mm]; kay[:, i * 20:i * 20 + 20][mm, 3] = 255
Image.fromarray(kay).save(BU + "/agac_hd_tas.png")
