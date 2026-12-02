# Matthew ulti yakalamalarini (out/kareler) tek ozet gorsele dizer: satir = yon x kare, sutun = guc 0 / 35 / 70 / 100.
#   python tools/proto_20261119/matthew_ulti/ozet.py [olcek]
import os
import sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "out", "kareler")
SCALE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.75
POWERS = ["000", "035", "070", "100"]
rows = []
for d in ["down", "right"]:
    for i in range(3):
        rows.append([os.path.join(SRC, "%s_%s_%d.png" % (d, p, i)) for p in POWERS])
cell = Image.open(rows[0][0]).size
cw, chh = int(cell[0] * SCALE), int(cell[1] * SCALE)
pad = 18
out = Image.new("RGB", (cw * 4, pad + chh * len(rows)), (30, 30, 36))
dr = ImageDraw.Draw(out)
for j, p in enumerate(POWERS):
    dr.text((j * cw + 6, 3), "guc %d%%" % int(p), fill=(240, 230, 200))
for r, row in enumerate(rows):
    for j, f in enumerate(row):
        im = Image.open(f).convert("RGB").resize((cw, chh), Image.NEAREST)
        out.paste(im, (j * cw, pad + r * chh))
out.save(os.path.join(HERE, "out", "ozet.png"))
print(out.size)
