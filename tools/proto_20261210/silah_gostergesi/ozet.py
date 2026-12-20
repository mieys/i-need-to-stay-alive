import os
from PIL import Image, ImageDraw, ImageFont
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
F = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/fonts/m5x7.ttf"), 32)
BOTTOM = (560, 790, 1360, 1080)
TOP = (0, 40, 800, 330)
ITEMS = [("ŞU AN - silah göstergesi yok", "simdi", BOTTOM),
	("A - Sol Kanat (eşya panelinin aynası)", "A", BOTTOM),
	("B - Üst Raf (portrenin üstünde)", "B", BOTTOM),
	("C - Köşe Listesi (ad + seviye)", "C", TOP),
	("D - Eşya Paneline Ek Sütun", "D", BOTTOM)]
W, H, T = 800, 290, 44
sheet = Image.new("RGB", (W * 2 + 12, (H + T) * 3 + 24), (20, 13, 8))
dr = ImageDraw.Draw(sheet)
for i, (title, name, box) in enumerate(ITEMS):
	x, y = (i % 2) * (W + 12), (i // 2) * (H + T + 12)
	im = Image.open(os.path.join(D, name + ".png")).convert("RGB").crop(box).crop((0, 0, W, H))
	dr.text((x + 8, y + 4), title, font=F, fill=(243, 230, 204))
	sheet.paste(im, (x, y + T))
x, y = W + 12, 2 * (H + T + 12)
for k, line in enumerate(["Hepsinde aynı hücre: eşya yuvası görünüşü,", "sağ altta silah seviyesi (1-5).", "Talon Ayna Formu (6 silah):", "A/D ikinci sütun, B ikinci sıra, C 6 satır."]):
	dr.text((x + 8, y + 20 + k * 36), line, font=F, fill=(196, 176, 144))
sheet.save(os.path.join(D, "ozet.png"))
print(sheet.size)
