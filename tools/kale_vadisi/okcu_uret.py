"""Bizim kulenin okçuları: oyunun kendi karakter kalıbı (kale işçisi idle kareleri) + yeşil başlık / gömlek + yay.
python -I tools/kale_vadisi/okcu_uret.py  ->  assets/kule/okcu_{1,2}.png (8 sütun x 3 satır, kare 48), assets/kule/okcu_ok.png
Satır: yan (sola bakar) / ön / arka. Sütun: 0-3 bekleme, 4 ok takma, 5 germe, 6 tam gerili, 7 bırakma."""
import os
import numpy as np
from PIL import Image
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
H = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
SAC = [H(c) for c in ('1a0e03', '291606', '351c09')]
GOMLEK = [H(c) for c in ('34201c', '4d2727', '6d3d2e', '8f5142')]
ONLUK = [H(c) for c in ('452101', '6b391a', '875614', 'af7540')]
BASLIK = [H(c) for c in ('16240f', '3b5a23', '587a2c', '7d9c3b')]
YESIL = [H(c) for c in ('16240f', '35511f', '4d6d28', '6b8a33')]
TEN, TEN_K, TEN_D, TEN_C = H('e9b689'), H('d89866'), H('b9724b'), H('653925')
YAY_C, YAY, YAY_A = H('2a1410'), H('a5602b'), H('dc9a4a')
TEL, SAP, SAP_K, UC, UC_K, TUY, TUY_K = H('efe6d2'), H('c99a5e'), H('7a4a26'), H('eef3f8'), H('8d9db3'), H('d4483f'), H('871c32')
KEMER, TOKA = H('5d3623'), H('dcb062')
N = 48


class Kare:
    def __init__(s, im): s.a = np.array(im)
    def p(s, x, y, c):
        if 0 <= x < N and 0 <= y < N: s.a[y, x] = c
    def dolu(s, x, y): return 0 <= x < N and 0 <= y < N and s.a[y, x, 3] > 0
    def alt(s, x, y, c):
        if 0 <= x < N and 0 <= y < N and s.a[y, x, 3] == 0: s.a[y, x] = c


def cizgi(x0, y0, x1, y1):
    n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
    return [(int(round(x0 + (x1 - x0) * i / n)), int(round(y0 + (y1 - y0) * i / n))) for i in range(n + 1)]


def giydir(im, yon):
    """saç -> başlık, gömlek + önlük -> yeşil tunik + kemer"""
    k = Kare(im); a = k.a; px = {tuple(c): i for i, c in enumerate(SAC)}; gm = {tuple(c): i for i, c in enumerate(GOMLEK)}; on = {tuple(c) for c in ONLUK}
    ys = np.where(a[..., 3] > 0)[0].min()
    for y in range(N):
        for x in range(N):
            c = tuple(int(v) for v in a[y, x])
            if c[3] == 0: continue
            r = y - ys
            if c in px and r <= 12:
                i = px[c]
                a[y, x] = BASLIK[0] if i == 0 else BASLIK[3] if i == 2 and 1 <= r <= 3 else BASLIK[2] if (i == 2 or r <= 5) else BASLIK[1]
            elif c in gm: a[y, x] = YESIL[gm[c]]
            elif c in on: a[y, x] = YESIL[2] if r > 21 else KEMER
    if yon != 'arka':
        for y in range(ys + 4, ys + 7):
            for x in range(N):
                if tuple(a[y, x]) in (TEN, TEN_K) and tuple(a[y - 1, x]) in [tuple(q) for q in BASLIK]: a[y, x] = TEN_D
    return k, ys


