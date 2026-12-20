"""Oakley E (Sarmasiklar) gorselleri: yere sabitleme sargisi, yaprak atlasi, ellerin dibindeki obek + yaratik ayak tablosu.

Cizim kurallari onaylanan prototipten: tools/proto_20261218/oakley_sarmasik/template.html (madde 1339).
Calistir: python tools/gen_oakley_sarmasik_fx.py   (sonra Godot --headless --import)
"""
import glob
import math
import os
import re
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets/fx/oakley/sarmasik")


def rgb(h, a=255):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), a)


P = {k: rgb(v) for k, v in dict(barkD="#33301c", bark="#5d5730", barkL="#80793f", young="#6c9440", youngD="#37592a",
     leafD="#1e4a2b", leaf="#2f6d38", leafL="#4b8c42", bagD="#1d3a22", bag="#3c6a35", bagM="#568a41", bagL="#7aa950",
     soilD="#4a3524", soil="#6b4d33").items()}
P["sh"] = (22, 44, 26, 77)
LEAF = {
    "r": [[".LL..", "LLLM.", ".LMMD", "MMMD.", ".DD.."], [".L.", "LMD", ".D."], ["LM"]],
    "u": [["..L..", ".LLM.", "LLLMD", "LMMMD", ".M.D."], [".L.", "LMD", ".D."], ["L", "M"]],
    "d": [[".L.L.", "LLMMD", "LMMMD", ".MMD.", "..D.."], [".L.", "LMD", ".D."], ["L", "M"]]}
LEAF["l"] = [[r[::-1] for r in s] for s in LEAF["r"]]
LEAF["l"][0] = ["..LL.", ".LLLM", "LLMM.", ".LMMD", "..DD."]
LC = {"L": P["leafL"], "M": P["leaf"], "D": P["leafD"]}


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y) + h):
            for xx in range(int(x), int(x) + w):
                if 0 <= xx < self.w and 0 <= yy < self.h:
                    if c[3] == 255:
                        self.px[xx, yy] = c
                        continue
                    b = self.px[xx, yy]
                    sa, da = c[3] / 255.0, b[3] / 255.0
                    oa = sa + da * (1 - sa)
                    self.px[xx, yy] = tuple(int(round((c[i] * sa + b[i] * da * (1 - sa)) / oa)) for i in range(3)) + (int(round(oa * 255)),)


def leaf(g, x, y, d, st):
    if st <= 0:
        return
    s = LEAF[d][3 - st]
    h, w = len(s), len(s[0])
    ox, oy = x, y
    if d == "r":
        oy -= h >> 1
    elif d == "l":
        ox -= w - 1
        oy -= h >> 1
    elif d == "u":
        ox -= w >> 1
        oy -= h - 1
    else:
        ox -= w >> 1
    for r in range(h):
        for c in range(w):
            if s[r][c] != ".":
                g.rect(ox + c, oy + r + 1, 1, 1, P["sh"])
    for r in range(h):
        for c in range(w):
            if s[r][c] != ".":
                g.rect(ox + c, oy + r, 1, 1, LC[s[r][c]])


def dir_of(dx, dy):
    return ("r" if dx > 0 else "l") if abs(dx) > abs(dy) * 0.9 else ("d" if dy > 0 else "u")


def imul(a, b):
    v = (a * b) & 0xFFFFFFFF
    return v


def rng(s):
    st = [s & 0xFFFFFFFF]

    def f():
        v = st[0]
        st[0] = (imul(v ^ (v >> 15), 2246822519) + 0x9E3779B9) & 0xFFFFFFFF
        return st[0] / 4294967296.0
    return f


def jround(v):
    return math.floor(v + 0.5)


class Px:
    __slots__ = ("x", "y", "v", "hi", "n")

    def __init__(self, x, y, v):
        self.x, self.y, self.v, self.n = x, y, v, 0
        self.hi = ((x * 7 + y * 13) % 11) < 4


def push_px(arr, x, y):
    if arr and arr[-1].x == x and arr[-1].y == y:
        return None
    if len(arr) > 1:
        a, b = arr[-2], arr[-1]
        if abs(a.x - x) == 1 and abs(a.y - y) == 1 and (b.x == a.x or b.y == a.y):
            arr.pop()
    v = abs(y - arr[-1].y) > abs(x - arr[-1].x) if arr else False
    p = Px(x, y, v)
    arr.append(p)
    return p


