# YENI EVCILLER (2026-12-08, madde 1046/1048/1049 + Televizyon iptali). Kaynak: Masaustu "pets" klasoru -> tools/pet_kaynak/yeni_petler/ (lisanslar yaninda).
# Her evcil icin 4 yon (down/left/right/up) x idle/walk sayfasi + SpriteFrames:
#   assets/pets/<anahtar>/<anahtar>_sheet.png + <anahtar>_frames.tres
# 4 yonlu RPG sayfalari (uzayli, araknea, cin, paskalya) oldugu gibi alinir (48x64 olanlar yariya iner).
# TL_Creatures minikleri (balon, damla) 3/4 saga bakar: asagi = yuz ortaya alinir / simetrik on yuz,
#   yan = kaynak (damlada tek gozlu profil), yukari = yuz silinmis arka.
#   python -I tools/gen_yeni_petler.py [--onizleme KLASOR] [anahtar...]   (sonra Godot --headless --import)
import os
import sys
from collections import Counter
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "pet_kaynak", "yeni_petler")
OUT = os.path.join(ROOT, "assets", "pets")
DIRS = ["down", "left", "right", "up"]
LET = {"S": "down", "W": "left", "E": "right", "N": "up"}


def load(name):
    return Image.open(os.path.join(SRC, name)).convert("RGBA")


def mirror(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def hexc(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def key_out(im, colors):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][:3] in colors:
                px[x, y] = (0, 0, 0, 0)
    return im


def solid(im):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            px[x, y] = (p[0], p[1], p[2], 255) if p[3] >= 128 else (0, 0, 0, 0)
    return im


def shift(im, dx, dy):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (dx, dy))
    return out


def downscale2(im):
    w, h = im.size[0] // 2, im.size[1] // 2
    src = im.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = out.load()
    for y in range(h):
        for x in range(w):
            blk = [src[2 * x + i, 2 * y + j] for j in range(2) for i in range(2)]
            op = [p for p in blk if p[3] >= 128]
            if len(op) < 2:
                continue
            if len(op) < 4:
                px[x, y] = min(op, key=lum)
                continue
            cnt = Counter(op).most_common()
            best = [c for c, n in cnt if n == cnt[0][1]]
            px[x, y] = min(best, key=lum)
    return out


def interior(im):
    px = im.load()
    w, h = im.size
    res = set()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if px[x, y][3] and px[x - 1, y][3] and px[x + 1, y][3] and px[x, y - 1][3] and px[x, y + 1][3]:
                res.add((x, y))
    return res


def recolor(im, mapping, y0=0, y1=None):
    im = im.copy()
    px = im.load()
    y1 = im.height if y1 is None else y1
    for (x, y) in interior(im):
        if y0 <= y < y1 and px[x, y][:3] in mapping:
            px[x, y] = mapping[px[x, y][:3]] + (255,)
    return im


def rpg(name, fw, fh, order, half=False):
    sh = load(name)
    out = {}
    for r, l in enumerate(order):
        fr = [solid(sh.crop((c * fw, r * fh, (c + 1) * fw, (r + 1) * fh))) for c in range(3)]
        if half:
            fr = [downscale2(f) for f in fr]
        out[LET[l]] = {"idle": [fr[1]], "walk": [fr[0], fr[1], fr[2], fr[1]]}
    return out


TL_BG = {(157, 142, 135), (145, 112, 92)}


def tl_cells(row):
    sh = load("TL_Creatures.png")
    return [key_out(sh.crop((64 + c * 32, 32 + row * 32, 96 + c * 32, 64 + row * 32)), TL_BG) for c in range(5)]


BALON_GOVDE = hexc("f1ba37")
BALON_SIYAH = hexc("141414")


def balon_front(f):
    out = f.copy()
    px = out.load()
    src = f.load()
    top = f.getbbox()[1]
    face = [(x, y) for (x, y) in interior(f) if top + 5 <= y <= top + 11 and src[x, y][:3] == BALON_SIYAH]
    for (x, y) in face:
        px[x, y] = BALON_GOVDE + (255,)
    for (x, y) in face:
        px[x - 2, y] = BALON_SIYAH + (255,)
    return out


def balon():
    cells = tl_cells(2)
    fr = cells[:2]
    back = [recolor(f, {BALON_SIYAH: BALON_GOVDE}, f.getbbox()[1] + 5, f.getbbox()[1] + 12) for f in fr]
    front = [balon_front(f) for f in fr]
    return {
        "down": {"idle": front, "walk": front},
        "right": {"idle": fr, "walk": fr},
        "left": {"idle": [mirror(f) for f in fr], "walk": [mirror(f) for f in fr]},
        "up": {"idle": back, "walk": back},
    }


D_A, D_B, D_C, D_D = hexc("141414"), hexc("2396e1"), hexc("f0eeec"), hexc("6de0e5")
DAMLA_GOZ = {0: (2, 5), 1: (2, 5), 2: (3, 6), 3: (4, 4)}


