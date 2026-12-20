import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

SP = os.path.dirname(os.path.abspath(__file__))
ROOT = r"C:/Users/perva/Desktop/I need to stay alive/I need to stay alive"
PAK = r"C:/Users/perva/Desktop/Arşiv/harita tasarım/Harita içerikleri"
SHEETS = {
    "lib": PAK + "/Kutuphane Envanteri Assetleri/Tiled_files/Interior_objects.png",
    "smith": PAK + "/tüccar/Tiled_files/House_interior_objects.png",
    "tav": ROOT + "/harita/Ev içi/Taverna_esyalari.png",
    "io": ROOT + "/harita/Ev içi/Interior_objects.png",
}
_c = {}


def cut(sheet, x0, y0, x1, y1):
    if sheet not in _c:
        _c[sheet] = Image.open(SHEETS[sheet]).convert("RGBA")
    im = _c[sheet].crop((x0, y0, x1, y1))
    bb = im.getbbox()
    return im.crop(bb)


def cuts():
    return {
        "masa_murekkep": cut("lib", 556, 283, 612, 315),
        "masa_bos": cut("lib", 556, 355, 612, 380),
        "masa_kitap": cut("lib", 236, 20, 292, 48),
        "sandalye": cut("lib", 163, 252, 180, 272),
        "kure": cut("lib", 6, 345, 40, 378),
        "hali_kirmizi": cut("lib", 297, 343, 417, 368),
        "tez_uzun": cut("smith", 447, 131, 496, 160),
        "tez_duz": cut("smith", 496, 133, 546, 160),
        "ors": cut("smith", 540, 62, 590, 95),
        "kilic_kalkan": cut("smith", 256, 180, 286, 208),
        "balta_kalkan": cut("smith", 321, 180, 355, 208),
        "cekic_raf": cut("smith", 276, 128, 300, 174),
        "kutuk_yigin": cut("smith", 122, 138, 172, 176),
        "harita1": cut("tav", 4, 247, 50, 268),
        "harita2": cut("tav", 58, 250, 108, 272),
        "harita3": cut("tav", 170, 247, 218, 270),
        "tez_u": cut("tav", 128, 34, 290, 92),
        "masa_yuvarlak": cut("tav", 235, 103, 262, 130),
        "tabure": cut("tav", 34, 94, 46, 108),
        "uzun_masa": cut("tav", 277, 116, 330, 142),
        "hali_mor": cut("tav", 246, 191, 332, 242),
        "fici": cut("tav", 0, 207, 24, 236),
        "masa_io": cut("io", 196, 14, 236, 45),
    }


def contact(s):
    W = 900
    out = Image.new("RGBA", (W, 900), (60, 66, 80, 255))
    d = ImageDraw.Draw(out)
    x = y = 4
    rowh = 0
    for n, im in s.items():
        big = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
        if x + max(big.width, 90) > W:
            x, y, rowh = 4, y + rowh + 18, 0
        out.alpha_composite(big, (x, y + 12))
        d.text((x, y), "%s %dx%d" % (n, im.width, im.height), fill=(255, 255, 0, 255))
        x += max(big.width, 90) + 10
        rowh = max(rowh, big.height + 12)
    out.crop((0, 0, W, min(900, y + rowh + 6))).save(SP + "/kesim.png")



def splice(im, a, b):
    out = Image.new("RGBA", (a + im.width - b, im.height))
    out.alpha_composite(im.crop((0, 0, a, im.height)), (0, 0))
    out.alpha_composite(im.crop((b, 0, im.width, im.height)), (a, 0))
    return out


def widen(im, w, h):
    mid = im.width // 2
    out = Image.new("RGBA", (w, im.height))
    out.paste(im.crop((0, 0, mid, im.height)), (0, 0))
    x = mid
    while x < w - (im.width - mid):
        n = min(8, w - (im.width - mid) - x)
        out.paste(im.crop((mid - 8, 0, mid - 8 + n, im.height)), (x, 0))
        x += n
    out.paste(im.crop((mid, 0, im.width, im.height)), (w - (im.width - mid), 0))
    cut_y = 10
    tall = Image.new("RGBA", (w, h))
    tall.paste(out.crop((0, 0, w, cut_y)), (0, 0))
    y = cut_y
    while y < cut_y + (h - im.height):
        n = min(5, cut_y + (h - im.height) - y)
        tall.paste(out.crop((0, 5, w, 5 + n)), (0, y))
        y += n
    tall.paste(out.crop((0, cut_y, w, im.height)), (0, y))
    return tall


def load_bg():
    d = ROOT + "/tools/hamam_ev/out/hamam_ev_ici"
    lit = Image.open(d + "_gunduz.png").convert("RGB").resize((544, 256), Image.NEAREST)
    raw = Image.open(d + ".png").convert("RGB").resize((544, 256), Image.NEAREST)
    bl = lambda im: np.asarray(im.filter(ImageFilter.GaussianBlur(6)), np.float32)
    ratio = np.clip((bl(lit) + 1) / (bl(raw) + 1), 0.3, 1.7)
    return lit.convert("RGBA"), ratio


