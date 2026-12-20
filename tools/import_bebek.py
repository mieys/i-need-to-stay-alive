#!/usr/bin/env python3
"""Masaustu "16x16" karakter paketinden evdeki BEBEK NPC'sini uretir (2026-12-13).

Kullanim (repo kokunden):
    python -I tools/import_bebek.py [--src "<16x16 klasoru>"]

Govde ten rengi -> mavi tulum, bas -> insan teni (babaanne/oyuncu paleti). Kaynakta 5 satir var
(on, on-capraz, yan, arka-capraz, arka); oyunda 4 yon: down=on, right=yan, left=yan aynasi, up=arka.
Yazar: assets/npc/bebek/sheets/*.png + assets/npc/bebek/bebek_frames.tres.
"""
import argparse
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "npc", "bebek")
RES_DIR = "res://assets/npc/bebek"
CELL = 48
DEFAULT_SRC = os.path.join(os.path.expanduser("~"), "Desktop", "16x16")
DIRS4 = ["down", "left", "right", "up"]
SRC_ROW = {"down": (0, False), "left": (2, True), "right": (2, False), "up": (4, False)}

SKIN = (250, 243, 232)
SKIN_SH = (185, 179, 161)
BODY = {SKIN: (186, 220, 238), SKIN_SH: (122, 164, 196)}
HEAD = {SKIN: (248, 203, 193), SKIN_SH: (233, 162, 136),
        (231, 213, 198): (244, 186, 170), (209, 157, 167): (238, 148, 146)}
NECK = 9

CLIPS = [
    ("idle", "Idle", True, 3.0, None),
    ("walk", "Walk", True, 5.0, None),
    ("play", "Interact", True, 4.0, None),
    ("cry", "Idle", True, 5.0, [0, 0, 0, 0]),
]
OUTLINE = (47, 37, 34)
TEAR = (150, 205, 250)
MOUTH = (176, 78, 92)
SOB_UP = [0, 1, 0, 1]
TEAR_STEP = [0, 1, 2, 0]
FACE = {
    "down": {"eyes": [(22, 25)], "mouth": [(23, 39), (24, 39)], "tears": [21, 26]},
    "right": {"eyes": [(25,)], "mouth": [(26, 40)], "tears": [24]},
}


def cry_face(fr, d, k):
    if d == "up":
        out = Image.new("RGBA", fr.size)
        out.alpha_composite(fr, (0, -SOB_UP[k]))
        return out
    flip = d == "left"
    if flip:
        fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
    f = FACE["down" if d == "down" else "right"]
    px = fr.load()
    top = fr.getbbox()[1]
    for xs in f["eyes"]:
        for x in xs:
            px[x, top + 5] = px[x - 1, top + 5]
            px[x, top + 6] = OUTLINE + (255,)
            px[x + (-1 if x < 24 or d != "down" else 1), top + 6] = OUTLINE + (255,)
    for (x, y) in f["mouth"]:
        px[x, y - 32 + top] = MOUTH + (255,)
    for x in f["tears"]:
        for y in range(top + 7, top + 8 + TEAR_STEP[k]):
            if px[x, y][3]:
                px[x, y] = TEAR + (255,)
    out = Image.new("RGBA", fr.size)
    out.alpha_composite(fr, (0, -SOB_UP[k]))
    if flip:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
    return out


def dress(fr):
    bb = fr.getbbox()
    if not bb:
        return fr
    fr = fr.copy()
    px = fr.load()
    for y in range(CELL):
        m = BODY if y > bb[1] + NECK else HEAD
        for x in range(CELL):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in m:
                px[x, y] = m[(r, g, b)] + (a,)
    return fr


def build_sheet(src, sheet, pick, cry=False):
    im = Image.open(os.path.join(src, f"16x16 {sheet}-Sheet.png")).convert("RGBA")
    cols = pick if pick else list(range(im.width // CELL))
    frames = len(cols)
    out = Image.new("RGBA", (frames * CELL, 4 * CELL))
    for ri, d in enumerate(DIRS4):
        row, flip = SRC_ROW[d]
        for i, c in enumerate(cols):
            fr = dress(im.crop((c * CELL, row * CELL, (c + 1) * CELL, (row + 1) * CELL)))
            if flip:
                fr = fr.transpose(Image.FLIP_LEFT_RIGHT)
            if cry:
                fr = cry_face(fr, d, i)
            out.alpha_composite(fr, (i * CELL, ri * CELL))
    return out, frames


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=DEFAULT_SRC)
    args = ap.parse_args()
    os.makedirs(os.path.join(OUT_DIR, "sheets"), exist_ok=True)
    counts = {}
    for clip, sheet, _loop, _fps, pick in CLIPS:
        img, n = build_sheet(args.src, sheet, pick, clip == "cry")
        img.save(os.path.join(OUT_DIR, "sheets", f"{clip}.png"))
        counts[clip] = n
    write_frames(counts)


def write_frames(counts):
    ext, subs, anims = [], [], []
    for clip, _sheet, loop, fps, _pick in CLIPS:
        ext.append(f'[ext_resource type="Texture2D" path="{RES_DIR}/sheets/{clip}.png" id="{len(ext) + 1}"]')
        eid = len(ext)
        for row, d in enumerate(DIRS4):
            refs = []
            for c in range(counts[clip]):
                sid = f"AtlasTexture_{clip}_{d}_{c}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{eid}")\n'
                            f'region = Rect2({c * CELL}, {row * CELL}, {CELL}, {CELL})\n')
                refs.append('{"duration": 1.0,"texture": SubResource("%s")}' % sid)
            anims.append('{"frames": [%s],"loop": %s,"name": &"%s_%s","speed": %s}' % (
                ", ".join(refs), "true" if loop else "false", clip, d, fps))
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(subs) + 1} format=3]', ""]
    lines += ext + [""] + ["\n".join(subs)] + ["[resource]", "animations = [" + ", ".join(anims) + "]", ""]
    out = os.path.join(OUT_DIR, "bebek_frames.tres")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"yazildi: {os.path.relpath(out, ROOT)} ({len(ext)} doku, {len(subs)} kare, {len(anims)} klip)")


if __name__ == "__main__":
    main()
