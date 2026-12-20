import os
import sys

CELL = 32
COLS = 3
FLY_ORDER = [0, 1, 2, 1]
ROWS = {
	"fly_side": (3, FLY_ORDER, 10.0),
	"fly_up": (1, FLY_ORDER, 10.0),
	"fly_down": (2, FLY_ORDER, 10.0),
	"perch_side": (7, [0, 1, 2, 1], 4.0),
	"perch_up": (5, [0, 1, 2, 1], 4.0),
	"perch_down": (6, [0, 1, 2, 1], 4.0),
}


def build(res_png: str) -> str:
	subs = []
	anims = []
	used = {}
	for name, (row, order, speed) in ROWS.items():
		frames = []
		for col in order:
			key = (row, col)
			if key not in used:
				used[key] = "AT_%d_%d" % (row, col)
				subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("1")\nregion = Rect2(%d, %d, %d, %d)\n'
						% (used[key], col * CELL, row * CELL, CELL, CELL))
			frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % used[key])
		anims.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}' % (", ".join(frames), name, speed))
	out = '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(subs) + 2)
	out += '[ext_resource type="Texture2D" path="%s" id="1"]\n\n' % res_png
	out += "\n".join(subs)
	out += "\n[resource]\nanimations = [%s]\n" % ", ".join(anims)
	return out


if __name__ == "__main__":
	root = sys.argv[1]
	for key in ["savas_kusu", "metanet_kusu"]:
		res_png = "res://assets/pets/%s/%s_sheet.png" % (key, key)
		with open(os.path.join(root, "assets", "pets", key, key + "_frames.tres"), "w", encoding="utf-8", newline="\n") as f:
			f.write(build(res_png))
