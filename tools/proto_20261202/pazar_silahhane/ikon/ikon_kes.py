# Pazar sekme / alt baslik simgeleri (madde 877, kullanici secimi 2026-12-02): Raven Fantasy Icons 16x16, en yakin komsu:
# sekmeler x3 (48, TAB_ICON), alt basliklar x2 (32, HEAD_ICON - kitin icon_tr 48 dokuyu 32e LINEAR kucultur, bulanik olmasin).
# fa(n) = 16x16 sayfada satir-oncelikli n-1 (16 sutun). Kullanim: python -I tools/proto_20261202/pazar_silahhane/ikon/ikon_kes.py
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", "..", ".."))
RAVEN = os.path.normpath(os.path.join(ROOT, "..", "Genel iconlar", "Free - Raven Fantasy Icons", "Full Spritesheet", "16x16.png"))
OUT = os.path.join(ROOT, "assets", "ui", "market_tabs")
PICKS = {"silah_kalkan": (729, 3), "esyalar": (158, 3), "gelistirme": (865, 3), "silahlar": (671, 2), "kalkanlar": (2151, 2)}

sheet = Image.open(RAVEN).convert("RGBA")
os.makedirs(OUT, exist_ok=True)
for name, (n, k) in PICKS.items():
    i = n - 1
    ic = sheet.crop(((i % 16) * 16, (i // 16) * 16, (i % 16) * 16 + 16, (i // 16) * 16 + 16)).resize((16 * k, 16 * k), Image.NEAREST)
    ic.save(os.path.join(OUT, name + ".png"))
    print(name, "fa%d" % n, 16 * k)
