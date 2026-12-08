"""Kenney tahta karosu -> pencere dokusu. Kullanim: python tools/panel_doku/gen_panel_doku.py [a|b] [cikti.png] [yorum|yatay|dikey]"""
import os
import random
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "ui", "panel_doku", "ahsap_damar.png")
BASE = (0x27, 0x1A, 0x11)
DARK = (0x14, 0x0E, 0x09)
LIGHT = (0x86, 0x62, 0x3F)


def luma(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


ROWS = 24
WIDTH = 256
PLANK = 8


def segments(flat):
    out = []
    for band in range(8):
        joints = [15, 47] if band % 2 == 0 else [31]
        for i, j in enumerate(joints):
            start = j + 2
            end = joints[(i + 1) % len(joints)] + (64 if i + 1 == len(joints) else 0)
            strip = Image.new("RGB", (end - start, PLANK))
            for x in range(start, end):
                strip.paste(flat.crop((x % 64, band * PLANK, x % 64 + 1, (band + 1) * PLANK)), (x - start, 0))
            out.append(strip)
    return out


def plank(pieces, length, rng):
    base = rng.choice(pieces)
    body = Image.new("RGB", (length, PLANK))
    body.paste(base.crop((0, 0, 3, PLANK)), (0, 0))
    x = 3
    while x < length - 3:
        piece = rng.choice(pieces)
        core = piece.crop((3, 0, piece.width - 3, PLANK))
        body.paste(core, (x, 0))
        x += core.width
    body.paste(base.crop((base.width - 3, 0, base.width, PLANK)), (length - 3, 0))
    return body


def boards(flat, seed=11):
    rng = random.Random(seed)
    pieces = [p for p in segments(flat) if p.width > 40]
    joint = flat.crop((31, PLANK, 33, 2 * PLANK))
    out = Image.new("RGB", (WIDTH, ROWS * PLANK))
    last = []
    for row in range(ROWS):
        lengths = rng.choice([[96, 160], [128, 128], [112, 144], [256]])
        line = Image.new("RGB", (WIDTH, PLANK))
        x = 0
        for length in lengths:
            line.paste(plank(pieces, length - 2, rng), (x, 0))
            line.paste(joint, (x + length - 2, 0))
            x += length
        joints = [sum(lengths[:i]) for i in range(len(lengths))]
        shift = rng.randrange(WIDTH)
        while any(min((j + shift - o) % WIDTH, (o - j - shift) % WIDTH) < 28 for j in joints for o in last):
            shift = rng.randrange(WIDTH)
        last = [(j + shift) % WIDTH for j in joints]
        out.paste(line, (shift, row * PLANK))
        out.paste(line, (shift - WIDTH, row * PLANK))
    return out


def shifted(img, rows):
    out = Image.new(img.mode, img.size)
    out.paste(img, (0, rows))
    out.paste(img, (0, rows - img.height))
    return out


LEVELS = [(-0.30, DARK, 0.62), (-0.16, DARK, 0.30), (0.14, LIGHT, 0.16)]


def tone_for(rel, strength):
    for limit, tone, alpha in LEVELS:
        if (limit < 0.0 and rel <= limit) or (limit > 0.0 and rel >= limit):
            return tone + (round(alpha * 255),)
    return (0, 0, 0, 0)


def build(name, mode="yorum"):
    src = Image.open(os.path.join(HERE, "kaynak", "kenney_tahta_%s.png" % name)).convert("RGB")
    strength = 1.0
    if mode != "dikey":
        src = src.transpose(Image.ROTATE_90)
        if mode == "yorum":
            src = boards(src)
            strength = 1.0
        src = shifted(src, PLANK // 2)
    values = [luma(src.getpixel((x, y))) for y in range(src.height) for x in range(src.width)]
    mean = sum(values) / len(values)
    out = Image.new("RGBA", src.size)
    for y in range(src.height):
        for x in range(src.width):
            rel = values[y * src.width + x] / mean - 1.0
            out.putpixel((x, y), tone_for(rel, strength))
    return out.resize((src.width * 3, src.height * 3), Image.NEAREST)


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else "b", sys.argv[3] if len(sys.argv) > 3 else "yorum").save(sys.argv[2] if len(sys.argv) > 2 else OUT)
