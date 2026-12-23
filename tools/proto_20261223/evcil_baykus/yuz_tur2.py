"""Baykus goz/yuz cesitleri: 0 orijinal, 1 yuvarlak goz, 2 peceli, 3 iri goz. Kullanim: python -I yuz.py <1x klasoru> <cikti klasoru> <onizleme.png>
Cikti: baykus_{n}.png 6 sutun (ucus 3, tunek 3) x 4 satir (asagi, sol, sag, yukari), hucre 42x40"""
import sys
from PIL import Image, ImageDraw, ImageFont
SRC, OUT, ON = sys.argv[1:4]
fly = Image.open(SRC + "/owl_fly.png").convert("RGBA"); sit = Image.open(SRC + "/owl_sit.png").convert("RGBA")
W, H, U = 42, 40, 4
R = {"a": (108, 60, 74), "b": (151, 111, 91), "c": (53, 64, 72), "d": (130, 95, 76), "e": (172, 132, 111), "f": (138, 134, 148), "g": (72, 69, 98),
     "Y": (240, 176, 64), "O": (198, 116, 50), "K": (28, 24, 40), "L": (255, 246, 214), "P": (206, 168, 138), "h": (176, 172, 180), "w": (66, 38, 52)}
YUZ = {
    1: (0, ["abcca", "cddbb", "cwwdb", "cYKww", "cOYOf", ".cbeg", ".caad"]),
    2: (-1, ["cc....", "cbbccc", ".cwwbb", "cPYwwb", "cPYKYw", "cPOYOf", ".cPPPg", "..cccd"]),
    3: (-2, ["cc.....", "cbbcccc", ".cwwbbb", "cPYYwwb", "cPYKKYw", "cPOKKOa", "cPPOOPf", ".cPPPPg", "..cccdd"]),
}
YAN = {
    1: (-3, 11, ["...cccccbb..", "..cbbbbbbbc.", "..cbwwYbbac.", ".hfbYKYbbac.", ".ggbOYObbac.", "..gcbbbbac..", "...cccccc..."]),
    2: (-5, 11, [".......ccc..", "...cccccbc..", "..cbbbbbbbc.", "..cbbbwwPac.", "..cPwwYPPac.", ".hfPYKYPPac.", ".ggPOYOPPac.", "..gcPPPPac..", "...cccccc..."]),
    3: (-5, 10, ["........ccc..", "...ccccccbc..", "..cbbbbbbbbc.", "..cbbbbwwPac.", "..cPwwYYPPac.", ".hfPYKKYPPac.", ".ggPOKKOPPac.", "..gcPOOPPPac.", "...cPPPPPac..", "....cccccc..."]),
}
def al(im, r, c):
    o = Image.new("RGBA", (W, H)); o.paste(im.crop((c * W, r * 36, c * W + W, r * 36 + 36)), (0, U)); return o
def yaz(o, x0, y0, sat):
    for y, s in enumerate(sat):
        for x, k in enumerate(s):
            if k != "." and 0 <= x0 + x < W and 0 <= y0 + y < H: o.putpixel((x0 + x, y0 + y), (*R[k], 255))
def sil(o, x0, x1, y):
    for x in range(x0, x1): o.putpixel((x, y), (0, 0, 0, 0))
def on(o, v, ic, kulak, arka=False, temiz=True, kirp=False):
    if not v: return o
    dy, yari = YUZ[v]; t = str.maketrans("OYKPfagw", "bbbbbbdb") if arka else {}
    if temiz and dy < 0: sil(o, ic - 4, ic + 6, kulak + U)
    sat = [(s + s[::-1]).translate(t) for s in yari]
    if arka: sat = sat[:-1]
    if arka: sat = sat[:-2] + [q.replace("b", "d") for q in sat[-2:]]
    if kirp:
        orta = [i for i, q in enumerate(sat) if "K" in q][-1]
        sat = [q.translate(str.maketrans("OYK", "ccc" if i == orta else "bbb")) for i, q in enumerate(sat)]
    yaz(o, ic - len(yari[0]) + 1, kulak + U + dy, sat)
    if v == 3 and not arka and not kirp:
        for x in (ic - 3, ic + 3): o.putpixel((x, kulak + U + dy + 4), (*R["L"], 255))
    return o
def yan(o, v, goz):
    if not v: return o
    dy, x0, sat = YAN[v]; yaz(o, x0, goz + U + dy, sat)
    if v == 3: o.putpixel((x0 + 5, goz + U), (*R["L"], 255))
    return o
def cevir(o):
    q = Image.new("RGBA", (W, H)); q.paste(o.transpose(Image.FLIP_LEFT_RIGHT), (1, 0)); return q
def yap(v):
    s = Image.new("RGBA", (W * 6, H * 4))
    for c in range(3):
        s.paste(on(al(fly, 0, c), v, 20, 21 + c, temiz=False), (c * W, 0))
        l = yan(al(fly, 1, c), v, 25 - c)
        s.paste(l, (c * W, H)); s.paste(cevir(l), (c * W, 2 * H))
        s.paste(on(al(fly, 3, c), v, 19, 17 - c, True), (c * W, 3 * H))
        for r, (ic, k, a) in enumerate(((19, 12, False), (19, 12, False), (19, 12, False), (20, 13, True))):
            s.paste(on(al(sit, (0, 2, 0, 1)[r], 0), v, ic, k, a, kirp=c == 1 and not a), ((c + 3) * W, r * H))
    s.save(f"{OUT}/baykus_{v}.png"); return s
if __name__ == "__main__":
    ss = [yap(v) for v in range(4)]; k = 7
    z = Image.new("RGBA", (W * 4 * k, H * 4 * k), (45, 105, 78, 255))
    for v, s in enumerate(ss):
        for x, (c, r) in enumerate(((3, 0), (1, 0), (1, 1), (4, 3))):
            z.alpha_composite(s.crop((c * W, r * H, c * W + W, r * H + H)).resize((W * k, H * k), 0), (x * W * k, v * H * k))
    z.save(ON)
