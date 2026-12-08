#!/usr/bin/env python3
"""Lyra Meteor Patlamasi: iki eli havada odaklanma klipleri (2026-12-07).

Kaynak: kullanicinin Desktop/Karakter/Lyra.png sayfasi (6x buyutulmus 384x1968, 48'lik kare, satir basina 8).
  asagi 225, yukari 230, sol 262 + sac icin 233; sag = solun aynasi. Asagi sarkan / yana acik kollar silinir, yerine ayni paletle
  sapkanin iki yanina kalkmis kollar cizilir (ARM), gozler kapali.
  Yuruyen klip: oyundaki walk.png bacaklari + ayni ust govde (yuruyusun zipliyisiyle).
Cikti: assets/characters/buyucu/sheets/meteor.png (10 sutun x 4 yon): 0-3 meteor_<yon> (dongu, 6 fps), 4-9 meteorwalk_<yon> (dongu, 8 fps)
       buyucu_frames.tres'e iki klip ailesi eklenir (varsa dokunulmaz).
El noktalari scripts/char_anim.gd METEOR_HAND_PX ile ayni olmali (betik yazdirir).
Kullanim (repo kokunden): python tools/gen_lyra_meteor_klip.py [--onizle cikti.png]
"""
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "Karakter", "Lyra.png")
SHEETS = os.path.join(ROOT, "assets", "characters", "buyucu", "sheets")
FRAMES = os.path.join(ROOT, "assets", "characters", "buyucu_frames.tres")
DIRS = ["down", "left", "right", "up"]

PAL = {
    "d": (135, 77, 54), "e": (240, 204, 180), "f": (246, 226, 214), "j": (226, 171, 131),
    "l": (25, 25, 30), "m": (23, 18, 18), "n": (40, 37, 46), "o": (58, 45, 56),
    "a": (36, 18, 66), "b": (54, 25, 109), "c": (87, 44, 140), "s": (119, 70, 188),
    "g": (79, 81, 170), "h": (27, 48, 99), "p": (60, 53, 132), "q": (105, 112, 203),
}
SKIRT = {(67, 27, 75), (39, 16, 60), (111, 49, 114), (148, 75, 154)}

# sol kol: (x0, satir); el HAND_TOP'tan baslar, kisa ve duz kol (2026-12-07 kullanici: "uzun, ovalligini azalt"), omuz satiri mor kabarik kol
ARM_HAND = [
    (10, ".dd."),
    (9, "dffjd"),
    (9, "dfeed"),
    (10, "dejd"),
]
ARM_HAND_BACK = [
    (10, ".dd."),
    (9, "deejd"),
    (9, "dejjd"),
    (10, "djjd"),
]
ARM_SLEEVE = [
    (10, "mlom"),
    (11, "mlnm"),
    (11, "mlnom"),
    (12, "mlnom"),
    (13, "mlnom"),
    (14, "mlnbb"),
    (15, "mmlbcs"),
    (16, "mmbsca"),
    (17, "mbba"),
]
HAND_TOP = 10


