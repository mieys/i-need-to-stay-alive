# Düşük can hırpalanma prototipi: out/kare_XX.png (yakala.gd) -> out/karsilastirma.gif + out/yakin.png
import io, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
F16 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 16)
F32 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 32)
N = 24
BLOCK_W, PAD, BIG, SMALL, CELL_W, ROW_H, GAP = 520, 16, 3, 2, 40, 44, 24
TITLES = ['A - Pıhtı Lekeleri (önceki)', 'A1 - A + Hafif Solgun', 'A2 - A + Solgun + Bitkin']
HP = ['%100', '%60', '%35', '%10']
HEAD = 64
INK = (250, 244, 228)
SHADOW = (30, 36, 24)

frames = [Image.open(os.path.join(OUT, 'kare_%02d.png' % i)).convert('RGB') for i in range(N)]
W, H = frames[0].size
strip_y = PAD + 3 * ROW_H * BIG + GAP


def text(dr, xy, s, f):
    dr.text((xy[0] + 2, xy[1] + 2), s, font=f, fill=SHADOW)
    dr.text(xy, s, font=f, fill=INK)


out_frames = []
for fr in frames:
    canvas = Image.new('RGB', (W, H + HEAD + 20), fr.getpixel((2, 2)))
    canvas.paste(fr, (0, HEAD))
    dr = ImageDraw.Draw(canvas)
    for s in range(3):
        bx = s * BLOCK_W + PAD
        text(dr, (bx, 4), TITLES[s], F32)
        for hi in range(4):
            text(dr, (bx + hi * CELL_W * BIG + 36, 40), 'can ' + HP[hi], F16)
        text(dr, (bx, HEAD + strip_y - 20), 'oyun boyutu: can %35 / %10 (Talon, Lyra, Flint)', F16)
        if s:
            dr.line([(s * BLOCK_W, 0), (s * BLOCK_W, H + HEAD + 20)], fill=(58, 92, 44), width=2)
    out_frames.append(canvas)

pal = [f.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in out_frames]
pal[0].save(os.path.join(OUT, 'karsilastirma.gif'), save_all=True, append_images=pal[1:], duration=125, loop=0, disposal=1)

# Yakın bakış: her stil, 3 karakter, can %10 (kare 0 ve 4: damla düşerken), 2x büyütülmüş 3x hücre = 6 ekran px / sanat px
cells = []
for s in range(3):
    row = []
    for ci in range(3):
        x = s * BLOCK_W + PAD + 3 * CELL_W * BIG
        y = PAD + ci * ROW_H * BIG
        row.append(frames[2].crop((x, y, x + CELL_W * BIG, y + ROW_H * BIG)))
    cells.append(row)
cw, ch = CELL_W * BIG * 2, ROW_H * BIG * 2
z = Image.new('RGB', (cw * 3 * 3 + 40, ch + 50), frames[0].getpixel((2, 2)))
dz = ImageDraw.Draw(z)
for s in range(3):
    text(dz, (s * (cw * 3 + 20) + 8, 6), TITLES[s] + ' (can %10)', F32)
    for ci in range(3):
        z.paste(cells[s][ci].resize((cw, ch), Image.NEAREST), (s * (cw * 3 + 20) + ci * cw, 44))
z.save(os.path.join(OUT, 'yakin.png'))
print('ok', len(out_frames), canvas.size, z.size)
