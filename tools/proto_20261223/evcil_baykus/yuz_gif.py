import os, sys
from PIL import Image, ImageDraw, ImageFont
B, T, out = os.path.dirname(os.path.abspath(__file__)), os.environ["TEMP"], sys.argv[1]
ad = ["Önceki", "1  Düz bakış", "2  Tüylü alın", "3  Koyu çerçeve"]
F = ImageFont.truetype("arialbd.ttf", 18); K, GW, GH = 6, 250, 210
sh = [Image.open(f"{B}/baykus_{v}.png").convert("RGBA") for v in range(4)]
def hucre(v, c, r): return sh[v].crop((c * 42, r * 40, c * 42 + 42, r * 40 + 40))
def kare(f):
    s = Image.new("RGB", ((GW + 3) * 4 - 3, 330 + GH), (45, 105, 78)); t = f / 30
    for v in range(4):
        x = v * (GW + 3); otur = hucre(v, 4 if 0.45 < t < 0.6 or 2.0 < t < 2.12 else 3, 0).crop((8, 8, 34, 35)); c = [0, 1, 2, 1][int(t * 11) % 4]
        uc = hucre(v, c, 0 if int(t * 0.75) % 2 == 0 else 2).crop((1, 9, 41, 38))
        for im, px, py in ((otur, x + (GW - 26 * K) // 2, 30), (uc, x + (GW - 40 * K) // 2, 172)):
            im = im.resize((im.width * K, im.height * K), 0); s.paste(im, (px, py), im)
        g = Image.open(f"{T}/bay_cap_{v}_sag/kare/{v}_sag_{f:03d}.png").convert("RGB"); w, h = g.size
        s.paste(g.crop((w // 2 - GW // 2, h // 2 - 95, w // 2 + GW // 2, h // 2 - 95 + GH)), (x, 330))
        ImageDraw.Draw(s).text((x + 8, 6), ad[v], font=F, fill="white", stroke_width=3, stroke_fill="black")
        if v: ImageDraw.Draw(s).rectangle((x - 3, 0, x - 1, s.height), fill="black")
    return s
im = [kare(f) for f in range(0, 100, 2)]
pal = im[0].quantize(255, dither=0); q = [x.quantize(palette=pal, dither=0) for x in im]
q[0].save(out, save_all=True, append_images=q[1:], duration=70, loop=0); print(len(im), im[0].size, os.path.getsize(out) // 1024, "KB")
im[24].save(sys.argv[2])
