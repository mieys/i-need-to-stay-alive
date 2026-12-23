import sys, os
from PIL import Image
D, K = sys.argv[1], sys.argv[2]
OUT = os.path.join(K, "assets/fx/fok"); PET = os.path.join(K, "assets/pets/fok")
os.makedirs(OUT, exist_ok=True); os.makedirs(PET, exist_ok=True)
C = 80
info = {}
def tum(m, d, n): return [Image.open(f"{D}/{m}_{d}_{f:02d}.png").convert("RGBA") for f in range(n)]
def yaz(ad, kareler, kol):
    bb = [k.getbbox() for k in kareler if k.getbbox()]
    if not bb: return
    x0, y0, x1, y1 = min(b[0] for b in bb), min(b[1] for b in bb), max(b[2] for b in bb), max(b[3] for b in bb)
    assert x0 > 0 and y0 > 0 and x1 < 160 and y1 < 160, (ad, x0, y0, x1, y1)
    w, h = x1 - x0, y1 - y0
    n = len(kareler); sat = -(-n // kol)
    s = Image.new("RGBA", (w * kol, h * sat))
    for i, k in enumerate(kareler): s.paste(k.crop((x0, y0, x1, y1)), (i % kol * w, i // kol * h))
    s.save(f"{OUT}/{ad}.png")
    info[ad] = (w, h, x0 - C, y0 - C, os.path.getsize(f"{OUT}/{ad}.png") // 1024)
for d in ("e", "se", "s", "ne", "n"):
    yaz(f"dalga_{d}", tum("wave", d, 35), 7)
    yaz(f"kopuk_{d}", tum("foot", d, 35), 7)
yaz("sicrama", tum("splash", "x", 10), 5)
for k, v in info.items(): print(k, v)
s = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fok_sheet.png")).convert("RGBA")
W, H = 42, 48
o = Image.new("RGBA", (W * 6, 47 * 4))
for r in range(4):
    for c in range(6): o.paste(s.crop((c * W, r * H, c * W + W, r * H + 47)), (c * W, r * 47))
o.save(f"{PET}/fok_sheet.png")
t = ['[gd_resource type="SpriteFrames" format=3]', '', '[ext_resource type="Texture2D" path="res://assets/pets/fok/fok_sheet.png" id="1"]', '']
for r in range(4):
    for c in range(6):
        t += [f'[sub_resource type="AtlasTexture" id="AT_{r}_{c}"]', 'atlas = ExtResource("1")', f'region = Rect2({c * W}, {r * 47}, {W}, 47)', '']
A = []
for ad, sira, hiz in (("idle", [1], 1.0), ("walk", [0, 1, 2, 1], 8.0), ("coil", [5], 1.0), ("rise", [3], 1.0), ("rear", [4], 1.0), ("slam", [5], 1.0)):
    for r, y in enumerate(("down", "left", "right", "up")):
        f = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d_%d")\n}' % (r, c) for c in sira)
        A.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s_%s",\n"speed": %s\n}' % (f, ad, y, hiz))
t += ['[resource]', 'animations = [' + ", ".join(A) + ']', '']
open(f"{PET}/fok_frames.tres", "w", encoding="utf-8", newline="\n").write("\n".join(t))
