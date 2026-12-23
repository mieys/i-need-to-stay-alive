from PIL import Image, ImageDraw
import uret as u

u.T, u.W, u.H = 24, 200, 62
u.UST = 16 + u.T
u.ASA, u.YAZI, u.ON = u.katman("arka"), u.katman("yazi"), u.katman("on")
UST, HARF, KOK = u.UST, u.HARF, u.KOK
TABAN = UST + 17
IX = HARF[8][0]


def kare(yol, satir, sutun, boy):
    f = Image.open(yol).convert("RGBA").crop((sutun * boy, satir * boy, sutun * boy + boy, satir * boy + boy))
    p = f.load()
    for y in range(boy):
        for x in range(boy):
            if p[x, y][3] < 243:
                p[x, y] = (0, 0, 0, 0)
    return u.kirp(f)


def yildiz_kumesi(t):
    d = u.T - 12
    for st, (cx, cy) in zip(u.yildizlar(), [(47, 11), (37, 20), (40, 6), (58, 16)]):
        u.merkez(t, st, cx, cy + d)


def pence_izi(yazi, x, y, boy, adet=3, ara=4):
    p = yazi.load()
    kaynak = yazi.copy().load()
    for n in range(adet):
        for i in range(boy):
            a, b = x + n * ara - i // 2, y + i + (n % 2)
            if not kaynak[a, b][3]:
                continue
            p[a, b] = (38, 12, 40, 255)
            if kaynak[a + 1, b][3] and 0 < i < boy - 1:
                p[a + 1, b] = tuple(min(255, int(v + (255 - v) * 0.45)) for v in kaynak[a + 1, b][:3]) + (255,)


WEN = KOK + "/assets/enemies/wendigo/"
SOL = KOK + "/assets/enemies/sandworm/"
ENT = u.YAR + "Ağaç Canavarı 1/"


def d1_wendigo():
    t = u.bos()
    w = kare(WEN + "wendigo_attack.png", 2, 0, 100)
    print("wendigo", w.size)
    t.alpha_composite(u.ASA)
    y = u.YAZI.copy()
    pence_izi(y, IX + 5, UST + 4, 10, 2)
    t.alpha_composite(y)
    u.koy(t, w, IX + 8, TABAN + 1 - w.height)
    yildiz_kumesi(t)
    return t


def d2_solucan():
    t = u.bos()
    w = kare(SOL + "sandworm_lash.png", 2, 6, 80)
    print("solucan", w.size)
    t.alpha_composite(u.ASA)
    y = u.YAZI.copy()
    for a, b in [(7, 0), (8, 0), (9, 0), (6, 1), (7, 1), (8, 1), (9, 1), (7, 2), (8, 2), (9, 2), (8, 3), (9, 3), (9, 4)]:
        y.putpixel((IX + a, UST + b), (0, 0, 0, 0))
    t.alpha_composite(y)
    u.koy(t, w, IX - 2, TABAN + 1 - w.height)
    yildiz_kumesi(t)
    return t


def d3_agac():
    import glob
    t = u.bos()
    w = kare(sorted(glob.glob(ENT + "**/With_shadow/*Attack*.png", recursive=True))[0], 0, 1, 128)
    print("agac", w.size)
    t.alpha_composite(u.ASA)
    y = u.YAZI.copy()
    pence_izi(y, IX + 5, UST + 4, 10, 2)
    t.alpha_composite(y)
    u.koy(t, w, IX + 9, TABAN + 1 - w.height)
    yildiz_kumesi(t)
    return t


def d4_arkadan():
    t = u.bos()
    w = kare(WEN + "wendigo_attack.png", 2, 0, 100)
    k = u.bos()
    u.koy(k, w, IX - 13, TABAN - 2 - w.height)
    p = k.load()
    for x in range(IX + 10):
        for yy in range(UST + 2, u.H):
            p[x, yy] = (0, 0, 0, 0)
    t.alpha_composite(u.ASA)
    t.alpha_composite(k)
    t.alpha_composite(u.YAZI)
    yildiz_kumesi(t)
    return t


SON = [("D1_wendigo", d1_wendigo), ("D2_kum_solucani", d2_solucan), ("D3_agac_canavari", d3_agac), ("D4_wendigo_arkadan", d4_arkadan)]
if __name__ == "__main__":
    K = 4
    W, H = u.W, u.H
    s = Image.new("RGB", (2 * (W * K + 16), 2 * (H * K + 22)), (33, 38, 36))
    d = ImageDraw.Draw(s)
    for i, (ad, f) in enumerate(SON):
        im = f()
        im.save(u.CIK + "/" + ad + ".png")
        x, yy = 8 + (i % 2) * (W * K + 16), 4 + (i // 2) * (H * K + 22)
        d.text((x, yy), ad.replace("_", " "), fill=(220, 210, 190))
        b = im.resize((W * K, H * K), 0)
        s.paste(b, (x, yy + 12), b)
    s.save(u.CIK + "/karsilastirma_2.png")
