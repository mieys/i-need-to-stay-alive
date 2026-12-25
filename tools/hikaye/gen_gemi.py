"""Hikaye gemisi: kullanıcının yalı paketindeki Boat2 paletiyle, aynı piksel yoğunluğunda (1 texel = 1 dünya pikseli) BÜYÜK iki direkli gemi.
Direk + yelken + halat = paketin kendi katmanları (Boat1/Boat2.aseprite); varil/sandık/çuval = yalı Interior_objects.png.
Koşu: python tools/hikaye/gen_gemi.py -> assets/story/gemi_arka|gemi_on_sheet|gemi_direk_on|gemi_direk_ana|gemi_halat|gemi_varil|gemi_yuk|gemi_bayrak_sheet.png
gemi_on_sheet: 12 kare; sallanma (SALLAN) + su çizgisi kareye gömülü. Koordinat kökü = levhanın ortası (132,48)"""
import os, random, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import ase
B = os.path.join(os.path.expanduser('~'), 'Desktop', 'Harita içerikleri', 'yalı')
O = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'story')
def c(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
DIS = c('301813'); KU1 = c('8a6b35'); KU2 = c('997b37'); KG = c('42271d')
IC = [c('523324'), c('5b3b26'), c('644329'), c('69492a')]
GV = [c('492b20'), c('523324'), c('5b3b26'), c('644329'), c('69492a')]
ZE = [c('825749'), c('936450'), c('a87658'), c('b6855c')]
SR = [c('a27153'), c('b6835b'), c('ce9c63'), c('daaf64')]
W, H = 264, 96
X0, X1 = 14, 250            # gövdenin iki ucu
YR = 34                     # uçlarda küpeşte yüksekliği
D_UST, D_ALT, GOVDE = 20, 24, 24
random.seed(7); KEEL = {}
def egri(x, us):
    t = abs((x - (X0 + X1) / 2.0) / ((X1 - X0) / 2.0))
    return max(0.0, 1.0 - t ** us)
def bant(x, y, boy, tohum):
    """yatay tahta boyu: her sıra kendi kaymasıyla parçalara bölünür, ek yeri ton değiştirir"""
    r = random.Random(y * 131 + tohum); s = r.randrange(boy); k = (x + s) // boy
    return random.Random(k * 977 + y * 131 + tohum).randrange(100)
arka = Image.new('RGBA', (W, H)); on = Image.new('RGBA', (W, H)); a = arka.load(); o = on.load()
for x in range(X0, X1):
    sol = x < (X0 + X1) / 2
    yb = round(YR - D_UST * egri(x, 2.6)); yf = round(YR + D_ALT * egri(x, 2.9)); yk = round(YR + 9 + (D_ALT + GOVDE - 9) * egri(x, 3.4 if sol else 4.6))
    if yf - yb < 3: yf = yb + 3
    KEEL[x] = max(yk, yf + 3)
    kenar = min(x - X0, X1 - 1 - x)
    a[x, yb] = DIS; a[x, yb + 1] = KU1; a[x, yb + 2] = KU2
    duvar = 13
    for y in range(yb + 3, yf + 1):
        d = y - (yb + 3)
        if d < duvar:
            sira = d // 3; yer = d % 3
            col = IC[1 if bant(x, sira, 26, 5) < 45 else 2]
            if yer == 0: col = IC[0]
            if kenar < 26: col = IC[0] if yer else GV[0]
            a[x, y] = col
        else:
            zy = y - (YR - D_UST); sira = zy // 5; yer = zy % 5
            t = bant(x, sira, 38, 11)
            col = ZE[2] if t < 78 else ZE[1]
            if yer == 0: col = ZE[3]
            if yer == 4: col = ZE[1] if t < 78 else ZE[0]
            r = random.Random(sira * 131 + 11); s = r.randrange(38)
            if (x + s) % 38 == 0 and yer: col = ZE[0]
            if d - duvar < 2: col = ZE[0]
            a[x, y] = col
    o[x, yf] = KG; o[x, yf + 1] = KU2; o[x, yf + 2] = KU1
    for y in range(yf + 3, yk):
        d = y - (yf + 3); sira = d // 4; yer = d % 4
        t = bant(x, sira, 30, 23)
        tab = 3 if t < 60 else 2
        if kenar < 34: tab -= 1
        if kenar < 16: tab -= 1
        if yk - y < 6: tab -= 1
        if yer == 3: tab -= 1
        if yer == 0 and t < 30 and kenar >= 34: tab += 1
        o[x, y] = GV[max(0, min(4, tab))]
    o[x, max(yk, yf + 3)] = DIS
# baş ve kıç bodoslaması
def direkcik(x, y0, y1, en):
    for y in range(y0, y1):
        for i in range(en):
            v = DIS if y == y0 or (i == (0 if x < W / 2 else en - 1)) or (i in (0, en - 1) and y < YR) else (KU1 if y < y0 + 5 and i != en - 2 else GV[2])
            o[x + i, y] = v
direkcik(X0 - 4, YR - 12, YR + 10, 5); direkcik(X1 - 1, YR - 7, YR + 8, 5)
# kıç güvertesi: kaptanın durduğu yükseltilmiş sarı tahta
kx0, kx1 = X1 - 62, X1 - 12
for x in range(kx0, kx1):
    yb = round(YR - D_UST * egri(x, 2.6)); yf = round(YR + D_ALT * egri(x, 2.9))
    for y in range(max(yb + 9, YR - 5), yf):
        k = (x - kx0) % 8
        col = SR[2] if (x - kx0) // 8 % 3 else SR[3]
        if k == 7: col = SR[0]
        if k == 0: col = SR[1]
        if x == kx0 or y == max(yb + 9, YR - 5): col = c('5a3536')
        a[x, y] = col
# paket parçaları
_, w2, h2, l2, k2 = ase.read(os.path.join(B, 'ASEPRITE', 'Boats', 'Boat2.aseprite'))
_, w1, h1, l1, k1 = ase.read(os.path.join(B, 'ASEPRITE', 'Boats', 'Boat1.aseprite'))
m2 = k2[(0, 1)]; m1 = k1[(0, 2)]
m2 = m2.crop(m2.getbbox()); m1 = m1.crop(m1.getbbox())
print('direkler', m2.size, m1.size)
def koyu(im):
    """Boat1'in zeytin direğini Boat2'nin koyu ahşabına çevir (yalnız ton)"""
    im = im.copy(); p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, al = p[x, y]
            if al and g > b * 1.6 and r < 160: 
                s = r / 138.0; p[x, y] = (round(104 * s), round(70 * s), round(58 * s), al)
    return im
def uzat(im, x0, x1, satir, ek):
    """direği satir hizasından ek piksel uzatır; altta kalan direk dışı parçalar (gevşek halat) atılır"""
    s = Image.new('RGBA', (im.width, im.height + ek)); s.paste(im.crop((0, 0, im.width, satir)), (0, 0))
    k = im.crop((x0, satir, x1, satir + 1))
    for y in range(ek): s.paste(k, (x0, satir + y))
    s.paste(im.crop((x0, satir, x1, im.height)), (x0, satir + ek))
    return s
def bosluk_disi(im, x0, x1):
    """yalnız direk + seren kalsın: x1'in sağındaki halatı sil"""
    im = im.copy(); q = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if x >= x1 and y > 8 + (x - x1) * 0 and q[x, y][3] and (x > x1 + 12 or y > 26): q[x, y] = (0, 0, 0, 0)
    return im
def direk_sutun(im):
    y = im.height - 6 if im is m2 else 50
    xs = [x for x in range(im.width) if im.getpixel((x, y))[3]]
    return xs
m1 = koyu(m1)
s2 = [x for x in range(m2.width) if m2.getpixel((x, m2.height - 6))[3]]; s1 = [x for x in range(70, 92) if m1.getpixel((x, 56))[3]]
print('direk sutunlari', s2[0], s2[-1], s1[0], s1[-1])
m1 = bosluk_disi(m1, s1[0], s1[-1] + 1)
m1 = m1.crop((0, 0, m1.width, 59)); m2b = m2
m1 = uzat(m1, s1[0], s1[-1] + 1, 52, 62); m2b = uzat(m2, s2[0], s2[-1] + 1, 60, 26)
BAS = 15                            # ana direğin seren üstüne taşan boyu (bayrak için)
ust = min(y for y in range(m1.height) if m1.getpixel((s1[0] + 1, y))[3])
t_ = Image.new('RGBA', (m1.width, m1.height + BAS)); t_.paste(m1, (0, BAS)); gv = m1.crop((s1[0], 60, s1[-1] + 1, 61)); kp = m1.crop((s1[0], ust, s1[-1] + 1, ust + 3))
for y in range(ust + 3, ust + BAS + 3): t_.paste(gv, (s1[0], y))
t_.paste(kp, (s1[0], ust)); m1 = t_
m1 = m1.crop(m1.getbbox()); m2b = m2b.crop(m2b.getbbox())
arka.save(os.path.join(O, 'gemi_arka.png'))
m2b.save(os.path.join(O, 'gemi_direk_on.png')); m1.save(os.path.join(O, 'gemi_direk_ana.png'))
es = Image.open(os.path.join(B, 'Tiled_foles', 'Interior_objects.png')).convert('RGBA')
HA = [c('3b2529'), c('a5836c'), c('7f6055')]
def halat(im, x0, y0, x1, y1, sark):
    """paketin halatı gibi: ortası iki ton almaşık, iki yanı koyu"""
    n = int(max(abs(x1 - x0), abs(y1 - y0))); q = im.load(); yol = []
    for i in range(n + 1):
        k = i / n; yol.append((round(x0 + (x1 - x0) * k), round(y0 + (y1 - y0) * k + sark * 4 * k * (1 - k))))
    dik = abs(y1 - y0) >= abs(x1 - x0)
    for x, y in yol:
        for d in (-1, 1):
            u, v = (x + d, y) if dik else (x, y + d)
            if 0 <= u < im.width and 0 <= v < im.height and not q[u, v][3]: q[u, v] = HA[0]
    for i, (x, y) in enumerate(yol):
        if 0 <= x < im.width and 0 <= y < im.height: q[x, y] = HA[1 + (i // 2) % 2]
ANA, ON = (150, 50), (58, 48)      # direk diplerinin güvertedeki yeri (arka/on sheet koordinatı)
UST = 96                            # sahnenin üst payı
arma = Image.new('RGBA', (W, H + UST))
def dip(ad, yer, sut):
    return yer[0] - (sut[0] + sut[-1]) // 2
ax, ox = dip('ana', ANA, s1), dip('on', ON, s2)
ay, oy = UST + ANA[1] - m1.height, UST + ON[1] - m2b.height
halat(arma, ANA[0], ay + 22, X1 - 6, UST + YR - 6, 7)
halat(arma, ON[0], oy + 14, X0 + 1, UST + YR - 9, 5)
halat(arma, ANA[0], ay + 24, ON[0], oy + 16, 6)
arma.save(os.path.join(O, 'gemi_halat.png'))
for ad, k in {'varil': (287, 67, 305, 92), 'yuk': (244, 62, 283, 101)}.items():
    y = es.crop(k); y = y.crop(y.getbbox()); y.save(os.path.join(O, 'gemi_%s.png' % ad)); print(ad, y.size)
SALLAN = [0, 0, 0, 1, 2, 3, 3, 3, 3, 2, 1, 0]
SU = [c('273049'), c('2b4167'), c('385880'), c('39668f')]
def su_y(x):
    """su çizgisi: gövde altından 6 px yukarıda, uçlara doğru gövdeyi izler"""
    if x not in KEEL or KEEL[x] < 50: return None
    k = min(1.0, (KEEL[x] - 50) / 20.0)
    return KEEL[x] - round(6 * k * k * (3 - 2 * k))
sheet = Image.new('RGBA', (W * 12, H))
for f in range(12):
    kare = Image.new('RGBA', (W, H)); kare.paste(on, (0, SALLAN[f])); q = kare.load()
    for x in range(W):
        s = su_y(x)
        if s is None: continue
        for y in range(s, H): q[x, y] = (0, 0, 0, 0)
        dalga = [0, 1, 1, 2, 2, 1, 1, 0, 0, -1, -1, 0][(f + x // 11) % 12]
        uc = min(x - X0, X1 - 1 - x); kal = 2 if uc > 60 else 3
        q[x, s] = SU[0]
        for i in range(1, kal + 1):
            if s + i < H: q[x, s + i] = SU[1]
        for i in range(kal + 1, kal + 3 + max(0, dalga) // 2):
            if s + i < H: q[x, s + i] = SU[2]
        if uc > 46:
            for i in range(kal + 3 + max(0, dalga) // 2, kal + 5 + dalga):
                if s + i < H: q[x, s + i] = SU[3]
    sheet.paste(kare, (f * W, 0))
sheet.save(os.path.join(O, 'gemi_on_sheet.png'))
fl = Image.open(os.path.join(B, '..', 'Pazar Meydani Assetleri', 'Tiled_files', 'Flags_animation.png')).convert('RGBA')
BW, BH = 16, 24
bay = Image.new('RGBA', (BW * 12, BH))
for f in range(12):
    k = fl.crop((24, f * 32, 40, f * 32 + 32)); q = k.load()
    for y in range(32):
        for x in range(16):
            r_, g_, b_, a_ = q[x, y]
            if a_ and not (r_ > g_ * 1.9 and r_ > b_ * 1.5 and b_ > 25): q[x, y] = (0, 0, 0, 0)
    bay.paste(k.crop((0, 0, BW, BH)), (f * BW, 0))
bay.save(os.path.join(O, 'gemi_bayrak_sheet.png')); print('bayrak', bay.getbbox())
print('ana', ANA, m1.size, 'sol', ax, 'on', ON, m2b.size, 'sol', ox)
if '--onizle' in sys.argv:
    z = Image.new('RGBA', (W, H + UST), (61, 110, 122, 255)); z.alpha_composite(arka, (0, UST))
    va, yu = (Image.open(os.path.join(O, 'gemi_%s.png' % q)).convert('RGBA') for q in ('varil', 'yuk'))
    kr = [z.copy() for _ in range(4)]
    out = Image.new('RGBA', (W * 2, (H + UST) * 2))
    for n, f in enumerate((0, 3, 6, 9)):
        z = kr[n]; dy = SALLAN[f]; z.paste((61, 110, 122, 255), (0, 0, W, H + UST)); z.alpha_composite(arka, (0, UST + dy))
        z.alpha_composite(arma, (0, dy))
        z.alpha_composite(yu, (166, UST + 38 - yu.height + dy)); z.alpha_composite(va, (30, UST + 42 - va.height + dy))
        z.alpha_composite(m1, (ax, ay + dy)); z.alpha_composite(m2b, (ox, oy + dy)); z.alpha_composite(sheet.crop((f * W, 0, f * W + W, H)), (0, UST))
        z.alpha_composite(bay.crop((f * BW, 0, f * BW + BW, BH)), (ANA[0] - 5, ay - 8 + dy))
        out.paste(z, ((n % 2) * W, (n // 2) * (H + UST)))
    out.resize((out.width * 3, out.height * 3), 0).convert('RGB').save(sys.argv[-1])
