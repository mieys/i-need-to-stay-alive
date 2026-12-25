"""python sayfa.py KAYNAK oyun|yakin  -> out/ucus_oyunda.gif, out/ucus_yakin.gif"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont
S, W = sys.argv[1], sys.argv[2]
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("assets/fonts/m5x7.ttf", 32)
AD = {"A": "A  KANATLI KOŞU", "B": "B  SÜZÜLME"}


def save(fr, name, ms):
    pal = Image.new("RGB", (fr[0].width, fr[0].height * 3))
    for i, k in enumerate((0, len(fr) // 3, 2 * len(fr) // 3)):
        pal.paste(fr[k], (0, i * fr[0].height))
    pal = pal.quantize(255, method=Image.Quantize.MEDIANCUT)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
    q[0].save(f"{O}/{name}.gif", save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=False)
    print(name, len(fr), os.path.getsize(f"{O}/{name}.gif") // 1024, "KB")


if W == "oyun":
    n = len(glob.glob(S + "/kare/B_*.png"))
    fr = []
    for i in range(0, n):
        im = Image.new("RGB", (960, 420), (34, 26, 22))
        d = ImageDraw.Draw(im)
        for j, k in enumerate("AB"):
            a = Image.open(f"{S}/kare/{k}_{i:03d}.png").convert("RGB")
            im.paste(a.crop((62, 15, 538, 395)), (j * 482, 40))
            d.text((j * 482 + 12, 4), AD[k], font=F, fill=(255, 240, 210))
        fr.append(im)
    save(fr, "ucus_oyunda", 30)
else:
    Z, C = 5, 64
    sh = {k: Image.open(f"{S}/ucus_{k}.png") for k in "AB"}
    fps = {"A": 18.0, "B": 16.0}
    lift = {"A": 2, "B": 6}
    fr = []
    for t in range(48):
        im = Image.new("RGB", (4 * C * Z // 1, 2 * (52 * Z + 36)), (34, 26, 22))
        d = ImageDraw.Draw(im)
        for r, k in enumerate("AB"):
            y0 = r * (52 * Z + 36)
            d.text((10, y0 + 2), AD[k], font=F, fill=(255, 240, 210))
            n = sh[k].width // 96
            f = int(t / 48 * round(48 * 0.04 * fps[k] / n) * n) % n
            for c, row in enumerate((0, 2, 3, 1)):
                cell = Image.new("RGBA", (C, 52), (96, 120, 72, 255))
                ImageDraw.Draw(cell).ellipse((24, 47, 40, 51), fill=(70, 92, 54, 255))
                a = sh[k].crop((f * 96, row * 96, f * 96 + 96, row * 96 + 96))
                full = Image.new("RGBA", (96, 96))
                full.paste(a, (0, -lift[k]))
                cell.alpha_composite(full.crop((16, 15, 80, 67)))
                im.paste(cell.resize((C * Z, 52 * Z), 0).convert("RGB"), (c * C * Z, y0 + 36))
        fr.append(im)
    fr[13].save(O + "/yakin_kontrol.png")
    save(fr, "ucus_yakin", 40)
