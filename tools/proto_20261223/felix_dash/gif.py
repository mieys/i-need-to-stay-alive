import os, sys
from PIL import Image, ImageDraw, ImageFont
K = os.path.join(os.environ["TEMP"], "felix_dash_kare", sys.argv[1]); D = os.path.dirname(os.path.abspath(__file__))
N = {"0": "ŞU AN", "A": "A  Gölge İzleri", "B": "B  Gölge Kuyruğu", "C": "C  Gölge Şahin", "D": "D  Mürekkep"}
box = (36, 12, 456, 288); w, h = box[2] - box[0], box[3] - box[1]
F, G = ImageFont.truetype("arialbd.ttf", 24), ImageFont.truetype("arialbd.ttf", 34)
def tablo(d, f, alt):
    s = Image.new("RGB", (w * 3, h * 2), "#1b1524"); p = ImageDraw.Draw(s)
    for i, k in enumerate("0ABCD"):
        x, y = i % 3 * w, i // 3 * h
        s.paste(Image.open(f"{K}/{k}_{d}_{f:02d}.png").convert("RGB").crop(box), (x, y))
        p.text((x + 10, y + h - 36), N[k], font=F, fill="#ffb0a0" if k == "0" else "white", stroke_width=3, stroke_fill="black")
    p.text((w * 2.5, h * 1.5), alt, font=G, fill="#bc96f0", anchor="mm")
    p.line([(w, 0), (w, h * 2)], fill="black", width=3); p.line([(w * 2, 0), (w * 2, h * 2)], fill="black", width=3); p.line([(0, h), (w * 3, h)], fill="black", width=3)
    return s
im, du = [], []
def ekle(d, adim, ms, alt):
    fr = list(range(0, 34, adim))
    for f in fr:
        im.append(tablo(d, f, alt)); du.append(ms)
    du[-len(fr)] = 350; du[-1] = 350
for _ in range(2): ekle("sag", 2, 30, "gerçek hız")
ekle("sag", 1, 80, "yavaş")
for _ in range(2): ekle("capraz", 2, 30, "gerçek hız")
ekle("capraz", 1, 80, "yavaş")
pal = tablo("sag", 15, "yavaş").quantize(256, dither=0)
q = [x.quantize(palette=pal, dither=0) for x in im]
o = D + "/out/" + sys.argv[2]
q[0].save(o, save_all=True, append_images=q[1:], duration=du, loop=0, optimize=False)
tablo("sag", 12, "hamle ortası").save(o.replace(".gif", "_kare.png")); print(o, len(im), os.path.getsize(o) // 1024, "KB")
