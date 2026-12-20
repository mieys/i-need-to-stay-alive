"""Kareleri yan yana GIF + kare seridi yapar: python birlestir.py <kare_klasoru> <cikti_klasoru>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

src, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
STYLES = [("sutun", "A  Işık Sütunu"), ("halka", "B  Yükselen Halkalar"), ("sarmal", "C  Altın Sarmal"), ("toplanma", "D  Güç Toplama")]
N = 36
font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)


def load(s, i, w=None):
    im = Image.open(src / f"{s}_{i:02d}.png").convert("RGB")
    return im if w is None else im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


def tag(im, text):
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, d.textlength(text, font) + 20, 34), fill=(28, 22, 18))
    d.text((10, 3), text, font=font, fill=(255, 226, 160))


frames = []
for i in range(N):
    ims = [load(s, i) for s, _ in STYLES]
    ims = [im.resize((im.width * 2, im.height * 2), Image.NEAREST) for im in ims]
    for im, (_, n) in zip(ims, STYLES):
        tag(im, n)
    w, h = ims[0].size
    sheet = Image.new("RGB", (w * 2 + 6, h * 2 + 6), (28, 22, 18))
    for k, im in enumerate(ims):
        sheet.paste(im, ((k % 2) * (w + 6), (k // 2) * (h + 6)))
    frames.append(sheet)
pal = Image.new("RGB", (frames[0].width, frames[0].height * 3))
for k, i in enumerate((3, 9, 13)):
    pal.paste(frames[i], (0, k * frames[0].height))
pal = pal.quantize(256, dither=Image.Dither.NONE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
q[0].save(out / "guclenme_4stil.gif", save_all=True, append_images=q[1:], duration=50, loop=0)

picks = [2, 5, 8, 11, 14, 18]
w = 300
h = load("sutun", 0, w).height
strip = Image.new("RGB", (w * len(picks), h * 4))
for r, (s, n) in enumerate(STYLES):
    for c, i in enumerate(picks):
        strip.paste(load(s, i, w), (c * w, r * h))
strip.save(out / "guclenme_kareler.png")
t = [src / f"halka_t{i}_09.png" for i in range(4)]
if all(p.exists() for p in t):
    row = Image.new("RGB", (w * 4, h))
    for i, p in enumerate(t):
        row.paste(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS), (i * w, 0))
    row.save(out / "guclenme_kademe_rengi.png")
print(frames[0].size, (out / "guclenme_4stil.gif").stat().st_size)
