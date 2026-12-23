import base64, io, json, os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FL = Image.open(os.path.join(ROOT, "harita/köy insalar/Tiled_files/Flowers.png")).convert("RGBA")
PETAL = ["0f6e34", "23a548", "56dc64", "93f58e", "ccffc0", "f8fff0"]
LEAF = ["0c5232", "1a8042", "36ad54", "70d873"]
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
SETS = {
    "lotus": dict(src=[(73, 9, 13, 13), (40, 7, 16, 19), (7, 6, 19, 20)], petal="301966 4c3387 4f398f 4f43a8 4e4fb2 4d59ba 4b6cc4 498acd 45aed8", leaf="163f36 277345 368c47 46a144"),
    "alev": dict(src=[(35, 113, 11, 15), (66, 103, 13, 19), (48, 103, 16, 20)], petal="302438 553456 6a3d63 7e476f a1567f c35d85", leaf=""),
    "yildiz": dict(src=[(74, 41, 14, 20), (39, 32, 20, 32), (3, 32, 26, 32)], petal="521934 711f35 98293c b82b36 be2a30 d03b24 d16023 ddad67 ecd27a", leaf="2a4920 524d27 718e37 88a03c a1af42"),
    "fener": dict(src=["Plant3_4", "Plant3_3", "Plant3_2"], petal="90403c c36c49 f8b676 faecb3", leaf="161b21 1b232d 28150e 222f3a 2c454c 426b69 3c6e55 5aa18b"),
}


def ramp(cols, r):
    n = len(cols)
    return {c: hx(r[round(i * (len(r) - 1) / max(1, n - 1))]) for i, c in enumerate(cols)}


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


out, meta = {}, {}
for k, s in SETS.items():
    pr, lr = ramp(s["petal"].split(), PETAL), ramp(s["leaf"].split(), LEAF)
    meta[k] = []
    for n, src in enumerate(s["src"]):
        if isinstance(src, str):
            im = Image.open(os.path.join(HERE, "kaynak", src + ".png")).convert("RGBA")
        else:
            x, y, w, h = src
            im = FL.crop((x, y, x + w, y + h))
        w, h = im.size
        px = im.load()
        o = Image.new("RGBA", (w, h))
        orb = Image.new("RGBA", (w, h))
        q, qo = o.load(), orb.load()
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                c = "%02x%02x%02x" % (r, g, b)
                if a < 255:
                    continue
                if c in pr:
                    (qo if k == "fener" else q)[x, y] = pr[c] + (235,)
                elif c in lr:
                    q[x, y] = lr[c] + (205,)
        box = Image.composite(o, orb, o.split()[3]).getbbox() if k == "fener" else o.getbbox()
        if k == "fener":
            b1, b2 = o.getbbox(), orb.getbbox()
            box = (min(b1[0], b2[0]), min(b1[1], b2[1]), max(b1[2], b2[2]), max(b1[3], b2[3]))
        o, orb = o.crop(box), orb.crop(box)
        w, h = o.size
        q, qo = o.load(), orb.load()
        for y in range(h):
            f = min(1.0, (h - y + 1) / (h * .42))
            for x in range(w):
                r, g, b, a = q[x, y]
                if a:
                    q[x, y] = (r, g, b, round(a * (.25 + .75 * f)))
        base = [x for y in range(max(0, h - 3), h) for x in range(w) if q[x, y][3]]
        m = {"w": w, "h": h, "ax": round(sum(base) / len(base)), "orbs": [], "heads": []}
        if k == "fener":
            seen = set()
            for y in range(h):
                for x in range(w):
                    if qo[x, y][3] and (x, y) not in seen:
                        st, bb = [(x, y)], [x, y, x, y]
                        seen.add((x, y))
                        while st:
                            i, j = st.pop()
                            bb = [min(bb[0], i), min(bb[1], j), max(bb[2], i), max(bb[3], j)]
                            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                                t = (i + di, j + dj)
                                if 0 <= t[0] < w and 0 <= t[1] < h and t not in seen and qo[t][3]:
                                    seen.add(t)
                                    st.append(t)
                        if bb[2] - bb[0] > 2:
                            m["orbs"].append([bb[0], bb[1], bb[2] - bb[0] + 1, bb[3] - bb[1] + 1])
            out[f"{k}{n}o"] = uri(orb)
        if k == "yildiz":
            pts = [(x, y) for y in range(h) for x in range(w) if q[x, y][:3] == hx(PETAL[-1])]
            for p in pts:
                for g in m["heads"]:
                    if abs(g[0] / g[2] - p[0]) + abs(g[1] / g[2] - p[1]) < 5:
                        g[0] += p[0]; g[1] += p[1]; g[2] += 1
                        break
                else:
                    m["heads"].append([p[0], p[1], 1])
            m["heads"] = [[round(a / c), round(b / c)] for a, b, c in m["heads"]]
        if k == "alev":
            m["heads"] = [[x, min(y for y in range(h) if q[x, y][3])] for x in range(1, w - 1) if any(q[x, y][3] for y in range(h))]
        out[f"{k}{n}"] = uri(o)
        meta[k].append(m)
for k in ("idle", "walk"):
    out[k] = uri(Image.open(os.path.join(ROOT, f"assets/characters/oakley/sheets/{k}.png")).convert("RGBA"))
out["simdiki"] = uri(Image.open(os.path.join(ROOT, "assets/generated/fx_oakley_flower_stages.png")).convert("RGBA"))
out["bg"] = uri(Image.open(os.path.join(ROOT, "tools/proto_20261218/oakley_sarmasik/zemin.png")).convert("RGB"))
t = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
t = t.replace("__ASSETS__", json.dumps(out)).replace("__META__", json.dumps(meta))
for ad, sade, baslik in (("index", "false", "Oakley ruh çiçeği: 4 prototip"), ("d_sade", "true", "Yıldız Çiçeği: sade bırakma efekti")):
    open(os.path.join(HERE, ad + ".html"), "w", encoding="utf-8").write(t.replace("__SADE__", sade).replace("__BASLIK__", baslik))
print(len(t))
