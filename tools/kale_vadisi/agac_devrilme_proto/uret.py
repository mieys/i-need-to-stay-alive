import math, os, random, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg

HERE = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
os.chdir(KOK)
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from sahne import bg, tree, base

S = 3
FPS = 30
PRE = 1.2
SURE = PRE + 5.7
OUT = os.path.join(HERE, "out")
BX, BY = int(base[0]), int(base[1])
KX0, KY0, KW, KH = BX - 72, BY - 90, 196, 146
CUT = 66

full = tree.crop(tree.getbbox())
TW, TH = full.size
TX, TY = tree.getbbox()[0], tree.getbbox()[1]
fpx = full.load()
ust = Image.new("RGBA", full.size, (0, 0, 0, 0))
alt = Image.new("RGBA", full.size, (0, 0, 0, 0))
for y in range(TH):
    for x in range(TW):
        r, g, b, a = fpx[x, y]
        if a == 0:
            continue
        brown = r > g
        light = not brown and g > 120
        if y >= 58 and light:
            alt.putpixel((x, y), (r, g, b, a))
        elif y < CUT:
            ust.putpixel((x, y), (r, g, b, a))
            if brown and y >= CUT - 3:
                alt.putpixel((x, y), (r, g, b, a))
        elif brown or y >= 72:
            alt.putpixel((x, y), (r, g, b, a))
xs = [x for x in range(TW) if fpx[x, CUT][3] and fpx[x, CUT][0] > fpx[x, CUT][1]]
MID = (min(xs) + max(xs)) // 2
RAD = 7


def kesik(img, y, ry):
    d = ImageDraw.Draw(img)
    d.ellipse([MID - RAD, y - ry, MID + RAD, y + ry], fill=(214, 164, 108, 255), outline=(62, 34, 30, 255))
    d.ellipse([MID - RAD + 3, y - ry + 1, MID + RAD - 3, y + ry - 1], outline=(166, 108, 68, 255))
    d.point((MID, y), fill=(124, 76, 52, 255))


kesik(alt, CUT - 1, 3)
kesik(ust, CUT - 1, 2)

LEAF = []
rr = random.Random(3)
while len(LEAF) < 40:
    x, y = rr.randrange(TW), rr.randrange(55)
    c = fpx[x, y]
    if c[3] and c[1] > c[0] and sum(c[:3]) > 140:
        LEAF.append(c)
WOOD = [(214, 164, 108, 255), (166, 108, 68, 255), (124, 76, 52, 255)]
CLOD = [(150, 122, 90, 255), (176, 148, 108, 255), (96, 140, 72, 255)]

chop_sheet = Image.open("assets/characters/sovalye/sheets/chop.png").convert("RGBA")
idle_sheet = Image.open("assets/characters/sovalye/sheets/idle.png").convert("RGBA")
CS = 1.27575 * 0.8075
kutuk = Image.open("assets/map/kale_kampi/kutuk.png").convert("RGBA")
kutuk = kutuk.crop(kutuk.getbbox())


def ciz_karakter(cv, t):
    if t < PRE:
        f = int(t * 7 + 1) % 4
        kare = chop_sheet.crop((f * 48, 96, f * 48 + 48, 144))
    else:
        kare = idle_sheet.crop((0, 96, 48, 144))
    n = int(round(48 * CS * S))
    kare = kare.resize((n, n), Image.NEAREST)
    cx = (BX - 20 - KX0) * S
    cy = (BY + 2 - 12.75 - 5 * CS - KY0) * S
    koy(cv, kare, cx - n / 2, cy - n / 2)


def koy(cv, im, x, y, a=1.0):
    if a <= 0.0:
        return
    if a < 1.0:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda v: int(v * a)))
    cv.paste(im, (int(round(x)), int(round(y))), im)


