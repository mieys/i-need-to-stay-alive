# oncesi_sonrasi.gd çekimlerinden karşılaştırma sayfası: her efekt için soldaki (bugün) / sağdaki (parıltılı) kopyanın en çok
# içerik gösteren karesi, adı ve etiketiyle -> out/parilti_onizleme.png
import glob, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
names = sys.argv[1:]
CX, CY, HW, HH = 1280, 560, 190, 170
OFF = 216  # kopyanın ekran merkezine uzaklığı (GAP 80 x zoom)
try:
    F = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 20)
except Exception:
    F = ImageFont.load_default()
tiles = []
for n in names:
    b = n.replace('.tscn', '')
    best = None
    for p in sorted(glob.glob('out/kare/%s_*.png' % b)):
        src = Image.open(p).convert('RGB')
        l = src.crop((CX - OFF - HW, CY - HH, CX - OFF + HW, CY + HH))
        r = src.crop((CX + OFF - HW, CY - HH, CX + OFF + HW, CY + HH))
        im = Image.new('RGB', (4 * HW, 2 * HH)); im.paste(l, (0, 0)); im.paste(r, (2 * HW, 0))
        L, R = np.asarray(l).astype(int), np.asarray(r).astype(int)
        score = np.abs(R - L).sum()
        if best is None or score > best[0]:
            best = (score, im)
    if best:
        t = best[1]
        d = ImageDraw.Draw(t)
        d.rectangle((0, 0, 4 * HW, 28), fill=(28, 24, 20))
        d.text((8, 3), b.replace('fx_', ''), font=F, fill=(240, 225, 190))
        d.text((2 * HW + 8, 3), 'sağ: parıltılı', font=F, fill=(255, 200, 120))
        d.text((2 * HW - 120, 3), 'sol: şu an', font=F, fill=(200, 200, 200))
        d.line((2 * HW, 28, 2 * HW, 2 * HH), fill=(28, 24, 20), width=2)
        tiles.append(t)
cols = 2
w, h = 4 * HW, 2 * HH
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new('RGB', (cols * w + (cols - 1) * 8, rows * h + (rows - 1) * 8), (28, 24, 20))
for i, t in enumerate(tiles):
    sheet.paste(t, ((i % cols) * (w + 8), (i // cols) * (h + 8)))
sheet.save('out/parilti_onizleme.png')
print(sheet.size)
