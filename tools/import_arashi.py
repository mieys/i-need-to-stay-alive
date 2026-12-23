#!/usr/bin/env python3
"""Arashi Ken (karakter id 18) sprite sayfasini oyuna alir (2026-12-23).

Kullanim (repo kokunden):  python tools/import_arashi.py [--src "C:/Users/perva/Desktop/arashi ken/arashi ken.png"]

Kaynak Bram ile ayni sablon (tools/import_demirci.py): 2304x11808, 48 px x6, satir basina 8 kare, blok ici yon sirasi asagi / yukari / sol / sag.
Hazir bloklara ek klipler:
  punchr_ / punchl_  Q sag / sol yumruk: 2 kare gerilme, 4 kare uzanmis kol (govde one 3 px kayar), 1 kare toparlanma; sablonda duz yumruk yok, uzanan kol cizilir (vurus_rows)
  clap_              Q 3. vurus: 3 kare kollar acik -> 4 kare eller onde birlesik
  dash_              kosu karesi 2 (atilma durusu)
  flip_              E one takla: 96 px hucre, 10 kare, yukseklik yayi ve donus KAREYE pisirilmis (ag yalniz klip adini tasir)
  kick_ / spink_ / slam_   E + Q: ucan tekme / donen tekme / yere carpma (96 px, yukseklik pisirilmis; bacaklar cizilir)
  spin_              R hortum: dort yone sirayla donen acik kollu durus
"""
import argparse
import math
import os

import numpy as np
from PIL import Image

from import_demirci import CELL, CHAR_DIR, GAME_DIR_ROWS, ROOT, SRC_DIR_ORDER, build_sheet, frame, load_small

KEY = "arashi"
DIRS = [d for d, _r in GAME_DIR_ROWS]
FLIP_CELL, FLIP_N, FLIP_RISE = 96, 10, 26.0

# (sayfa adi, kaynak baslangic karesi, yon basina kare, dongu, fps)
BLOCKS = [
    ("idle", 0, 4, True, 4.0),
    ("walk", 16, 6, True, 8.0),
    ("run", 40, 6, True, 12.0),
    ("strike", 80, 4, False, 10.0),
    ("chop", 96, 4, False, 10.0),
    ("hurt", 172, 2, False, 6.0),
    ("downed", 180, 2, False, 4.0),
    ("death", 188, 3, False, 5.0),
    ("eat", 200, 3, False, 6.0),
    ("shrug", 252, 4, False, 10.0),
    ("sit", 284, 4, True, 4.0),
]
# elle dizilen klipler: yon -> kaynak kareleri ("-157" = 157'nin yatay aynasi)
CUSTOM = [
    ("dash", {"down": [42], "up": [48], "left": [54], "right": [60]}, False, 6.0),
    ("spin", {d: [254, 262, 258, 266] for d in DIRS}, True, 18.0),
]


def pick(small, idx):
    f = frame(small, abs(idx))
    return f[:, ::-1] if idx < 0 else f


def scale2x(a):
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    c, u, d, l, r = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    eq = lambda x, y: (x == y).all(-1, keepdims=True)
    out = np.zeros((a.shape[0] * 2, a.shape[1] * 2, 4), a.dtype)
    out[0::2, 0::2] = np.where(eq(l, u) & ~eq(l, d) & ~eq(u, r), u, c)
    out[0::2, 1::2] = np.where(eq(u, r) & ~eq(u, l) & ~eq(r, d), r, c)
    out[1::2, 0::2] = np.where(eq(l, d) & ~eq(l, u) & ~eq(d, r), l, c)
    out[1::2, 1::2] = np.where(eq(d, r) & ~eq(l, d) & ~eq(u, r), r, c)
    return out


