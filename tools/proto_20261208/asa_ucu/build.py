import base64, io, json, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
SRC = {
    "fire": "assets/weapons/yeni/fire_staff.png",
    "ice": "assets/weapons/yeni/buz_asasi.png",
    "ember": "assets/fx/staff_tip/ember_sheet.png",
    "frost": "assets/fx/staff_tip/frost_sheet.png",
    "owalk": "assets/characters/oakley/sheets/walk.png",
    "oidle": "assets/characters/oakley/sheets/idle.png",
}
BG = "tools/dort_kose/out/tur/dogus_disarida.png"
BG_BOX = (250, 290, 570, 408)


def uri(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


out = {k: uri(Image.open(os.path.join(ROOT, p)).convert("RGBA")) for k, p in SRC.items()}
out["bg"] = uri(Image.open(os.path.join(ROOT, BG)).convert("RGB").crop(BG_BOX))
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read().replace("__ASSETS__", json.dumps(out))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(html)
print(len(html))
