# Silah kombosu patlama sayfalari (kb_*): unTied Games "Super Pixel Effects Gigapack" karelerinden.
# Isin / halka cizgileri morfolojik acma ile silinir, dagilan son kareler atilir, 1 px koyu kontur eklenir.
#   python tools/gen_kombo_patlama.py   (sonra godot --headless --import)
import glob
import os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.dirname(ROOT), "yeni efektler", "efekt 2", "Super Pixel Effects Gigapack (Free Version)", "PNG")
OUT = os.path.join(ROOT, "assets", "fx", "enchant")

BLAST = "stylized_explosion_001_%s_yellow"
# ad: (kaynak, kare araligi, fps, cizgi temizle, palet (acik -> koyu; None = kaynak), kontur)
SHEETS = {
    "kb_ates": (BLAST % "large", (1, 8), 18, 3, None, "#3a1420", ["#d8421f", "#8f2418"]),
    "kb_ates_s": (BLAST % "small", (1, 8), 20, 2, None, "#3a1420", ["#d8421f", "#8f2418"]),
    "kb_toz": (BLAST % "large", (1, 8), 18, 3, ["#f3e6c8", "#dcc598", "#bd9c6c", "#94714a", "#6d5038", "#57463a"], "#2e2119", ["#8a6a46", "#5f4733"]),
    "kb_toz_s": (BLAST % "small", (1, 8), 20, 2, ["#f3e6c8", "#dcc598", "#bd9c6c", "#94714a", "#6d5038", "#57463a"], "#2e2119", ["#8a6a46", "#5f4733"]),
    "kb_hava": (BLAST % "large", (1, 8), 20, 3, ["#ffffff", "#f4fafd", "#dcebf3", "#c3d9e6", "#a9c4d6", "#93b1c6"], "#5d7690"),
    "kb_hava_s": (BLAST % "small", (1, 8), 22, 2, ["#ffffff", "#f4fafd", "#dcebf3", "#c3d9e6", "#a9c4d6", "#93b1c6"], "#5d7690"),
    "kb_mor": (BLAST % "large", (1, 8), 18, 3, ["#fbeaff", "#ecb6ff", "#cf7af2", "#a04ed6", "#6f34a6", "#4c2a78"], "#22103c", ["#8a3fc4", "#55298a"]),
    "kb_mor_s": (BLAST % "small", (1, 8), 20, 2, ["#fbeaff", "#ecb6ff", "#cf7af2", "#a04ed6", "#6f34a6", "#4c2a78"], "#22103c", ["#8a3fc4", "#55298a"]),
    "kb_volt": ("lightning_burst_003_large_violet", (1, 7), 20, -6, ["#ffffff", "#fff3a8", "#8fd0ff", "#3f86e6"], None, None, 4),
    "kb_kan": ("burst_splatter_003_large_green", (0, 6), 18, -6, ["#ff8a78", "#e8403f", "#b31f31", "#741628"], None),
    "kb_isik": ("round_sparkle_burst_001_large_blue", (3, 4, 6, 7, 8, 9), 18, -4, ["#ffffff", "#fff0b0", "#ffd45e", "#f0a838"], None, None, 0),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.uint8)


def shift_stack(m, k, fn):
    h, w = m.shape
    p = np.pad(m, k)
    out = None
    for dy in range(k):
        for dx in range(k):
            s = p[dy:dy + h + k, dx:dx + w + k]
            out = s.copy() if out is None else fn(out, s)
    return out


def opened(m, k):
    h, w = m.shape
    er = shift_stack(m, k, np.logical_and)
    pe = np.pad(er, k)
    out = np.zeros((h + k, w + k), bool)
    for dy in range(k):
        for dx in range(k):
            out |= pe[k - dy:k - dy + h + k, k - dx:k - dx + w + k]
    return out[k:k + h, k:k + w]


def label(a, diag=False):
    lab = np.zeros(a.shape, int)
    n = 0
    nb = [(0, 1), (1, 0), (0, -1), (-1, 0)] + ([(1, 1), (1, -1), (-1, 1), (-1, -1)] if diag else [])
    for y, x in zip(*np.nonzero(a)):
        if lab[y, x]:
            continue
        n += 1
        lab[y, x] = n
        st = [(y, x)]
        while st:
            cy, cx = st.pop()
            for dy, dx in nb:
                qy, qx = cy + dy, cx + dx
                if 0 <= qy < a.shape[0] and 0 <= qx < a.shape[1] and a[qy, qx] and not lab[qy, qx]:
                    lab[qy, qx] = n
                    st.append((qy, qx))
    return lab, n


