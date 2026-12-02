# Grup paneli ac/kapa kulpu simgesi (2026-12-02): Raven Fantasy Icons 16x16 fa1077 (beyaz + mavi iki figur), en yakin komsu x2 (32 px).
# Alternatifler: fa41 (yesil sancak), fa1905 (migfer, oda "oyuncu" simgesi). Kullanim: python -I tools/proto_20261202/grup_ikonu/ikon_kes.py [fa_no]
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
RAVEN = os.path.normpath(os.path.join(ROOT, "..", "Genel iconlar", "Free - Raven Fantasy Icons", "Full Spritesheet", "16x16.png"))
OUT = os.path.join(ROOT, "assets", "ui", "grup_ikonu.png")
N = int(sys.argv[1]) if len(sys.argv) > 1 else 1077
K = 2

sheet = Image.open(RAVEN).convert("RGBA")
i = N - 1
ic = sheet.crop(((i % 16) * 16, (i // 16) * 16, (i % 16) * 16 + 16, (i // 16) * 16 + 16)).resize((16 * K, 16 * K), Image.NEAREST)
ic.save(OUT)
print("fa%d" % N, "->", OUT, 16 * K)
