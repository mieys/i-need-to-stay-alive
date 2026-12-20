# Shaman Q "Yuvarlanan Taş" ikonu: öteki Shaman ikonlarıyla aynı paket zemini + oyundaki kayanın kendi karesi (kaya_sheet.png).
#   python -I ikon.py  -> assets/skills/shaman_yuvarlanan_tas_icon.png
import os, sys
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(H, "..", "..", "proto_20261111", "shaman_ikon"))
import shaman_ikon as S
S.K.SRC = os.path.join(S.ROOT, "..", "Genel iconlar")  # paket 2026-12-01 taşındı
TONE = (196, 150, 84)
S.SLOTS["q"] = (S.SLOTS["q"][0], TONE)
bg = S.background(S.K.load_icons(), "q", "PRI-C1", 0.85).resize((48, 48), Image.LANCZOS)
sheet = Image.open(os.path.join(S.ROOT, "assets", "shaman", "kaya", "kaya_sheet.png")).convert("RGBA")
y = sum((s + 4) * 4 for s in (24, 26, 28, 31))  # 34 px boy, ilk eksen
rock = sheet.crop((0, y, 38, y + 38))
bg.alpha_composite(rock, (5, 5))
out = os.path.join(S.ROOT, "assets", "skills", "shaman_yuvarlanan_tas_icon.png")
bg.resize((144, 144), Image.NEAREST).save(out)
sh = Image.new("RGB", (4 * 150, 150), (40, 30, 26))
for i, n in enumerate(["passive", "yuvarlanan_tas", "kalkan_totemi", "elemental_golem"]):
    ic = Image.open(os.path.join(S.ROOT, "assets", "skills", "shaman_%s_icon.png" % n)).convert("RGBA").resize((144, 144), Image.LANCZOS)
    sh.paste(ic, (i * 150 + 3, 3), ic)
sh.save(os.path.join(H, "out", "ikon.png"))
