import numpy as np
from PIL import Image, ImageDraw, ImageFont
L = np.array([0.299, 0.587, 0.114])
HARITA = {
    "Ada": ("tools/proto_20261216/ada_doku2/out/orta_su_an.png", (0.15, 0.17, 0.25), (1.00, 0.90, 0.52)),
    "Çöl": ("tools/col_ada/out/tur/col_ada_kum.png", (0.30, 0.14, 0.30), (1.00, 0.84, 0.56)),
    "Bataklık": ("tools/proto_20261219/islak_camur/out/oyun_kuru.png", (0.10, 0.20, 0.26), (0.86, 0.90, 0.55)),
    "Kış": ("tools/kis_ada/out/tur/kis_ada_guney.png", (0.13, 0.18, 0.34), (0.95, 0.96, 1.00)),
}

def yukle(p):
    im = Image.open(p).convert("RGB")
    if im.width > 960:
        im = im.resize((1280, 720), Image.NEAREST) if im.width == 2560 else im
        x, y = (im.width - 960) // 2, 60
        im = im.crop((x, y, x + 960, y + 540))
    return np.asarray(im, float) / 255

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def renk(c, golge, isik, k):
    y = (c @ L)[..., None]
    g, i = np.array(golge), np.array(isik)
    g, i = g / (g @ L), i / (i @ L)
    c = c * (1 + (g - 1) * k * 0.42 * (1 - ss(0.08, 0.34, y)))
    c = c * (1 + (i - 1) * k * 0.60 * ss(0.25, 0.75, y))
    s = c * c * (3 - 2 * c)
    return np.clip(c + (s - c) * 0.30 * k, 0, 1)

def isik_yonu(c, golge, isik, k):
    h, w, _ = c.shape
    v, u = np.mgrid[0:h, 0:w]
    d = (u / w * 0.6 + (1 - v / h) * 0.8) / 1.4
    t = ss(0.10, 0.95, d)[..., None]
    g, i = np.array(golge), np.array(isik)
    carp = (0.80 + 0.10 * g / g.max()) * (1 - t) + (0.94 + 0.22 * i / i.max()) * t
    c = c * (1 + (carp - 1) * k)
    return np.clip(c + i * (t ** 3) * 0.05 * k, 0, 1)

def yap(c, g, i, kr, ki):
    return isik_yonu(renk(c, g, i, kr), g, i, ki)

F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
def sayfa(kareler, sutun, yol):
    h, w = 540, 960
    n = (len(kareler) + sutun - 1) // sutun
    W = Image.new("RGB", (sutun * (w + 8), n * (h + 40)), (26, 22, 18))
    d = ImageDraw.Draw(W)
    for k, (ad, c) in enumerate(kareler):
        x, y = k % sutun * (w + 8), k // sutun * (h + 40)
        d.text((x + 8, y + 5), ad, font=F, fill=(240, 225, 190))
        W.paste(Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype("uint8")), (x, y + 36))
    W.save(yol)

O = "tools/proto_20261219/hava/out/"
p, g, i = HARITA["Ada"]
c = yukle(p)
sayfa([("Şu an", c), ("1 - Yalnız renk", yap(c, g, i, 1, 0)), ("2 - Renk + ışık yönü (önerim)", yap(c, g, i, 1, 1)), ("3 - Aynısı, güçlü", yap(c, g, i, 1.7, 1.6))], 2, O + "ada_secenek.png")
k = []
for ad in ("Çöl", "Bataklık", "Kış"):
    p, g, i = HARITA[ad]
    c = yukle(p)
    k += [(ad + " - şu an", c), (ad + " - öneri 2", yap(c, g, i, 1, 1))]
sayfa(k, 2, O + "haritalar.png")
