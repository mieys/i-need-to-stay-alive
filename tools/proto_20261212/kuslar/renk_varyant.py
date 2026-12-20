import colorsys
import math
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "kaynak", "savas_kusu.png")
OUT = os.path.join(HERE, "out")


def luma(c):
	return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def is_red(c):
	h, s, v = colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)
	hd = h * 360.0
	return s > 0.45 and v > 0.3 and (hd <= 16.0 or hd >= 340.0)


def desat(c, k):
	y = luma(c)
	return tuple(y + (x - y) * k for x in c)


def yiq_turn(c, deg, k):
	r, g, b = [x / 255.0 for x in c]
	y = 0.299 * r + 0.587 * g + 0.114 * b
	i = 0.596 * r - 0.274 * g - 0.322 * b
	q = 0.211 * r - 0.523 * g + 0.312 * b
	a = math.radians(deg)
	i2 = (i * math.cos(a) - q * math.sin(a)) * k
	q2 = (i * math.sin(a) + q * math.cos(a)) * k
	r2 = y + 0.956 * i2 + 0.621 * q2
	g2 = y - 0.272 * i2 - 0.647 * q2
	b2 = y - 1.106 * i2 + 1.703 * q2
	return (r2 * 255.0, g2 * 255.0, b2 * 255.0)


VARIANTS = {
	"a_soluk": lambda c: desat(c, 0.6),
	"b_bordo": lambda c: tuple(x * 0.8 for x in desat(c, 0.78)),
	"c_kiremit": lambda c: yiq_turn(c, -14.0, 0.62),
}


def recolor(im, fn):
	out = im.copy()
	px = out.load()
	for y in range(out.height):
		for x in range(out.width):
			r, g, b, a = px[x, y]
			if a == 0 or not is_red((r, g, b)):
				continue
			n = fn((r, g, b))
			px[x, y] = tuple(max(0, min(255, int(round(v)))) for v in n) + (a,)
	return out


def main():
	os.makedirs(OUT, exist_ok=True)
	src = Image.open(SRC).convert("RGBA")
	sheets = {"0_asil": src}
	for name, fn in VARIANTS.items():
		sheets[name] = recolor(src, fn)
		sheets[name].save(os.path.join(OUT, "renk_%s.png" % name))
	cells = [(0, 3), (1, 3), (1, 7), (0, 6)]
	scale = 4
	w = len(cells) * 32 * scale
	h = 32 * scale
	board = Image.new("RGBA", (w, h * len(sheets)), (58, 92, 58, 255))
	for row, (name, sh) in enumerate(sheets.items()):
		for col, (cx, cy) in enumerate(cells):
			cell = sh.crop((cx * 32, cy * 32, cx * 32 + 32, cy * 32 + 32)).resize((32 * scale, 32 * scale), Image.NEAREST)
			board.alpha_composite(cell, (col * 32 * scale, row * h))
	board.save(os.path.join(OUT, "renk_karsilastirma.png"))
	if len(sys.argv) > 2 and sys.argv[1] == "--uygula":
		sheets[sys.argv[2]].save(sys.argv[3])


if __name__ == "__main__":
	main()
