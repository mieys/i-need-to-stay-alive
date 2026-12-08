# Parçalanma prototipi: out/kare_XX.png (yakala.gd) -> out/parcalanma.gif + out/yakin.png
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
F16 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 16)
F32 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 32)
N, SC, CW, CH, F_BURST, FPS = 56, 3, 128, 92, 6, 12.5
TITLES = ['A - Ağır darbe (soldan vurulunca)', 'B - Patlama (her yöne)']
NAMES = ['Talon (önden)', 'Lyra (yandan)', 'Seraphine (kanatlı)']
HEAD = 44
INK = (250, 244, 228)
SHADOW = (30, 36, 24)

frames = [Image.open(os.path.join(OUT, 'kare_%02d.png' % i)).convert('RGB') for i in range(N)]
W, H = frames[0].size


def text(dr, xy, s, f):
    dr.text((xy[0] + 2, xy[1] + 2), s, font=f, fill=SHADOW)
    dr.text(xy, s, font=f, fill=INK)


out = []
for i, fr in enumerate(frames):
    c = Image.new('RGB', (W, H + HEAD), fr.getpixel((2, 2)))
    c.paste(fr, (0, HEAD))
    dr = ImageDraw.Draw(c)
    for col in range(2):
        text(dr, (col * CW * SC + 10, 6), TITLES[col], F32)
        if col:
            dr.line([(col * CW * SC, 0), (col * CW * SC, H + HEAD)], fill=(58, 92, 44), width=2)
    for r in range(3):
        text(dr, (8, HEAD + r * CH * SC + 6), NAMES[r], F16)
        if r:
            dr.line([(0, HEAD + r * CH * SC), (W, HEAD + r * CH * SC)], fill=(58, 92, 44), width=2)
    t = (i - F_BURST - 1) / FPS
    if t > 2.6:
        text(dr, (W - 330, H + HEAD - 24), 'solma (oyunda ~8 sn sonra)', F16)
    out.append(c)
# son karede kısa bekleme
pal = [f.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in out]
dur = [80] * len(pal)
dur[F_BURST - 1] = 400
dur[-1] = 600
pal[0].save(os.path.join(OUT, 'parcalanma.gif'), save_all=True, append_images=pal[1:], duration=dur, loop=0, disposal=1)

# Yakın bakış: Talon ve Seraphine, A + B, havada (kare 10) ve yerde (kare 30), 2x büyütülmüş (6 ekran px / sanat px)
cells = []
for fi in (10, 30):
    row = []
    for r in (0, 2):
        for col in range(2):
            x, y = col * CW * SC, r * CH * SC
            row.append(frames[fi].crop((x, y, x + CW * SC, y + CH * SC)))
    cells.append(row)
cw, ch = CW * SC, CH * SC
z = Image.new('RGB', (cw * 4 + 30, (ch + 30) * 2), frames[0].getpixel((2, 2)))
dz = ImageDraw.Draw(z)
for ri, row in enumerate(cells):
    text(dz, (8, ri * (ch + 30) + 4), ['havada (0.3 sn)', 'yerde (2 sn)'][ri], F16)
    for k, cell in enumerate(row):
        z.paste(cell, (k * (cw + 10), ri * (ch + 30) + 26))
z.save(os.path.join(OUT, 'yakin.png'))
print('ok', len(out), out[0].size, z.size)
