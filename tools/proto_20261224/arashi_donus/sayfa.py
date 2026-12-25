"""python sayfa.py KARE_KLASORU SPIN_KLASORU CIKTI_KLASORU  -> donus_oyunda.gif + donus_yakin.gif + kontrol.png"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont
K, S, O = sys.argv[1:4]
AD = {"0": "ŞU ANKİ", "A": "A  KASIRGA TEKMESİ", "B": "B  TOPAÇ", "C": "C  ALÇAK SAVURMA"}
FPS = {"A": 30.0, "B": 36.0, "C": 30.0}
font = ImageFont.truetype("assets/fonts/m5x7.ttf", 32)
n = len(glob.glob(K + "/A_*.png"))
def baslik(im, w):
    d = ImageDraw.Draw(im)
    for i, k in enumerate(AD):
        d.text((i * w + 10, 4), AD[k], font=font, fill=(255, 240, 210))
kare = []
for f in range(n):
    ims = [Image.open(f"{K}/{k}_{f:02d}.png").convert("RGB") for k in AD]
    w, h = ims[0].size
    im = Image.new("RGB", (w * 4, h + 40), (34, 26, 22))
    for i, a in enumerate(ims):
        im.paste(a, (i * w, 40))
    baslik(im, w)
    kare.append(im)
kare[0].save(O + "/donus_oyunda.gif", save_all=True, append_images=kare[1:], duration=30, loop=0)
from PIL import ImageOps
sh = Image.new("RGB", (kare[0].width, kare[0].height * 3))
for j, f in enumerate((2, n // 3, n - 5)):
    sh.paste(kare[f], (0, j * kare[0].height))
sh.save(O + "/kontrol.png")
cur = Image.open("assets/characters/arashi/sheets/spin.png").convert("RGBA")
sets = {"0": ([cur.crop((i * 48, 0, i * 48 + 48, 48)) for i in range(4)], 18.0)}
for k in "ABC":
    a = Image.open(f"{S}/spin_{k}.png")
    sets[k] = ([a.crop((i * 96, 0, i * 96 + 96, 96)) for i in range(a.width // 96)], FPS[k])
y = []
W, Z = 60, 5
for f in range(80):
    im = Image.new("RGBA", (W * Z * 4, 56 * Z + 40), (96, 120, 88, 255))
    for i, k in enumerate(AD):
        fr, fps = sets[k]
        a = fr[int(f * 0.03 * fps + 1e-6) % len(fr)]
        c = Image.new("RGBA", (96, 96)); c.alpha_composite(a, ((96 - a.width) // 2, (96 - a.height) // 2))
        im.alpha_composite(c.crop((18, 17, 78, 73)).resize((W * Z, 56 * Z), 0), (i * W * Z, 40))
    im = im.convert("RGB"); ImageDraw.Draw(im).rectangle((0, 0, im.width, 39), fill=(34, 26, 22)); baslik(im, W * Z); y.append(im)
y[0].save(O + "/donus_yakin.gif", save_all=True, append_images=y[1:], duration=30, loop=0)
