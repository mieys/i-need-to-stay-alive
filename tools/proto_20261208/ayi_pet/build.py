import base64, io, json, os
from PIL import Image
import kareler

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
G1 = "visuals/Yaratıklar/Tüm Yaratıklar/Goblin 1/PNG/Goblin1/With_shadow/%s0_with_shadow.png"
SRC = {
    "gwalk": G1 % "Walk", "ghurt": G1 % "Hurt", "gdeath": G1 % "Death", "gatk": G1 % "Attack",
    "owalk": "assets/characters/oakley/sheets/walk.png", "oidle": "assets/characters/oakley/sheets/idle.png",
    "claw": "assets/fx/claw/claw_sheet.png", "taunt": "assets/fx/sovalye/taunt_status_sheet.png",
    "ring": "assets/fx/sovalye/q_taunt_back_sheet.png", "bush": "assets/decor/bush_Bush11.png",
}
FONTS = {"fnum": "assets/fonts/PixeloidSans-Bold.ttf"}


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


out = {k: uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
bg = Image.open(os.path.join(ROOT, "tools/bataklik_ada/out/tur/bataklik_ada_cali.png")).convert("RGB").crop((740, 300, 1540, 750))
bg = bg.resize((400, 225), Image.NEAREST)
bg.paste(bg.crop((58, 82, 86, 125)), (96, 82))
bg.paste(bg.crop((119, 125, 133, 139)), (101, 125))
bg.paste(bg.crop((119, 125, 124, 139)), (115, 125))
out["bg"] = uri(bg)
for k, p in FONTS.items():
    out[k] = "data:font/ttf;base64," + base64.b64encode(open(os.path.join(ROOT, p), "rb").read()).decode()
idx = None
for v in range(5):
    im, idx = kareler.atlas(v)
    out["ayi%d" % v] = uri(im)
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read()
html = html.replace("__ASSETS__", json.dumps(out)).replace("__IDX__", json.dumps(idx))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(html)
print(len(html))
