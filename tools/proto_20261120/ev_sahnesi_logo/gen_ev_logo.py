# Fragman sonu ev sahnesi (Desktop/wI5yoAqN7IvRrr3Kj4SUog.mp4) uzerine Potpourri logosu: 2 yerlesim prototipi.
# A Ortada Buyuk (sahne yumusak koyulasir) / B Siyah Bosluklarda (ust bant logo, alt bant wishlist; sahne acik)
# Cikti: out/A.png, out/B.png, out/ozet.png. Fragmana BAGLI DEGIL.
import os, subprocess, sys

from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(PROJ, "tools", "fragman"))
import trailer_build as tb  # noqa: E402

SRC = sys.argv[1] if len(sys.argv) > 1 else r"C:\Users\perva\Desktop\wI5yoAqN7IvRrr3Kj4SUog.mp4"
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
W, H = 1920, 1080
END = tb.load_config()["end_card"]
raw = subprocess.run([tb.ffmpeg_exe(), "-v", "error", "-ss", "10", "-i", SRC, "-frames:v", "1",
                      "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
scene = Image.frombytes("RGB", (W, H), raw).convert("RGBA")
lg0 = Image.open(os.path.join(PROJ, "assets/ui/ana_menu/logo_potpourri.png")).convert("RGBA")


def logo(k):
    return lg0.resize((lg0.width * k, lg0.height * k), Image.NEAREST)


def soft_shadow(img, lg, x, y, a=150, blur=10):
    sh = Image.new("RGBA", lg.size, (15, 10, 6, 0))
    sh.putalpha(lg.getchannel("A").point(lambda v: int(v * a / 255)))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur)), (x + 6, y + 10))


def radial(ac, ae, rx, ry):
    small = Image.new("L", (192, 108))
    px = small.load()
    for yy in range(108):
        for xx in range(192):
            t = min(1.0, (((xx - 95.5) / (96 * rx)) ** 2 + ((yy - 53.5) / (54 * ry)) ** 2) ** 0.5)
            t = t * t * (3 - 2 * t)
            px[xx, yy] = int(ac + (ae - ac) * t)
    lay = Image.new("RGBA", (W, H), (10, 6, 3, 0))
    lay.putalpha(small.resize((W, H), Image.BICUBIC))
    return lay


# A - Ortada Buyuk: onceki bitis kartinin duzeni, sahne arkada yasiyor
A = scene.copy()
A.alpha_composite(radial(150, 30, 0.5, 0.55))
lg = logo(12)
y = 330
soft_shadow(A, lg, W // 2 - lg.width // 2, y)
A.alpha_composite(lg, (W // 2 - lg.width // 2, y))
b = tb.text_block(tb.parse_markup(END["tagline"], tb.DIM), 3)
A.alpha_composite(b, (W // 2 - b.width // 2, y + lg.height + 22))
y += lg.height + 22 + b.height + 90
b = tb.text_block(tb.parse_markup(END["line1"]), 5)
A.alpha_composite(b, (W // 2 - b.width // 2, y))
y += b.height + 30
b = tb.text_block(tb.parse_markup(END["line2"], tb.DIM), 4)
A.alpha_composite(b, (W // 2 - b.width // 2, y))

# B - Siyah Bosluklarda: ust bant (0-108) logo x6, alt bant (996-1080) tek satir
B = scene.copy()
lg = logo(6)
B.alpha_composite(lg, (W // 2 - lg.width // 2, (108 - lg.height) // 2))
b = tb.text_block(tb.parse_markup(END["tagline"], tb.DIM), 2)
# logo yaninda yer yok: alt bandin solunda slogan, ortasinda wishlist, saginda tarih
row = [tb.text_block(tb.parse_markup(END["tagline"], tb.DIM), 3),
       tb.text_block(tb.parse_markup(END["line1"]), 4),
       tb.text_block(tb.parse_markup(END["line2"], tb.DIM), 3)]
cy = 996 + (84 // 2)
B.alpha_composite(row[0], (60, cy - row[0].height // 2))
B.alpha_composite(row[1], (W // 2 - row[1].width // 2, cy - row[1].height // 2))
B.alpha_composite(row[2], (W - 60 - row[2].width, cy - row[2].height // 2))

A.convert("RGB").save(os.path.join(OUT, "A.png"))
B.convert("RGB").save(os.path.join(OUT, "B.png"))
sheet = Image.new("RGB", (W, H + 8), (60, 20, 60))
sheet.paste(A.convert("RGB").resize((960, 540), Image.LANCZOS), (0, 0))
sheet.paste(B.convert("RGB").resize((960, 540), Image.LANCZOS), (960, 0))
for i, t in enumerate(["A - Ortada Buyuk", "B - Siyah Bosluklarda"]):
    tb_ = tb.text_block([(t, tb.TEXT)], 3)
    sheet.paste(tb_, (i * 960 + 10, 560), tb_)
sheet = sheet.crop((0, 0, W, 640))
sheet.save(os.path.join(OUT, "ozet.png"))
print("ok")
