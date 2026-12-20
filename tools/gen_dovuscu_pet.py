# DOVUSCU KEDI EVCILI: kaynak tools/pet_kaynak/dovuscu_kedi/cat_fighter_sprite1.png (bandanali; sprite2 bandanasiz), 10x6 izgara, 50x50 kare, saga bakar.
# Cikti: assets/pets/dovuscu/dovuscu_sheet.png + dovuscu_frames.tres.   python tools/gen_dovuscu_pet.py   (sonra Godot --headless --import)
# "kare" klibi izgaranin 60 hucresi (kod kareyi elle secer, dovuscu_kedi_pet.gd MOVES), "idle"/"walk" kucuk donguler.
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "pet_kaynak", "dovuscu_kedi", "cat_fighter_sprite%d.png")
OUT = os.path.join(ROOT, "assets", "pets", "dovuscu")
CELL = 50
COLS = 10
ROWS = 6
FRAME = '{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}'
ANIM = '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.2f\n}'
CLIPS = [("kare", list(range(COLS * ROWS)), "false", 0.0), ("idle", [0, 20, 0, 21], "true", 7.0), ("walk", [0, 3, 4, 3], "true", 12.0)]


def main():
    variant = 2 if "--bandanasiz" in sys.argv else 1
    sheet = Image.open(SRC % variant).convert("RGBA").crop((0, 0, COLS * CELL, ROWS * CELL))
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, "dovuscu_sheet.png"))
    lines = ['[gd_resource type="SpriteFrames" format=3]', "",
             '[ext_resource type="Texture2D" path="res://assets/pets/dovuscu/dovuscu_sheet.png" id="1"]', ""]
    for i in range(COLS * ROWS):
        lines += ['[sub_resource type="AtlasTexture" id="AT_%d"]' % i, 'atlas = ExtResource("1")',
                  "region = Rect2(%d, %d, %d, %d)" % (i % COLS * CELL, i // COLS * CELL, CELL, CELL), ""]
    anims = [ANIM % (",\n".join(FRAME % i for i in ids), loop, name, fps) for name, ids, loop, fps in CLIPS]
    lines += ["[resource]", "animations = [%s]" % ", ".join(anims)]
    with open(os.path.join(OUT, "dovuscu_frames.tres"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    print("ok", variant)


if __name__ == "__main__":
    main()
