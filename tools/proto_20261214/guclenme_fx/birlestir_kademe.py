"""Oyundaki D efektinin kademe renkleri (guclenme_capture.ps1 -Game): python birlestir_kademe.py <kareler> <cikti>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

src, out = Path(sys.argv[1]), Path(sys.argv[2])
NAMES = ["Altın (tek renk)", "Sıradan", "Nadir", "Epik", "Efsanevi"]
font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)


def load(t, i):
    return Image.open(src / f"k{t}_{i:02d}.png").convert("RGB")


def tag(im, text):
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, d.textlength(text, font) + 20, 34), fill=(28, 22, 18))
    d.text((10, 3), text, font=font, fill=(255, 226, 160))


frames = []
for i in range(36):
    cells = []
    for t in range(1, 5):
        im = load(t, i)
        im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        tag(im, NAMES[t])
        cells.append(im)
    w, h = cells[0].size
    s = Image.new("RGB", (w * 2 + 6, h * 2 + 6), (28, 22, 18))
    for k, im in enumerate(cells):
        s.paste(im, ((k % 2) * (w + 6), (k // 2) * (h + 6)))
    frames.append(s)
pal = Image.new("RGB", (frames[0].width, frames[0].height * 4))
for k, i in enumerate((5, 9, 11, 15)):
    pal.paste(frames[i], (0, k * frames[0].height))
pal = pal.quantize(256, dither=Image.Dither.NONE)
q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
q[0].save(out / "D_kademe_renkleri.gif", save_all=True, append_images=q[1:], duration=50, loop=0)
picks = [5, 8, 9, 11, 14, 18]
w, h = load(0, 0).size
st = Image.new("RGB", (w * len(picks), h * 5))
for t in range(5):
    for c, i in enumerate(picks):
        im = load(t, i)
        if c == 0:
            tag(im, NAMES[t])
        st.paste(im, (c * w, t * h))
st.save(out / "D_kademe_kareler.png")
