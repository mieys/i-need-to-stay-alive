import base64, io, json, os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BU = os.path.dirname(os.path.abspath(__file__))
os.chdir(KOK)

def uri(im, fmt="PNG", **k):
    b = io.BytesIO(); im.save(b, fmt, **k)
    return "data:image/%s;base64,%s" % (fmt.lower(), base64.b64encode(b.getvalue()).decode())

def dosya(p):
    return base64.b64encode(open(p, "rb").read()).decode()

TOPLAR = [(47, 27, 20), (20, 53, 13), (45, 98, 25), (113, 14, 14), (147, 58, 12), (137, 83, 17), (101, 106, 12)]
sheet = Image.open("assets/fx/mission_tree/tree_active.png").convert("RGBA")
a = np.array(sheet).astype(int)
idx = np.zeros(a.shape[:2], int)
r, g, b, al = [a[..., i] for i in range(4)]
yy, xx = np.mgrid[0:160, 0:960]
lx = xx % 160
yesil = (al > 0) & (g >= r) & (g - b >= 3) & (g > 70)
for i, (cx, cy, rad) in enumerate(TOPLAR):
    d = np.hypot(lx - cx, yy - cy)
    idx[yesil & (d < rad + 3) & (idx == 0) & (yy < 118)] = i + 1
mavi = (al > 0) & (b > r + 24) & (b >= g) & (lx >= 70) & (lx <= 94) & (yy >= 11) & (yy <= 73)
acik = (al > 0) & (b > r + 60) & (lx >= 70) & (lx <= 94) & (yy >= 11) & (yy <= 73)
kr = np.zeros((160, 160), bool)
k0 = (mavi | acik)[:, :160]; yig = [(42, 82)]
while yig:
    q, w = yig.pop()
    if 0 <= q < 160 and 0 <= w < 160 and k0[q, w] and not kr[q, w]:
        kr[q, w] = True; yig += [(q + 1, w), (q - 1, w), (q, w + 1), (q, w - 1)]
gen = kr.copy()
for _ in range(2):
    e = gen.copy(); e[1:] |= gen[:-1]; e[:-1] |= gen[1:]; e[:, 1:] |= gen[:, :-1]; e[:, :-1] |= gen[:, 1:]; gen = e
tm = np.zeros((160, 960), bool)
tas = np.zeros((160, 960), bool)
for c in [(95, 114, 134), (68, 77, 94), (44, 47, 53), (116, 147, 167)]:
    tas |= (r == c[0]) & (g == c[1]) & (b == c[2])
for k in range(6):
    izin = gen & (al > 0)[:, k * 160:k * 160 + 160] & ((b > r + 14) & ~tas)[:, k * 160:k * 160 + 160]
    yig = [(42, 82)]
    while yig:
        q, w = yig.pop()
        if izin[q, w] and not tm[q, k * 160 + w]:
            tm[q, k * 160 + w] = True; yig += [(q + 1, w), (q - 1, w), (q, w + 1), (q, w - 1)]
idx[tm] = 9
print([int(tm[:, k * 160:k * 160 + 160].sum()) for k in range(6)])
print([int((idx[:, :160] == i).sum()) for i in range(10)])
im_i = np.zeros(a.shape, "uint8"); im_i[..., 0] = idx * 20; im_i[..., 3] = 255

ULU = [(95, 135, 11), (66, 177, 11), (56, 37, 18), (142, 99, 11), (118, 85, 12), (103, 53, 21), (99, 170, 13)]
ulu = Image.open(BU + "/ulu_agac_kaynak.png").convert("RGBA"); ulu = ulu.crop((38, 19, 218, 239))
m = np.array(ulu).astype(int); mr, mg, mb, ma = [m[..., i] for i in range(4)]
uy, ux = np.mgrid[0:220, 0:180]
ui = np.zeros((220, 180), int)
yap = (ma > 0) & (mg > mr) & (uy < 188)
for i, (cx, cy, rad) in enumerate(ULU):
    ui[yap & (np.hypot(ux - cx, uy - cy) <= rad + .5)] = i + 1
ui[yap & (((ux - 67) / 27.5) ** 2 + ((uy - 119) / 26.5) ** 2 <= 1) & (ui == 0)] = 9
isik = (mr > 225) & (mg > 215) & (mb > 130) & (mr - mb > 12)
gor = np.zeros_like(isik); fener = []
for q in range(220):
    for w in range(180):
        if isik[q, w] and not gor[q, w]:
            yig = [(q, w)]; grp = []
            while yig:
                c, e = yig.pop()
                if 0 <= c < 220 and 0 <= e < 180 and isik[c, e] and not gor[c, e]:
                    gor[c, e] = True; grp.append((c, e)); yig += [(c + 1, e), (c - 1, e), (c, e + 1), (c, e - 1)]
            if len(grp) >= 8: fener.append(grp)