class Scene:
    def __init__(self, bg, ratio):
        self.lit = bg
        self.ratio = ratio
        self.items = []

    def put(self, im, cx, bottom, z=None):
        self.items.append((z if z is not None else bottom, "px", im, cx - im.width // 2, bottom - im.height))

    def char(self, name, cx, feet, face="down", z=None):
        rows = {"down": 0, "left": 1, "right": 2, "up": 3}
        sh = Image.open(ROOT + "/assets/characters/%s/sheets/idle.png" % name).convert("RGBA")
        f = sh.crop((0, rows[face] * 48, 48, rows[face] * 48 + 48))
        f = f.crop(f.getbbox())
        self.items.append((z if z is not None else feet, "ch", f, cx, feet))

    def render(self, scale, box):
        base = self.lit.resize((544 * scale, 256 * scale), Image.NEAREST)
        big_r = np.asarray(Image.fromarray((self.ratio * 128).clip(0, 255).astype(np.uint8)).resize((544 * scale, 256 * scale), Image.BILINEAR), np.float32) / 128
        for z, kind, im, x, y in sorted(self.items, key=lambda t: t[0]):
            layer = Image.new("RGBA", base.size)
            if kind == "px":
                layer.paste(im.resize((im.width * scale, im.height * scale), Image.NEAREST), (x * scale, (y - 32) * scale))
            else:
                k = 31.0 / im.height * scale
                c = im.resize((round(im.width * k), round(im.height * k)), Image.NEAREST)
                sh = Image.new("RGBA", base.size)
                ImageDraw.Draw(sh).ellipse(((x - 7) * scale, (y - 35) * scale, (x + 7) * scale, (y - 30) * scale), fill=(20, 10, 12, 90))
                base.alpha_composite(sh)
                layer.paste(c, (x * scale - c.width // 2, (y - 32) * scale - c.height))
            a = np.asarray(layer, np.float32).copy()
            a[..., :3] = np.clip(a[..., :3] * big_r, 0, 255)
            base.alpha_composite(Image.fromarray(a.astype(np.uint8), "RGBA"))
        x0, y0, x1, y1 = box
        return base.crop((x0 * scale, (y0 - 32) * scale, x1 * scale, (y1 - 32) * scale))


def build():
    s = cuts()
    bg, ratio = load_bg()
    mum = Image.open(ROOT + "/harita/Ev içi/Candles.png").convert("RGBA").crop((0, 0, 16, 32))
    mum = mum.crop(mum.getbbox())
    u = s["tez_u"].copy()
    u.paste((0, 0, 0, 0), (14, 0, 144, 29))
    u = splice(u, 45, 113)
    out = []

    a = Scene(bg, ratio)
    a.put(splice(s["hali_mor"], 36, 48), 483, 172, z=1)
    a.put(s["kilic_kalkan"], 480, 66, z=106)
    table = widen(s["tez_duz"], 80, 34)
    a.put(table, 481, 153)
    a.put(s["harita1"], 467, 140, z=154)
    a.put(s["harita3"].crop((0, 0, 17, 19)), 504, 149, z=155)
    a.put(mum, 517, 132, z=156)
    a.put(s["sandalye"], 481, 130, z=110)
    a.put(s["fici"], 449, 120)
    a.char("demirci", 479, 176, "up")
    out.append(("A  Savaş Masası", a))

    b = Scene(bg, ratio)
    b.put(splice(s["hali_kirmizi"], 40, 79), 484, 164, z=1)
    b.put(s["masa_murekkep"], 476, 150)
    b.put(s["kure"], 515, 148)
    b.put(mum, 497, 130, z=152)
    b.put(s["balta_kalkan"], 480, 66, z=106)
    b.char("demirci", 476, 168, "up")
    out.append(("B  Kâhya Yazıhanesi", b))

    c = Scene(bg, ratio)
    c.put(s["cekic_raf"], 517, 118)
    c.put(s["tez_duz"], 467, 148)
    c.put(s["tez_uzun"], 510, 148)
    c.put(s["harita2"], 467, 140, z=150)
    c.put(cut("smith", 594, 62, 624, 95), 512, 180)
    c.put(mum, 489, 128, z=151)
    c.char("demirci", 484, 167, "up")
    out.append(("C  Usta Tezgâhı", c))

    d = Scene(bg, ratio)
    d.char("demirci", 481, 147, "down", z=147)
    d.put(u, 481, 166, z=160)
    d.put(s["harita1"], 468, 154, z=161)
    d.put(mum, 512, 150, z=162)
    d.put(s["kure"], 515, 112, z=112)
    out.append(("D  Komuta Tezgâhı", d))
    return out


if __name__ == "__main__":
    contact(cuts())
    panels = build()
    SC, box = 5, (400, 44, 544, 204)
    pw, ph = (box[2] - box[0]) * SC, (box[3] - box[1]) * SC
    sheet = Image.new("RGB", (pw * 2 + 12, (ph + 48) * 2 + 12), (24, 18, 20))
    font = ImageFont.truetype(ROOT + "/assets/fonts/m5x7.ttf", 48) if os.path.exists(ROOT + "/assets/fonts/m5x7.ttf") else ImageFont.truetype("arialbd.ttf", 30)
    d = ImageDraw.Draw(sheet)
    for i, (name, sc) in enumerate(panels):
        x, y = (i % 2) * (pw + 12), (i // 2) * (ph + 60)
        d.text((x + 10, y), name, fill=(246, 214, 150), font=font)
        sheet.paste(sc.render(SC, box).convert("RGB"), (x, y + 48))
    os.makedirs(ROOT + "/tools/proto_20261220/yonetim_masasi", exist_ok=True)
    open(ROOT + "/tools/proto_20261220/.gdignore", "w").close()
    sheet.save(ROOT + "/tools/proto_20261220/yonetim_masasi/masa_4_prototip.png")
    for i, (name, sc) in enumerate(panels):
        sc.render(4, (16, 32, 544, 288)).convert("RGB").save(ROOT + "/tools/proto_20261220/yonetim_masasi/oda_%s.png" % "ABCD"[i])
    print(sheet.size)
