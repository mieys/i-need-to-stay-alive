#!/usr/bin/env python3
"""Demirci (karakter id 17) sprite sayfasini oyuna alir (2026-12-15).

Kullanim (repo kokunden):
    python -I tools/import_demirci.py [--src "C:/Users/perva/Desktop/bram.png"]

Kaynak: 2304x11808 TEK sayfa = 48x48 piksel sanatinin 6 kat buyutulmusu, satir basina 8 kare, 324 kare ARKA ARKAYA;
her animasyon bloku 4 yon x N kare, blok ici YON SIRASI asagi / yukari / sol / sag (oyunun sayfa sirasi asagi / sol / sag / yukari).
Ayni sablon madde 975 (Freya) ve 976 (Hazel throw_) notlarinda.

Cikti:
  assets/characters/demirci/sheets/<ad>.png  (satirlar asagi, sol, sag, yukari; 48 px kare)
  assets/characters/demirci_frames.tres      (<ad>_<yon> klipleri)
  assets/characters/demirci_portrait.png     (idle asagi ilk kare, tam hucre)
"""
import argparse
import os

import numpy as np
from PIL import Image

from gen_odak_pose import odak_ekle

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHAR_DIR = os.path.join(ROOT, "assets", "characters")
KEY = "demirci"
CELL = 48
SCALE = 6
PER_ROW = 8
AXE_SRC = os.path.join(os.path.expanduser("~"), "Desktop", "isciler", "erkek isci.png")
SRC_DIR_ORDER = ["down", "up", "left", "right"]
GAME_DIR_ROWS = [("down", 0), ("left", 1), ("right", 2), ("up", 3)]

# (sayfa adi, kaynak baslangic karesi, yon basina kare, dongu, fps)
BLOCKS = [
    ("idle", 0, 4, True, 4.0),
    ("walk", 16, 6, True, 8.0),
    ("run", 40, 6, True, 12.0),
    ("power", 64, 4, False, 6.0),
    ("strike", 80, 4, False, 10.0),
    ("chop", 96, 4, False, 10.0),
    ("hurt", 172, 2, False, 6.0),
    ("downed", 180, 2, False, 4.0),
    ("death", 188, 3, False, 5.0),
    ("eat", 200, 3, False, 6.0),
    ("roar", 240, 3, False, 7.0),
    ("shrug", 252, 4, False, 10.0),
    ("sit", 284, 4, True, 4.0),
]
# ayni sayfadan ikinci ad: (klip on eki, kaynak sayfa, dongu, fps)
ALIASES = [
    ("slam", "strike", False, 12.0),
]


def load_small(src):
    a = np.array(Image.open(src).convert("RGBA"))
    h, w = a.shape[:2]
    if w != PER_ROW * CELL * SCALE or h % (CELL * SCALE):
        raise SystemExit(f"{src}: beklenmeyen boyut {w}x{h}")
    small = a[::SCALE, ::SCALE]
    if not (np.repeat(np.repeat(small, SCALE, axis=0), SCALE, axis=1) == a).all():
        raise SystemExit(f"{src}: tam {SCALE}x buyutme degil")
    return small


def frame(small, idx):
    r, c = divmod(idx, PER_ROW)
    return small[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]


def balta(sheet):
    """çelik (mavimsi gri) pikseller"""
    a = sheet.astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (a[..., 3] > 0) & (b > r + 8) & (b >= g) & (b > 45)


def balta_ekle(chop):
    """Bram'in chop karelerinde balta yok: ayni pozlu isci sayfasindaki baltayi ustune koyar."""
    if not os.path.exists(AXE_SRC):
        print(f"UYARI: {AXE_SRC} yok, chop baltasiz kaldi")
        return chop
    axe = build_sheet(load_small(AXE_SRC), 96, 4)
    m = balta(axe)
    chop[m] = axe[m]
    print("  chop baltasi", int(m.sum()), "px")
    return chop


def build_sheet(small, start, n):
    out = np.zeros((4 * CELL, n * CELL, 4), dtype=np.uint8)
    for d, row in GAME_DIR_ROWS:
        base = start + SRC_DIR_ORDER.index(d) * n
        for i in range(n):
            out[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = frame(small, base + i)
    return out


def write_frames(counts):
    res_dir = f"res://assets/characters/{KEY}"
    ext, subs, anims = [], [], []
    sheet_ext = {}

    def add_atlas(ext_id, col, row):
        idx = len(subs) + 1
        subs.append(
            f'[sub_resource type="AtlasTexture" id="AtlasTexture_{idx}"]\n'
            f'atlas = ExtResource("{ext_id}")\n'
            f"region = Rect2({col * CELL}, {row * CELL}, {CELL}, {CELL})\n"
        )
        return f'SubResource("AtlasTexture_{idx}")'

    def add_anim(name, refs, loop, speed):
        frames = ", ".join('{"duration": 1.0,"texture": %s}' % r for r in refs)
        anims.append('{"frames": [%s],"loop": %s,"name": &"%s","speed": %s}' % (frames, "true" if loop else "false", name, speed))

    for name, _start, n, loop, fps in BLOCKS:
        ext.append(f'[ext_resource type="Texture2D" path="{res_dir}/sheets/{name}.png" id="{len(ext) + 1}"]')
        sheet_ext[name] = len(ext)
        for d, row in GAME_DIR_ROWS:
            add_anim(f"{name}_{d}", [add_atlas(sheet_ext[name], c, row) for c in range(n)], loop, fps)
    for prefix, src, loop, fps in ALIASES:
        for d, row in GAME_DIR_ROWS:
            add_anim(f"{prefix}_{d}", [add_atlas(sheet_ext[src], c, row) for c in range(counts[src])], loop, fps)
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(subs) + 1} format=3]', ""]
    lines += ext + [""]
    lines += ["\n".join(subs)]
    lines += ["[resource]", "animations = [" + ", ".join(anims) + "]", ""]
    out = os.path.join(CHAR_DIR, f"{KEY}_frames.tres")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"yazildi: {os.path.relpath(out, ROOT)} ({len(ext)} doku, {len(subs)} kare, {len(anims)} klip)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(os.path.expanduser("~"), "Desktop", "bram.png"))
    args = ap.parse_args()
    small = load_small(args.src)
    sheet_dir = os.path.join(CHAR_DIR, KEY, "sheets")
    os.makedirs(sheet_dir, exist_ok=True)
    counts = {}
    for name, start, n, _loop, _fps in BLOCKS:
        sheet = build_sheet(small, start, n)
        if name == "chop":
            sheet = balta_ekle(sheet)
        Image.fromarray(sheet).save(os.path.join(sheet_dir, name + ".png"))
        counts[name] = n
        print(f"  {name}: {n} kare x 4 yon (kaynak {start})")
    write_frames(counts)
    odak_ekle(KEY)
    Image.fromarray(frame(small, 0)).save(os.path.join(CHAR_DIR, f"{KEY}_portrait.png"))
    print(f"portre: assets/characters/{KEY}_portrait.png")


if __name__ == "__main__":
    main()
