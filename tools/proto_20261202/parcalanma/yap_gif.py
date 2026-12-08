# Parçalanma prototipi 3. tur: out/kare_XX.png (yakala.gd) -> out/parcalanma.gif + out/yakin.png
# Her hücrede darbenin geldiği yönü gösteren ok (saldırgan tarafı). 2. tur: out/_v2_*.
import math
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
F16 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 16)
F32 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 32)
N, SC, CW, CH, COLS, F_BURST, FPS = 62, 3, 136, 112, 3, 6, 12.5
# yakala.gd CHARS ile aynı sıra: ad, darbe yönü (saldırgandan kurbana)
CELLS = [
    ('A Klasik (Talon)', (1.0, 0.15)),
    ('B Kafa uçar (Lyra)', (-1.0, 0.1)),
    ('C Belden ikiye (Flint)', (0.15, 1.0)),
    ('D Boydan ikiye (Seraphine)', (-0.7, -0.7)),
    ('E Kıyma (Ulric)', (0.1, -1.0)),
    ('F Kafa patlar (Elara)', (0.7, 0.7)),
]
HEAD = 44
INK = (250, 244, 228)
SHADOW = (30, 36, 24)
ARROW = (255, 236, 160)


def text(dr, xy, s, f):
    dr.text((xy[0] + 2, xy[1] + 2), s, font=f, fill=SHADOW)
    dr.text(xy, s, font=f, fill=INK)


def feet(d):
    l = math.hypot(*d)
    return (round(CW * 0.5 - d[0] / l * 28), round(CH * 0.5 + 8 - d[1] / l * 28))


def arrow(dr, ox, oy, d):
    l = math.hypot(*d)
    u = (d[0] / l, d[1] / l)
    fx, fy = feet(d)
    tip = (ox + (fx - u[0] * 12) * SC, oy + (fy - 14 - u[1] * 12) * SC)
    tail = (tip[0] - u[0] * 22 * SC, tip[1] - u[1] * 22 * SC)
    for col, w in ((SHADOW, 9), (ARROW, 5)):
        dr.line([tail, tip], fill=col, width=w)
        n = (-u[1], u[0])
        a = (tip[0] - u[0] * 18 + n[0] * 12, tip[1] - u[1] * 18 + n[1] * 12)
        b = (tip[0] - u[0] * 18 - n[0] * 12, tip[1] - u[1] * 18 - n[1] * 12)
        dr.line([a, tip, b], fill=col, width=w)


frames = [Image.open(os.path.join(OUT, 'kare_%02d.png' % i)).convert('RGB') for i in range(N)]
W, H = frames[0].size
out = []
for i, fr in enumerate(frames):
    c = Image.new('RGB', (W, H + HEAD), fr.getpixel((2, 2)))
    c.paste(fr, (0, HEAD))
    dr = ImageDraw.Draw(c)
    text(dr, (10, 6), 'Ok = öldürücü darbenin geldiği yön; parçalar tersine rastgele saçılır', F32)
    for k, (name, d) in enumerate(CELLS):
        ox, oy = (k % COLS) * CW * SC, HEAD + (k // COLS) * CH * SC
        text(dr, (ox + 8, oy + 6), name, F16)
        if F_BURST - 2 <= i <= F_BURST + 4:
            arrow(dr, ox, oy, d)
    for x in range(1, COLS):
        dr.line([(x * CW * SC, HEAD), (x * CW * SC, H + HEAD)], fill=(58, 92, 44), width=2)
    dr.line([(0, HEAD + CH * SC), (W, HEAD + CH * SC)], fill=(58, 92, 44), width=2)
    if (i - F_BURST - 1) / FPS > 3.3:
        text(dr, (W - 330, H + HEAD - 24), 'solma (oyunda ~8 sn sonra)', F16)
    out.append(c)
pal = [f.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in out]
dur = [80] * len(pal)
dur[F_BURST - 1] = 500
dur[-1] = 600
pal[0].save(os.path.join(OUT, 'parcalanma.gif'), save_all=True, append_images=pal[1:], duration=dur, loop=0, disposal=1)

# Yerde duran hal (kare 32, etiketli)
out[34].save(os.path.join(OUT, 'yakin.png'))
print('ok', len(out), out[0].size)
