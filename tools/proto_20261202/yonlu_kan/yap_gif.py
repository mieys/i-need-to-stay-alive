# Yönlü kan prototipi: out/kare_XX.png (yakala.gd) -> out/yonlu_kan.gif + out/yakin.png
# Ok = darbenin geldiği yön (saldırgan tarafı). Satır: Şimdiki / A Geniş Yelpaze / B Uzun Fışkırma.
import math
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
F16 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 16)
F32 = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'm5x7.ttf'), 32)
SC, CW, CH, COLS, ROWS = 3, 128, 108, 3, 3
FEET = (64, 60)
FPS, N_REAL, N_SKIP = 12.5, 60, 14
HIT_FRAMES = [6, 22, 38]
NAMES = ['Talon', 'Flint', 'Elara']
ROW_NAMES = ['ŞİMDİKİ (8 sn)', 'A  Geniş Yelpaze (25 sn)', 'B  Uzun Fışkırma (25 sn)']
# yakala.gd HITS ile aynı
HITS = [
    [(1.0, 0.2), (-0.6, 0.8), (0.1, -1.0)],
    [(-1.0, 0.0), (0.3, 1.0), (0.8, -0.6)],
    [(0.7, 0.7), (-1.0, -0.25), (0.2, -1.0)],
]
HEAD = 44
INK = (250, 244, 228)
SHADOW = (30, 36, 24)
ARROW = (255, 236, 160)
LINE = (58, 92, 44)


def text(dr, xy, s, f, fill=INK):
    dr.text((xy[0] + 2, xy[1] + 2), s, font=f, fill=SHADOW)
    dr.text(xy, s, font=f, fill=fill)


def arrow(dr, ox, oy, d):
    l = math.hypot(*d)
    u = (d[0] / l, d[1] / l)
    # karakterin gövde ortasına (ayaktan 13 px yukarı) saldırgan tarafından gelen ok
    cx, cy = FEET[0], FEET[1] - 13
    tip = (ox + (cx - u[0] * 11) * SC, oy + (cy - u[1] * 11) * SC)
    tail = (tip[0] - u[0] * 20 * SC, tip[1] - u[1] * 20 * SC)
    n = (-u[1], u[0])
    for col, w in ((SHADOW, 9), (ARROW, 5)):
        dr.line([tail, tip], fill=col, width=w)
        a = (tip[0] - u[0] * 18 + n[0] * 12, tip[1] - u[1] * 18 + n[1] * 12)
        b = (tip[0] - u[0] * 18 - n[0] * 12, tip[1] - u[1] * 18 - n[1] * 12)
        dr.line([a, tip, b], fill=col, width=w)


def time_at(i):
    if i < N_REAL:
        return i / FPS
    return (N_REAL - 1) / FPS + (i - N_REAL + 1)


N = N_REAL + N_SKIP
frames = [Image.open(os.path.join(OUT, 'kare_%02d.png' % i)).convert('RGB') for i in range(N)]
W, H = frames[0].size
out = []
for i, fr in enumerate(frames):
    c = Image.new('RGB', (W, H + HEAD), fr.getpixel((2, 2)))
    c.paste(fr, (0, HEAD))
    dr = ImageDraw.Draw(c)
    text(dr, (10, 6), 'Ok = darbenin geldiği yön; kan tersine fışkırır', F32)
    tsec = time_at(i)
    label = ('%.1f sn' % tsec) if i < N_REAL else ('HIZLI İLERİ  %d sn' % round(tsec))
    text(dr, (W - 260, 6), label, F32, ARROW if i >= N_REAL else INK)
    for r in range(ROWS):
        for k in range(COLS):
            ox, oy = k * CW * SC, HEAD + r * CH * SC
            if k == 0:
                text(dr, (ox + 8, oy + 6), ROW_NAMES[r], F16, ARROW)
            text(dr, (ox + CW * SC - 70, oy + 6), NAMES[k], F16)
            for hi, hf in enumerate(HIT_FRAMES):
                if hf - 2 <= i <= hf + 3:
                    arrow(dr, ox, oy, HITS[k][hi])
    for x in range(1, COLS):
        dr.line([(x * CW * SC, HEAD), (x * CW * SC, H + HEAD)], fill=LINE, width=2)
    for y in range(1, ROWS):
        dr.line([(0, HEAD + y * CH * SC), (W, HEAD + y * CH * SC)], fill=LINE, width=2)
    out.append(c)
pal = [f.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in out]
dur = [80] * N_REAL + [160] * N_SKIP
for hf in HIT_FRAMES:
    dur[hf - 1] = 300
dur[N_REAL - 1] = 900
dur[-1] = 2000
pal[0].save(os.path.join(OUT, 'yonlu_kan.gif'), save_all=True, append_images=pal[1:], duration=dur, loop=0, disposal=1)

# Üç darbeden sonra yerde duran hal (gerçek zaman son kare) + yakın plan (A ve B, Talon)
out[N_REAL - 1].save(os.path.join(OUT, 'yakin.png'))
print('ok', len(out), out[0].size)
