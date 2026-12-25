import json, os
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
G = lambda n: Image.open(os.path.join(D, "parca", n + ".png")).convert("RGBA")
A = Image.new("RGBA", (217, 64), (0, 0, 0, 0))
for i, n in enumerate(["yumurta", "catlak1", "catlak2", "catlak3", "delik", "yuva_arka", "yuva_on"]):
    A.paste(G(n), (i * 31, 0))
x, y, row = 0, 32, 0
for d in json.load(open(os.path.join(D, "parca/kabuk.json"))):
    im = G(d["ad"])
    if x + im.width > A.width:
        x, y, row = 0, y + row + 1, 0
    assert y + im.height <= A.height, (y, im.height)
    A.paste(im, (x, y))
    print("\t[Rect2(%d, %d, %d, %d), Vector2(%s, %s)]," % (x, y, im.width, im.height, d["x"], d["y"]))
    x, row = x + im.width + 1, max(row, im.height)
A.save(os.path.join(D, "../../../assets/ui/ruh_magaza/pet_egg_parts.png"))