def sivri(k, ys, yon):
    """başlığın ucu + tüy"""
    if yon == 'yan':
        for x, y, c in ((28, 1, 0), (29, 2, 0), (28, 2, 2), (29, 3, 1), (30, 3, 0), (29, 4, 1), (30, 4, 1), (31, 4, 0), (30, 5, 1), (31, 5, 1), (32, 5, 0), (31, 6, 0), (32, 6, 0), (30, 6, 0), (29, 5, 1), (29, 6, 0)):
            k.p(x - 1, ys + y, BASLIK[c])
        tuy = ((24, -1), (25, -2), (26, -3), (25, -1), (26, -2), (27, -3))
        for i, (x, y) in enumerate(tuy): k.p(x, ys + y + 1, TOKA if i < 3 else H('98662c'))
    else:
        for x, y, c in ((23, -1, 0), (24, -1, 0), (23, 0, 3), (24, 0, 2), (22, 0, 0), (25, 0, 0)): k.p(x, ys + y, BASLIK[c])
        s = 1 if yon == 'on' else -1
        for i, (x, y) in enumerate(((27, 0), (28, -1), (29, -2), (28, 0), (29, -1), (30, -2))):
            k.p(x if s > 0 else 47 - x, ys + y + 1, TOKA if i < 3 else H('98662c'))


def kontur(k, noktalar, c):
    d = set(noktalar)
    for x, y in noktalar:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in d: k.p(x + dx, y + dy, c)


def yay_dik(k, cx, cy, boy, ger, el=None, arka=False):
    """dik yay (sola şişkin); ger = tel ne kadar çekili; el = tel ucu"""
    koy = k.alt if arka else k.p
    ark = []
    for dy in range(-boy, boy + 1):
        t = dy / boy; ark.append((int(round(cx + (4 + ger * .25) * t * t)), cy + dy))
    uc = (ark[0][0] + 1, cy - boy); ua = (ark[-1][0] + 1, cy + boy)
    tel = cizgi(*uc, *(el or (uc[0], cy))) + cizgi(*(el or (uc[0], cy)), *ua)
    for x, y in tel: koy(x, y, TEL)
    for x, y in ark:
        koy(x - 1, y, YAY_C); koy(x, y, YAY_A if abs(y - cy) < boy * .7 else YAY); koy(x + 1, y, YAY if abs(y - cy) < boy - 2 else YAY_C)
    koy(ark[0][0], cy - boy - 1, YAY_C); koy(ark[-1][0], cy + boy + 1, YAY_C)
    for y in (cy - 1, cy, cy + 1): koy(cx, y, KEMER)


def ok_yatay(k, x0, x1, y):
    for x in range(x0, x1 + 1): k.p(x, y, SAP); k.p(x, y + 1, SAP_K)
    for x, yy, c in ((x0 - 1, y, UC), (x0 - 2, y, UC), (x0, y - 1, UC_K), (x0, y, UC), (x0, y + 1, UC_K)): k.p(x, yy, c)


