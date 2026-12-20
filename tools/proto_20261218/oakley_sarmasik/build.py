import base64, io, json, os, sys
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
HERE = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(os.environ.get("TEMP", ""), "oakley_sarmasik")
V = "visuals/Yaratıklar/Tüm Yaratıklar/"
SRC = {
    "pickup": "assets/characters/oakley/sheets/pickup.png",
    "idle": "assets/characters/oakley/sheets/idle.png",
    "goblin": V + "Goblin 1/PNG/Goblin1/With_shadow/Walk0_with_shadow.png",
    "goblin_d": V + "Goblin 1/PNG/Goblin1/With_shadow/Death0_with_shadow.png",
    "gnoll": V + "Gnoll 1/PNG/Gnoll1/With_shadow/Gnoll1_Walk_with_shadow.png",
    "gnoll_d": V + "Gnoll 1/PNG/Gnoll1/With_shadow/Gnoll_Death_with_shadow.png",
    "golem": V + "Golem 1/PNG/Golem1/With_shadow/Golem1_Walk_with_shadow.png",
    "golem_d": V + "Golem 1/PNG/Golem1/With_shadow/Golem1_Death_with_shadow.png",
    "o_seg": "assets/fx/oakley/vine_seg_sheet.png",
    "o_head": "assets/fx/oakley/vine_head_sheet.png",
    "o_emerge": "assets/fx/oakley/vine_emerge_sheet.png",
}
for k in "sml":
    for l in ("back", "front"):
        SRC[f"o_{k}_{l}"] = f"assets/fx/oakley/entangle_{k}_{l}_sheet.png"
BG = os.path.join(HERE, "zemin.png")
if not os.path.exists(BG):
    im = Image.open(os.path.join(CAP, "zemin0.png")).convert("RGB")
    s = im.width / 960.0
    o = Image.new("RGB", (640, 360))
    for y in range(360):
        for x in range(640):
            o.putpixel((x, y), im.getpixel((int((x + 160 + 0.5) * s), int((y + 120 + 0.5) * s))))
    o.save(BG)
out = {}
for k, p in SRC.items():
    b = io.BytesIO(); Image.open(os.path.join(ROOT, p)).convert("RGBA").save(b, "PNG", optimize=True)
    out[k] = "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()
b = io.BytesIO(); Image.open(BG).save(b, "PNG", optimize=True)
out["bg"] = "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read().replace("__ASSETS__", json.dumps(out))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8").write(html)
print(len(html))
