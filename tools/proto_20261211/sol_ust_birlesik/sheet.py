import os
import sys
from PIL import Image, ImageDraw, ImageFont

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
ROWS = [("simdi", "Şimdi"), ("A", "A - Tek Sütun"), ("B", "B - Geniş Pano"), ("C", "C - Kare Düğmeler"), ("D", "D - Uzun Şerit")]
COLS = [("bekle", "dükkan dolarken"), ("hazir", "dükkan hazır + sandık")]
CW, CH = 680, 270
LW, TH = 230, 40


def font(sz):
    for f in ("C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, sz)
    return ImageFont.load_default()


def main():
    sheet = Image.new("RGB", (LW + CW * len(COLS), TH + CH * len(ROWS)), (24, 20, 16))
    dr = ImageDraw.Draw(sheet)
    f = font(24)
    for j, (_, t) in enumerate(COLS):
        dr.text((LW + j * CW + 12, 8), t, fill=(230, 214, 180), font=f)
    for i, (k, t) in enumerate(ROWS):
        dr.text((12, TH + i * CH + 12), t, fill=(230, 214, 180), font=f)
        for j, (s, _) in enumerate(COLS):
            p = os.path.join(D, "%s_%s.png" % (k, s))
            if os.path.exists(p):
                sheet.paste(Image.open(p).convert("RGB").crop((0, 0, CW, CH)), (LW + j * CW, TH + i * CH))
    out = os.path.join(D, sys.argv[1] if len(sys.argv) > 1 else "ozet.png")
    sheet.save(out)
    print(out)


main()
