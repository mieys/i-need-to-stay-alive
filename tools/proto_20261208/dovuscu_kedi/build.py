import base64, io, json, os, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
HERE = os.path.dirname(os.path.abspath(__file__))
KEDI = os.path.join(os.path.expanduser("~"), "Desktop", "dövüşçü kedi")
G1 = "visuals/Yaratıklar/Tüm Yaratıklar/Goblin 1/PNG/Goblin1/With_shadow/%s0_with_shadow.png"
SRC = {
    "gwalk": G1 % "Walk",
    "gidle": G1 % "Idle",
    "ghurt": G1 % "Hurt",
    "gdeath": G1 % "Death",
    "gatk": G1 % "Attack",
    "owalk": "assets/characters/oakley/sheets/walk.png",
    "oidle": "assets/characters/oakley/sheets/idle.png",
}
BG = "tools/bataklik_ada/out/tur/bataklik_ada_zemin.png"
BG_BOX = (1010, 340, 1810, 790)
FONTS = {"fnum": "assets/fonts/PixeloidSans-Bold.ttf", "ftxt": "assets/fonts/m5x7.ttf"}
GIFS = ["idle", "walk", "jump", "die"] + ["a%d" % i for i in range(1, 10)]


def png_uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def cell_sig(im):
    w, h = im.size
    px = im.load()
    return [px[x, y][:3] if px[x, y][3] > 0 else None for y in range(h) for x in range(w)]


sheet = Image.open(os.path.join(KEDI, "cat_fighter_sprite1.png")).convert("RGBA")
cells = [cell_sig(sheet.crop((c * 50, r * 50, c * 50 + 50, r * 50 + 50))) for r in range(6) for c in range(10)]

anims = {}
worst = 0
for name in GIFS:
    g = Image.open(os.path.join(KEDI, "cat_%s.gif" % name))
    seq = []
    for i in range(g.n_frames):
        g.seek(i)
        fr = g.convert("RGBA")
        bgc = fr.getpixel((0, 0))[:3]
        sig = [p[:3] if p[:3] != bgc else None for p in fr.getdata()]
        best, bi = 1 << 30, -1
        for ci, cs in enumerate(cells):
            d = sum(1 for a, b in zip(sig, cs) if (a is None) != (b is None) or (a is not None and a != b))
            if d < best:
                best, bi = d, ci
        worst = max(worst, best)
        seq.append([bi, int(g.info.get("duration", 80))])
    anims[name] = seq
print("worst frame mismatch px:", worst, file=sys.stderr)
for k, v in anims.items():
    print(k, [f[0] for f in v], file=sys.stderr)

out = {k: png_uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
out["cat1"] = png_uri(sheet)
out["cat2"] = png_uri(Image.open(os.path.join(KEDI, "cat_fighter_sprite2.png")).convert("RGBA"))
bg = Image.open(os.path.join(ROOT, BG)).convert("RGB").crop(BG_BOX)
out["bg"] = png_uri(bg.resize((bg.width // 2, bg.height // 2), Image.NEAREST))
for k, p in FONTS.items():
    out[k] = "data:font/ttf;base64," + base64.b64encode(open(os.path.join(ROOT, p), "rb").read()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
html = html.replace("__ASSETS__", json.dumps(out)).replace("__ANIMS__", json.dumps(anims))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(html)
print(len(html))
