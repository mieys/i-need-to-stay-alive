import os, sys
from PIL import Image
B = os.path.dirname(os.path.abspath(__file__)); K = sys.argv[1]
FX, PET = K + "/assets/fx/ari", K + "/assets/pets/ari"
os.makedirs(FX, exist_ok=True); os.makedirs(PET, exist_ok=True)
for a, b in (("serit2_on", "kurdele_on"), ("serit2_arka", "kurdele_arka")):
    im = Image.open(f"{B}/{a}.png").convert("RGBA"); im.save(f"{FX}/{b}.png"); print(b, im.size)
s = Image.open(f"{B}/ari_sheet.png").convert("RGBA")
W, H = 26, 32
o = Image.new("RGBA", (W * 3, H * 4))
for r in range(4): o.paste(s.crop((0, r * 36, W * 3, r * 36 + H)), (0, r * H))
o.save(PET + "/ari_sheet.png")
t = ['[gd_resource type="SpriteFrames" format=3]', '', '[ext_resource type="Texture2D" path="res://assets/pets/ari/ari_sheet.png" id="1"]', '']
for r in range(4):
    for c in range(3): t += [f'[sub_resource type="AtlasTexture" id="AT_{r}_{c}"]', 'atlas = ExtResource("1")', f'region = Rect2({c * W}, {r * H}, {W}, {H})', '']
A = []
for ad, hiz in (("idle", 18.0), ("walk", 24.0)):
    for r, y in enumerate(("down", "left", "right", "up")):
        f = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d_%d")\n}' % (r, c) for c in (0, 1, 2, 1))
        A.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s_%s",\n"speed": %s\n}' % (f, ad, y, hiz))
t += ['[resource]', 'animations = [' + ", ".join(A) + ']', '']
open(PET + "/ari_frames.tres", "w", encoding="utf-8", newline="\n").write("\n".join(t))
f = o.crop((0, 0, W, H)); f = f.crop(f.getbbox()); f = f.resize((f.width * 3, f.height * 3), 0)
i = Image.new("RGBA", (48, 48)); i.paste(f, ((48 - f.width) // 2, (48 - f.height) // 2)); i.save(K + "/assets/ui/status/ari_bal.png"); print(f.size)
