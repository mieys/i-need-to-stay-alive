import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets/fx/oakley/yildiz_cicek")
SRC = os.path.join(ROOT, "harita/köy insalar/Tiled_files/Flowers.png")
CROPS = [(74, 41, 14, 20), (39, 32, 20, 32), (3, 32, 26, 32)]
AXIS = [7, 9, 11]
CELL_W, CELL_H, BASE_ROW, CENTER_COL = 31, 42, 41, 15
PETAL = ["0f6e34", "23a548", "56dc64", "93f58e", "ccffc0", "f8fff0"]
LEAF = ["0c5232", "1a8042", "36ad54", "70d873"]
PETAL_SRC = "521934 711f35 98293c b82b36 be2a30 d03b24 d16023 ddad67 ecd27a".split()
LEAF_SRC = "2a4920 524d27 718e37 88a03c a1af42".split()


def ramp(src, dst):
    return {c: tuple(int(dst[round(i * (len(dst) - 1) / (len(src) - 1))][j:j + 2], 16) for j in (0, 2, 4)) for i, c in enumerate(src)}


def main():
    sheet = Image.open(SRC).convert("RGBA")
    petal, leaf = ramp(PETAL_SRC, PETAL), ramp(LEAF_SRC, LEAF)
    out = Image.new("RGBA", (CELL_W * 3, CELL_H))
    for s, (x0, y0, w, h) in enumerate(CROPS):
        im = Image.new("RGBA", (w, h))
        for y in range(h):
            for x in range(w):
                p = sheet.getpixel((x0 + x, y0 + y))
                c = "%02x%02x%02x" % p[:3]
                if p[3] == 255 and c in petal:
                    im.putpixel((x, y), petal[c] + (235,))
                elif p[3] == 255 and c in leaf:
                    im.putpixel((x, y), leaf[c] + (205,))
        im = im.crop(im.getbbox())
        w, h = im.size
        for y in range(h):
            f = .25 + .75 * min(1.0, (h - y + 1) / (h * .42))
            for x in range(w):
                r, g, b, a = im.getpixel((x, y))
                if a:
                    im.putpixel((x, y), (r, g, b, round(a * f)))
        out.paste(im, (s * CELL_W + CENTER_COL - AXIS[s], BASE_ROW - h))
        print(s, w, h)
    out.save(OUT + ".png")
    subs = "".join(f'[sub_resource type="AtlasTexture" id="a{i}"]\natlas = ExtResource("1")\nregion = Rect2({i * CELL_W}, 0, {CELL_W}, {CELL_H})\n\n' for i in range(3))
    anims = ", ".join('{\n"frames": [{\n"duration": 1.0,\n"texture": SubResource("a%d")\n}],\n"loop": true,\n"name": &"stage%d",\n"speed": 5.0\n}' % (i, i) for i in range(3))
    with open(OUT + "_frames.tres", "w", encoding="utf-8", newline="\n") as f:
        f.write('[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/oakley/yildiz_cicek.png" id="1"]\n\n' + subs + "[resource]\nanimations = [" + anims + "]\n")


main()