def cells():
    big = np.array(Image.open(SRC).convert("RGBA"))
    small = big[::6, ::6]
    assert (np.repeat(np.repeat(small, 6, 0), 6, 1) == big).all(), "Lyra.png tam 6x degil"
    return lambda i: small[(i // 8) * 48:(i // 8) * 48 + 48, (i % 8) * 48:(i % 8) * 48 + 48].copy()


def put(img, x, y, ch):
    if ch != "." and 0 <= x < 48 and 0 <= y < 48:
        img[y, x] = PAL[ch] + (255,)


def arm(img, dy, stretch, flip, back=False, dx=0):
    """Kolu cizer. stretch: elin omuza gore kac px daha yukarida oldugu (yen ortasindan bir satir tekrarlanir)."""
    rows = []
    y = HAND_TOP + dy - stretch
    for x0, r in (ARM_HAND_BACK if back else ARM_HAND):
        rows.append((y, x0, r))
        y += 1
    for k, (x0, r) in enumerate(ARM_SLEEVE):
        rows.append((y, x0, r))
        y += 1
        if k == 1:
            for _ in range(stretch):
                rows.append((y, x0, r))
                y += 1
    for yy, x0, r in rows:
        for k, ch in enumerate(r):
            x = x0 + k + dx
            put(img, 47 - x if flip else x, yy, ch)


def body_down(cell):
    c = cell(225)
    out = c.copy()
    for y in range(13, 26):
        for x in range(0, 20):
            out[y, x] = c[y, 47 - x]
    for y in range(26, 32):
        for x in range(28, 48):
            out[y, x] = c[y, 47 - x]
        for x in range(0, 17):
            out[y, x] = 0
    out[14:18, 0:17] = 0
    for x in (14, 15, 16):
        out[14, x] = c[14, 47 - x]
    for x, ch in zip(range(20, 28), "effeeffe"):
        put(out, x, 15, ch)
    for x, ch in zip(range(20, 28), "aaaeeaaa"):
        put(out, x, 16, ch)
    return out


def body_up(cell):
    c = cell(230)
    out = c.copy()
    out[15:26, 31:] = 0
    for y in range(26, 32):
        for x in range(0, 24):
            out[y, x] = c[y, 47 - x]
    out[26, 17] = PAL["h"] + (255,)
    out[26, 30] = PAL["h"] + (255,)
    return out


def body_left(cell):
    c, hair = cell(262), cell(233)
    out = c.copy()
    out[18:23, 0:19] = 0
    out[17:28, 26:] = 0
    for y in range(13, 27):
        for x in range(26, 34):
            px = hair[y, x]
            if px[3] == 0:
                continue
            if tuple(int(v) for v in px[:3]) in ((29, 29, 34), (25, 25, 30), (23, 18, 18), (58, 45, 56)):
                px = np.array(PAL["p"] + (255,), np.uint8)
            out[y, x] = px
    for x, ch in zip(range(20, 24), "efff"):
        put(out, x, 16, ch)
    for x, ch in zip(range(20, 24), "eaaa"):
        put(out, x, 17, ch)
    put(out, 19, 18, "d")
    put(out, 19, 19, "d")
    for x, ch in zip(range(20, 25), "jjjjj"):
        put(out, x, 19, ch)
    for x, ch in zip(range(20, 25), "ddddd"):
        put(out, x, 20, ch)
    put(out, 20, 21, "a")
    put(out, 20, 22, "a")
    put(out, 20, 23, "a")
    return out


def compose(body, d, stretch, dy=0):
    img = np.zeros((48, 48, 4), np.uint8)
    shifted = np.zeros_like(body)
    if dy >= 0:
        shifted[dy:] = body[:48 - dy]
    else:
        shifted[:dy] = body[-dy:]
    if d == "up":
        arm(img, dy, stretch, False, True)
        arm(img, dy, stretch, True, True)
        m = shifted[:, :, 3] > 0
        img[m] = shifted[m]
    else:
        img = shifted
        dx = 1 if d == "left" else 0
        arm(img, dy, stretch, False, False, dx)
        arm(img, dy, stretch, True, False, dx)
    return img


def hat_top(a):
    return int(np.argmax((a[:, :, 3] > 0).any(axis=1)))


LEG_TOP = 33
HAND_LEFTOVER = {("left", 2): (27, 28), ("left", 4): (26, 27), ("up", 1): (29, 30), ("up", 4): (17, 18), ("down", 0): (27, 28), ("down", 3): (19, 20)}


def walk_frame(body, d, k, wk, stretch):
    dy = hat_top(wk) - hat_top(body)
    low = np.zeros((48, 48, 4), np.uint8)
    for y in range(26 + dy, 48):
        for x in range(48):
            px = wk[y, x]
            if px[3] == 0 or (y == LEG_TOP and x in HAND_LEFTOVER.get((d, k), ())):
                continue
            if y >= LEG_TOP or tuple(int(v) for v in px[:3]) in SKIRT:
                low[y, x] = px
    top = body.copy()
    top[32:] = 0
    up = compose(top, d, stretch, dy)
    m = up[:, :, 3] > 0
    low[m] = up[m]
    return low


def build():
    cell = cells()
    walk = np.array(Image.open(os.path.join(SHEETS, "walk.png")).convert("RGBA"))
    bodies = {"down": body_down(cell), "left": body_left(cell), "up": body_up(cell)}
    sheet = np.zeros((48 * 4, 48 * 10, 4), np.uint8)
    for d in ("down", "left", "up"):
        r = DIRS.index(d)
        row = [compose(bodies[d], d, s) for s in (0, 0, 1, 1)]
        for k in range(6):
            wk = walk[r * 48:r * 48 + 48, k * 48:k * 48 + 48]
            row.append(walk_frame(bodies[d], d, k, wk, (0, 0, 1, 0, 0, 1)[k]))
        for k, c in enumerate(row):
            sheet[r * 48:r * 48 + 48, k * 48:k * 48 + 48] = c
            if d == "left":
                rr = DIRS.index("right")
                sheet[rr * 48:rr * 48 + 48, k * 48:k * 48 + 48] = c[:, ::-1]
    return sheet


def patch_frames():
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"meteor_down"' in text:
        print("meteor klipleri zaten var")
        return
    ext = list(re.finditer(r'^\[ext_resource [^\n]*\]\r?\n', text, re.M))[-1].end()
    text = text[:ext] + '[ext_resource type="Texture2D" path="res://assets/characters/buyucu/sheets/meteor.png" id="meteor_sheet"]\n' + text[ext:]
    subs, anims = [], []
    for prefix, start, count, fps in (("meteor", 0, 4, 6.0), ("meteorwalk", 4, 6, 8.0)):
        for r, d in enumerate(DIRS):
            refs = []
            for k in range(count):
                sid = f"AtlasTexture_{prefix}_{d}_{k}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("meteor_sheet")\n'
                            f'region = Rect2({(start + k) * 48}, {r * 48}, 48, 48)\n')
                refs.append('{"duration": 1.0,"texture": SubResource("%s")}' % sid)
            anims.append('{"frames": [%s],"loop": true,"name": &"%s_%s","speed": %s}' % (", ".join(refs), prefix, d, fps))
    ri = text.index("[resource]")
    text = text[:ri] + "\n".join(subs) + "\n" + text[ri:]
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    if m:
        text = text.replace(m.group(0), f"load_steps={int(m.group(1)) + 41}", 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("meteor_ / meteorwalk_ klipleri eklendi")


if __name__ == "__main__":
    s = build()
    if "--onizle" in sys.argv:
        k = 4
        im = Image.new("RGBA", (480 * k, 192 * k), (104, 140, 88, 255))
        im.alpha_composite(Image.fromarray(s).resize((480 * k, 192 * k), 0))
        im.convert("RGB").save(sys.argv[sys.argv.index("--onizle") + 1])
    else:
        Image.fromarray(s).save(os.path.join(SHEETS, "meteor.png"))
        patch_frames()
