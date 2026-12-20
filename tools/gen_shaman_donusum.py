#!/usr/bin/env python3
"""Shaman R donusumu (madde 1341): kayalar govdeyi kaplar, golem icinden cikar; form bitince golem tasa coker, Shaman icinden cikar.

Cizim kodu prototipte (tools/proto_20261218/shaman_donusum/donusum_proto.py + donus_proto.py); bu betik onu oyun katmanlarina pisirir:
  assets/fx/shaman_golem/donusum_atlas.png + scripts/shaman_donusum_data.gd   zemin / arka / on katman x 4 yon x kare
  assets/characters/shaman/sheets/donusum.png + shaman_frames.tres "donusum_<yon>" / "cozulme_<yon>"   kabugun icindeki Shaman (kendi pikselinde)
Kare hizi / sureler scripts/shaman_golem_math.gd FORM_* / UNFORM_* ile ayni (test denetler).
Kullanim: python tools/gen_shaman_donusum.py   (sonra Godot --headless --import)
"""
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261218", "shaman_donusum"))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import donusum_proto as D  # noqa: E402
import donus_proto as X  # noqa: E402
import gen_shaman_golem as GG  # noqa: E402

FPS = 30
FORM_FRAMES = 41
TOTAL_FRAMES = 68
UNFORM_FRAMES = 24
EXIT_FRAMES = 46
ATLAS = "assets/fx/shaman_golem/donusum_atlas.png"
DATA = "scripts/shaman_donusum_data.gd"
SHEET = "assets/characters/shaman/sheets/donusum.png"
CW, CH = 48, 96
ATLAS_W = 1024


def bake_layers():
    D.OYUN = True
    D.T_STOMP = FORM_FRAMES / FPS
    n_rim = 14
    D.CHIPS[-n_rim:] = [(D.T_STOMP,) + c[1:] for c in D.CHIPS[-n_rim:]]
    uniq, body = {}, {}
    rows = [bake(D.render, TOTAL_FRAMES, FORM_FRAMES, uniq, body, "donusum"), bake(X.render, EXIT_FRAMES, UNFORM_FRAMES, uniq, body, "cozulme")]
    return rows, uniq, body


def bake(render, total, body_frames, uniq, body, clip):
    rows = []
    for d in D.DIRS:
        D.set_dir(d)
        for f in range(total):
            ground, back, sha, front = render(f / FPS + 1e-4)
            if d == "down" and f < body_frames:
                body.setdefault(clip, []).append(body_key(sha, f))
            for li, im in enumerate((ground, back, front)):
                a = np.asarray(im).copy()
                a[a[..., 3] == 0] = 0
                ys, xs = np.nonzero(a[..., 3])
                if len(ys) == 0:
                    rows.append((li, d, f, None, 0, 0))
                    continue
                x0, y0 = xs.min(), ys.min()
                c = a[y0:ys.max() + 1, x0:xs.max() + 1]
                key = (c.shape, c.tobytes())
                uniq.setdefault(key, c)
                rows.append((li, d, f, key, int(x0) - D.OX, int(y0) - D.OY))
    if clip == "cozulme":
        assert all(r[3] is None for r in rows if r[2] == total - 1), "son karede tas kaldi: EXIT_FRAMES artir"
    return rows


def body_key(sha, f):
    """-> None | (sayfa, kaynak kare, kayma x, kayma y) (Shaman'in kendi pikselinde)"""
    if sha is None:
        return None
    pos = (round(sha[1] / D.TC), round(sha[2] / D.TC))
    a = np.asarray(sha[0])
    for name, n in (("ODAK", 6), ("IDLE", 1)):
        for k in range(n):
            if np.array_equal(a, np.asarray(getattr(D, name).crop((k * 48, 0, k * 48 + 48, 48)))):
                return (name, k) + pos
    raise AssertionError("govde karesi bulunamadi: %d" % f)


def pack(uniq):
    pos, x, y, h = {}, 0, 0, 0
    for key in sorted(uniq, key=lambda k: (-k[0][0], -k[0][1])):
        ch, cw = key[0][:2]
        if x + cw > ATLAS_W:
            x, y, h = 0, y + h + 1, 0
        pos[key] = (x, y)
        x += cw + 1
        h = max(h, ch)
    im = np.zeros((y + h, ATLAS_W, 4), np.uint8)
    for key, (px, py) in pos.items():
        c = uniq[key]
        im[py:py + c.shape[0], px:px + c.shape[1]] = c
    return Image.fromarray(im, "RGBA"), pos


