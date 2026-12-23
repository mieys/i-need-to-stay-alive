import os
from PIL import Image, ImageDraw

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../.."))
CIK = os.path.dirname(os.path.abspath(__file__))
UI = KOK + "/tools/logo_araci/kaynak/logo_potpourri_"
YAR = KOK + "/visuals/Yaratıklar/Tüm Yaratıklar/"
T = 12
W, H = 170, 38 + T
HARF = [(28 + i * 13, 10 if i == 8 else 12) for i in range(9)]
UST = 16 + T


def ac(yol):
    return Image.open(yol).convert("RGBA")


def katman(ad):
    im = Image.new("RGBA", (W, H))
    im.paste(ac(UI + ad + ".png"), (0, T))
    return im


def bos():
    return Image.new("RGBA", (W, H))


def kirp(im):
    return im.crop(im.getbbox())


ASA, YAZI, ON = katman("arka"), katman("yazi"), katman("on")
KILIC = kirp(ac(KOK + "/assets/weapons/yeni/uzunkilic.png"))


def yildizlar():
    px, gor, out = ON.load(), set(), []
    for y in range(H):
        for x in range(W):
            if px[x, y][3] and (x, y) not in gor:
                yig, par = [(x, y)], []
                gor.add((x, y))
                while yig:
                    a, b = yig.pop()
                    par.append((a, b))
                    for i in (-1, 0, 1):
                        for j in (-1, 0, 1):
                            q = (a + i, b + j)
                            if 0 <= q[0] < W and 0 <= q[1] < H and px[q][3] and q not in gor:
                                gor.add(q)
                                yig.append(q)
                x0, y0 = min(p[0] for p in par), min(p[1] for p in par)
                s = Image.new("RGBA", (max(p[0] for p in par) - x0 + 1, max(p[1] for p in par) - y0 + 1))
                for p in par:
                    s.putpixel((p[0] - x0, p[1] - y0), px[p])
                out.append(s)
    return sorted(out, key=lambda s: -s.width * s.height)


def koy(tuval, im, x, y):
    k = bos()
    k.paste(im, (x, y))
    tuval.alpha_composite(k)