fener.sort(key=lambda g: -np.mean([p[0] for p in g]))
for k, gr in enumerate(fener):
    for c, e in gr:
        for dc in (-1, 0, 1):
            for de in (-1, 0, 1):
                if 0 <= c + dc < 220 and 0 <= e + de < 180 and mr[c + dc, e + de] > 180 and mb[c + dc, e + de] > 90: ui[c + dc, e + de] = 20 + k
FEN = [[float(np.mean([p[1] for p in g])) + .5, float(np.mean([p[0] for p in g])) + .5] for g in fener]
print("fener", len(FEN))
im_u = np.zeros((220, 180, 4), "uint8"); im_u[..., 0] = ui * 5; im_u[..., 3] = 255

bg = Image.open("assets/ui/ana_menu/nehir_kamp.png").convert("RGB")
bg = bg.filter(ImageFilter.GaussianBlur(9))
gece = np.array(bg).astype(float) * np.array([.42, .42, .50])
gok = np.array(bg).astype(float) * np.array([.16, .20, .34]) + np.array([6, 7, 16])
f = lambda x: uri(Image.fromarray(np.clip(x, 0, 255).astype("uint8")), "JPEG", quality=88)

simge = {os.path.basename(p)[:-4]: uri(Image.open("assets/ui/stat_icons/" + p).convert("RGBA").resize((16, 16), 0))
         for p in os.listdir("assets/ui/stat_icons") if p.endswith(".png")}
def iki_kat(im):
    p = np.pad(np.array(im), ((1, 1), (1, 1), (0, 0))); o = np.zeros((im.height * 2, im.width * 2, 4), "uint8")
    es = lambda u, v: tuple(u) == tuple(v)
    for y in range(im.height):
        for x in range(im.width):
            c = p[y + 1, x + 1]; U, D, L, R = p[y, x + 1], p[y + 2, x + 1], p[y + 1, x], p[y + 1, x + 2]
            k = [c, c, c, c]
            if not es(U, D) and not es(L, R):
                if es(L, U): k[0] = U
                if es(U, R): k[1] = U
                if es(L, D): k[2] = D
                if es(D, R): k[3] = D
            o[y * 2, x * 2], o[y * 2, x * 2 + 1], o[y * 2 + 1, x * 2], o[y * 2 + 1, x * 2 + 1] = k
    return Image.fromarray(o)
simge2 = {os.path.basename(p)[:-4]: uri(iki_kat(Image.open("assets/ui/stat_icons/" + p).convert("RGBA").resize((16, 16), 0)))
          for p in os.listdir("assets/ui/stat_icons") if p.endswith(".png")}
simge["soul"] = uri(Image.open("assets/ui/ruh_kiymigi/ruh_kiymigi.png").convert("RGBA"))

def yuz(ad, n):
    im = Image.open("assets/characters/%s_portrait.png" % ad).convert("RGBA")
    x0, y0, x1, y1 = im.getbbox()
    x = max(0, min(48 - 24, (x0 + x1) // 2 - 12)); y = max(0, min(48 - 24, y0 - 1))
    arka = Image.open("assets/ui/portrait_bg/%d.png" % n).convert("RGBA").crop((2, 1, 26, 25))
    arka.alpha_composite(im.crop((x, y, x + 24, y + 24)))
    return uri(arka)

su = Image.open(BU + "/su_an.png").convert("RGB").resize((1920, 1080), Image.LANCZOS)
veri = {
    "agac": uri(sheet), "indis": uri(Image.fromarray(im_i)), "toplar": TOPLAR, "hd": uri(Image.open(BU + "/agac_hd.png")), "hdI": uri(Image.open(BU + "/agac_hd_i.png")), "hdTas": uri(Image.open(BU + "/agac_hd_tas.png")), "ulu": uri(ulu), "uluI": uri(Image.fromarray(im_u)), "uluT": ULU, "fener": FEN,
    "gece": f(gece), "gok": f(gok), "damarA": "data:image/png;base64," + dosya("assets/ui/panel_doku/ahsap_damar_paket_acik_3x.png"), "simge": simge, "simge2": simge2, "yuz": yuz("talha", 1),
    "damar": "data:image/png;base64," + dosya("assets/ui/panel_doku/ahsap_damar_paket_3x.png"),
    "hap": "data:image/png;base64," + dosya("assets/ui/wood_plank/pill.png"),
    "krem": "data:image/png;base64," + dosya("assets/fonts/wood/cream.png"),
    "altin": "data:image/png;base64," + dosya("assets/fonts/wood/gold.png"),
    "suan": uri(su, "JPEG", quality=86),
}
html = open(BU + "/sablon.html", encoding="utf-8").read()
html = html.replace("/*VERI*/", "const V=" + json.dumps(veri) + ";").replace("/*FONT*/", dosya("assets/fonts/m5x7.ttf"))
cik = os.path.join(BU, "ruh_agaci_4_prototip.html")
open(cik, "w", encoding="utf-8", newline="\n").write(html)
print(cik, os.path.getsize(cik) // 1024, "KB")
