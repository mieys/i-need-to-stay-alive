import base64, io, json, os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
Y = os.path.join(ROOT, "visuals", "Yaratıklar", "Tüm Yaratıklar")
K = 0.95 * 0.85
CR = {
    "goblin": ("Goblin", "Goblin 1/PNG/Goblin1/With_shadow/Walk0_with_shadow.png", 1.1715, 12.0, 98.0, None),
    "gnoll": ("Sırtlan", "Gnoll 1/PNG/Gnoll1/With_shadow/Gnoll1_Walk_with_shadow.png", 1.40625, 8.0, 92.0, None),
    "ork": ("Ork", "Ork 1/PNG/Orc1/With_shadow/orc1_walk_with_shadow.png", 1.46475, 7.5, 91.2, None),
    "zombie": ("Zombi", "Zombie 1/PNG/Zombie1/With_shadow/Zombie1_Walk_with_shadow.png", 1.34775, 6.9, 59.6, [0.38, 0.72, 0.22]),
    "iskelet": ("İskelet", "İskelet 1/PNG/Skeleton1/With_shadow/Skeleton1_Walk_with_shadow.png", 1.28925, 6.6, 82.4, [0.86, 0.83, 0.74]),
}


def uri(im):
    b = io.BytesIO(); im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


data = {"cr": {}, "kan": {}}
for k, (ad, p, sc, off, sp, kan) in CR.items():
    s = Image.open(os.path.join(Y, p)).convert("RGBA")
    o = Image.new("RGBA", (384, 128))
    o.paste(s.crop((0, 192, 384, 256)), (0, 0))
    o.paste(s.crop((0, 0, 384, 64)), (0, 64))
    data["cr"][k] = {"ad": ad, "src": uri(o), "ws": sc * K, "off": off, "v": sp * 0.528 * 0.9 * 1.05, "kan": kan}
data["kan"] = {"src": uri(Image.open(os.path.join(ROOT, "assets/fx/enchant/shuriken_hit_sheet.png")).convert("RGBA")), "n": 5, "w": 24, "h": 20, "fps": 24, "px": 1.212 * 0.7}
t = open(os.path.join(HERE, "sablon.html"), encoding="utf-8").read()
assert t.count("/*VERI*/") == 1
out = os.path.join(HERE, "out", "kanama.html")
open(out, "w", encoding="utf-8", newline="\n").write(t.replace("/*VERI*/", json.dumps(data, ensure_ascii=False)))
print(out, os.path.getsize(out))
