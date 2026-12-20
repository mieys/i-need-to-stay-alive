import os
from PIL import Image, ImageDraw, ImageFont
H0 = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(H0, "out")
F = ImageFont.truetype(os.path.join(H0, "../../../assets/fonts/m5x7.ttf"), 32)
BOX = (440, 790, 1360, 1080)
W, H, T, G = BOX[2] - BOX[0], BOX[3] - BOX[1], 44, 12
COLS = [("B2 - Kalkan Boyu Raf", "B2"), ("B3 - İnce Raf", "B3")]
ROWS = [("3 silah", ""), ("stat penceresi açık", "_stat"), ("2 silah (boş yuva)", "_iki")]
sheet = Image.new("RGB", (W * 2 + G, (H + T) * 3 + G * 2), (20, 13, 8))
dr = ImageDraw.Draw(sheet)
for c, (ct, cn) in enumerate(COLS):
	for r, (rt, rn) in enumerate(ROWS):
		x, y = c * (W + G), r * (H + T + G)
		dr.text((x + 8, y + 4), "%s  |  %s" % (ct, rt), font=F, fill=(243, 230, 204))
		sheet.paste(Image.open(os.path.join(D, cn + rn + ".png")).convert("RGB").crop(BOX), (x, y + T))
sheet.save(os.path.join(D, "ozet_raf.png"))
print(sheet.size)
