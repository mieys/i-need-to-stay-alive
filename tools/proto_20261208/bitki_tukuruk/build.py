import base64, io, json, os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
HERE = os.path.dirname(os.path.abspath(__file__))
P2 = "visuals/Yaratıklar/Tüm Yaratıklar/Bitki Yaratığı 2/PNG/Plant2/With_shadow/Plant2_%s_with_shadow.png"
SRC = {
    "atk": P2 % "Attack",
    "walk": P2 % "Walk",
    "idle": P2 % "Idle",
    "owalk": "assets/characters/oakley/sheets/walk.png",
    "oidle": "assets/characters/oakley/sheets/idle.png",
    "ohurt": "assets/characters/oakley/sheets/hurt.png",
    "pois": "assets/fx/poison/poison_status_sheet.png",
}
BG = "tools/bataklik_ada/out/tur/bataklik_ada_zemin.png"
BG_BOX = (1010, 340, 1810, 790)
FONTS = {"fnum": "assets/fonts/PixeloidSans-Bold.ttf", "ftxt": "assets/fonts/m5x7.ttf"}


def png_uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


out = {k: png_uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
bg = Image.open(os.path.join(ROOT, BG)).convert("RGB").crop(BG_BOX)
out["bg"] = png_uri(bg.resize((bg.width // 2, bg.height // 2), Image.NEAREST))
for k, p in FONTS.items():
    out[k] = "data:font/ttf;base64," + base64.b64encode(open(os.path.join(ROOT, p), "rb").read()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read().replace("__ASSETS__", json.dumps(out))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(html)
print(len(html))
