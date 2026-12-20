import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import goz

ROOT = goz.ROOT
CHARS = os.path.join(ROOT, "assets", "characters")
DIRS = ["down", "left", "right", "up"]
POSE_COL = 2
BREATH = [0, 0, 0, 1, 1, 1]
CUT_Y = 31
FPS = 5.0
HAND_BAND = (14, 30)
HANDS_GD = os.path.join(ROOT, "scripts", "house_focus_hands.gd")


def breathe(frame, dy):
    if dy == 0:
        return frame.copy()
    out = frame.copy()
    sp, op = frame.load(), out.load()
    for y in range(CUT_Y, 0, -1):
        for x in range(48):
            op[x, y] = sp[x, y - 1]
    for x in range(48):
        op[x, 0] = (0, 0, 0, 0)
    return out


def build_sheet(sheet_dir):
    src = goz.sheet(os.path.basename(os.path.dirname(sheet_dir)))
    n = len(BREATH)
    sheet = Image.new("RGBA", (48 * n, 48 * 4), (0, 0, 0, 0))
    closed = []
    for row in range(4):
        f = src.crop((POSE_COL * 48, row * 48, POSE_COL * 48 + 48, row * 48 + 48))
        g, k = goz.close_eyes(f, row)
        closed.append(k)
        for i, dy in enumerate(BREATH):
            sheet.paste(breathe(g, dy), (i * 48, row * 48))
    sheet.save(os.path.join(sheet_dir, "odak.png"), optimize=True)
    return n, closed


def hand_pixels(frame):
    px = frame.load()
    lo = hi = None
    lo_ys, hi_ys = [], []
    for y in range(HAND_BAND[0], HAND_BAND[1]):
        for x in range(48):
            if px[x, y][3] < 128:
                continue
            if lo is None or x < lo:
                lo, lo_ys = x, [y]
            elif x == lo:
                lo_ys.append(y)
            if hi is None or x > hi:
                hi, hi_ys = x, [y]
            elif x == hi:
                hi_ys.append(y)
    if lo is None:
        return None
    r = lambda v: int(v + 0.5)
    return (lo, r(sum(lo_ys) / len(lo_ys))), (hi, r(sum(hi_ys) / len(hi_ys)))


def sheet_hands(path):
    im = Image.open(path).convert("RGBA")
    out = {}
    for row in range(im.height // 48):
        for col in range(im.width // 48):
            h = hand_pixels(im.crop((col * 48, row * 48, col * 48 + 48, row * 48 + 48)))
            if h:
                out[(col * 48, row * 48)] = h
    return out


def write_hands(table):
    lines = ["const POINTS := {"]
    for res in sorted(table):
        lines.append('\t"%s": {' % res)
        for (x, y), (a, b) in sorted(table[res].items(), key=lambda kv: (kv[0][1], kv[0][0])):
            lines.append("\t\tVector2i(%d, %d): [Vector2(%d, %d), Vector2(%d, %d)]," % (x, y, a[0], a[1], b[0], b[1]))
        lines.append("\t},")
    lines.append("}")
    with open(HANDS_GD, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")


def build_armor(char_dir):
    src = os.path.join(char_dir, "armor", "shrug.png")
    if not os.path.exists(src):
        return False
    shrug = Image.open(src).convert("RGBA")
    n = len(BREATH)
    sheet = Image.new("RGBA", (48 * n, 48 * 4), (0, 0, 0, 0))
    for row in range(4):
        f = shrug.crop((POSE_COL * 48, row * 48, POSE_COL * 48 + 48, row * 48 + 48))
        for i, dy in enumerate(BREATH):
            sheet.paste(breathe(f, dy), (i * 48, row * 48))
    sheet.save(os.path.join(char_dir, "armor", "odak.png"), optimize=True)
    return True


def patch_tres(tres, sheet_dir, n):
    with open(tres, encoding="utf-8") as fh:
        txt = fh.read()
    if '&"odak_down"' in txt:
        return False
    res_path = "res://" + os.path.relpath(os.path.join(sheet_dir, "odak.png"), ROOT).replace("\\", "/")
    ext = '[ext_resource type="Texture2D" path="%s" id="odak_sheet"]' % res_path
    last = list(re.finditer(r"\[ext_resource [^\n]*\]", txt))[-1]
    txt = txt[:last.end()] + "\n" + ext + txt[last.end():]
    subs, anims = [], []
    for row, d in enumerate(DIRS):
        ids = []
        for k in range(n):
            sid = "AtlasTexture_odak_%s_%d" % (d, k)
            subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("odak_sheet")\n'
                        "region = Rect2(%d, %d, 48, 48)\n" % (sid, k * 48, row * 48))
            ids.append(sid)
        frames = ", ".join('{"duration": 1.0,"texture": SubResource("%s")}' % s for s in ids)
        anims.append('{"frames": [%s],"loop": true,"name": &"odak_%s","speed": %.1f}' % (frames, d, FPS))
    txt = txt.replace("[resource]", "\n".join(subs) + "\n[resource]", 1)
    idx = txt.rindex("]")
    txt = txt[:idx] + ", " + ", ".join(anims) + txt[idx:]
    m = re.search(r"load_steps=(\d+)", txt)
    if m:
        txt = txt.replace(m.group(0), "load_steps=%d" % (int(m.group(1)) + 1 + 4 * n), 1)
    with open(tres, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(txt)
    return True


def main():
    table = {}
    for tres_name in sorted(os.listdir(CHARS)):
        if not tres_name.endswith("_frames.tres"):
            continue
        tres = os.path.join(CHARS, tres_name)
        with open(tres, encoding="utf-8") as fh:
            m = re.search(r"res://assets/characters/([a-z_]+)/sheets/idle\.png", fh.read())
        if not m:
            continue
        sheet_dir = os.path.join(CHARS, m.group(1), "sheets")
        n, closed = build_sheet(sheet_dir)
        added = patch_tres(tres, sheet_dir, n)
        armor = build_armor(os.path.dirname(sheet_dir))
        print("%-24s %-12s goz=%s %s%s" % (tres_name, m.group(1), closed, "eklendi" if added else "png yenilendi", " +zirh" if armor else ""))
        table["res://assets/characters/%s/sheets/odak.png" % m.group(1)] = sheet_hands(os.path.join(sheet_dir, "odak.png"))
    write_hands(table)
    print("eller:", HANDS_GD, sum(len(v) for v in table.values()), "kare")


if __name__ == "__main__":
    main()
