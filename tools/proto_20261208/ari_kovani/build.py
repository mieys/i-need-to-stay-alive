import base64, io, json, os
from PIL import Image
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
HERE = os.path.dirname(__file__)
SRC = {
    "idle": "assets/characters/oakley/sheets/idle.png",
    "eat": "assets/characters/oakley/sheets/eat.png",
    "walk": "assets/characters/oakley/sheets/walk.png",
    "bee": "assets/fx/oakley/bee_tiny_sheet.png",
    "gob": "visuals/Yaratıklar/Tüm Yaratıklar/Goblin 1/PNG/Goblin1/With_shadow/Walk0_with_shadow.png",
    "ground": "assets/tiles/ground_tile.png",
}
out = {}
for k, p in SRC.items():
    im = Image.open(os.path.join(ROOT, p)).convert("RGBA")
    if k == "ground":
        im = im.crop((0, 0, 128, 128))
    b = io.BytesIO(); im.save(b, "PNG", optimize=True)
    out[k] = "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()
html = open(os.path.join(HERE, "template.html"), encoding="utf-8").read().replace("__ASSETS__", json.dumps(out))
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8").write(html)
print(len(html))
