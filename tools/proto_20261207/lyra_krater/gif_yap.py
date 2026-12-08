#!/usr/bin/env python3
"""cek.ps1 karelerinden onizleme GIF'leri: out/krater_4lu.png (duran karsilastirma), out/krater_<V>.gif, out/lyra_poz.gif"""
import os
from PIL import Image, ImageDraw, ImageFont

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
NAMES = {"0": "ŞİMDİKİ", "A": "A  Kor Çatlakları", "B": "B  Gömülü Meteor", "C": "C  Alev Çemberi", "D": "D  Soğuyan Lav"}


def label(im, txt):
    d = ImageDraw.Draw(im)
    w = d.textlength(txt, font=F)
    d.rectangle((8, 8, 24 + w, 42), fill=(28, 22, 34))
    d.text((16, 10), txt, font=F, fill=(255, 236, 190))
    return im


def save(frames, name, ms=50):
    pal = Image.new("RGB", (frames[0].width, frames[0].height * 3))
    for k, q in enumerate((0.25, 0.5, 0.9)):
        pal.paste(frames[int(len(frames) * q)], (0, k * frames[0].height))
    pal = pal.quantize(255, dither=Image.Dither.NONE)
    out = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    p = os.path.join(D, name)
    out[0].save(p, save_all=True, append_images=out[1:], duration=ms, loop=0, optimize=False)
    print(name, frames[0].size, os.path.getsize(p) // 1024, "KB")


def cell(v, i):
    return Image.open(os.path.join(D, "k%s_%03d.png" % (v, i))).convert("RGB").crop((120, 110, 1180, 720))


if __name__ == "__main__":
    still = Image.new("RGB", (1070 * 2 - 10, 620 * 2 - 10), (28, 22, 34))
    for k, v in enumerate("ABCD"):
        still.paste(label(cell(v, 72), NAMES[v]), ((k % 2) * 1070, (k // 2) * 620))
    still.save(os.path.join(D, "krater_4lu.png"))
    for v in "0ABCD":
        save([label(cell(v, i), NAMES[v]) for i in range(0, 144)], "krater_%s.gif" % ("0_simdiki" if v == "0" else v))
    poz = [Image.open(os.path.join(D, "poz", "poz_%03d.png" % i)).convert("RGB").crop((640, 220, 1920, 700)) for i in range(0, 66)]
    save(poz, "lyra_poz.gif")
