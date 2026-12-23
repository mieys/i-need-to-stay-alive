import os, sys, math
import numpy as np
from PIL import Image
B, T, K = os.path.dirname(os.path.abspath(__file__)), os.environ["TEMP"], sys.argv[1]
FX, PET = K + "/assets/fx/penguen", K + "/assets/pets/penguen"
os.makedirs(FX, exist_ok=True); os.makedirs(PET, exist_ok=True)
SMOKE = [(74,66,172),(82,106,214),(92,152,236),(140,202,247),(212,238,253)]
ICE = [(70,126,186),(118,186,226),(160,216,240),(232,248,255)]
SNOW = [(104,142,206),(172,206,240),(226,242,253),(255,255,255)]
YER = {"e":"ehalka","halka":"ehalka","se":"se","s":"sn","n":"sn","ne":"ne"}
def oku(d, g, f): return np.array(Image.open(f"{T}/pen_bake_A_{YER[d]}/kare/{d}_{g}_{f:02d}.png").convert("RGBA")).astype(int)
def sira(a, renk):
    o = np.zeros(a.shape[:2], int); m = a[..., 3] > 127
    h = np.stack([np.abs(a[..., :3] - np.array(c)).sum(2) for c in renk], 2); o[m] = h.argmin(2)[m] + 1
    assert not m.any() or h.min(2)[m].max() < 12, h.min(2)[m].max(); return o
def ust(alt, c, a):
    ca, aa = np.array(c) / 255, a; ra = aa + alt[3] * (1 - aa)
    return tuple((ca * aa + np.array(alt[:3]) * alt[3] * (1 - aa)) / ra) + (ra,)
pal = np.zeros((1, 60, 4), np.uint8)
for i in range(60):
    c = (0, 0, 0, 0)
    if i % 5: c = ust(c, ICE[i % 5 - 1], (.42, .35, .42, .78)[i % 5 - 1])
    if i // 5 % 2: c = ust(c, SMOKE[1], .14)
    if i // 10: c = ust(c, SMOKE[i // 10 - 1], (.44, .43, .50, .62, .84)[i // 10 - 1])
    pal[0, i] = [round(x * 255) for x in c]
Image.fromarray(pal).save(FX + "/renk_yer.png")
Image.fromarray(np.array([[(0, 0, 0, 0)] + [c + (255,) for c in SNOW + SMOKE[4:]]], np.uint8)).save(FX + "/renk_kar.png")
def paket(ad, kare, bas):
    a = np.stack(kare); m = a.any(0); ys, xs = np.where(m); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    son = max(i for i in range(len(kare)) if kare[i].any()) + 1
    w, h = x1 - x0 + 2, y1 - y0 + 2; kol = max(1, min(son, round(math.sqrt(son * h / w)))); sat = -(-son // kol)
    s = np.zeros((sat * h, kol * w), np.uint8)
    for i in range(son): s[i // kol * h + 1:i // kol * h + h - 1, i % kol * w + 1:i % kol * w + w - 1] = a[i, y0:y1, x0:x1]
    Image.fromarray(s, "L").save(f"{FX}/{ad}.png")
    print(f'{ad}: kare {son} kolon {kol} hucre {w}x{h} koken ({round(x0 - 1 - bas[0])}, {round(y0 - 1 - bas[1])}) doku {kol*w}x{sat*h} {kol*w*sat*h//1024}K')
    return a
R = math.sqrt(.5) * 96
for d, u in (("e", (96, 0)), ("se", (R, R)), ("s", (0, 96)), ("ne", (R, -R)), ("n", (0, -96))):
    yer, kar = [], []
    for f in range(68):
        yer.append(sira(oku(d, "ice", f), ICE) + 5 * (oku(d, "haze", f)[..., 3] > 127) + 10 * sira(oku(d, "smoke", f), SMOKE)); kar.append(sira(oku(d, "top", f), SNOW + SMOKE[4:]))
    b = (168 - u[0], 168 - u[1]); paket("yer_" + d, yer, b); paket("kar_" + d, kar, b)
paket("halka", [5 * (oku("halka", "haze", f)[..., 3] > 127) + 10 * sira(oku("halka", "smoke", f), SMOKE) for f in range(20)], (168, 168))
W, H = 24, 20
kay, yur = (Image.open(f"{B}/{n}_sheet.png").convert("RGBA") for n in ("kay", "yuru"))
o = Image.new("RGBA", (W * 8, H * 6))
for r in range(2): o.paste(kay.crop((0, r * 24, W * 8, r * 24 + H)), (0, r * H))
for r in range(4): o.paste(yur.crop((0, r * 24, W * 3, r * 24 + H)), (0, (r + 2) * H))
for q in (kay, yur):
    for r in range(q.height // 24): assert q.crop((0, r * 24 + H, q.width, r * 24 + 24)).getbbox() is None
o.save(PET + "/penguen_sheet.png")
t = ['[gd_resource type="SpriteFrames" format=3]', '', '[ext_resource type="Texture2D" path="res://assets/pets/penguen/penguen_sheet.png" id="1"]', '']
for r in range(6):
    for c in range(8 if r < 2 else 3): t += [f'[sub_resource type="AtlasTexture" id="AT_{r}_{c}"]', 'atlas = ExtResource("1")', f'region = Rect2({c * W}, {r * H}, {W}, {H})', '']
A = []
def anim(ad, kk, hiz):
    f = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d_%d")\n}' % k for k in kk)
    A.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %s\n}' % (f, ad, hiz))
for r, y in enumerate(("down", "left", "right", "up")):
    anim("idle_" + y, [(r + 2, 1)], 1.0); anim("walk_" + y, [(r + 2, c) for c in (0, 1, 2, 1)], 8.0); anim("shake_" + y, [(r + 2, 0), (r + 2, 2)], 30.0)
for i in range(8): anim(f"slide_{i}", [(0, i)], 1.0); anim(f"flap_{i}", [(1, i)], 1.0)
t += ['[resource]', 'animations = [' + ", ".join(A) + ']', '']
open(PET + "/penguen_frames.tres", "w", encoding="utf-8", newline="\n").write("\n".join(t))
z = Image.new("RGBA", o.size, (93, 127, 69, 255)); z.alpha_composite(o); z.resize((z.width * 5, z.height * 5), 0).save(sys.argv[2])
