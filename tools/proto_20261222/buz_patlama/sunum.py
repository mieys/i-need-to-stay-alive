import glob, os
from PIL import Image, ImageDraw, ImageFont
K = os.path.join(os.environ["TEMP"], "buz_patlama_kare"); D = os.path.dirname(os.path.abspath(__file__))
F = {v: [Image.open(f).convert("RGB") for f in sorted(glob.glob(f"{K}/{v}_*.png"))] for v in "BD"}
W, H = F["B"][0].size; box = (0, int(H*.34), W, int(H*.92))
font = ImageFont.truetype("arialbd.ttf", 30); names = {"B": "YAVAŞLATAN", "D": "DONDURAN"}
def kare(v, i):
    im = F[v][i].crop(box); ImageDraw.Draw(im).text((12, 8), names[v], font=font, fill="white", stroke_width=3, stroke_fill="black"); return im
w, h = kare("B", 0).size
s = Image.new("RGB", (w * 3, h * 2))
for r, v in enumerate("BD"):
    for q, i in enumerate((3, 7, 11)): s.paste(kare(v, i), (q * w, r * h))
s.save(D + "/out/b_kareler.png")
g = []
for i in range(18):
    f = Image.new("RGB", (w, h * 2))
    for r, v in enumerate("BD"): f.paste(kare(v, i), (0, r * h))
    g.append(f.quantize(200, dither=0))
g[0].save(D + "/out/b_hepsi.gif", save_all=True, append_images=g[1:], duration=[50]*17+[450], loop=0)
print(w, h, [len(F[v]) for v in F])
