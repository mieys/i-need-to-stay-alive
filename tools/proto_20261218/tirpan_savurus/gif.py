import sys
from PIL import Image, ImageDraw, ImageFont
T, OUT = sys.argv[1:3]
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
BOX = (740, 380, 1180, 680)


def fr(v, i):
    return Image.open("%s/tirpan_savurus_%s/f%08d.png" % (T, v, i)).convert("RGB").crop(BOX)


def tag(im, s):
    d = ImageDraw.Draw(im)
    d.text((12, 8), s, font=F, fill=(255, 255, 255), stroke_width=3, stroke_fill=(20, 24, 16))
    return im


def save(fs, name, cs):
    w, h = fs[0].size
    mos = Image.new("RGB", (w, h * 3))
    for k, i in enumerate((len(fs) // 6, len(fs) // 3, len(fs) * 3 // 4)):
        mos.paste(fs[i], (0, h * k))
    pal = mos.quantize(256, method=Image.Quantize.MEDIANCUT, dither=0)
    q = [f.quantize(palette=pal, dither=0) for f in fs]
    q[0].save(OUT + "/" + name, save_all=True, append_images=q[1:], duration=cs * 10, loop=0)
    print(name, fs[0].size, len(fs))


real = [int(k * 1.2) for k in range(int(62 / 1.2), int(208 / 1.2))]
save([tag(fr("yeni", i).resize((880, 600), 0), "YENİ - gerçek hız") for i in real], "yeni_oyun_hizi.gif", 2)
slow = list(range(66, 94)) + list(range(162, 196))
fs = []
for i in slow:
    im = Image.new("RGB", (884, 300), (20, 24, 16))
    im.paste(tag(fr("eski", i), "ŞU AN"), (0, 0)); im.paste(tag(fr("yeni", i), "YENİ"), (444, 0))
    fs.append(im)
save(fs, "eski_yeni_yavas.gif", 7)
pick = [72, 74, 75, 76, 78, 82]
st = Image.new("RGB", (440 * 3, 300 * 4))
for k, i in enumerate(pick + [p + 100 for p in pick]):
    st.paste(fr("yeni", min(208, i)), ((k % 3) * 440, (k // 3) * 300))
st.save(OUT + "/yeni_kareler.png")