def damla_views(f, col):
    bb = f.getbbox()
    top, l, r = bb[1], bb[0], bb[2] - 1
    mid = (l + r) / 2
    ey0, ey1 = DAMLA_GOZ[col]
    inner = interior(f)
    src = f.load()
    face = {(x, y) for (x, y) in inner if top + ey0 <= y <= top + ey1 and src[x, y][:3] in (D_A, D_C, D_D)}
    belly = {(x, y) for (x, y) in inner if y > top + ey1 and src[x, y][:3] in (D_C, D_D)}
    clean = f.copy()
    cp = clean.load()
    for p in face | belly:
        cp[p] = D_B + (255,)

    front = f.copy()
    fp = front.load()
    for y in range(f.height):
        for x in range(l, r + 1):
            if x > mid:
                fp[x, y] = src[l + r - x, y]
    centre = {int(mid), int(mid + 0.5)}
    for (x, y) in interior(front):
        if top + ey0 <= y <= top + ey1 and x in centre and fp[x, y][:3] in (D_A, D_C, D_D):
            fp[x, y] = D_B + (255,)

    right = clean.copy()
    rp = right.load()
    for (x, y) in face:
        if x > mid:
            rp[x, y] = src[x, y]
    for (x, y) in belly:
        if (x + 1, y) in inner:
            rp[x + 1, y] = src[x, y]

    back = clean.copy()
    bp = back.load()
    for dx, dy in ((3, 2), (4, 2), (2, 3)):
        if (l + dx, top + dy) in inner:
            bp[l + dx, top + dy] = D_D + (255,)
    return front, right, back


def damla():
    cells = tl_cells(4)
    views = {c: damla_views(cells[c], c) for c in range(4)}
    walk = [0, 1, 2, 3]
    return {
        "down": {"idle": [views[0][0]], "walk": [views[c][0] for c in walk]},
        "right": {"idle": [views[0][1]], "walk": [views[c][1] for c in walk]},
        "left": {"idle": [mirror(views[0][1])], "walk": [mirror(views[c][1]) for c in walk]},
        "up": {"idle": [views[0][2]], "walk": [views[c][2] for c in walk]},
    }


# anahtar: (kurucu, idle fps, walk fps)
PETS = {
    "uzayli": (lambda: rpg("alien-SWEN.png", 32, 48, "SWEN"), 1.0, 6.0),
    "araknea": (lambda: rpg("arachne-SWEN.png", 48, 64, "SWEN", half=True), 1.0, 6.0),
    "cin": (lambda: rpg("djinn-002-SWEN.png", 24, 32, "SWEN"), 1.0, 5.0),
    "paskalya": (lambda: rpg("easter_bunny-M.png", 48, 64, "NESW", half=True), 1.0, 7.0),
    "balon": (balon, 3.0, 3.0),
    "damla": (damla, 6.0, 9.0),
}


def build(key):
    maker, idle_fps, walk_fps = PETS[key]
    data = maker()
    anims = []
    for kind in ("idle", "walk"):
        for d in DIRS:
            anims.append(("%s_%s" % (kind, d), data[d][kind], idle_fps if kind == "idle" else walk_fps))
    cw, chh = 128, 128
    anchor = {}
    for d in DIRS:
        bbs = [f.getbbox() for f in data[d]["idle"] + data[d]["walk"]]
        anchor[d] = (round(sum((b[0] + b[2]) / 2 for b in bbs) / len(bbs)), max(b[3] for b in bbs))
    norm = []
    for name, fs, fps in anims:
        ax, ab = anchor[name.split("_")[1]]
        out = []
        for f in fs:
            c = Image.new("RGBA", (cw, chh), (0, 0, 0, 0))
            c.paste(f, (cw // 2 - ax, 100 - ab))
            out.append(c)
        norm.append((name, out, fps))
    l, t, r, b = cw, chh, 0, 0
    for _, fs, _ in norm:
        for f in fs:
            bb = f.getbbox()
            if bb:
                l, t, r, b = min(l, bb[0]), min(t, bb[1]), max(r, bb[2]), max(b, bb[3])
    w, h = r - l + 2, b - t + 1
    cols = max(len(fs) for _, fs, _ in norm)
    sheet = Image.new("RGBA", (w * cols, h * len(norm)), (0, 0, 0, 0))
    regions = []
    for row, (name, fs, fps) in enumerate(norm):
        rr = []
        for col, f in enumerate(fs):
            sheet.paste(f.crop((l - 1, t, r + 1, b + 1)), (col * w, row * h))
            rr.append((col * w, row * h))
        regions.append((name, rr, fps))
    return sheet, regions, (w, h)


def write_tres(key, regions, size):
    w, h = size
    res = "res://assets/pets/%s/%s_sheet.png" % (key, key)
    lines = ['[gd_resource type="SpriteFrames" format=3]', "", '[ext_resource type="Texture2D" path="%s" id="1"]' % res, ""]
    n = 0
    anim_txt = []
    for name, rr, fps in regions:
        frames = []
        for (x, y) in rr:
            lines += ['[sub_resource type="AtlasTexture" id="AT_%d"]' % n, 'atlas = ExtResource("1")', "region = Rect2(%d, %d, %d, %d)" % (x, y, w, h), ""]
            frames.append('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % n)
            n += 1
        anim_txt.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}' % (",\n".join(frames), name, fps))
    lines.append("[resource]")
    lines.append("animations = [%s]" % ", ".join(anim_txt))
    return "\n".join(lines) + "\n"


def main():
    prev = None
    if "--onizleme" in sys.argv:
        prev = sys.argv[sys.argv.index("--onizleme") + 1]
        os.makedirs(prev, exist_ok=True)
    keys = [a for a in sys.argv[1:] if a in PETS] or list(PETS)
    for key in keys:
        sheet, regions, size = build(key)
        d = os.path.join(OUT, key)
        os.makedirs(d, exist_ok=True)
        sheet.save(os.path.join(d, key + "_sheet.png"))
        with open(os.path.join(d, key + "_frames.tres"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(write_tres(key, regions, size))
        print(key, "hucre", size, "sayfa", sheet.size)
        if prev:
            sheet.save(os.path.join(prev, key + ".png"))


if __name__ == "__main__":
    main()
