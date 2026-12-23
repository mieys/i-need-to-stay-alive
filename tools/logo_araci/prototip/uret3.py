from PIL import Image, ImageDraw
import uret as u
import uret2 as v

UST, HARF, IX = v.UST, v.HARF, v.IX
KARANLIK = (24, 9, 34)
ORTA = [1.0, 1.0, 0.95, 0.87, 0.78, 0.69, 0.6, 0.52, 0.45]
KOYU = [1.0, 0.96, 0.88, 0.78, 0.66, 0.55, 0.45, 0.37, 0.31]
CATLAK = {
    5: [(1, 9), (2, 10), (2, 11), (3, 12)],
    6: [(8, 1), (7, 2), (7, 3), (8, 4), (2, 9), (2, 10), (3, 11)],
    7: [(1, 7), (2, 8), (2, 9), (3, 10), (8, 11), (9, 12), (9, 13)],
    8: [(7, 1), (6, 2), (6, 3), (5, 4), (4, 9), (4, 10), (3, 11), (2, 12)],
}
DAMLA = {5: [(4, 2)], 6: [(2, 3), (9, 1)], 7: [(1, 2), (3, 4), (10, 2)], 8: [(1, 3), (4, 5), (7, 2)]}


def karart(yazi, oran):
    p = yazi.load()
    for (x0, w), o in zip(HARF, oran):
        for x in range(x0, x0 + w):
            for y in range(u.H):
                c = p[x, y]
                if c[3] and sum(c[:3]) > 12:
                    isik = max(0.0, min(1.0, (sum(c[:3]) / 3 - 90) / 90))
                    g = o + (1 - o) * 0.32 * isik
                    p[x, y] = tuple(int(k + (a - k) * g) if a > k else a for a, k in zip(c[:3], KARANLIK)) + (c[3],)


def catlat(yazi):
    p = yazi.load()
    for i, liste in CATLAK.items():
        for a, b in liste:
            q = (HARF[i][0] + a, UST + b)
            if p[q][3]:
                p[q] = (7, 3, 11, 255)


def akit(yazi):
    p = yazi.load()
    for i, liste in DAMLA.items():
        for a, boy in liste:
            x = HARF[i][0] + a
            alt = max((y for y in range(u.H) if p[x, y][3] and sum(p[x, y][:3]) > 60), default=None)
            if alt is None:
                continue
            renk = p[x, alt]
            for n in range(1, boy + 1):
                if alt + n < u.H:
                    p[x, alt + n] = renk


def r_gozleri(t, harfler):
    for i in harfler:
        for a in (4, 6):
            t.putpixel((HARF[i][0] + a, UST + 5), (255, 58, 44, 255))


def wendigo():
    w = v.kare(v.WEN + "wendigo_attack.png", 2, 0, 100)
    k = u.bos()
    u.koy(k, w, IX - 13, v.TABAN - 2 - w.height)
    p = k.load()
    for x in range(IX + 10):
        for y in range(UST + 2, u.H):
            p[x, y] = (0, 0, 0, 0)
    return k


def yarasalar(t, liste):
    for n, x, y, ters in liste:
        b = u.kirp(u.ac(u.KOK + "/assets/characters/vampir/mini_bat_%d.png" % n))
        u.koy(t, b.transpose(Image.FLIP_LEFT_RIGHT) if ters else b, x, y)


def yap(oran, catlak, goz, damla, yarasa, boss=True):
    t = u.bos()
    t.alpha_composite(u.ASA)
    yarasalar(t, yarasa)
    if boss:
        t.alpha_composite(wendigo())
    y = u.YAZI.copy()
    karart(y, oran)
    if catlak:
        catlat(y)
    if damla:
        akit(y)
    t.alpha_composite(y)
    r_gozleri(t, goz)
    v.yildiz_kumesi(t)
    return t


SON = [
    ("E1_kararan_yarasali", lambda: yap(ORTA, False, (), False, [(1, 90, 6, False), (2, 108, 15, False), (3, 163, 32, True)])),
    ("E2_catlak_gozlu", lambda: yap(ORTA, True, (6, 7), False, [(1, 106, 12, False)])),
    ("E3_en_karanlik", lambda: yap(KOYU, True, (6, 7), True, [(1, 90, 6, False), (2, 108, 15, False), (3, 163, 32, True)])),
]
if __name__ == "__main__":
    W, H = u.W, u.H
    s = Image.new("RGB", (2 * (W * 4 + 16), 2 * (H * 4 + 22)), (33, 38, 36))
    s3 = Image.new("RGB", (2 * (W * 3 + 8), 2 * (H * 3 + 8)), (0, 0, 0))
    d = ImageDraw.Draw(s)
    onceki = v.d4_arkadan()
    for i, (ad, im) in enumerate([("ONCEKI (D4)", onceki)] + [(a, f()) for a, f in SON]):
        if i:
            im.save(u.CIK + "/" + ad + ".png")
        x, yy = 8 + (i % 2) * (W * 4 + 16), 4 + (i // 2) * (H * 4 + 22)
        d.text((x, yy), ad.replace("_", " "), fill=(220, 210, 190))
        b = im.resize((W * 4, H * 4), 0)
        s.paste(b, (x, yy + 12), b)
        b = im.resize((W * 3, H * 3), 0)
        s3.paste(b, ((i % 2) * (W * 3 + 8), (i // 2) * (H * 3 + 8)), b)
    s.save(u.CIK + "/karsilastirma_3.png")
    import sys
    if len(sys.argv) > 1:
        s3.save(sys.argv[1])