def merkez(tuval, im, cx, cy):
    koy(tuval, im, cx - im.width // 2, cy - im.height // 2)


def gozler(tuval, harf, renk, parlak):
    x0, w = HARF[harf]
    a = YAZI.load()
    delik = [(x, y) for x in range(x0 + 3, x0 + w - 3) for y in range(UST + 4, UST + 14) if a[x, y][3] == 0]
    for p in delik:
        tuval.putpixel(p, (18, 10, 24, 255))
    xs, ys = sorted({p[0] for p in delik}), sorted({p[1] for p in delik})
    y = ys[len(ys) // 2 - 1]
    for x in (xs[0], xs[-1]):
        tuval.putpixel((x, y), parlak)
        tuval.putpixel((x, y + 1), renk)
    print("goz deligi", xs, ys)


def iz(tuval, noktalar):
    for x, y, r in noktalar:
        tuval.putpixel((x, y), r)


def a_asa_kilic():
    t = bos()
    t.alpha_composite(ASA)
    k = KILIC.transpose(Image.FLIP_LEFT_RIGHT)
    koy(t, k, 134, T)
    t.alpha_composite(YAZI)
    gozler(t, 4, (255, 120, 40, 255), (255, 226, 96, 255))
    y = yildizlar()
    print("yildiz", [s.size for s in y])
    for s, (cx, cy) in zip(y, [(94, 9), (70, 11), (50, 15), (117, 14)]):
        merkez(t, s, cx, cy)
    iz(t, [(36, 19, (214, 120, 255, 255)), (39, 18, (255, 150, 220, 255)), (43, 17, (255, 130, 170, 255)),
           (57, 14, (255, 190, 110, 255)), (62, 12, (255, 220, 130, 255)), (78, 10, (190, 240, 140, 255)),
           (84, 9, (150, 240, 190, 255)), (104, 11, (130, 200, 255, 255)), (110, 12, (150, 180, 255, 255)),
           (124, 16, (190, 160, 255, 255)), (129, 18, (214, 140, 255, 255))])
    return t


def yaratik(yol, kare=0):
    im = ac(YAR + yol)
    s = im.height // 4
    f = im.crop((kare * s, 0, kare * s + s, s))
    p = f.load()
    for y in range(s):
        for x in range(s):
            if p[x, y][3] < 243:
                p[x, y] = (0, 0, 0, 0)
    return kirp(f)


def b_suru():
    t = bos()
    suru = [
        ("Mantar Canavarı 2/PNG/Mushroom2/With_shadow/Mushroom2_Idle_with_shadow.png", 47, 19),
        ("Goblin 2", 67, 14),
        ("Ork 1/PNG/Orc1/With_shadow/orc1_idle_with_shadow.png", 86, 13),
        ("Hayalet 1", 106, 14),
        ("Bitki Yaratığı 3", 125, 18),
    ]
    import glob
    for yol, cx, gor in suru:
        if not yol.endswith(".png"):
            yol = os.path.relpath(sorted(glob.glob(YAR + yol + "/**/With_shadow/*[iI]dle*.png", recursive=True))[0], YAR)
        f = yaratik(yol)
        f = f.crop((0, 0, f.width, min(f.height, gor + 2)))
        f = kirp(f)
        merkez_x = cx - f.width // 2
        koy(t, f, merkez_x, UST - gor)
    t.alpha_composite(ASA)
    koy(t, KILIC.transpose(Image.FLIP_LEFT_RIGHT), 136, T)
    t.alpha_composite(YAZI)
    return t


def c_savas_izi():
    t = bos()
    t.alpha_composite(ASA)
    y = YAZI.copy()
    s = y.load()
    kay = YAZI.load()
    x0, x1 = HARF[3][0], HARF[4][0] + HARF[4][1]
    for x in range(x0 - 1, x1 + 2):
        c = UST + 12 - round((x - x0) * 7 / (x1 - x0))
        for yy in range(UST - 1, H):
            if yy < c:
                continue
            s[x, yy] = (0, 0, 0, 0)
            if yy > c:
                q = kay[x - 1, yy - 1]
                s[x, yy] = q
        if kay[x, c - 1][3]:
            r = kay[x, c - 1]
            s[x, c - 1] = tuple(min(255, int(v + (255 - v) * 0.35)) for v in r[:3]) + (255,)
    t.alpha_composite(y)
    k = KILIC.rotate(180)
    p = k.load()
    for a in range(k.width):
        for b in range(k.height):
            if (k.width - 1 - a) + b > 40:
                p[a, b] = (0, 0, 0, 0)
    koy(t, k, HARF[8][0] - 4, 11)
    ix = HARF[8][0]
    for q in [(ix + 3, UST + 7), (ix + 4, UST + 8), (ix + 4, UST + 9), (ix + 5, UST + 10), (ix + 6, UST + 6)]:
        t.putpixel(q, (46, 14, 58, 255))
    yl = yildizlar()
    for st, (cx, cy) in zip(yl, [(47, 11), (37, 20), (40, 6), (58, 16)]):
        merkez(t, st, cx, cy)
    return t


SON = [("A_asa_kilic", a_asa_kilic), ("B_suru", b_suru), ("C_savas_izi", c_savas_izi)]
if __name__ == "__main__":
    es = bos()
    for q in (ASA, YAZI, ON):
        es.alpha_composite(q)
    kartlar = [("MEVCUT", es)]
    for ad, f in SON:
        im = f()
        im.save(CIK + "/" + ad + ".png")
        kartlar.append((ad, im))
    K = 4
    s = Image.new("RGB", (2 * (W * K + 24), 2 * (H * K + 36)), (33, 38, 36))
    d = ImageDraw.Draw(s)
    for i, (ad, im) in enumerate(kartlar):
        x, yy = 12 + (i % 2) * (W * K + 24), 8 + (i // 2) * (H * K + 36)
        d.text((x, yy), ad.replace("_", " "), fill=(220, 210, 190))
        b = im.resize((W * K, H * K), 0)
        s.paste(b, (x, yy + 14), b)
    s.save(CIK + "/karsilastirma.png")