def rotated(cell, ang, lift):
    """RotSprite: 8 kat Scale2x -> dondur -> en yakin ornek; govde merkezi etrafinda, hucre 96 px."""
    big = scale2x(scale2x(scale2x(cell)))
    ys, xs = np.nonzero(cell[..., 3])
    px, py = (xs.min() + xs.max() + 1) / 2.0, (ys.min() + ys.max() + 1) / 2.0
    gy, gx = np.mgrid[0:FLIP_CELL, 0:FLIP_CELL] + 0.5
    off = (FLIP_CELL - CELL) / 2.0
    dx, dy = gx - (px + off), gy - (py + off - lift)
    c, s = math.cos(-ang), math.sin(-ang)
    sx, sy = ((dx * c - dy * s + px) * 8).astype(int), ((dx * s + dy * c + py) * 8).astype(int)
    ok = (sx >= 0) & (sy >= 0) & (sx < CELL * 8) & (sy < CELL * 8)
    out = np.zeros((FLIP_CELL, FLIP_CELL, 4), np.uint8)
    out[ok] = big[sy[ok], sx[ok]]
    return out


def placed(cell, lift):
    out = np.zeros((FLIP_CELL, FLIP_CELL, 4), np.uint8)
    o = (FLIP_CELL - CELL) // 2
    y = o - int(round(lift))
    cut = max(0, -y)
    assert not cell[:cut, :, 3].any(), "kare ustten tasiyor"
    out[y + cut:y + CELL, o:o + CELL] = cell[cut:]
    return out


def pitched(front, back, ang, lift):
    """one / arkaya bakan taklanin izdusumu: boy |cos| ile kisalir, ters yarida diger yuz bas asagi gorunur."""
    c = math.cos(ang)
    cell = front if c >= 0 else back[::-1]
    ys = np.nonzero(cell[..., 3])[0]
    mid, k = (ys.min() + ys.max() + 1) / 2.0, max(0.6, abs(c))
    ref = np.nonzero(front[..., 3])[0]
    base = (ref.min() + ref.max() + 1) / 2.0
    out = np.zeros_like(cell)
    for y in range(CELL):
        sy = int(math.floor((y + 0.5 - base) / k + mid))
        if 0 <= sy < CELL:
            out[y] = cell[sy]
    return placed(out, lift)


def flip_sheet(small):
    """baktigi yone one takla: yandan cevrilir, on / arka bakista kisalarak doner."""
    out = np.zeros((4 * FLIP_CELL, FLIP_N * FLIP_CELL, 4), np.uint8)
    for d, row in GAME_DIR_ROWS:
        for i in range(FLIP_N):
            q = i / (FLIP_N - 1.0)
            e, lift, tuck = q * q * (3 - 2 * q), FLIP_RISE * math.sin(math.pi * q), 0 < i < FLIP_N - 1
            if d in ("left", "right"):
                f = rotated(pick(small, {"left": 73 if tuck else 54, "right": 77 if tuck else 60}[d]), (-1 if d == "left" else 1) * 2 * math.pi * e, lift)
            else:
                fr, bk = (65, 69) if tuck else (42, 48)
                f = pitched(frame(small, fr if d == "down" else bk), frame(small, bk if d == "down" else fr), 2 * math.pi * e, lift)
            out[row * FLIP_CELL:(row + 1) * FLIP_CELL, i * FLIP_CELL:(i + 1) * FLIP_CELL] = f
    return out


INK = {"m": (86, 89, 96), "n": (158, 160, 194), "o": (128, 132, 151), "p": (193, 196, 217), "f": (135, 77, 54), "g": (240, 204, 180),
       "j": (255, 240, 247), "k": (246, 226, 214), "l": (226, 171, 131), "t": (69, 33, 1), "u": (107, 57, 26), "v": (135, 86, 20)}