def rect_table(rows, pos, total):
    table = {}
    for li, d, f, key, ox, oy in rows:
        table[(li, d, f)] = (0, 0, 0, 0, 0, 0) if key is None else pos[key] + (key[0][1], key[0][0], ox, oy)
    out = []
    for li in range(3):
        for d in D.DIRS:
            for f0 in range(0, total, 8):
                vals = [str(v) for f in range(f0, min(f0 + 8, total)) for v in table[(li, d, f)]]
                out.append("\t" + ", ".join(vals) + ",")
    return out + ["]"]


def write_data(rows, pos):
    out = ["extends RefCounted", "", "", "const FRAMES := %d" % TOTAL_FRAMES, "const FORM_FRAMES := %d" % FORM_FRAMES,
           "const EXIT_FRAMES := %d" % EXIT_FRAMES, "const UNFORM_FRAMES := %d" % UNFORM_FRAMES,
           "const EXIT_BREAK_FRAME := %d" % round(X.T_BREAK * FPS),
           "const FPS := %.1f" % FPS, "const STRIDE := 6", "const RECTS: PackedInt32Array = ["]
    out += rect_table(rows[0], pos, TOTAL_FRAMES) + ["const EXIT_RECTS: PackedInt32Array = ["] + rect_table(rows[1], pos, EXIT_FRAMES) + [""]
    with open(os.path.join(ROOT, DATA), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(out))


def bake_body(body):
    keys = {}
    cols = {clip: [keys.setdefault(k, len(keys)) for k in ks] for clip, ks in body.items()}
    sheet = Image.new("RGBA", (CW * len(keys), CH * 4))
    for k, c in keys.items():
        if k is None:
            continue
        name, src, ox, oy = k
        for r in range(4):
            cell = getattr(D, name).crop((src * 48, r * 48, src * 48 + 48, r * 48 + 48))
            tmp = Image.new("RGBA", (CW, CH))
            tmp.paste(cell, (ox, 24 + oy))
            sheet.paste(tmp, (c * CW, r * CH))
    sheet.save(os.path.join(ROOT, SHEET))
    return cols


def patch_frames(cols):
    path = os.path.join(ROOT, GG.FRAMES_REL)
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    res = "res://" + SHEET
    text = re.sub(r'\[ext_resource type="Texture2D"[^\]]*path="%s"[^\]]*\]\n' % re.escape(res), "", text)
    text = re.sub(r'\[sub_resource type="AtlasTexture" id="AtlasTexture_donusum_\w+"\]\natlas = [^\n]+\nregion = [^\n]+\n\n?', "", text)
    head, tail = text.split("\nanimations = [", 1)
    body, rest = tail.rsplit("]", 1)
    entries = [e for e in GG._split_top_level(body) if not re.search(r'"name": &"(donusum|cozulme)_', e)]
    last = list(re.finditer(r"\[ext_resource [^\]]*\]\n", head))[-1]
    head = head[:last.end()] + '[ext_resource type="Texture2D" path="%s" id="donusum_sheet"]\n' % res + head[last.end():]
    subs, anims = [], []
    for r, d in enumerate(D.DIRS):
        for c in sorted(set(sum(cols.values(), []))):
            subs.append('[sub_resource type="AtlasTexture" id="AtlasTexture_donusum_%s_%d"]\natlas = ExtResource("donusum_sheet")\n'
                        'region = Rect2(%d, %d, %d, %d)\n' % (d, c, c * CW, r * CH, CW, CH))
        for clip, col in cols.items():
            fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_donusum_%s_%d")\n}' % (d, c) for c in col)
            anims.append('{\n"frames": [%s],\n"loop": false,\n"name": &"%s_%s",\n"speed": %.1f\n}' % (fr, clip, d, FPS))
    i = head.index("[resource]")
    head = head[:i] + "\n".join(subs) + "\n" + head[i:]
    steps = len(re.findall(r"\[ext_resource ", head)) + len(re.findall(r"\[sub_resource ", head)) + 1
    head = re.sub(r"load_steps=\d+", "load_steps=%d" % steps, head, count=1)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(head + "\nanimations = [" + ", ".join(entries + anims) + "]" + rest)


def main():
    rows, uniq, body = bake_layers()
    atlas, pos = pack(uniq)
    atlas.save(os.path.join(ROOT, ATLAS))
    write_data(rows, pos)
    patch_frames(bake_body(body))
    print("atlas", atlas.size, "parca", len(uniq))


if __name__ == "__main__":
    main()
