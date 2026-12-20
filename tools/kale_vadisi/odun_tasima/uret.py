#!/usr/bin/env python3
import os

from PIL import Image, ImageDraw, ImageFont

YER = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.abspath(os.path.join(YER, "..", "..", ".."))
CIKTI = os.path.join(YER, "out")
FR = 48
YONLER = ["down", "left", "right", "up"]
CINSLER = ["erkek", "kadin"]

T = (0, 0, 0, 0)
KON = (26, 14, 3, 255)
D0 = (52, 32, 28, 255)
D1 = (77, 39, 39, 255)
M = (109, 61, 46, 255)
L = (143, 81, 66, 255)
TEN_D = (101, 57, 37, 255)
TEN_M = (185, 114, 75, 255)
TEN = (216, 152, 102, 255)
TEN_H = (233, 182, 137, 255)
KEM_D = (69, 33, 1, 255)
KEM = (135, 86, 20, 255)
TENLER = {TEN_D, TEN_M, TEN, TEN_H, (175, 117, 64, 255)}

OK = (40, 20, 8, 255)
K1 = (100, 56, 24, 255)
K2 = (140, 84, 32, 255)
K3 = (172, 108, 42, 255)
K4 = (204, 140, 56, 255)
U1 = (208, 158, 84, 255)
U2 = (236, 196, 116, 255)
U3 = (252, 226, 152, 255)


def bos():
    return Image.new("RGBA", (FR, FR), T)


def px(im, x, y, c):
    if 0 <= x < FR and 0 <= y < FR:
        im.putpixel((x, y), c)


def satirlar(im, x, y, sira, renk):
    for j, s in enumerate(sira):
        for i, h in enumerate(s):
            if h != ".":
                px(im, x + i, y + j, renk[h])


