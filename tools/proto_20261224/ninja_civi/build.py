import base64, io, json, os, random
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
V = "visuals/Yaratıklar/Tüm Yaratıklar/"
IKON = os.path.join(ROOT, "..", "Genel iconlar", "ıvır zıvır", "PNG", "Transperent", "Icon17.png")
SRC = {
    "idle": "assets/characters/oakley/sheets/idle.png",
    "run": "assets/characters/oakley/sheets/walk.png",
    "goblin": V + "Goblin 1/PNG/Goblin1/With_shadow/Walk0_with_shadow.png",
    "goblin_d": V + "Goblin 1/PNG/Goblin1/With_shadow/Death0_with_shadow.png",
    "gnoll": V + "Gnoll 1/PNG/Gnoll1/With_shadow/Gnoll1_Walk_with_shadow.png",
    "gnoll_d": V + "Gnoll 1/PNG/Gnoll1/With_shadow/Gnoll_Death_with_shadow.png",
    "golem": V + "Golem 1/PNG/Golem1/With_shadow/Golem1_Walk_with_shadow.png",
    "golem_d": V + "Golem 1/PNG/Golem1/With_shadow/Golem1_Death_with_shadow.png",
}


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def parcalar(p, w, h, dolu):
    seen, out = set(), []
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not dolu(p[x, y]):
                continue
            st, q = [(x, y)], []
            seen.add((x, y))
            while st:
                a, b = st.pop()
                q.append((a, b))
                for i in (-1, 0, 1):
                    for j in (-1, 0, 1):
                        n = (a + i, b + j)
                        if 0 <= n[0] < w and 0 <= n[1] < h and n not in seen and dolu(p[n]):
                            seen.add(n)
                            st.append(n)
            out.append(q)
    return out


def zemin():
    """Gercek harita cekimindeki duz cimen + kucuk otlardan dikissiz doseme."""
    g = Image.open(os.path.join(HERE, "out", "genis.png")).convert("RGB")
    c = g.crop((1340, 556, 1434, 640))
    p = c.load()
    renk = sorted(c.getcolors(9999), reverse=True)
    ana = renk[0][1]
    otlar = []
    for q in parcalar(p, c.width, c.height, lambda v: v != ana):
        xs, ys = [a for a, _ in q], [b for _, b in q]
        if 4 < len(q) < 60 and min(xs) > 0 and min(ys) > 0 and max(xs) < c.width - 1 and max(ys) < c.height - 1:
            otlar.append([(a - min(xs), b - min(ys), p[a, b]) for a, b in q])
    N = 480
    o = Image.new("RGB", (N, N), ana)
    r = random.Random(7)
    koyu = tuple(int(v * 0.965) for v in ana)
    toplar = [(r.randrange(N), r.randrange(N), r.randrange(34, 66)) for _ in range(9)]
    op = o.load()
    for y in range(N):
        for x in range(N):
            s = 0.0
            for bx, by, br in toplar:
                dx, dy = abs(x - bx), abs(y - by)
                dx, dy = min(dx, N - dx), min(dy, N - dy) * 1.4
                s += br * br / (dx * dx + dy * dy + 1)
            if s > 1.5:
                op[x, y] = koyu
    for _ in range(300):
        q = r.choice(otlar)
        x, y = r.randrange(N), r.randrange(N)
        for a, b, v in q:
            op[(x + a) % N, (y + b) % N] = v
    print("ot cesidi", len(otlar), "ana", ana)
    return o


ikon = Image.open(IKON).convert("RGBA")
civi = []
for q in sorted(parcalar(ikon.load(), 32, 32, lambda v: v[3] > 0), key=len):
    xs, ys = [a for a, _ in q], [b for _, b in q]
    im = Image.new("RGBA", (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1))
    for a, b in q:
        im.putpixel((a - min(xs), b - min(ys)), ikon.getpixel((a, b)))
    civi.append(im)
out = {k: uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
out["ikon"] = uri(ikon)
for i, im in enumerate(civi):
    out["civi%d" % i] = uri(im)
out["zemin"] = uri(zemin())
font = base64.b64encode(open(os.path.join(ROOT, "assets/fonts/m5x7.ttf"), "rb").read()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
html = html.replace("__ASSETS__", json.dumps(out)).replace("__FONT__", font)
os.makedirs(os.path.join(HERE, "sayfa"), exist_ok=True)
open(os.path.join(HERE, "sayfa", "index.html"), "w", encoding="utf-8").write(html)
print(len(html))
