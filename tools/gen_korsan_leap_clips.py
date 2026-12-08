import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEETS = os.path.join(ROOT, "assets", "characters", "korsan", "sheets")
FRAMES = os.path.join(ROOT, "assets", "characters", "korsan_frames.tres")
OUT = os.path.join(SHEETS, "leap.png")
CELL = 48
DIRS = ["down", "left", "right", "up"]
BODY_CENTER = (24, 28)
COLS = ["sit", "launch", "fly_a", "fly_b", "fall", "spin_90", "spin_180", "spin_270", "spin_0", "land"]


def cell(sheet, col, row):
    img = Image.open(os.path.join(SHEETS, sheet + ".png")).convert("RGBA")
    return img.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL))


def centered(img, at):
    box = img.getbbox()
    body = img.crop(box)
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    x = min(max(0, at[0] - body.width // 2), CELL - body.width)
    y = min(max(0, at[1] - body.height // 2), CELL - body.height)
    out.paste(body, (x, y))
    return out


TURN = {0: None, 90: Image.ROTATE_270, 180: Image.ROTATE_180, 270: Image.ROTATE_90}
HEAD_FIRST = {"down": 180, "left": 270, "right": 90, "up": 0}


def turned(img, cw):
    if TURN[cw % 360] is not None:
        img = img.transpose(TURN[cw % 360])
    return centered(img, BODY_CENTER)


def moved(img, box, dx, dy):
    part = img.crop(box)
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    out.paste(part, (box[0] + dx, box[1] + dy))
    return out


def seated(d, row):
    img = cell("sit", 3, row)
    if d in ("left", "right"):
        return img
    if d == "up":
        out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        out.alpha_composite(moved(img, (0, 0, CELL, 33), 0, 1))
        return out
    out = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    out.alpha_composite(moved(img, (0, 35, 24, CELL), -2, -1))
    out.alpha_composite(moved(img, (24, 35, CELL, CELL), 2, -1))
    out.alpha_composite(moved(img, (0, 33, 24, 35), -1, 0))
    out.alpha_composite(moved(img, (24, 33, CELL, 35), 1, 0))
    out.alpha_composite(moved(img, (0, 0, CELL, 34), 0, 0))
    return out


def build():
    sheet = Image.new("RGBA", (CELL * len(COLS), CELL * 4), (0, 0, 0, 0))
    for row in range(4):
        d = DIRS[row]
        spin = -1 if d == "left" else 1
        curl = cell("downed", 0, row)
        poses = [
            seated(d, row),
            cell("hurt", 1, row),
            turned(cell("run", 2, row), HEAD_FIRST[d]),
            turned(cell("run", 5, row), HEAD_FIRST[d]),
            cell("hurt", 0, row),
            turned(curl, 90 * spin),
            turned(curl, 180),
            turned(curl, 270 * spin),
            turned(curl, 0),
            curl,
        ]
        for c, p in enumerate(poses):
            sheet.paste(p, (c * CELL, row * CELL))
    sheet.save(OUT)
    print("yazildi:", OUT, sheet.size)


SPIN = [(5, 0.25), (6, 0.25), (7, 0.25), (8, 0.25)]
CLIPS = [
    ("leapsit_", [(0, 1.0)]),
    ("leap0_", [(1, 0.20), (2, 0.15), (3, 0.15), (2, 0.15), (3, 0.10), (4, 0.25)]),
    ("leap1_", SPIN),
    ("leap2_", SPIN),
    ("leapland_", [(9, 1.0)]),
]
TIMES = {"leapsit_": 0.35, "leap0_": 0.75, "leap1_": 0.5, "leap2_": 0.5, "leapland_": 0.25}


def add_clips():
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    nl = "\r\n" if "\r\n" in text else "\n"
    if '&"leap0_down"' in text:
        print("klipler zaten var, atlandi")
        return
    last_ext = text.rindex("[ext_resource")
    eol = text.index(nl, last_ext) + len(nl)
    text = text[:eol] + '[ext_resource type="Texture2D" path="res://assets/characters/korsan/sheets/leap.png" id="leap_sheet"]' + nl + text[eol:]
    subs = []
    for r, d in enumerate(DIRS):
        for c in range(len(COLS)):
            subs.append('[sub_resource type="AtlasTexture" id="AtlasTexture_leap_%s_%d"]%satlas = ExtResource("leap_sheet")%sregion = Rect2(%d, %d, 48, 48)%s%s'
                        % (d, c, nl, nl, c * CELL, r * CELL, nl, nl))
    res = text.index("[resource]")
    text = text[:res] + "".join(subs) + text[res:]
    anims = []
    for prefix, frames in CLIPS:
        for d in DIRS:
            fr = ", ".join('{"duration": %s,"texture": SubResource("AtlasTexture_leap_%s_%d")}' % (w, d, c) for c, w in frames)
            anims.append('{"frames": [%s],"loop": false,"name": &"%s%s","speed": %.4f}' % (fr, prefix, d, 1.0 / TIMES[prefix]))
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    m = re.search(r"load_steps=(\d+)", text)
    if m:
        text = text.replace(m.group(0), "load_steps=%d" % (int(m.group(1)) + 1 + len(subs)), 1)
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("+%d klip" % len(anims))


PLACE = [(3, 1.2), (2, 0.8), (1, 1.2), (0, 0.8)]


def add_place():
    with open(FRAMES, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    if '&"place_down"' in text:
        print("place klipleri zaten var, atlandi")
        return
    anims = []
    for d in DIRS:
        end = text.index('"name": &"pickup_%s"' % d)
        ids = re.findall(r'SubResource\("([^"]+)"\)', text[text.rindex('"frames"', 0, end):end])
        assert len(ids) == 4, (d, ids)
        fr = ", ".join('{"duration": %s,"texture": SubResource("%s")}' % (w, ids[c]) for c, w in PLACE)
        anims.append('{"frames": [%s],"loop": false,"name": &"place_%s","speed": 10.0}' % (fr, d))
    end = text.rindex("}]")
    text = text[:end] + "}, " + ", ".join(anims) + "]" + text[end + 2:]
    with open(FRAMES, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("+%d place klibi" % len(anims))


if __name__ == "__main__":
    build()
    add_place()
    if "--only-sheet" not in sys.argv:
        add_clips()