def cerceve(im, c=OK):
    a = im.load()
    kenar = []
    for y in range(FR):
        for x in range(FR):
            if a[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                u, v = x + dx, y + dy
                if 0 <= u < FR and 0 <= v < FR and a[u, v][3]:
                    kenar.append((x, y))
                    break
    for x, y in kenar:
        a[x, y] = c
    return im


RENK = {"o": OK, "1": K1, "2": K2, "3": K3, "4": K4, "a": U1, "b": U2, "c": U3}


def yatay_kutuk(x, y, uz, kalin=4, budak=0):
    im = bos()
    for j in range(kalin):
        ton = K4 if j == 0 else (K1 if j == kalin - 1 else (K3 if j == 1 else K2))
        for i in range(uz):
            px(im, x + i, y + j, ton)
    for i in range(3 + budak % 3, uz - 3, 5):
        px(im, x + i, y + 1, K2)
        px(im, x + i + 1, y + 1, K2)
        px(im, x + (i + 2) % max(1, uz - 2) + 1, y + kalin - 2, K1)
    for j in range(kalin):
        uc = j == 0 or j == kalin - 1
        for bas, yon in ((x, 1), (x + uz - 1, -1)):
            px(im, bas, y + j, U1 if uc else U2)
            px(im, bas + yon, y + j, U1 if uc else U3)
    return cerceve(im)


def uc(x, y, cap=5):
    im = bos()
    d = ImageDraw.Draw(im)
    d.ellipse([x, y, x + cap - 1, y + cap - 1], fill=K2)
    d.ellipse([x + 1, y + 1, x + cap - 2, y + cap - 2], fill=U2)
    if cap >= 7:
        d.ellipse([x + 2, y + 2, x + cap - 3, y + cap - 3], fill=U1)
        px(im, x + cap // 2, y + cap // 2, U3)
        px(im, x + 1, y + cap // 2, U3)
    else:
        px(im, x + cap // 2, y + cap // 2, U1)
        px(im, x + cap // 2 - 1, y + 1, U3)
    return cerceve(im)


def egik_kutuk(x0, y0, x1, y1, kalin, bas_kesik=True, alt_kesik=False):
    im = bos()
    n = max(abs(x1 - x0), abs(y1 - y0))
    dik = abs(y1 - y0) >= abs(x1 - x0)
    yol = []
    for i in range(n + 1):
        t = i / n
        yol.append((round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)))
    for k, (x, y) in enumerate(yol):
        for j in range(kalin):
            ton = K4 if j == 0 else (K1 if j == kalin - 1 else (K3 if j == 1 else K2))
            if j == 1 and k % 6 in (3, 4):
                ton = K2
            if dik:
                px(im, x + j, y, ton)
            else:
                px(im, x, y + j, ton)
    kesikler = []
    if bas_kesik:
        kesikler.append(yol[:2])
    if alt_kesik:
        kesikler.append(yol[-2:])
    for parca in kesikler:
        for k, (x, y) in enumerate(parca):
            for j in range(kalin):
                kenar = j == 0 or j == kalin - 1
                ton = U1 if kenar else (U2 if k == 0 else U3)
                if dik:
                    px(im, x + j, y, ton)
                else:
                    px(im, x, y + j, ton)
    return cerceve(im)


def kol(noktalar, renkler):
    im = bos()
    for (x0, y0, x1, y1), (ana, golge) in zip(
        [(*noktalar[i], *noktalar[i + 1]) for i in range(len(noktalar) - 1)], renkler
    ):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        yatik = abs(x1 - x0) >= abs(y1 - y0)
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            px(im, x, y, ana)
            if yatik:
                px(im, x, y + 1, golge)
            else:
                px(im, x + 1, y, golge)
    return cerceve(im, D0)


def el(x, y, yon=1):
    im = bos()
    sira = ["hhs", "ssm"] if yon > 0 else ["shh", "mss"]
    satirlar(im, x, y, sira, {"h": TEN_H, "s": TEN, "m": TEN_M})
    return cerceve(im, TEN_D)


KOL_UST = (L, M)
KOL_ON = (TEN, TEN_M)


def on_omuzlar(dirsek=29, ic=21, dis=26):
    return [
        kol([(ic - 1, 24), (ic - 3, dirsek - 1)], [KOL_UST]),
        kol([(dis + 1, 24), (dis + 3, dirsek - 1)], [(M, D1)]),
    ]


def on_eller(el_y, dirsek=29, sol=20, sag=25):
    return [
        kol([(18, dirsek), (sol, el_y)], [KOL_ON]),
        kol([(29, dirsek), (sag + 2, el_y)], [(TEN_M, TEN_D)]),
        el(sol, el_y, 1),
        el(sag, el_y, -1),
    ]


def yan_kol(el_x, el_y, omuz=(25, 24), dirsek=(26, 29)):
    onkol = kol([dirsek, (el_x + 2, el_y)], [KOL_ON])
    ust = kol([omuz, dirsek], [KOL_UST])
    return [ust, onkol, el(el_x, el_y - 1, -1)]


def arka_kollar(dirsek=29, el_y=31):
    return [
        kol([(20, 24), (18, dirsek), (20, el_y)], [KOL_UST, KOL_UST]),
        kol([(26, 24), (28, dirsek), (26, el_y)], [(M, D1), (M, D1)]),
    ]


def a_on():
    arka = on_omuzlar()
    odun = [yatay_kutuk(15, 25, 15, 4, 1), yatay_kutuk(18, 29, 15, 4, 3)]
    return arka, odun + on_eller(31)


def a_yan():
    odun = [uc(15, 27), uc(20, 27), uc(17, 23)]
    return [], odun + yan_kol(17, 31)


def a_arka():
    odun = [yatay_kutuk(12, 25, 22, 4, 1), yatay_kutuk(15, 29, 21, 3, 2)]
    return odun, arka_kollar()


def b_on():
    arka = on_omuzlar(30)
    odun = [
        yatay_kutuk(19, 20, 11, 3, 0),
        yatay_kutuk(15, 23, 14, 3, 2),
        yatay_kutuk(19, 26, 14, 3, 4),
        yatay_kutuk(15, 29, 17, 4, 1),
    ]
    return arka, odun + on_eller(31, 30)


def b_yan():
    odun = [uc(15, 28), uc(20, 28), uc(16, 24), uc(21, 24), uc(17, 20)]
    return [], odun + yan_kol(16, 32, (25, 24), (27, 30))


def b_arka():
    odun = [
        yatay_kutuk(17, 18, 13, 3, 0),
        yatay_kutuk(11, 22, 21, 3, 2),
        yatay_kutuk(15, 25, 21, 3, 4),
        yatay_kutuk(12, 28, 22, 4, 1),
    ]
    return odun, arka_kollar(30, 32)


def c_on():
    arka = on_omuzlar()
    kutuk = [egik_kutuk(13, 29, 33, 21, 7, True, True)]
    eller = [
        kol([(18, 29), (19, 32), (20, 32)], [KOL_ON, KOL_ON]),
        el(20, 31, 1),
        kol([(29, 28), (29, 25), (28, 25)], [(TEN_M, TEN_D), (TEN_M, TEN_D)]),
        el(25, 24, -1),
    ]
    return arka, kutuk + eller


def c_yan():
    kutuk = [uc(14, 23, 9)]
    ust = [el(15, 22, -1)]
    return ust, kutuk + yan_kol(16, 31, (25, 24), (26, 30))


def c_arka():
    kutuk = [egik_kutuk(35, 27, 10, 19, 7, True, True)]
    return kutuk, arka_kollar()


def d_on():
    arka = on_omuzlar(29)
    odun = [
        egik_kutuk(23, 23, 26, 32, 4),
        egik_kutuk(14, 23, 20, 33, 4),
        egik_kutuk(18, 21, 23, 33, 4),
    ]
    sar = [
        kol([(18, 29), (22, 28), (25, 28)], [KOL_ON, KOL_ON]),
        el(25, 27, -1),
        kol([(29, 29), (26, 31), (21, 31)], [(TEN_M, TEN_D), (TEN_M, TEN_D)]),
        el(19, 30, 1),
    ]
    return arka, odun + sar


def d_yan():
    odun = [egik_kutuk(17, 22, 22, 33, 4), egik_kutuk(12, 24, 19, 33, 4)]
    return [], odun + yan_kol(15, 29, (25, 24), (26, 30))


def d_arka():
    odun = [egik_kutuk(29, 21, 23, 31, 4), egik_kutuk(33, 22, 25, 31, 4), egik_kutuk(35, 25, 27, 32, 4)]
    return odun, arka_kollar()


PROTOLAR = [
    ("A", "Kucakta demet", {"down": a_on, "left": a_yan, "up": a_arka}),
    ("B", "Çeneye kadar yığın", {"down": b_on, "left": b_yan, "up": b_arka}),
    ("C", "Tek kalın kütük", {"down": c_on, "left": c_yan, "up": c_arka}),
    ("D", "Dik demet", {"down": d_on, "left": d_yan, "up": d_arka}),
]

YAN_GOVDE = {
    "erkek": [
        ".dfggfd.", "dfggfed.", "dfgffed.", "dffffed.", "dffffed.", "dffffed.", "dfffeed.",
        "pqqqqpp.", "dffgfed.", "dfggfed.",
    ],
    "kadin": [
        ".dfggfd.", "dfggfed.", "dfgffed.", "dffffed.", "dffffed.", "dffffed.", "dfffeed.",
        "deeeeed.", "dffgffed", "dfggfffd",
    ],
}
GOVDE_RENK = {"d": D0, "e": D1, "f": M, "g": L, "p": KEM_D, "q": KEM}


def kolsuz(kare, cins, yon, dy):
    im = kare.copy()
    a = im.load()
    if yon == "left":
        for y in range(23 + dy, 33 + dy):
            for x in range(FR):
                a[x, y] = T
        satirlar(im, 21, 23 + dy, YAN_GOVDE[cins], GOVDE_RENK)
    else:
        for y in range(23 + dy, 32 + dy):
            for x in range(FR):
                if x < 20 or x > 27:
                    a[x, y] = T
                elif a[x, y] in TENLER:
                    a[x, y] = L if 22 <= x <= 25 else M
        for y in range(23 + dy, 32 + dy):
            for x in (20, 27):
                if a[x, y][3]:
                    a[x, y] = D0
    for y in range(32 + dy, 36 + dy):
        for x in range(FR):
            if a[x, y] in TENLER:
                if yon == "left":
                    a[x, y] = M if a[x - 1, y][3] and a[x + 1, y][3] else T
                elif x < 20 or x > 27:
                    a[x, y] = T
                else:
                    a[x, y] = M
    return im


def kaydir(im, dy):
    y = bos()
    y.paste(im, (0, dy))
    return y


def kare_yap(sayfa, cins, proto, yon, i):
    if yon == "right":
        return kare_yap(sayfa, cins, proto, "left", i).transpose(Image.FLIP_LEFT_RIGHT)
    satir = YONLER.index(yon)
    kare = sayfa.crop((i * FR, satir * FR, i * FR + FR, satir * FR + FR))
    dy = kare.getbbox()[1] - 9
    taban = kolsuz(kare, cins, yon, dy)
    arka, on = proto[2][yon]()
    sonuc = bos()
    if yon == "up":
        for k in arka:
            sonuc.alpha_composite(kaydir(k, dy))
        for k in on:
            taban.alpha_composite(kaydir(k, dy))
        sonuc.alpha_composite(taban)
    elif yon == "left":
        for k in arka:
            sonuc.alpha_composite(kaydir(k, dy))
        sonuc.alpha_composite(taban)
        for k in on:
            sonuc.alpha_composite(kaydir(k, dy))
    else:
        sonuc.alpha_composite(taban)
        for k in arka + on:
            sonuc.alpha_composite(kaydir(k, dy))
    return sonuc


def yazi(boy):
    for f in ("arialbd.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(f, boy)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    os.makedirs(CIKTI, exist_ok=True)
    open(os.path.join(YER, ".gdignore"), "w").close()
    sayfalar = {
        c: Image.open(os.path.join(KOK, "assets", "characters", "isci_" + c, "sheets", "walk.png")).convert("RGBA")
        for c in CINSLER
    }
    kareler = {}
    for p in PROTOLAR:
        for c in CINSLER:
            s = Image.new("RGBA", (FR * 6, FR * 4), T)
            for r, yon in enumerate(YONLER):
                for i in range(6):
                    k = kare_yap(sayfalar[c], c, p, yon, i)
                    kareler[(p[0], c, yon, i)] = k
                    s.alpha_composite(k, (i * FR, r * FR))
            s.save(os.path.join(CIKTI, "%s_%s_carry.png" % (p[0], c)))

    CIM = (86, 112, 66, 255)
    kes = (10, 6, 38, 43)
    gw, gh = kes[2] - kes[0], kes[3] - kes[1]
    buyuk = 6
    hucre_w, hucre_h = gw * buyuk, gh * buyuk
    sol, ust = 190, 34
    genis = sol + hucre_w * 4 + 250
    yuksek = ust + (hucre_h + 8) * 8
    gif = []
    for i in range(6):
        t = Image.new("RGBA", (genis, yuksek), (38, 30, 28, 255))
        d = ImageDraw.Draw(t)
        for n, ad in enumerate(["ön", "sol", "sağ", "arka"]):
            d.text((sol + n * hucre_w + hucre_w // 2, 17), ad, fill=(240, 225, 200), font=yazi(18), anchor="mm")
        d.text((sol + hucre_w * 4 + 125, 17), "oyun boyu", fill=(240, 225, 200), font=yazi(18), anchor="mm")
        y = ust
        for p in PROTOLAR:
            d.text((14, y + hucre_h - 20), p[0], fill=(255, 214, 120), font=yazi(56), anchor="lm")
            d.text((14, y + hucre_h + 26), p[1], fill=(240, 225, 200), font=yazi(17), anchor="lm")
            for c in CINSLER:
                d.rectangle([sol, y, genis - 4, y + hucre_h - 1], fill=CIM)
                for n, yon in enumerate(YONLER):
                    k = kareler[(p[0], c, yon, i)].crop(kes)
                    t.alpha_composite(k.resize((hucre_w, hucre_h), Image.NEAREST), (sol + n * hucre_w, y))
                for n, yon in enumerate(YONLER):
                    k = kareler[(p[0], c, yon, i)].crop(kes).resize((gw * 2, gh * 2), Image.NEAREST)
                    t.alpha_composite(k, (sol + 4 * hucre_w + 8 + n * 60, y + (hucre_h - gh * 2) // 2))
                y += hucre_h + 8
        gif.append(t.convert("RGB"))
    gif[0].save(os.path.join(CIKTI, "prototipler.gif"), save_all=True, append_images=gif[1:], duration=125, loop=0)
    gif[0].save(os.path.join(CIKTI, "prototipler.png"))


if __name__ == "__main__":
    main()
