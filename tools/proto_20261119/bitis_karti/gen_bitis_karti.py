# Fragman bitis karti (Potpourri + Wishlist) icin 4 arka plan prototipi.
# A Kamp Sahnesi (ana menu nehir_kamp) / B Bulanik Oyun Karesi / C Ahsap Levha (UI R2 damar) / D Acik Parsomen
# Cikti: out/A..D.png (1920x1080) + out/ozet.png (2x2, 1920x1080). Oyuna/fragmana BAGLI DEGIL.
import os, subprocess, sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(PROJ, "tools", "fragman"))
import trailer_build as tb  # noqa: E402

OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
W, H = 1920, 1080
CFG = tb.load_config()
END = CFG["end_card"]


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


ACCENT_COL = [tb.ACCENT]  # D'de acik zeminde koyu altin


def block(text, k, base, outline, shadow=True):
    """tb.text_block'un dis hat + vurgu rengi secilebilen kopyasi."""
    segs = [(p, ACCENT_COL[0] if i % 2 else base) for i, p in enumerate(text.split("*")) if p] or [(" ", base)]
    lines = tb._wrap(segs, 1500 / k)
    lh, pad = 11, 2
    bw = int(max(tb._seg_width(l) for l in lines)) + pad * 2 + 1
    bh = lh * len(lines) + pad * 2
    txt = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    d = ImageDraw.Draw(txt)
    d.fontmode = "1"
    for i, ln in enumerate(lines):
        x = int(round(pad + (bw - pad * 2 - tb._seg_width(ln)) / 2))
        for t, c in ln:
            d.text((x, pad + i * lh - 4), t, font=tb.FONT, fill=c)
            x += int(round(tb.FONT.getlength(t)))
    out = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    if outline:
        sil = Image.new("RGBA", (bw, bh), outline)
        offs = [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]
        if shadow:
            offs += [(1, 2), (2, 2), (0, 2)]
        for dx, dy in offs:
            out.paste(sil, (dx, dy), txt.getchannel("A"))
    out.alpha_composite(txt)
    return out.resize((bw * k, bh * k), Image.NEAREST)


def logo(k=12):
    lg = Image.open(os.path.join(PROJ, "assets/ui/ana_menu/logo_potpourri.png")).convert("RGBA")
    return lg.resize((lg.width * k, lg.height * k), Image.NEAREST)