def stem(g, px, tip, tail, bag=0):
    n = len(px)
    for p in px:
        g.rect(p.x, p.y + (1 if p.v else 2), 3 if p.v else 1, 1, P["sh"])
    for i, p in enumerate(px):
        thin = n - i <= tip or i < tail
        yg = n - i <= tip + 10
        if bag:
            if not thin:
                g.rect(p.x + (bag if p.v else 0), p.y + (0 if p.v else bag), 1, 1, P["bagD"])
                if not p.v:
                    g.rect(p.x, p.y - 1, 1, 1, P["bagD"])
                else:
                    g.rect(p.x - 1, p.y, 1, 1, P["bagD"])
            continue
        if not thin:
            c = P["youngD"] if yg else P["barkD"]
            g.rect(p.x + 1, p.y, 1, 1, c) if p.v else g.rect(p.x, p.y + 1, 1, 1, c)
        g.rect(p.x, p.y, 1, 1, P["young"] if yg else (P["barkL"] if p.hi else P["bark"]))
    if bag:
        for p in px:
            g.rect(p.x, p.y, 1, 1, P["bagL"] if p.hi else P["bagM"])


def line(x0, y0, x1, y1, sag):
    n = max(2, math.ceil(math.hypot(x1 - x0, y1 - y0) * 1.6))
    return [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n + math.sin(i / n * math.pi) * sag) for i in range(n + 1)]


WRAP = {
    "s": dict(rx=8, ry=2.4, h=12, anc=[(-15, 1), (14, 2)], seed=5, b=0, t=(1.55, .5)),
    "m": dict(rx=11, ry=3, h=16, anc=[(-20, 1), (20, 2), (12, 6)], seed=9, b=0, t=(1.55, .5)),
    "l": dict(rx=19, ry=4, h=25, anc=[(-32, 1), (31, 3), (20, 8)], seed=14, b=1, t=(1.55, 1.47))}
WF = 9


def build_wrap(k):
    w = WRAP[k]
    cw, ch = w["rx"] * 2 + 40, w["h"] + 34
    ox, oy = cw >> 1, w["h"] + 16
    back, front = Canvas(cw * (WF + 1), ch), Canvas(cw * (WF + 1), ch)
    for f in range(WF + 1):
        gb, gf = Canvas(cw, ch), Canvas(cw, ch)
        prog = f / WF
        R = rng(w["seed"] * 97)
        strands = [(math.pi * 1.04, -1, w["t"][0], 1, -w["h"] * .72), (-0.12, 1, w["t"][1], -2, -w["h"])]
        for si, (a0, d, t1, y0, y1) in enumerate(strands):
            n = jround(w["rx"] * 9)
            end = math.floor(n * min(1, prog * 1.25))
            segs, cur, fr, ln = [], None, None, 0
            for i in range(end + 1):
                t = i / n
                a = a0 + d * t * math.pi * 2 * t1
                x = jround(ox + math.cos(a) * (w["rx"] - t * w["rx"] * .12))
                y = jround(oy + math.sin(a) * w["ry"] + y0 + (y1 - y0) * t)
                is_f = math.sin(a) > -0.12
                if is_f != fr:
                    cur = []
                    segs.append((is_f, cur))
                    fr = is_f
                p = push_px(cur, x, y)
                if p:
                    ln += 1
                    p.n = ln
            for qi, (is_f, px) in enumerate(segs):
                stem(gf if is_f else gb, px, 4 if qi == len(segs) - 1 else 0, 0, w["b"])
            step = 8 if k == "l" else 10
            side = 1 if si else -1
            for is_f, px in segs:
                for p in px:
                    if p.n > 3 and p.n % step == 2:
                        side = -side
                        age = ln - p.n + (20 if prog >= 1 else 0)
                        dr = ("d" if R() < .5 else "r") if side > 0 else ("u" if R() < .45 else "l")
                        st = (2 if R() < (.25 if k == "l" else .55) else 3) if age > 10 else (2 if age > 5 else (1 if age > 1 else 0))
                        leaf(gf if is_f else gb, p.x, p.y + (2 if side > 0 else -1), dr, st)
        for i, q in enumerate(w["anc"]):
            t = max(0, min(1, (prog - .28 - i * .07) / .4))
            if t <= 0:
                continue
            sx = ox + math.copysign(1, q[0]) * (w["rx"] - (w["rx"] * .35 if i > 1 else 1))
            sy = oy - w["h"] * (.3 if i > 1 else .5)
            ex, ey = ox + q[0], oy + q[1]
            px = []
            for X, Y in line(ex, ey, ex + (sx - ex) * t, ey + (sy - ey) * t, -1.5):
                push_px(px, jround(X), jround(Y))
            gf.rect(ex - 2, ey + 2, 5, 1, P["sh"])
            gf.rect(ex - 2, ey + 1, 5, 1, P["soilD"])
            gf.rect(ex - 1, ey, 3, 1, P["soil"])
            stem(gf, px, 3 if t < 1 else 0, 0, w["b"])
            if t > .8:
                m = px[math.floor(len(px) * .3)]
                leaf(gf, m.x, m.y - 1, "l" if q[0] < 0 else "r", (2 if i % 2 else 3) if prog >= 1 else 2)
        back.im.paste(gb.im, (f * cw, 0))
        front.im.paste(gf.im, (f * cw, 0))
    back.im.save(f"{OUT}/sargi_{k}_arka.png")
    front.im.save(f"{OUT}/sargi_{k}_on.png")
    print(f'	"{k}": arka/on {cw}x{ch}, ayak noktasi ({ox}, {oy})')


