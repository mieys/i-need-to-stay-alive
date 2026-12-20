# ÖNİZLEME: kullanıcının işaretlediği 6 kule (sol 4 bizim, sağ 2 düşman) A_gunduz / A_gece üstüne. Oyuna yazmaz.
import colorsys, os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..')); O = os.path.join(HERE, 'out')
KULE = Image.open(os.path.join(ROOT, 'assets/kule/kule.png')).convert('RGBA'); TOP = Image.open(os.path.join(ROOT, 'assets/kule/top.png')).convert('RGBA')
## ayak noktası (dünya px), bizim mi
KULELER = [(1067, 604, True), (1034, 1736, True), (1719, 728, True), (2499, 742, False), (1639, 1750, True), (2512, 1750, False), (3296, 768, False), (3296, 1632, False)]
TON, DOY = .085, 1.25        ## bizim kule: aynı taş, yalnız ton (evin sıcak taşı)

def bizim(im):
    o = im.copy(); p = o.load()
    for y in range(o.height):
        for x in range(o.width):
            r, g, b, a = p[x, y]
            if not a: continue
            l0 = .299 * r + .587 * g + .114 * b
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            q = [c * 255 for c in colorsys.hsv_to_rgb(TON, min(1, s * DOY), v)]
            l1 = .299 * q[0] + .587 * q[1] + .114 * q[2]
            p[x, y] = tuple(min(255, round(c * l0 / max(l1, 1))) for c in q) + (a,)
    return o
BIZIM = bizim(KULE)

def koy(im):
    im = im.convert('RGBA')
    for x, y, b in sorted(KULELER, key=lambda k: k[1]):
        im.alpha_composite(BIZIM if b else KULE, (x - 25, y - 93))
        t = TOP.transpose(Image.FLIP_LEFT_RIGHT) if b else TOP
        im.alpha_composite(t, (x - 15, y - 73 - 10))
    return im
if __name__ == '__main__':
    f = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 22)
    g = koy(Image.open(os.path.join(O, 'A_gunduz.png')))
    g.convert('RGB').save(os.path.join(O, 'kule_tam.png'))
    ox, oy = 400, 200
    s = g.crop((ox, oy, 3800, 2150)).resize((1700, 975), Image.BOX); d = ImageDraw.Draw(s)
    for x, y, b in KULELER:
        cx, cy = (x - ox) / 2, (y - 45 - oy) / 2
        r = (60, 130, 255) if b else (235, 50, 40)
        d.ellipse((cx - 34, cy - 34, cx + 34, cy + 34), outline=r, width=4)
        t = 'BİZİM' if b else 'DÜŞMAN'; w = d.textlength(t, f); ty = cy + 38 if cy < 480 else cy - 68
        d.rectangle((cx - w / 2 - 6, ty, cx + w / 2 + 6, ty + 30), fill=r); d.text((cx - w / 2, ty), t, font=f, fill='white')
    s.convert('RGB').save(os.path.join(O, '4_kuleler_harita.png'))
    c = Image.new('RGB', (1640, 1640), 'white')
    for i, (x, y, b) in enumerate(KULELER[:6]):
        k = g.crop((x - 135, y - 140, x + 135, y + 130)).resize((540, 540), 0); dd = ImageDraw.Draw(k)
        t = 'BİZİM' if b else 'DÜŞMAN'
        dd.rectangle((0, 0, dd.textlength(t, f) + 16, 32), fill=(60, 130, 255) if b else (235, 50, 40)); dd.text((8, 1), t, font=f, fill='white')
        c.paste(k.convert('RGB'), ((i % 3) * 550, (i // 3) * 550))
    c.crop((0, 0, 1640, 1090)).save(os.path.join(O, '5_kuleler_yakin.png'))