HAIR = {(73, 76, 83), (107, 112, 131), (132, 134, 168), (178, 174, 201)}
FIST_SIDE = [".fff.", "fkkgf", "fjkgf", "fkggf", "flglf", ".fff."]
FIST_FRONT = [".fffff.", "fjkjkjf", "fklklkf", "fklklgf", "fglglgf", ".flllf.", "..fff.."]
FIST_BACK = [".fff.", "fkjkf", "fkgkf", "fgggf", "flllf"]
PALMS_SIDE = [".ff.", "fjkf", "fkkf", "fkgf", "fkgf", "fggf", "fllf", ".ff."]
PALMS_FRONT = ["..fff..", ".fkfkf.", "fjkfkjf", "fkgfgkf", "fkgfgkf", "flgfglf", ".fffff."]


def put(cell, x, y, rows):
    for dy, r in enumerate(rows):
        for dx, ch in enumerate(r):
            if ch != "." and 0 <= y + dy < CELL and 0 <= x + dx < CELL:
                cell[y + dy, x + dx] = INK[ch] + (255,)


def wipe(cell, x0, x1, y0, y1):
    """kol siler; sac pikselleri kalir."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            if cell[y, x, 3] and tuple(int(v) for v in cell[y, x, :3]) not in HAIR:
                cell[y, x] = 0


def moved(cell, dx, dy):
    out = np.zeros_like(cell)
    h, w = cell.shape[:2]
    out[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = cell[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return out


def sleeve(cell, x0, x1, y):
    n = x1 - x0
    k = min(5, n // 2)
    put(cell, x0, y, ["m" * n, "p" * (n // 2) + "n" * (n - n // 2), "n" * (n // 3) + "o" * (n - n // 3), "m" * (n - k) + "o" * k])
    put(cell, x1 - k, y + 4, ["m" * k])


def thrust_left(small, near, hand):
    """sola uzanan kol. near = izleyiciye yakin kol (gogsun onunden gecer), degilse uzak kol (yakin kol belde kalir)."""
    c = frame(small, 165).copy()
    if near:
        wipe(c, 28, 34, 24, 32)
        put(c, 27, 25, ["m", "m", "m", "m", "m"])
        sleeve(c, 14, 27, 25)
        y = 24
    else:
        sleeve(c, 14, 21, 24)
        y = 23
    if hand is FIST_SIDE:
        put(c, 10, y, hand)
    else:
        put(c, 11, y - 1, hand)
    return c


def thrust_down(small, both):
    """izleyiciye dogru yumruk (ekranin solundaki kol = sag el); both = iki el birlesik."""
    c = frame(small, 158).copy()
    wipe(c, 10, 19, 23, 32)
    put(c, 18, 24, [".mm", "mnn", "mno", "mno"])
    if both:
        wipe(c, 28, 36, 23, 32)
        put(c, 26, 24, ["mm.", "nnm", "onm", "onm"])
        put(c, 20, 26, PALMS_FRONT)
    else:
        put(c, 17, 26, FIST_FRONT)
    return c


def thrust_up(small):
    """arkadan: sag kol (ekranin sagi) basin yanindan ileri uzanir."""
    c = frame(small, 162).copy()
    wipe(c, 29, 38, 24, 32)
    put(c, 27, 14, [".mnom"] * 8 + ["mnnom", "mnnom", "nnnom", "nnoom", "nomm."])
    put(c, 28, 10, FIST_BACK)
    return c


def vurus_rows(small):
    """ad -> yon -> kareler."""
    far, near = thrust_left(small, False, FIST_SIDE), thrust_left(small, True, FIST_SIDE)
    palms = thrust_left(small, True, PALMS_SIDE)
    down, up, both = thrust_down(small, False), thrust_up(small), thrust_down(small, True)
    fl = lambda a: a[:, ::-1]
    g = lambda i: frame(small, i)

    def seq(wind, hit, rec, dx, dy):
        return [moved(wind, -dx, -dy), moved(wind, -2 * dx, -2 * dy)] + [moved(hit, 3 * dx, 3 * dy)] * 3 + [moved(hit, 2 * dx, 2 * dy), rec]

    def clap(a, b, hit, dx, dy):
        return [a, moved(b, -dx, -dy), moved(b, -dx, -dy)] + [moved(hit, 3 * dx, 3 * dy)] * 3 + [moved(hit, 2 * dx, 2 * dy)]

    return {
        "punchr": {"left": seq(g(167), far, g(166), -1, 0), "right": seq(fl(g(164)), fl(near), fl(g(166)), 1, 0),
                   "down": seq(g(156), down, g(158), 0, 1), "up": seq(g(160), up, g(162), 0, -1)},
        "punchl": {"left": seq(g(164), near, g(166), -1, 0), "right": seq(fl(g(167)), fl(far), fl(g(166)), 1, 0),
                   "down": seq(fl(g(156)), fl(down), fl(g(158)), 0, 1), "up": seq(fl(g(160)), fl(up), fl(g(162)), 0, -1)},
        "clap": {"left": clap(g(261), g(262), palms, -1, 0), "right": clap(g(265), g(266), fl(palms), 1, 0),
                 "down": clap(g(253), g(254), both, 0, 1), "up": clap(g(257), g(258), g(71), 0, -1)},
    }


KICK_FOOT = [".tt..", "tuut.", "tvut.", "tvuuk", "tuuul", ".ttt."]
KICK_SOLE = [".ttt.", "tuvut", "tvvut", "tuvut", "tuuut", "tuuut", ".ttt."]
KICK_AWAY = [".ttt", "tuut", "tuut", "tvut", ".kl."]
TUCK_SIDE = [".tt.", "ktut", "luut", ".tut", ".tt."]
TUCK_FRONT = ["tuut", "tvut", ".tt."]
TUCK_BACK = [".tt.", "tvvt", "tvut", "tuut", ".tt."]


def limb(cell, pts, widths, far=False):
    """eklemli, incelen bacak: ustten isik alan uc ton + kontur. far = arkadaki bacak (daha koyu)."""
    pts = [np.array(p, float) for p in pts]
    light = np.array((-0.33, -0.944))
    tone = "nno" if far else "pno"
    for y in range(CELL):
        for x in range(CELL):
            q, best = np.array((x, y), float), None
            for i in range(len(pts) - 1):
                a, v = pts[i], pts[i + 1] - pts[i]
                t = float(np.clip(np.dot(q - a, v) / np.dot(v, v), 0.0, 1.0))
                off, w = q - (a + v * t), widths[i] + (widths[i + 1] - widths[i]) * t
                r = float(np.hypot(*off)) - w / 2.0
                if best is None or r < best[0]:
                    best = (r, float(np.dot(off, light)) / max(0.5, w / 2.0))
            r, s = best
            if r <= 1.0:
                cell[y, x] = INK["m" if r > 0.0 else tone[0 if s > 0.35 else (1 if s > -0.35 else 2)]] + (255,)


def torso(small, idx, hip, slope):
    """bacaksiz govde; belin ustu satir satir kayarak yaslanir, bas tek parca kalir. sac silinmez."""
    src = frame(small, idx)
    out = np.zeros_like(src)
    for y in range(CELL):
        k = int(round((hip - max(y, 20)) * slope)) if y < hip else 0
        for x in range(CELL):
            c = tuple(int(v) for v in src[y, x, :3])
            if src[y, x, 3] and (y <= hip or c in HAIR) and 0 <= x + k < CELL:
                out[y, x + k] = src[y, x]
    return out


def stacked(*layers):
    out = np.zeros_like(layers[0])
    for c in layers:
        m = c[..., 3] > 0
        out[m] = c[m]
    return out


def leg(small, pts, widths, shoe, far=False):
    c = np.zeros_like(frame(small, 0))
    limb(c, pts, widths, far)
    put(c, *shoe)
    return c


def kick_left(small, chamber=False):
    """yandan: govde geriye yaslanir, bacak kalcadan uzanir, arka bacak karna cekili. chamber = uzatmadan onceki cekik diz."""
    rear = leg(small, [(22, 32), (19, 35.5), (24, 37)], [3.8, 3.4, 2.2], (26, 35, TUCK_SIDE), True)
    if chamber:
        front = leg(small, [(21, 31), (15, 29.5), (14, 34)], [4.6, 4.2, 3.0], (11, 35, [".tuut.", "tvuuut", ".tttt."]))
    else:
        front = leg(small, [(21, 31), (16, 30), (12, 28)], [4.4, 3.8, 2.6], (6, 23, KICK_FOOT))
    return stacked(rear, front, torso(small, 54, 30, 0.10 if chamber else 0.22))


def kick_down(small, chamber=False):
    """onden: ayakkabinin tabani izleyiciye doner, diger bacak yana acik dizle cekili."""
    rear = leg(small, [(24, 30), (28, 33.5), (24.5, 36)], [3.8, 3.4, 2.4], (22, 36, TUCK_FRONT), True)
    body = torso(small, 42, 28, 0.0 if chamber else 0.18)
    if chamber:
        return stacked(rear, leg(small, [(20, 30), (17, 31), (18, 35)], [4.8, 4.6, 3.4], (16, 36, TUCK_FRONT)), body)
    out = stacked(rear, leg(small, [(20, 30), (16, 33)], [5.0, 5.0], (13, 31, KICK_SOLE)), body)
    put(out, 13, 31, KICK_SOLE)
    return out


def kick_up(small, chamber=False):
    """arkadan: bacak ileri (yukari) uzandigi icin kisa gorunur ve govdeye yakin kalir; sag kol one gizli."""
    rear = leg(small, [(21, 32), (20, 35), (20.5, 37)], [4.2, 3.8, 3.0], (18, 36, TUCK_BACK), True)
    if chamber:
        return stacked(leg(small, [(24, 32), (28, 32), (27, 35)], [4.6, 4.2, 3.0], (25, 35, TUCK_BACK)), rear, torso(small, 175, 30, 0.0))
    body = torso(small, 175, 30, -0.18)
    wipe(body, 27, 40, 22, 40)
    return stacked(rear, leg(small, [(24, 32), (27.5, 29.5), (30, 26)], [5.0, 4.4, 3.2], (29, 20, KICK_AWAY)), body)


def hava_rows(small):
    """ad -> (fps, yon -> kareler): ucan tekme, donen tekme, yere carpma."""
    g, fl = (lambda i: frame(small, i)), (lambda a: a[:, ::-1])
    kick = {"left": kick_left(small), "down": kick_down(small), "up": kick_up(small)}
    kick["right"] = fl(kick["left"])
    draw = {"left": kick_left(small, True), "down": kick_down(small, True), "up": kick_up(small, True)}
    draw["right"] = fl(draw["left"])
    tuck = {"left": g(73), "right": g(77), "down": g(65), "up": g(69)}
    bend = {"left": g(72), "right": g(76), "down": g(64), "up": g(68)}
    rise = {"left": g(75), "right": g(79), "down": g(67), "up": g(71)}
    turn = ["left", "up", "right", "down"]
    kf, sf, mf = {}, {}, {}
    for d in DIRS:
        kf[d] = [placed(draw[d], 22), placed(kick[d], 23), placed(kick[d], 21), placed(kick[d], 17), placed(kick[d], 11), placed(draw[d], 3), placed(tuck[d], 0)]
        k = turn.index(d)
        sf[d] = [placed(kick[turn[(k + 1 + i) % 4]], l) for i, l in enumerate((18, 20, 21, 20, 17, 12, 7, 2))]
        mf[d] = [placed(rise[d], l) for l in (17, 23, 27, 28, 25)] + [placed(bend[d], 16)] + [placed(tuck[d], 0)] * 5
    return {"kick": (22.0, kf), "spink": (20.0, sf), "slam": (20.0, mf)}


def odak_rows(small):
    """Space ile eve kalkan aktarma: avuclar acik durus + 1 piksel nefes (obur karakterlerin odak_ dongusu gibi)."""
    out = {}
    for d, idx in (("down", 254), ("up", 258), ("left", 262), ("right", 266)):
        a = frame(small, idx)
        b = a.copy()
        b[1:36] = a[:35]
        b[0] = 0
        out[d] = [a] * 3 + [b] * 3
    return out


def write_frames(entries):
    """entries: (ad, hucre, kare sayisi, dongu, fps)"""
    ext, subs, anims = [], [], []
    for name, cell, n, loop, fps in entries:
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{KEY}/sheets/{name}.png" id="{len(ext) + 1}"]')
        for d, row in GAME_DIR_ROWS:
            refs = []
            for c in range(n):
                subs.append(f'[sub_resource type="AtlasTexture" id="AtlasTexture_{len(subs) + 1}"]\natlas = ExtResource("{len(ext)}")\n'
                            f"region = Rect2({c * cell}, {row * cell}, {cell}, {cell})\n")
                refs.append('{"duration": 1.0,"texture": SubResource("AtlasTexture_%d")}' % len(subs))
            anims.append('{"frames": [%s],"loop": %s,"name": &"%s_%s","speed": %s}' % (", ".join(refs), "true" if loop else "false", name, d, fps))
    text = [f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(subs) + 1} format=3]', ""] + ext + ["", "\n".join(subs), "[resource]",
            "animations = [" + ", ".join(anims) + "]", ""]
    out = os.path.join(CHAR_DIR, f"{KEY}_frames.tres")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(text))
    print(f"yazildi: {os.path.relpath(out, ROOT)} ({len(ext)} doku, {len(subs)} kare, {len(anims)} klip)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=os.path.join(os.path.expanduser("~"), "Desktop", "arashi ken", "arashi ken.png"))
    small = load_small(ap.parse_args().src)
    sheet_dir = os.path.join(CHAR_DIR, KEY, "sheets")
    os.makedirs(sheet_dir, exist_ok=True)
    entries = []

    def save(name, arr, cell, n, loop, fps):
        Image.fromarray(arr).save(os.path.join(sheet_dir, name + ".png"))
        entries.append((name, cell, n, loop, fps))

    for name, start, n, loop, fps in BLOCKS:
        save(name, build_sheet(small, start, n), CELL, n, loop, fps)
    for name, rows, loop, fps in CUSTOM:
        n = len(rows["down"])
        arr = np.zeros((4 * CELL, n * CELL, 4), np.uint8)
        for d, row in GAME_DIR_ROWS:
            for i, idx in enumerate(rows[d]):
                arr[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = pick(small, idx)
        save(name, arr, CELL, n, loop, fps)
    for name, rows in vurus_rows(small).items():
        arr = np.zeros((4 * CELL, 7 * CELL, 4), np.uint8)
        for d, row in GAME_DIR_ROWS:
            for i, c in enumerate(rows[d]):
                arr[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = c
        save(name, arr, CELL, 7, False, 18.0)
    arr = np.zeros((4 * CELL, 6 * CELL, 4), np.uint8)
    rows = odak_rows(small)
    for d, row in GAME_DIR_ROWS:
        for i, c in enumerate(rows[d]):
            arr[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = c
    save("odak", arr, CELL, 6, True, 5.0)
    save("flip", flip_sheet(small), FLIP_CELL, FLIP_N, False, 24.0)
    for name, (fps, rows) in hava_rows(small).items():
        n = len(rows["down"])
        arr = np.zeros((4 * FLIP_CELL, n * FLIP_CELL, 4), np.uint8)
        for d, row in GAME_DIR_ROWS:
            for i, c in enumerate(rows[d]):
                arr[row * FLIP_CELL:(row + 1) * FLIP_CELL, i * FLIP_CELL:(i + 1) * FLIP_CELL] = c
        save(name, arr, FLIP_CELL, n, False, fps)
    write_frames(entries)
    Image.fromarray(frame(small, 0)).save(os.path.join(CHAR_DIR, f"{KEY}_portrait.png"))


if __name__ == "__main__":
    main()
