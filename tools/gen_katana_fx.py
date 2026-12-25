import math, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "katana_kaynak.png")
OUT = os.path.join(ROOT, "assets", "fx", "katana")
WHITE, ICE, CYAN, STEEL, INK = (255, 255, 255, 255), (196, 243, 255, 255), (112, 206, 232, 235), (52, 104, 158, 205), (18, 24, 46, 190)


def longer(img, blade=11, grip=3):
    a = np.array(img)
    n = 32 + blade + grip
    out = np.zeros((n, n, 4), np.uint8)
    cut_g, cut_b = -17, -1

    def put(x, y, c):
        if 0 <= x < n and 0 <= y < n and c[3]:
            out[y, x] = c
    for y in range(32):
        for x in range(32):
            c = a[y, x]
            if not c[3]:
                continue
            s = x - y
            sh = (grip if s > cut_g else 0) + (blade if s > cut_b else 0)
            put(x + sh, y + blade + grip - sh, c)
            for cut, cnt, base in ((cut_g, grip, 0), (cut_b, blade, grip)):
                if cut - 1 <= s <= cut:
                    for k in range(1, cnt + 1):
                        put(x + base + k, y + blade + grip - base - k, c)
    return Image.fromarray(out, "RGBA")


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def paint(w, h):
    return np.zeros((h, w, 4), np.uint8)


R = 70.0
S = 168
A0, A1 = -1.75, 1.55


def clean(img, least=26):
    on = img[..., 3] > 0
    h, w = on.shape
    pad = np.pad(on, 1)
    for _ in range(2):
        n = sum(np.roll(np.roll(pad, dy, 0), dx, 1).astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy)
        pad &= n >= 2
    on = pad[1:-1, 1:-1].copy()
    seen = np.zeros_like(on)
    for y0, x0 in zip(*np.nonzero(on)):
        if seen[y0, x0]:
            continue
        stack, part = [(y0, x0)], []
        seen[y0, x0] = True
        while stack:
            y, x = stack.pop()
            part.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    b, c = y + dy, x + dx
                    if 0 <= b < h and 0 <= c < w and on[b, c] and not seen[b, c]:
                        seen[b, c] = True
                        stack.append((b, c))
        if len(part) < least:
            for y, x in part:
                on[y, x] = False
    img[~on] = 0
    return img


def arc_frame(head, tail, thick, white, strands):
    img = paint(S, S)
    yy, xx = np.mgrid[0:S, 0:S]
    x = xx - S / 2 + 0.5
    y = yy - S / 2 + 0.5
    r = np.hypot(x, y)
    u = (np.arctan2(y, x) - A0) / (A1 - A0)
    v = (u - tail) / max(1e-6, head - tail)
    ok = (v > 0) & (v < 1)
    vc = np.clip(v, 0, 1)
    th = thick * np.where(ok, np.power(vc, 1.05) * np.power(1 - vc, 0.38), 0) / 0.555
    d = R - r + np.where(ok, 5.0 * np.power(1 - vc, 3), 0)
    q = np.where(th > 1.1, d / np.maximum(th, 0.01), 9)
    inside = (d >= 0) & (q <= 1)
    if strands > 0:
        for c, wd, end in ((0.40, 0.15, 0.72), (0.74, 0.18, 0.90)):
            inside &= ~(np.abs(q - c) < wd * strands * smooth(end, end - 0.5, v))
    for lim, col in ((1.0, INK), (0.84, STEEL), (0.62, CYAN), (0.40, ICE), (0.30 * white, WHITE)):
        img[inside & (q <= lim)] = col
    return clean(img)


def lens_frame(w, h, tail, head, thick, tone, bow):
    img = paint(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    x = (xx - w / 2 + 0.5) / (w / 2 - 2)
    y = yy - h / 2 + 0.5 - bow * (x * x - 0.35)
    v = np.clip((x - tail) / max(0.01, head - tail), 0, 1)
    half = thick * 0.5 * np.power(v, 1.1) * np.power(1 - v, 0.8) / 0.345
    d = np.abs(y)
    ins = (v > 0) & (v < 1) & (d <= np.maximum(half, 0.55))
    q = d / np.maximum(half, 0.55)
    ramp = [INK, STEEL, CYAN, ICE, WHITE]
    big = half > 2.2
    img[ins] = ramp[min(4, tone)]
    for lim, back in ((1.0, 4), (0.86, 3), (0.72, 2), (0.56, 1), (0.42, 0)):
        img[ins & big & (q <= lim)] = ramp[max(0, tone - back)]
    return clean(img, 12)


ARC = [(0.74, 0.0, 17, 1.0, 0), (1.0, 0.03, 23, 1.0, 0), (1.0, 0.12, 22, 0.9, 0.35), (1.0, 0.26, 19, 0.6, 0.75),
       (1.0, 0.42, 15, 0.3, 1.0), (1.0, 0.58, 11, 0.0, 1.1), (1.0, 0.74, 7, 0.0, 1.2)]
LENS = [(-1.0, 0.35, 2, 4), (-1.0, 1.0, 5, 4), (-1.0, 1.0, 15, 4), (-0.9, 1.0, 18, 4), (-0.7, 1.0, 14, 4),
        (-0.42, 1.0, 10, 3), (-0.08, 1.0, 6, 2), (0.3, 1.0, 3, 1)]


def sheet(frames):
    h, w = frames[0].shape[:2]
    s = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        s[:, i * w:(i + 1) * w] = f
    return Image.fromarray(s, "RGBA"), w, h


def main():
    os.makedirs(OUT, exist_ok=True)
    longer(Image.open(SRC).convert("RGBA")).save(os.path.join(ROOT, "assets", "weapons", "katana", "kilic.png"))
    sets = [("savurus", [arc_frame(*f) for f in ARC], [1.0, 1.4, 1.2, 1.4, 1.6, 1.6, 1.6]),
            ("itto", [lens_frame(190, 27, *f, 5.0) for f in LENS], [1.0, 1.6, 1.0, 1.6, 1.4, 1.6, 1.8, 1.8]),
            ("yara", [lens_frame(78, 17, f[0], f[1], f[2] * 0.55, f[3], 2.5) for f in LENS], [0.6, 0.8, 1.0, 1.4, 1.2, 1.4, 1.4, 1.2])]
    ext, sub, anims = [], [], []
    for name, frames, dur in sets:
        im, w, h = sheet(frames)
        im.save(os.path.join(OUT, name + ".png"))
        ext.append('[ext_resource type="Texture2D" path="res://assets/fx/katana/%s.png" id="%s"]' % (name, name))
        rows = []
        for i in range(len(frames)):
            sub.append('[sub_resource type="AtlasTexture" id="%s_%d"]\natlas = ExtResource("%s")\nregion = Rect2(%d, 0, %d, %d)\n' % (name, i, name, i * w, w, h))
            rows.append('{\n"duration": %s,\n"texture": SubResource("%s_%d")\n}' % (dur[i], name, i))
        anims.append('{\n"frames": [%s],\n"loop": false,\n"name": &"%s",\n"speed": 40.0\n}' % (", ".join(rows), name))
    t = '[gd_resource type="SpriteFrames" format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n"
    open(os.path.join(OUT, "kesik_frames.tres"), "w", encoding="utf-8", newline="\n").write(t)


main()
