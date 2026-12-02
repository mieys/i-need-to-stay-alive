# Yaratık yanması "MİNİK ALEV DİLLERİ" (madde 839 prototip B, kullanıcı seçti 2026-11-30): 3 px enli 4-6 px boylu kenarlı minik alev,
# titrer, uç 1 px sallanır, döngü başına uçtan tek kor kopar. Palet = eski yanma alevi (yanma_gif_sheet).
# Kare 13x22: alevin çevresinde 4 px boşluk (fx_pixel_glow halesi 2 ve 4 px - kare dışına taşamaz), taban satırı y=17 (alt 4 px hale payı).
# Animasyonlar: "ignite" (2 kare, tek sefer), "burn" (12 kare döngü, baş alevi), "burn_aralikli" (36 kare: 2 tur yanar, söner, 6 kare boş,
# yeniden tutuşur - omuz / kalça alevleri). Çıktı: assets/fx/burn/minik_alev_sheet.png + minik_alev_frames.tres (tek satır).
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_PNG = os.path.join(ROOT, "assets/fx/burn/minik_alev_sheet.png")
OUT_TRES = os.path.join(ROOT, "assets/fx/burn/minik_alev_frames.tres")

CW, CH = 13, 22
CX, BASE_Y = 6, 17
FPS = 12.0

COL = {
    "C": (255, 255, 186), "Y": (248, 215, 81), "O": (241, 148, 0),
    "D": (215, 92, 8), "R": (189, 18, 25),
}
FLAME = {  # tabandan yukarı satırlar
    1: ["RCR"],
    2: ["RCR", ".O."],
    3: ["RCR", "OYO", ".R."],
    4: ["RCR", "OYO", ".O.", ".R."],
    5: ["RCR", "OCO", "OYO", ".O.", ".R."],
    6: ["RCR", "OCO", "OYO", "RYR", ".O.", ".R."],
}
TIP_ONLY = [".R."]  # sönerken son kıvılcım

BURN = [(5, 0), (6, 0), (6, 1), (5, 1), (4, 0), (5, 0), (6, -1), (6, 0), (5, 0), (4, 0), (5, 1), (6, 0)]
# kor: (burn karesi, tepeden yukarı, x kayması, renk)
EMBER = {2: (1, 0, "Y"), 3: (2, 0, "Y"), 4: (4, 1, "O"), 5: (5, 1, "O"), 6: (7, 0, "D"), 7: (8, 0, "R")}


def draw(img, ox, rows, lean=0, ember=None):
    px = img.load()
    for k, row in enumerate(rows):
        y = BASE_Y - k
        sx = CX + (lean if k >= len(rows) - 2 and len(rows) >= 4 else 0)
        for dx, ch in zip((-1, 0, 1), row):
            if ch != ".":
                px[ox + sx + dx, y] = COL[ch] + (255,)
    if ember:
        up, dx, c = ember
        y = BASE_Y - 6 - up  # en uzun alevin ucunun üstü
        px[ox + CX + dx, y] = COL[c] + (255,)


frames = []  # (rows, lean, ember)
ignite = [(FLAME[1], 0, None), (FLAME[2], 0, None)]
burn = [(FLAME[h], ln, EMBER.get(i)) for i, (h, ln) in enumerate(BURN)]
aralikli = burn + burn[:12]
aralikli += [(FLAME[4], 0, None), (FLAME[3], 0, None), (FLAME[2], 0, None), (TIP_ONLY, 0, None)]
aralikli += [([], 0, None)] * 5
aralikli += [(FLAME[1], 0, None), (FLAME[2], 0, None), (FLAME[3], 0, None)]
assert len(aralikli) == 36, len(aralikli)
anims = [("ignite", ignite, False), ("burn", burn, True), ("burn_aralikli", aralikli, True)]

total = sum(len(a[1]) for a in anims)
sheet = Image.new("RGBA", (CW * total, CH), (0, 0, 0, 0))
i = 0
spans = []
for name, fr, loop in anims:
    start = i
    for rows, lean, ember in fr:
        draw(sheet, i * CW, rows, lean, ember)
        i += 1
    spans.append((name, start, i, loop))
sheet.save(OUT_PNG)

lines = ['[gd_resource type="SpriteFrames" load_steps=%d format=3]' % (total + 2), "",
         '[ext_resource type="Texture2D" path="res://assets/fx/burn/minik_alev_sheet.png" id="1"]', ""]
for k in range(total):
    lines += ['[sub_resource type="AtlasTexture" id="AT_%d"]' % k, 'atlas = ExtResource("1")',
              "region = Rect2(%d, 0, %d, %d)" % (k * CW, CW, CH), ""]
lines.append("[resource]")
anim_txt = []
for name, a, b, loop in spans:
    fr = ",\n".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % k for k in range(a, b))
    anim_txt.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (fr, "true" if loop else "false", name, FPS))
lines.append("animations = [" + ", ".join(anim_txt) + "]")
with open(OUT_TRES, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines) + "\n")
print(OUT_PNG, sheet.size, "kare", total)