class Parca:
    def __init__(self, t0, x, y, vx, vy, g, yer, renk, w, h, omur, sal=0.0):
        self.__dict__.update(t0=t0, x=x, y=y, vx=vx, vy=vy, g=g, yer=yer, renk=renk, w=w, h=h, omur=omur, sal=sal)

    def ciz(self, d, t):
        u = t - self.t0
        if u < 0 or u > self.omur:
            return
        x = self.x + self.vx * u
        y = self.y + self.vy * u + 0.5 * self.g * u * u
        yerde = y >= self.yer and self.vy + self.g * u > 0
        if yerde:
            a, b, c = 0.5 * self.g, self.vy, self.y - self.yer
            k = (-b + math.sqrt(max(0.0, b * b - 4 * a * c))) / (2 * a) if a else u
            x = self.x + self.vx * k
            y = self.yer
        elif self.sal:
            x += math.sin(u * 7 + self.x) * self.sal
        px, py = (round(x) - KX0) * S, (round(y) - KY0) * S
        kalan = self.omur - u
        al = 255 if kalan > 0.35 else int(255 * kalan / 0.35)
        d.rectangle([px, py, px + self.w * S - 1, py + self.h * S - 1], fill=self.renk[:3] + (al,))


def yapraklar(liste, r, t0, x, y, n, hiz, yer_alt, yer_ust, yay=4, omur=1.8):
    for i in range(n):
        ex, ey = x + r.uniform(-yay, yay), y + r.uniform(-yay, yay)
        w, h = r.choice([(3, 2), (2, 2), (2, 1), (3, 1), (2, 3)])
        liste.append(Parca(t0, ex, ey, r.uniform(-hiz, hiz), r.uniform(-hiz * 1.1, hiz * 0.2), 90,
                           r.uniform(yer_alt, yer_ust), r.choice(LEAF), w, h, r.uniform(omur * 0.6, omur), 2.0))


def carpma(liste, r, t0, x0, x1, yer, guc):
    for i in range(int(46 * guc)):
        x = r.uniform(x0, x1)
        yan = -1 if x < (x0 + x1) / 2 else 1
        liste.append(Parca(t0, x, yer + r.uniform(-5, 7), yan * r.uniform(8, 60) * guc, -r.uniform(15, 75) * guc, 230,
                           yer + r.uniform(-4, 9), r.choice(CLOD), r.choice([1, 2, 2]), r.choice([1, 1, 2]), r.uniform(0.45, 0.9)))
    for i in range(int(14 * guc)):
        x = r.uniform(x0 - 4, x1 + 4)
        yan = -1 if x < (x0 + x1) / 2 else 1
        liste.append(Parca(t0, x, yer + r.uniform(2, 10), yan * r.uniform(25, 55), 0, 0, yer + 40,
                           (196, 186, 138, 255), r.choice([4, 6, 7]), 1, r.uniform(0.2, 0.4)))


def aci_egrisi(t, son=88.0):
    if t < 0:
        return 0.0
    if t < 1.0:
        a = 0.0
        for v, g in ((0.0, 3.0), (0.5, 2.0), (0.85, 3.5)):
            if t >= v:
                a += g * math.exp(-(t - v) * 9) * math.sin((t - v) * 34)
        return a
    if t < 3.4:
        return son * ((t - 1.0) / 2.4) ** 2.8
    if t < 3.85:
        return son - 9 * math.sin(math.pi * (t - 3.4) / 0.45)
    if t < 4.1:
        return son - 2.5 * math.sin(math.pi * (t - 3.85) / 0.25)
    return son


PIV = (MID + 7, CUT)


def buyuk(im):
    return im.resize((im.width * S, im.height * S), Image.NEAREST)


USTB, ALTB = buyuk(ust), buyuk(alt)