def layout(bg, tag_col, tag_out, l1_col, l1_out, l2_col, l2_out, logo_shadow=None):
    img = bg.convert("RGBA")
    lg = logo()
    y = 340
    if logo_shadow:  # yumusak golge: logo acik zeminde havada durmasin
        sh = Image.new("RGBA", lg.size, logo_shadow)
        sh.putalpha(lg.getchannel("A").point(lambda a: int(a * logo_shadow[3] / 255)))
        sh = sh.filter(ImageFilter.GaussianBlur(10))
        img.alpha_composite(sh, (W // 2 - lg.width // 2 + 6, y + 12))
    img.alpha_composite(lg, (W // 2 - lg.width // 2, y))
    b = block(END.get("tagline", ""), tb.size_k(END.get("size0", 3)), tag_col, tag_out, shadow=False)
    img.alpha_composite(b, (W // 2 - b.width // 2, y + lg.height + 22))
    y += lg.height + 22 + b.height + 90
    b = block(END["line1"], tb.size_k(END.get("size1", 5)), l1_col, l1_out)
    img.alpha_composite(b, (W // 2 - b.width // 2, y))
    y += b.height + 30
    b = block(END["line2"], tb.size_k(END.get("size2", 4)), l2_col, l2_out)
    img.alpha_composite(b, (W // 2 - b.width // 2, y))
    return img.convert("RGB")


def radial(alpha_center, alpha_edge, rx=0.55, ry=0.6, color=(0, 0, 0)):
    """Yumusak eliptik katman (basamaksiz): merkezde alpha_center, kenarda alpha_edge."""
    small = Image.new("L", (192, 108))
    px = small.load()
    for yy in range(108):
        for xx in range(192):
            dx = (xx - 95.5) / (96 * rx)
            dy = (yy - 53.5) / (54 * ry)
            t = min(1.0, (dx * dx + dy * dy) ** 0.5)
            t = t * t * (3 - 2 * t)
            px[xx, yy] = int(round(alpha_center + (alpha_edge - alpha_center) * t))
    m = small.resize((W, H), Image.BICUBIC)
    lay = Image.new("RGBA", (W, H), color + (0,))
    lay.putalpha(m)
    return lay


TEXT, DIM, ACCENT = tb.TEXT, tb.DIM, tb.ACCENT
OUTL = tb.OUTLINE

# A - Kamp Sahnesi: ana menunun nehir kampi (384x216 x5), ortada yumusak koyulasma
camp = Image.open(os.path.join(PROJ, "assets/ui/ana_menu/nehir_kamp.png")).convert("RGBA")
base = Image.new("RGBA", camp.size, (0, 0, 0, 255))
base.alpha_composite(camp)
bgA = base.resize((W, H), Image.NEAREST)
bgA.alpha_composite(radial(165, 40, 0.5, 0.62))
A = layout(bgA, DIM, OUTL, TEXT, OUTL, TEXT, OUTL, logo_shadow=(20, 15, 10, 150))

# B - Bulanik Oyun Karesi: fragmandan parlak yesil sahne (imlecsiz kopya), bulanik + hafif koyu
import glob  # noqa: E402
cands = sorted(glob.glob(os.path.join(tb.WORK, "clean_v*.mp4")), key=os.path.getmtime)
src = cands[-1] if cands else CFG["source"]  # imlecsiz kopya (kaynak tasinmis olabilir)
raw = subprocess.run([tb.ffmpeg_exe(), "-v", "error", "-ss", "58.0", "-i", src, "-frames:v", "1",
                      "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
bgB = Image.frombytes("RGB", (W, H), raw).filter(ImageFilter.GaussianBlur(18)).convert("RGBA")
bgB.alpha_composite(Image.new("RGBA", (W, H), (25, 18, 10, 70)))
bgB.alpha_composite(radial(90, 30, 0.6, 0.65))
B = layout(bgB, DIM, OUTL, TEXT, OUTL, TEXT, OUTL, logo_shadow=(20, 15, 10, 150))

# C - Ahsap Levha: UI paneli rengi + R2 "Kabartma Damar" dokusu + oyma cerceve (pixel_box kabartma gibi)
grain = Image.open(os.path.join(PROJ, "assets/ui/panel_doku/ahsap_damar.png")).convert("RGBA")
grain = grain.resize((grain.width * 2, grain.height * 2), Image.NEAREST)
bgC = Image.new("RGBA", (W, H), hexc("#86623f"))
gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for gy in range(0, H, grain.height):
    for gx in range(0, W, grain.width):
        gl.alpha_composite(grain, (gx, gy))
gl.putalpha(gl.getchannel("A").point(lambda a: int(a * 0.30)))
bgC.alpha_composite(gl)
d = ImageDraw.Draw(bgC)
S = 3  # 1 sanat px = 3 ekran px
for i, col in enumerate(["#20150d", "#4b3320", "#a67c4e"]):
    m = 60 + i * S
    d.rectangle([m, m, W - 1 - m, H - 1 - m], outline=hexc(col), width=S)
bgC.alpha_composite(radial(0, 70, 0.75, 0.8, (32, 21, 13)))
C = layout(bgC, DIM, OUTL, TEXT, OUTL, hexc("#f3e6cc"), OUTL, logo_shadow=(20, 15, 10, 170))

# D - Acik Parsomen: krem zemin, koyu kahve yazi (acik tema)
bgD = Image.new("RGBA", (W, H), hexc("#f3e6cc"))
bgD.alpha_composite(radial(0, 90, 0.7, 0.75, (196, 176, 144)))
INK, INK_SOFT = hexc("#3a2716"), hexc("#7a6448")
ACCENT_COL[0] = hexc("#a0621c")  # altin acik zeminde okunmaz -> koyu altin (ACCENT_DK ile ACCENT arasi)
D = layout(bgD, INK_SOFT, None, INK, None, INK_SOFT, None, logo_shadow=(90, 70, 45, 110))
ACCENT_COL[0] = tb.ACCENT

names = {"A": ("A - Kamp Sahnesi", A), "B": ("B - Bulanik Oyun Karesi", B), "C": ("C - Ahsap Levha", C), "D": ("D - Acik Parsomen", D)}
for k, (_, im) in names.items():
    im.save(os.path.join(OUT, f"{k}.png"))
sheet = Image.new("RGB", (W, H), (20, 15, 10))
lab = ImageDraw.Draw(sheet)
for i, (k, (title, im)) in enumerate(names.items()):
    x, y = (i % 2) * 960, (i // 2) * 540
    sheet.paste(im.resize((960, 540), Image.LANCZOS), (x, y))
    tagb = block(title, 3, TEXT, OUTL, shadow=False)
    sheet.paste(tagb, (x + 12, y + 10), tagb)
sheet.save(os.path.join(OUT, "ozet.png"))
print("ok")
