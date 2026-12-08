# AYI EVCILI: kaynak tools/pet_kaynak/ayi/bears.png (kullanicinin sayfasi), kareler tools/ayi_kareler.py (saldiri / kukreme / korku kosusu turetilir).
# Cikti: assets/pets/ayi/ayi_sheet.png + ayi_frames.tres.   python tools/gen_ayi_pet.py   (sonra Godot --headless --import)
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ayi_kareler as K

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "pets", "ayi")
FPS = {"walk": 8.0, "run": 11.0, "korku": 14.0, "korku_otur": 22.0, "otur": 1.5, "uyku": 1.25}
FRAME = '{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}'
ANIM = '{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.2f\n}'


def main():
    sheet, idx = K.atlas(0)
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, "ayi_sheet.png"))
    lines = ['[gd_resource type="SpriteFrames" format=3]', "",
             '[ext_resource type="Texture2D" path="res://assets/pets/ayi/ayi_sheet.png" id="1"]', ""]
    for i in range(sum(len(v) for v in idx.values())):
        lines += ['[sub_resource type="AtlasTexture" id="AT_%d"]' % i, 'atlas = ExtResource("1")',
                  "region = Rect2(%d, %d, %d, %d)" % (i % 12 * K.CW, i // 12 * K.CH, K.CW, K.CH), ""]
    anims = []
    for name, ids in idx.items():
        fps = FPS.get(name, FPS.get(name.split("_")[0], 8.0))
        anims.append(ANIM % (",\n".join(FRAME % i for i in ids), name, fps))
    lines += ["[resource]", "animations = [%s]" % ", ".join(anims)]
    with open(os.path.join(OUT, "ayi_frames.tres"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    print(sheet.size, sorted(idx))


main()