def near(m, r):
    """Maskeye uzakligi <= r olan pikseller (daire genisletme)."""
    p = np.pad(m, r)
    h, w = m.shape
    out = np.zeros((h, w), bool)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r + r * 0.5:
                out |= p[r + dy:r + dy + h, r + dx:r + dx + w]
    return out


def closed(m, r):
    big = np.pad(m, r + 2)
    c = ~near(~near(big, r), r)
    lab, _n = label(~c)
    return ((lab != lab[0, 0]) | c)[r + 2:-r - 2, r + 2:-r - 2]


def lumps(a, k):
    """Yalniz dolgun parcalar: ince isin ve yay kalintilarini (en kalin yeri < esik) atar."""
    a = opened(a, k)
    lab, n = label(a)
    thick = opened(a, k + 2)
    for i in range(1, n + 1):
        m = lab == i
        if not (m & thick).any():
            a = a & ~m
    return a


def no_specks(a, least):
    lab, n = label(a, True)
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() < least:
            a = a & ~m
    return a


def drop_ring(a):
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - (w - 1) / 2, yy - (h - 1) / 2)
    best = None
    for r10 in range(80, 320, 5):
        r = r10 / 10
        ring = np.abs(d - r) < 1.6
        cover = a[ring].mean()
        if cover > 0.22 and (best is None or cover > best[0]):
            best = (cover, r)
    return a if best is None else a & ~(np.abs(d - best[1]) < 2.3)


def build(name, src, span, fps, clean, pal, outline, fill=None, ring_from=99):
    d = glob.glob(os.path.join(SRC, "*", "*", src))[0]
    frames = [np.array(Image.open(f).convert("RGBA")) for f in sorted(glob.glob(os.path.join(d, "*.png")))]
    cols = sorted({tuple(c) for f in frames for c in f[f[..., 3] > 0][:, :3].reshape(-1, 3).tolist()},
                  key=lambda c: -(0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]))
    out = []
    for fi, f in enumerate(frames[span[0]:span[1]] if len(span) == 2 else [frames[q] for q in span]):
        a = f[..., 3] > 127
        if clean > 0:
            a = lumps(a, clean * 3 if fi == 0 else clean)
        elif clean < 0:
            a = no_specks(drop_ring(a) if fi >= ring_from else a, -clean)
        g = np.zeros((f.shape[0] + 2, f.shape[1] + 2, 4), np.uint8)
        body = np.zeros(g.shape[:2], bool)
        body[1:-1, 1:-1] = a
        rgbv = f[..., :3].copy()
        if pal:
            for i, c in enumerate(cols):
                m = (f[..., :3] == np.array(c, np.uint8)).all(-1)
                rgbv[m] = rgb(pal[min(i * len(pal) // len(cols), len(pal) - 1)])
        g[1:-1, 1:-1][a, :3] = rgbv[a]
        g[body, 3] = 255
        if fill and fi in (1, 2):
            rad = clean * 3 + (fi - 1) * clean
            mass = closed(body, rad)
            core = mass & ~body
            g[core, :3] = rgb(fill[fi - 1])
            g[core, 3] = 255
            body = mass
        if outline:
            p = np.pad(body, 1)
            rim = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
            e = rim & ~body
            g[e, :3] = rgb(outline)
            g[e, 3] = 255
        out.append(g)
    while out and out[-1][..., 3].sum() < 255 * 12:
        out.pop()
    h, w = out[0].shape[:2]
    Image.fromarray(np.concatenate(out, 1)).save(os.path.join(OUT, name + "_sheet.png"), optimize=True)
    t = '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/enchant/%s_sheet.png" id="1"]\n\n' % name
    for i in range(len(out)):
        t += '[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, 0, %d, %d)\n\n' % (i, i * w, w, h)
    fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(len(out)))
    t += '[resource]\nanimations = [{\n"frames": [%s],\n"loop": false,\n"name": &"play",\n"speed": %.1f\n}]\n' % (fr, fps)
    with open(os.path.join(OUT, name + "_frames.tres"), "w", encoding="utf8", newline="\n") as fh:
        fh.write(t)
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.hypot(xx - (w - 1) / 2, yy - (h - 1) / 2)
    rv = max(np.percentile(dist[g[..., 3] > 0], 97) for g in out)
    print('%-10s %d kare %dx%d renk %d  gorunen yaricap %.1f px = %.0f dunya' % (name, len(out), w, h, len(cols), rv, rv * 1.212))


if __name__ == "__main__":
    for k, v in SHEETS.items():
        build(k, *v)
