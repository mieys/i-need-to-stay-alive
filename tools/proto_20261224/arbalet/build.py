import base64, io, json, math, os, re
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
V = "visuals/Yaratıklar/Tüm Yaratıklar/"


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def civata():
    """Oyundaki okun paletiyle kalin civata: demir kusakli govde + boynuzlu kocbasi."""
    W, H, C = 56, 25, 12
    im = Image.new("RGBA", (W, H))
    p = im.load()
    KON, KOY, ORT, ACK, PAR = (43, 26, 18), (92, 58, 36), (128, 84, 52), (154, 107, 67), (190, 142, 92)
    D0, D1, D2, D3, D4 = (28, 28, 34), (56, 56, 66), (92, 92, 102), (134, 134, 144), (190, 194, 204)
    B1, B2, B3 = (128, 112, 90), (190, 176, 148), (228, 218, 196)
    KIR, KIRK = (166, 52, 44), (110, 28, 28)

    def k(x, y, c):
        if 0 <= x < W and 0 <= y < H:
            p[x, y] = c + (255,)
    for x in range(1, 15):
        ust = 9 if x < 8 else 9 - (x - 8) * 0.9
        for d in range(4, int(round(ust)) + 1):
            c = B3 if d > 6 else B2
            if x in (9, 10):
                c = KIR
            if x < 2 or d == int(round(ust)):
                c = KON
            k(x, C - d, c)
            k(x, C + d, KON if c == KON else (KIRK if c == KIR else (B2 if c == B3 else B1)))
    for x in range(0, 42):
        for d, c in zip(range(-4, 5), (KON, PAR, ACK, ACK, ORT, ORT, KOY, KOY, KON)):
            k(x, C + d, KON if x == 0 else c)
    for bx in (18, 31):
        for x in range(bx, bx + 4):
            for d, c in zip(range(-5, 6), (D0, D4, D3, D3, D2, D2, D2, D1, D1, D1, D0)):
                k(x, C + d, D0 if x in (bx - 1, bx + 4) else c)
    for x in range(38, 56):
        r = 7 if x < 49 else int(round(7 - ((x - 48) / 7.0) ** 2 * 4.0))
        for d in range(-r, r + 1):
            c = D4 if d < -r + 2 else D3 if d < -1 else D2 if d < 3 else D1
            if abs(d) == r or x in (38, 55):
                c = D0
            elif x >= 52 and d < 1:
                c = D4
            k(x, C + d, c)
    for s in (-1, 1):
        for x in range(30, 52):
            for y in range(H):
                dx, dy = x - 42.0, (y - C) * s - 7.0
                a, q = math.atan2(dy, dx), math.hypot(dx, dy * 1.25)
                if dy < -0.5:
                    continue
                t = (math.pi - a) / math.pi
                kal = 1.2 + 2.0 * t
                if abs(q - 5.6) <= kal:
                    k(x, y, KON if abs(q - 5.6) > kal - 1.0 else (B3 if s < 0 else B2) if q > 5.2 else B1)
    return im


def dalga(n):
    """Kocbasinin onunde yarilan hava: iki yana acilan dolu hilal, uclari incelir, 3 duz saydamlik basamagi."""
    W, H = 84, 76
    im = Image.new("RGBA", (W, H))
    p = im.load()
    for y in range(H):
        for x in range(W):
            d = abs(y - H / 2 + 0.5)
            t = d / (H / 2.0 - 2)
            if t >= 0.72:
                continue
            on = W - 4 - (d * d) / (17.0 + n * 2.5) - n
            egim = 2 * d / (17.0 + n * 2.5)
            kal = (1 - t / 0.72) ** 0.6 * (6.5 - n * 0.7) * math.sqrt(1 + egim * egim)
            if kal < 2.2:
                continue
            u = on - x
            if 0 <= u <= kal:
                a = 200 if u < kal * 0.35 else 125 if u < kal * 0.7 else 65
                p[x, y] = (244, 238, 214, a)
    return im


ninja = open(os.path.join(HERE, "..", "ninja_civi", "sayfa", "index.html"), encoding="utf-8").read()
A = json.loads(re.search(r"const A=(\{.*?\});", ninja).group(1))
out = {k: A[k] for k in ("idle", "run", "zemin", "goblin", "goblin_d", "gnoll", "gnoll_d", "golem", "golem_d")}
for ad in ("goblin", "gnoll", "golem"):
    im = Image.open(io.BytesIO(base64.b64decode(A[ad + "_d"].split(",")[1]))).convert("RGBA")
    im.putdata([v if v[3] == 255 else (0, 0, 0, 0) for v in im.getdata()])
    out[ad + "_u"] = uri(im)
for k, y in (("ok", "assets/weapons/mermi/ok_govde.png"), ("arbalet", "assets/weapons/yeni/arbalet.png")):
    out[k] = uri(Image.open(os.path.join(ROOT, y)).convert("RGBA"))
koc = civata()
out["koc"] = uri(koc)
for i in range(3):
    out["dalga%d" % i] = uri(dalga(i))
b = Image.new("RGBA", (1180, 640), (120, 160, 80, 255))
b.alpha_composite(koc.resize((560, 250), 0), (10, 10))
for i in range(3):
    b.alpha_composite(dalga(i).resize((336, 304), 0), (10 + i * 360, 300))
b.save(os.path.join(HERE, "parcalar.png"))
font = base64.b64encode(open(os.path.join(ROOT, "assets/fonts/m5x7.ttf"), "rb").read()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
html = html.replace("__ASSETS__", json.dumps(out)).replace("__FONT__", font)
open(os.path.join(HERE, "sayfa", "index.html"), "w", encoding="utf-8").write(html)
print(len(html))