def yan(im, poz):
    k, ys = giydir(im, 'yan'); sivri(k, ys, 'yan')
    y0 = ys + 16
    if poz is None:
        yay_dik(k, 20, ys + 21, 8, 0)
        for x, y, c in ((20, 20, TEN_K), (21, 20, TEN), (20, 21, TEN_D), (21, 21, TEN_K), (22, 19, YESIL[2]), (23, 18, YESIL[2]), (22, 20, TEN_C), (23, 19, YESIL[0])): k.p(x, ys + y, c)
        return k
    for r in range(18, 25):
        for x, c in ((24, 2), (25, 3), (26, 2), (27, 0)): k.p(x, ys + r, YESIL[c] if r != 20 else (KEMER if c else YESIL[0]))
    for x in range(21, 24): k.p(x, ys + 20, KEMER)
    k.p(22, ys + 20, TOKA)
    el = {4: 18, 5: 20, 6: 23, 7: 16}[poz]; ger = {4: 1, 5: 3, 6: 6, 7: 0}[poz]
    yay_dik(k, 11, y0, 9, ger, (el, y0) if poz != 7 else None)
    kol = [(x, y) for x in range(14, 23) for y in (y0, y0 + 1)]
    for x in range(13, 23): k.p(x, y0 + 2, TEN_C if x < 19 else YESIL[0]); k.p(x, y0 - 1, TEN_C if x < 19 else YESIL[0])
    for x, y in kol: k.p(x, y, (TEN if y == y0 else TEN_K) if x < 19 else (YESIL[3] if y == y0 else YESIL[2]))
    for x, y, c in ((12, y0, TEN), (12, y0 + 1, TEN_K), (13, y0, TEN), (13, y0 + 1, TEN_K), (11, y0, TEN_K), (11, y0 + 1, TEN_D)): k.p(x, y, c)
    if poz != 7:
        ok_yatay(k, 7 + (el - 18) // 2, el, y0 - 1)
        k.p(el, y0 - 2, TUY); k.p(el - 1, y0 - 2, TUY); k.p(el + 1, y0 - 2, TUY_K); k.p(el, y0, TUY_K)
    ex, ey = (el + 1, y0 - 1) if poz != 7 else (27, y0 - 2)
    dir_ = (28 if poz >= 6 else 27, y0 + (0 if poz >= 6 else 2))
    ust = cizgi(25, y0 - 1, *dir_); ao = cizgi(*dir_, ex, ey)
    for t in (ust, ao):
        for x, y in t:
            for dx, dy in ((0, -1), (0, 2), (1, 0), (1, 1)): k.p(x + dx, y + dy, YESIL[0])
    for x, y in ust: k.p(x, y, YESIL[3]); k.p(x, y + 1, YESIL[2])
    for x, y in ao: k.p(x, y, YESIL[3]); k.p(x, y + 1, YESIL[2])
    for x, y, c in ((ex, ey, TEN), (ex + 1, ey, TEN), (ex, ey + 1, TEN_K), (ex + 1, ey + 1, TEN_D), (ex, ey - 1, TEN_C), (ex + 1, ey - 1, TEN_C), (ex, ey + 2, TEN_C), (ex + 1, ey + 2, TEN_C)): k.p(x, y, c)
    return k


def yay_yatay(k, cx, cy, boy, yon, el, arka):
    koy = k.alt if arka else k.p
    ark = [(cx + dx, int(round(cy - yon * 4 * (dx / boy) ** 2))) for dx in range(-boy, boy + 1)]
    uc, ua = (ark[0][0], ark[0][1] - yon), (ark[-1][0], ark[-1][1] - yon)
    orta = el if el else (cx, uc[1])
    sol = cizgi(*uc, *orta) + cizgi(*orta, *ua)
    if arka:
        for x, y in ark: koy(x, y, YAY_A if abs(x - cx) < boy * .7 else YAY)
        for x, y in ark: koy(x, y + yon, YAY_C); koy(x, y - yon, YAY)
        for x, y in sol: koy(x, y, TEL)
    else:
        for x, y in sol: koy(x, y, TEL)
        for x, y in ark: koy(x, y + yon, YAY_C); koy(x, y - yon, YAY); koy(x, y, YAY_A if abs(x - cx) < boy * .7 else YAY)
    koy(ark[0][0] - 1, ark[0][1], YAY_C); koy(ark[-1][0] + 1, ark[-1][1], YAY_C)


def on(im, poz):
    k, ys = giydir(im, 'on'); sivri(k, ys, 'on')
    for x in (23, 24): k.p(x, ys + 20, TOKA)
    if poz is None:
        yay_dik(k, 16, ys + 20, 8, 0)
        for x, y, c in ((16, 20, TEN), (17, 20, TEN), (16, 21, TEN_K), (17, 21, TEN_K)): k.p(x, ys + y, c)
        return k
    c = {4: 18, 5: 17, 6: 16, 7: 18}[poz]
    for s in (0, 1):
        m = (lambda x: 47 - x) if s else (lambda x: x)
        for r in range(17, 25):
            for x in (17, 18): k.p(m(x), ys + r, (0, 0, 0, 0))
            k.p(m(19), ys + r, YESIL[0])
        dx = 16
        for x, y in cizgi(18, ys + 16, dx, ys + 18) + cizgi(dx, ys + 18, 21, ys + c + 1):
            for q in (-1, 2): k.p(m(x), y + q, YESIL[0])
            k.p(m(x - 1), y, YESIL[0]) if x == dx else None
        for x, y in cizgi(18, ys + 16, dx, ys + 18) + cizgi(dx, ys + 18, 21, ys + c + 1): k.p(m(x), y, YESIL[3]); k.p(m(x), y + 1, YESIL[2])
    yay_yatay(k, 24, ys + 22, 9, 1, (24, ys + c) if poz != 7 else None, False)
    if poz != 7:
        for y in range(ys + c, ys + 25): k.p(23, y, SAP); k.p(24, y, SAP_K)
        for x, y, q in ((23, 25, UC), (24, 25, UC_K), (23, 26, UC), (24, 26, UC_K)): k.p(x, ys + y, q)
        k.p(22, ys + c, TUY); k.p(25, ys + c, TUY_K)
    for x, y, q in ((21, c + 1, TEN), (22, c + 1, TEN), (21, c + 2, TEN_K), (22, c + 2, TEN_K), (25, 21, TEN), (26, 21, TEN), (25, 22, TEN_K), (26, 22, TEN_D)): k.p(x, ys + y, q)
    return k


def arka(im, poz):
    k, ys = giydir(im, 'arka'); sivri(k, ys, 'arka')
    for i, (x, y) in enumerate(cizgi(20, ys + 22, 26, ys + 14)):
        for q, c in ((-1, '2a1813'), (0, '8d5b39'), (1, '5d3623'), (2, '2a1813')): k.p(x + q, y, H(c))
    for x, y, c in ((26, 12, TUY), (27, 12, TEL), (27, 11, TUY), (28, 12, TUY_K), (25, 13, TUY_K), (26, 13, TEL), (28, 11, TEL)): k.p(x, ys + y, c)
    if poz is None:
        yay_dik(k, 29, ys + 20, 8, 0, None, True); return k
    for s in (0, 1):
        m = (lambda x: 47 - x) if s else (lambda x: x)
        for r in range(17, 25):
            for x in (16, 17, 18): k.p(m(x), ys + r, (0, 0, 0, 0))
            k.p(m(19), ys + r, YESIL[0])
        yol = cizgi(18, ys + 15, 16, ys + 13) + cizgi(16, ys + 13, 17, ys + 9)
        for x, y in yol: k.alt(m(x - 1), y, YESIL[0]); k.alt(m(x + 1), y, YESIL[2]); k.alt(m(x + 2), y, YESIL[0])
        for x, y in yol: k.p(m(x), y, YESIL[3])
        for x, y, c in ((17, 8, TEN), (18, 8, TEN_K), (17, 7, TEN), (18, 7, TEN_K)): k.p(m(x), ys + y, c)
    g = {4: 0, 5: 1, 6: 2, 7: 0}[poz]
    if poz != 7:
        for y in range(ys - 5 + g, ys): k.alt(23, y, SAP); k.alt(24, y, SAP_K)
        for x, y, c in ((23, -6 + g, UC), (24, -6 + g, UC_K), (23, -7 + g, UC), (24, -7 + g, UC_K)): k.p(x, ys + y, c)
    yay_yatay(k, 24, ys - 2, 10, -1, None, True)
    return k


def sayfa(ad, cikti):
    im = Image.open(os.path.join(KOK, 'assets/characters/%s/sheets/idle.png' % ad)).convert('RGBA')
    out = Image.new('RGBA', (N * 8, N * 3))
    for s, (satir, fn) in enumerate(((1, yan), (0, on), (3, arka))):
        for i in range(8):
            c = im.crop(((i if i < 4 else 0) * N, satir * N, (i if i < 4 else 0) * N + N, satir * N + N))
            out.paste(Image.fromarray(fn(c, None if i < 4 else i).a), (i * N, s * N))
    out.save(os.path.join(KOK, 'assets/kule', cikti)); return out


def ok():
    k = Kare(Image.new('RGBA', (N, N)))
    for x in range(3, 13): k.p(x, 3, SAP); k.p(x, 4, SAP_K)
    for x, y, c in ((13, 2, UC_K), (13, 3, UC), (13, 4, UC), (13, 5, UC_K), (14, 3, UC), (14, 4, UC_K), (15, 3, UC), (3, 2, TUY), (2, 2, TUY), (1, 2, TUY), (2, 3, TUY), (2, 4, TUY_K), (3, 5, TUY_K), (2, 5, TUY_K), (1, 5, TUY_K)): k.p(x, y, c)
    Image.fromarray(k.a[:7, :17]).save(os.path.join(KOK, 'assets/kule/okcu_ok.png'))


if __name__ == '__main__':
    sayfa('isci_erkek', 'okcu_1.png'); sayfa('isci_kadin', 'okcu_2.png'); ok()