PAD = 24
KABUK = sorted({fpx[x, y] for y in range(60, 70) for x in range(TW) if fpx[x, y][3] and fpx[x, y][0] > fpx[x, y][1]}, key=lambda c: sum(c[:3]))
KOYU, ORTA, ACIK = KABUK[0], KABUK[len(KABUK) // 2], KABUK[int(len(KABUK) * 0.85)]
TAC = ust.crop((0, 0, TW, CUT))
TACD = TAC.load()
for _y in range(CUT - 8, CUT):
    for _x in range(TW):
        r_, g_, b_, a_ = TACD[_x, _y]
        if a_ and r_ > g_:
            TACD[_x, _y] = (0, 0, 0, 0)


def govde(d, x, y0, y1):
    d.rectangle([x - 6, y0, x + 5, y1], fill=KOYU)
    d.rectangle([x - 5, y0, x + 4, y1], fill=ORTA)
    d.rectangle([x - 4, y0, x - 2, y1], fill=ACIK)
    for k, yy in enumerate(range(y0 + 2, y1 - 1, 4)):
        d.line([(x + 1 + k % 2 * 2, yy), (x + 1 + k % 2 * 2, yy + 2)], fill=KOYU)


def kayma_al(aci):
    return int(round(16 * min(1.0, max(0.0, abs(aci)) / 45.0)))


_onbellek = {}


def devrik(kay, yalniz_tac=False):
    if (kay, yalniz_tac) not in _onbellek:
        im = Image.new("RGBA", (TW, CUT + PAD), (0, 0, 0, 0))
        if not yalniz_tac:
            d = ImageDraw.Draw(im)
            govde(d, MID, PAD + CUT - 26 - kay, PAD + CUT - 1)
            d.ellipse([MID - 6, PAD + CUT - 3, MID + 5, PAD + CUT + 0], fill=(214, 164, 108, 255), outline=(62, 34, 30, 255))
        im.alpha_composite(TAC, (0, PAD - kay))
        _onbellek[(kay, yalniz_tac)] = buyuk(im)
    return _onbellek[(kay, yalniz_tac)]


def donmus(aci, yalniz_tac=False):
    g = 200 * S
    c = Image.new("RGBA", (g * 2, g * 2), (0, 0, 0, 0))
    c.paste(devrik(kayma_al(aci), yalniz_tac), (g - PIV[0] * S, g - (PIV[1] + PAD) * S))
    return c.rotate(-aci, resample=Image.NEAREST, center=(g, g)), g


def dunya(x, y, aci):
    a = math.radians(aci)
    dx, dy = x - PIV[0], y - kayma_al(aci) - PIV[1]
    return (TX + PIV[0] + dx * math.cos(a) - dy * math.sin(a), TY + PIV[1] + dx * math.sin(a) + dy * math.cos(a))


def don_koy(cv, aci, a=1.0, kay=0.0):
    im, g = donmus(aci)
    koy(cv, im, (TX + PIV[0] - KX0) * S - g, (TY + PIV[1] + kay - KY0) * S - g, a)


def kutuk_dibi(cv):
    koy(cv, ALTB, (TX - KX0) * S, (TY - KY0) * S)


def ayakta(cv, t):
    kayma = 0
    if t < PRE:
        for v in (0.29, 0.86):
            if v <= t < v + 0.15:
                kayma = 1 if int((t - v) * 30) % 2 == 0 else -1
    koy(cv, buyuk(full), (TX + kayma - KX0) * S, (TY - KY0) * S)


def kirinti(liste, r):
    for v in (0.29, 0.86, PRE):
        for i in range(9):
            liste.append(Parca(v, BX - 8, BY - 10, r.uniform(-55, 10), -r.uniform(20, 70), 220, BY + r.uniform(0, 6), r.choice(WOOD), 2, 1, 0.7))
    yapraklar(liste, r, 0.29, TX + 31, TY + 30, 5, 18, BY - 2, BY + 10, 22)
    yapraklar(liste, r, 0.86, TX + 31, TY + 30, 7, 18, BY - 2, BY + 10, 22)


YER = TY + CUT


def hazirla_a():
    r = random.Random(11)
    p = []
    kirinti(p, r)
    for u in (1.9, 2.5, 3.0):
        x, y = dunya(MID, 20, aci_egrisi(u))
        yapraklar(p, r, PRE + u, x, y, 6, 22, BY - 4, BY + 14, 16)
    x0, x1 = TX + PIV[0] + 6, TX + PIV[0] + 66
    carpma(p, r, PRE + 3.4, x0, x1 + 16, YER + 16, 1.0)
    carpma(p, r, PRE + 3.85, x0 + 10, x1 + 16, YER + 16, 0.6)
    for i in range(12):
        x, y = dunya(r.uniform(6, 56), r.uniform(2, 45), 88)
        yapraklar(p, r, PRE + 3.4, x, y, 5, 46, YER + 4, YER + 30, 3, 2.0)
    return p


def sahne_a(cv, t, p):
    u = t - PRE
    if u < 0:
        ayakta(cv, t)
        return
    kutuk_dibi(cv)
    soluk = 1.0 - max(0.0, min(1.0, (u - 4.7) / 0.8))
    don_koy(cv, aci_egrisi(u), soluk)


def obekle(im, n, seed):
    a = np.array(im)
    ys, xs = np.nonzero(a[..., 3])
    rg = np.random.default_rng(seed)
    sec = rg.choice(len(ys), n, replace=False)
    jx = rg.integers(-2, 3, len(ys))
    jy = rg.integers(-2, 3, len(ys))
    d = (xs[:, None] + jx[:, None] - xs[sec][None, :]) ** 2 + (ys[:, None] + jy[:, None] - ys[sec][None, :]) ** 2
    lab = d.argmin(1)
    out = []
    for i in range(n):
        m = lab == i
        if not m.any():
            continue
        x0, x1, y0, y1 = xs[m].min(), xs[m].max() + 1, ys[m].min(), ys[m].max() + 1
        k = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
        k[ys[m] - y0, xs[m] - x0] = a[ys[m], xs[m]]
        out.append((int(x0), int(y0), Image.fromarray(k)))
    return out


def parcala(aci, r):
    im, g = donmus(aci, True)
    im = im.resize((im.width // S, im.height // S), Image.NEAREST)
    g //= S
    return [(TX + PIV[0] - g + x, TY + PIV[1] - g + y, k) for x, y, k in obekle(im, 30, 5)]


LOGS = []


def hazirla_b():
    r = random.Random(23)
    p = []
    kirinti(p, r)
    for k in range(34):
        u = 1.4 + 2.0 * (k / 34.0) ** 0.7
        x, y = dunya(r.uniform(4, 58), r.uniform(0, 48), aci_egrisi(u))
        yapraklar(p, r, PRE + u, x, y, 2, 20, BY - 4, BY + 18, 3)
    carpma(p, r, PRE + 3.4, TX + PIV[0] + 4, TX + PIV[0] + 66, YER + 16, 1.0)
    for x, y, k in parcala(88, r):
        cx, cy = x + k.width / 2, y + k.height / 2
        LOGS.append((cx, cy, r.uniform(-40, 40) + (cx - (TX + PIV[0] + 34)) * 0.9, r.uniform(-75, -15), r.uniform(0.35, 0.8), k))
    for i in range(70):
        x, y = dunya(r.uniform(4, 58), r.uniform(0, 48), 88)
        yapraklar(p, r, PRE + 3.4, x, y, 1, 60, YER - 2, YER + 30, 2, 1.7)
    return p


def sahne_b(cv, t, p):
    u = t - PRE
    if u < 0:
        ayakta(cv, t)
        return
    kutuk_dibi(cv)
    if u < 3.4:
        don_koy(cv, aci_egrisi(u))
        return
    v = u - 3.4
    for cx, cy, vx, vy, omur, k in LOGS:
        if v < omur:
            x = cx + vx * v - k.width / 2
            y = cy + vy * v + 110 * v * v - k.height / 2
            koy(cv, buyuk(k), (x - KX0) * S, (y - KY0) * S, min(1.0, (omur - v) / 0.3))
    kb = buyuk(kutuk)
    for i, lx in enumerate((TX + PIV[0] + 12, TX + PIV[0] + 34, TX + PIV[0] + 55)):
        ly = YER + 8 + (i % 2) * 5
        zip_ = abs(math.sin(min(v, 0.75) / 0.75 * math.pi * 2)) * (1 - min(v, 0.75) / 0.75) * 14
        al = 1.0
        x, y = lx, ly - zip_
        git = u - (4.45 + i * 0.22)
        if git > 0:
            q = min(1.0, git / 0.45)
            hx, hy = BX - 20, BY - 16
            x = lx + (hx - lx) * q * q
            y = ly + (hy - ly) * q * q - math.sin(q * math.pi) * 22
            al = 1.0 if q < 0.85 else max(0.0, (1.0 - q) / 0.15)
        koy(cv, kb, (x - kutuk.width / 2 - KX0) * S, (y - kutuk.height / 2 - KY0) * S, al)


YIGIN = []


def hazirla_c():
    r = random.Random(31)
    p = []
    kirinti(p, r)
    for k in range(40):
        u = 0.2 + 3.1 * (k / 40.0) ** 0.6
        x, y = TX + r.uniform(4, 58), TY + r.uniform(8, 55)
        yapraklar(p, r, PRE + u, x, y, 2, 16, BY - 6, BY + 14, 3)
    for x, y, k in obekle(TAC, 34, 9):
        yukseklik = (CUT - y - k.height / 2) / CUT
        t0 = 3.35 + max(0.0, yukseklik) * r.uniform(0.05, 0.5)
        hx = x + k.width / 2 - TW / 2
        YIGIN.append((TX + x, TY + y, hx * r.uniform(0.7, 1.4) + r.uniform(-8, 8), BY - 12 + r.uniform(-4, 12) - (1 - min(1.0, abs(hx) / 32.0)) * r.uniform(0, 12), t0, buyuk(k), k.width))
    YIGIN.sort(key=lambda e: e[3])
    carpma(p, r, PRE + 3.65, BX - 30, BX + 30, BY - 2, 0.9)
    carpma(p, r, PRE + 3.95, BX - 34, BX + 34, BY - 2, 0.7)
    for i in range(50):
        yapraklar(p, r, PRE + 3.7 + r.uniform(0, 0.3), BX + r.uniform(-24, 24), BY - r.uniform(4, 30), 1, 55, BY - 8, BY + 16, 2, 1.6)
    return p


def sahne_c(cv, t, p):
    u = t - PRE
    if u < 0:
        ayakta(cv, t)
        return
    kutuk_dibi(cv)
    if u < 3.35:
        sars = math.sin(u * 46) * (0.6 if u < 1.0 else 0.6 + (u - 1.0) * 0.7)
        cok = max(0.0, (u - 1.0) / 2.35) ** 2
        for v in (1.6, 2.3, 2.9):
            if u >= v:
                cok += 0.035 * min(1.0, (u - v) / 0.08)
        h = int(CUT * (1.0 - 0.2 * cok))
        w = int(TW * (1.0 + 0.1 * cok))
        k = ust.crop((0, 0, TW, CUT)).resize((w * S, h * S), Image.NEAREST)
        koy(cv, k, (TX + round(sars) - (w - TW) / 2 - KX0) * S, (TY + CUT - h - KY0) * S)
        return
    soluk = 1.0 - max(0.0, min(1.0, (u - 4.7) / 0.8))
    for x, y, dx, yer, t0, k, gen in YIGIN:
        v = max(0.0, u - t0)
        dus = 260 * v * v
        ex = x + (dx - (x - TX + gen / 2 - TW / 2)) * min(1.0, v * 2.2)
        ey = min(y + dus, max(yer, y))
        if u < t0:
            ex, ey = x, y + (u - 3.35) * 8
        koy(cv, k, (ex - KX0) * S, (ey - KY0) * S, soluk)


def one_olcek(aci):
    a = math.radians(aci)
    return math.cos(a) - 0.72 * math.sin(a)


def one_koy(cv, aci, al=1.0, sars=0.0):
    s = one_olcek(aci)
    mag = max(0.42, abs(s))
    w = int(round(TW * (1.0 + 0.14 * math.sin(math.radians(max(0.0, aci))))))
    k = ust.crop((0, 0, TW, CUT))
    if s < 0:
        k = k.transpose(Image.FLIP_TOP_BOTTOM)
    h = max(1, int(round(CUT * mag)))
    k = k.resize((w * S, h * S), Image.NEAREST)
    merkez = TY + CUT - s * (CUT / 2.0 + kayma_al(aci))
    boy = int(round(s * (26 + kayma_al(aci))))
    if abs(boy) > 1:
        g = Image.new("RGBA", (12, abs(boy)), (0, 0, 0, 0))
        govde(ImageDraw.Draw(g), 6, 0, abs(boy) - 1)
        if boy < 0:
            bos = min(6, -boy)
            d = ImageDraw.Draw(g)
            d.rectangle([0, 0, 11, bos - 1], fill=(0, 0, 0, 0))
            d.ellipse([0, bos - 3, 11, bos + 3], fill=(214, 164, 108, 255), outline=(62, 34, 30, 255))
            d.ellipse([3, bos - 1, 8, bos + 1], outline=(166, 108, 68, 255))
        koy(cv, buyuk(g), (TX + MID + sars - 6 - KX0) * S, (TY + CUT - max(boy, 0) - KY0) * S, al)
    koy(cv, k, (TX + sars - (w - TW) / 2 - KX0) * S, (merkez - h / 2.0 - KY0) * S, al)


def hazirla_d():
    r = random.Random(47)
    p = []
    kirinti(p, r)
    for u in (2.0, 2.6, 3.05):
        yapraklar(p, r, PRE + u, BX, TY + CUT - one_olcek(aci_egrisi(u)) * 40, 8, 24, BY - 2, BY + 30, 18)
    carpma(p, r, PRE + 3.4, BX - 32, BX + 32, BY + 30, 1.0)
    carpma(p, r, PRE + 3.85, BX - 28, BX + 28, BY + 30, 0.6)
    for i in range(14):
        x, y = BX + r.uniform(-28, 28), BY + r.uniform(0, 34)
        yapraklar(p, r, PRE + 3.4, x, y, 5, 46, y - 2, y + 14, 3, 2.0)
    return p


def sahne_d(cv, t, p):
    u = t - PRE
    if u < 0:
        ayakta(cv, t)
        return
    kutuk_dibi(cv)
    soluk = 1.0 - max(0.0, min(1.0, (u - 4.7) / 0.8))
    aci = aci_egrisi(u, 90.0)
    sars = round(aci * 0.6) if u < 1.0 else 0
    one_koy(cv, aci if u >= 1.0 else abs(aci), soluk, sars)


PANELLER = [("A  Yana devrilme", hazirla_a, sahne_a), ("B  Parçalanıp odun olma", hazirla_b, sahne_b),
            ("C  Olduğu yere çökme", hazirla_c, sahne_c), ("D  Öne (kameraya) devrilme", hazirla_d, sahne_d)]


def sarsinti(i, u):
    anlar = {0: (3.4, 3.85), 1: (3.4,), 2: (3.65, 3.95), 3: (3.4, 3.85)}[i]
    for v in anlar:
        if v <= u < v + 0.16:
            return (1 if int((u - v) * 30) % 2 == 0 else -1)
    return 0


def ses():
    sr = 44100
    mix = np.zeros(int(SURE * sr) + sr // 2)
    for ad, at, db in (("odun_vur_1", 0.29, -8), ("odun_vur_3", 0.86, -8), ("agac_devril", PRE, -4)):
        w = wave.open("assets/audio/kale/%s.wav" % ad)
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16) / 32768.0
        k = int(at * sr)
        x = x[:len(mix) - k]
        mix[k:k + len(x)] += x * 10 ** (db / 20.0) * 1.5
    path = os.path.join(OUT, "ses.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes())
    return path


def main():
    zemin = buyuk(bg.crop((KX0, KY0, KX0 + KW, KY0 + KH)))
    W, H = zemin.size
    font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 20)
    olaylar = [h() for _n, h, _s in PANELLER]
    ff = imageio_ffmpeg.get_ffmpeg_exe()
    wav = ses()
    mp4 = os.path.join(OUT, "devrilme_4.mp4")
    enc = subprocess.Popen([ff, "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W * 2 + 6, H * 2 + 6),
                            "-r", str(FPS), "-i", "-", "-i", wav, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "17",
                            "-c:a", "aac", "-b:a", "160k", "-shortest", mp4], stdin=subprocess.PIPE)
    gif = []
    for f in range(int(SURE * FPS)):
        t = f / FPS
        kare = Image.new("RGB", (W * 2 + 6, H * 2 + 6), (26, 20, 18))
        for i, (ad, _h, sahne) in enumerate(PANELLER):
            cv = zemin.copy()
            sahne(cv, t, olaylar[i])
            kat = Image.new("RGBA", cv.size, (0, 0, 0, 0))
            d = ImageDraw.Draw(kat)
            for q in olaylar[i]:
                q.ciz(d, t)
            cv.alpha_composite(kat)
            ciz_karakter(cv, t)
            s = sarsinti(i, t - PRE)
            if s:
                oynat = zemin.copy()
                oynat.paste(cv, (0, s * S * 2))
                cv = oynat
            d = ImageDraw.Draw(cv)
            d.rectangle([0, 0, d.textlength(ad, font=font) + 20, 32], fill=(26, 20, 18, 255))
            d.text((10, 5), ad, font=font, fill=(244, 226, 190, 255))
            kare.paste(cv.convert("RGB"), ((W + 6) * (i % 2), (H + 6) * (i // 2)))
        enc.stdin.write(kare.tobytes())
        if f % 2 == 0:
            gif.append(kare.resize((kare.width * 3 // 4, kare.height * 3 // 4), Image.NEAREST))
    enc.stdin.close()
    enc.wait()
    pal = gif[len(gif) // 2].quantize(colors=255, method=Image.MEDIANCUT, dither=Image.NONE)
    q = [g.quantize(palette=pal, dither=Image.NONE) for g in gif]
    q[0].save(os.path.join(OUT, "devrilme_4.gif"), save_all=True, append_images=q[1:], duration=67, loop=0)
    anlar = [1.0, PRE + 1.0, PRE + 2.6, PRE + 3.2, PRE + 3.5, PRE + 4.0, PRE + 4.8]
    tab = Image.new("RGB", (len(anlar) * 360, 4 * 270), (26, 20, 18))
    for c, a in enumerate(anlar):
        k = gif[min(len(gif) - 1, int(a * FPS / 2))]
        pw, ph = k.width // 2, k.height // 2
        for i in range(4):
            x, y = (pw + 2) * (i % 2), (ph + 2) * (i // 2)
            tab.paste(k.crop((x, y, x + pw, y + ph)).resize((360, 270), Image.NEAREST), (c * 360, i * 270))
    tab.save(os.path.join(OUT, "kareler.png"))
    print(mp4, W * 2 + 6, H * 2 + 6, os.path.getsize(mp4), os.path.getsize(os.path.join(OUT, "devrilme_4.gif")))


main()