def build_tuft():
    fr, cw, ch = 8, 36, 24
    sheet = Image.new("RGBA", (cw * fr, ch * 2))
    arms = [(-11, 1, -2), (10, 2, -2), (-6, 5, 1), (6, 6, 1), (0, 7, 0), (-9, -4, -1), (9, -4, -1)]
    for row in range(2):
        for f in range(fr):
            g = Canvas(cw, ch)
            t = (f + 1) / fr
            for i, a in enumerate(arms):
                if row == 1 and a[1] > 4:
                    continue
                q = max(0, min(1, t * 1.5 - i * .07))
                if q <= 0:
                    continue
                px = []
                for X, Y in line(18, 11, 18 + a[0] * q, 11 + a[1] * q, a[2]):
                    push_px(px, jround(X), jround(Y))
                stem(g, px, 3 if q < 1 else 2, 0)
                if q > .35:
                    leaf(g, px[-1].x, px[-1].y, dir_of(a[0], a[1] * 1.6), 3 - (i % 2) if q > .85 else 1)
                if q > .8 and i < 2:
                    m = px[len(px) >> 1]
                    leaf(g, m.x, m.y - 1, "u", 2)
            sheet.paste(g.im, (f * cw, row * ch))
    sheet.save(f"{OUT}/obek.png")


def build_leaves():
    """Hucre 8x8, capa (3, 3); sutun r l u d, satir kucukten buyuge (asama 1..3)."""
    sheet = Image.new("RGBA", (64, 48))
    for c, d in enumerate("rlud"):
        for st in (1, 2, 3):
            g = Canvas(16, 16)
            leaf(g, 8, 8, d, st)
            sheet.paste(g.im, (c * 16, (st - 1) * 16))
    sheet.save(f"{OUT}/yaprak.png")


def build_feet():
    """Her yaratigin opak (golge haric) ayak satiri: yuruyus karesinin orta noktasina gore sprite pikseli."""
    rows = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "scenes/creatures/enemy_*.tscn"))):
        t = open(path, encoding="utf-8").read()
        m = re.search(r'walk_texture = ExtResource\("([^"]+)"\)', t)
        if not m:
            continue
        tex = re.search(r'\[ext_resource type="Texture2D"[^\]]*path="res://([^"]+)"[^\]]*id="%s"' % re.escape(m.group(1)), t)
        hf, vf = re.search(r"hframes = (\d+)", t), re.search(r"vframes = (\d+)", t)
        if not (tex and hf and vf):
            continue
        im = Image.open(os.path.join(ROOT, tex.group(1))).convert("RGBA")
        fw, fh = im.width // int(hf.group(1)), im.height // int(vf.group(1))
        al = im.getchannel("A").point(lambda v: 255 if v >= 250 else 0)
        bots = []
        for r in range(int(vf.group(1))):
            for c in range(int(hf.group(1))):
                bb = al.crop((c * fw, r * fh, (c + 1) * fw, (r + 1) * fh)).getbbox()
                if bb:
                    bots.append(bb[3] - fh / 2)
        bots.sort()
        rows[os.path.basename(path)[6:-5]] = bots[len(bots) // 2] if bots else 0.0
    with open(os.path.join(ROOT, "scripts/enemy_root_feet_table.gd"), "w", encoding="utf-8", newline="\n") as f:
        f.write("extends RefCounted\n\n\nconst FEET := {\n")
        for k, v in rows.items():
            f.write(f'\t"{k}": {v:.1f},\n')
        f.write("}\n")
    print(len(rows), "yaratik ayak satiri", {k: rows[k] for k in ("goblin1", "gnoll1", "golem1", "slime1") if k in rows})


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for key in "sml":
        build_wrap(key)
    build_tuft()
    build_leaves()
    build_feet()
