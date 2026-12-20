import os
import sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
HARITA = os.path.join(ROOT, "harita")
ICERIK = os.path.abspath(os.path.join(ROOT, "..", "Harita içerikleri"))
OUT_DIR = os.path.join(ROOT, "assets", "map", "ev_kapi")
PREVIEW = os.path.join(HERE, "out")
FRAMES = 4
T = 16


def rgba(p):
    return np.array(Image.open(p).convert("RGBA")).astype(np.int32)


def door_from_cells(sheet, cells, w, h):
    out = np.zeros((h * T, w * T, 4), np.int32)
    for (cx, cy), (ax, ay) in cells:
        out[cy * T:(cy + 1) * T, cx * T:(cx + 1) * T] = sheet[ay * T:(ay + 1) * T, ax * T:(ax + 1) * T]
    return out


def lum(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11


def find_offset(base, frame0):
    bh, bw = base.shape[:2]
    mask = base[..., 3] > 0
    bl = lum(base)
    best = None
    for y in range(frame0.shape[0] - bh + 1):
        for x in range(frame0.shape[1] - bw + 1):
            c = frame0[y:y + bh, x:x + bw]
            if (c[..., 3][mask] == 0).mean() > 0.05:
                continue
            s = np.abs(lum(c)[mask] - bl[mask]).mean()
            if best is None or s < best[0]:
                best = (s, x, y)
    return best


def palette_map(src0, base):
    votes = {}
    m = (src0[..., 3] > 0) & (base[..., 3] > 0)
    for a, b in zip(src0[m].reshape(-1, 4), base[m].reshape(-1, 4)):
        votes.setdefault(tuple(a), {}).setdefault(tuple(b), 0)
        votes[tuple(a)][tuple(b)] += 1
    return {k: max(v.items(), key=lambda kv: kv[1])[0] for k, v in votes.items()}


def patch_frames(base, pack_frames):
    pm = palette_map(pack_frames[0], base)
    out = [base.copy()]
    for f in pack_frames[1:]:
        cur = base.copy()
        diff = np.any(f != pack_frames[0], axis=-1)
        for y, x in zip(*np.nonzero(diff)):
            c = tuple(f[y, x])
            cur[y, x] = pm.get(c, c)
        out.append(cur)
    return out


def largest_blob(m):
    seen = np.zeros_like(m)
    best = []
    h, w = m.shape
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]:
            continue
        st, blob = [(y0, x0)], []
        seen[y0, x0] = True
        while st:
            y, x = st.pop()
            blob.append((y, x))
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < h and 0 <= xx < w and m[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True
                    st.append((yy, xx))
        if len(blob) > len(best):
            best = blob
    out = np.zeros_like(m)
    for y, x in best:
        out[y, x] = True
    ys, xs = np.nonzero(out)
    box = np.zeros_like(m)
    box[ys.min():ys.max() + 1, xs.min():xs.max() + 1] = True
    return box


def pack_strip(pack, base, frame_rects, label):
    frames0 = pack[frame_rects[0][1]:frame_rects[0][3], frame_rects[0][0]:frame_rects[0][2]]
    s, ox, oy = find_offset(base, frames0)
    bh, bw = base.shape[:2]
    best = None
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            x, y = ox + dx, oy + dy
            if x < 0 or y < 0:
                continue
            q = [pack[r[1] + y:r[1] + y + bh, r[0] + x:r[0] + x + bw] for r in frame_rects]
            if any(f.shape[:2] != (bh, bw) for f in q):
                continue
            moving = np.zeros((bh, bw), bool)
            for f in q[1:]:
                moving |= np.any(f != q[0], axis=-1)
            if not moving.any():
                continue
            moving = largest_blob(moving)
            d = np.abs(lum(q[0])[moving] - lum(base)[moving]).mean()
            if best is None or d < best[0]:
                best = (d, x, y, q)
    sd, ox, oy, pf = best
    box = None
    for f in pf[1:]:
        m = np.any(f != pf[0], axis=-1)
        box = m if box is None else (box | m)
    box = largest_blob(box)
    pf = [np.where(box[..., None], f, pf[0]) for f in pf]
    print("%s: hizalama x=%d y=%d fark=%.2f kapı farkı=%.2f" % (label, ox, oy, s, sd))
    assert sd < 4.0, "%s: paket karesi evin kapısıyla eşleşmedi" % label
    return patch_frames(base, pf)


COL_STONE = {0xc5b3ad, 0xa28c8c, 0x9a8176, 0x8d776e, 0x826d67, 0x615250, 0x75625e, 0xd3beb4, 0x504444, 0x4b3b3e, 0x542e25,
             0x392d38, 0x3d2e30}
COL_GAP = (0x39, 0x2d, 0x38, 255)
COL_SEAM_X = 7
COL_LEAF = [1.0, 0.68, 0.42, 0.18]


def col_frames(base):
    h, w = base.shape[:2]
    wood = np.zeros((h, w), bool)
    for y in range(h):
        for x in range(w):
            c = base[y, x]
            if c[3] > 0 and (int(c[0]) << 16 | int(c[1]) << 8 | int(c[2])) not in COL_STONE:
                wood[y, x] = True
    out = [base.copy()]
    for k in range(1, FRAMES):
        f = COL_LEAF[k]
        cur = base.copy()
        for y in range(h):
            xs = np.nonzero(wood[y])[0]
            if len(xs) == 0:
                continue
            a, b = int(xs.min()), int(xs.max())
            for x in range(a, b + 1):
                if wood[y, x]:
                    cur[y, x] = COL_GAP
            lw = max(1, int(round((COL_SEAM_X - a) * f)))
            for x in range(a, a + lw):
                sx = a + int((x - a) / f)
                if sx < COL_SEAM_X and wood[y, sx]:
                    cur[y, x] = base[y, sx]
            rw = max(1, int(round((b - COL_SEAM_X) * f)))
            for x in range(b - rw + 1, b + 1):
                sx = b - int((b - x) / f)
                if sx > COL_SEAM_X and wood[y, sx]:
                    cur[y, x] = base[y, sx]
        out.append(cur)
    return out


def save(name, frames, base):
    for i, f in enumerate(frames):
        lost = (base[..., 3] > 0) & (f[..., 3] == 0)
        assert not lost.any(), "%s kare %d: kapalı kapının üstünü örtmüyor" % (name, i)
    assert np.array_equal(frames[0], base), name + ": kare 0 kapalı kapı değil"
    h, w = base.shape[:2]
    strip = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        strip[:, i * w:(i + 1) * w] = f.astype(np.uint8)
    os.makedirs(OUT_DIR, exist_ok=True)
    Image.fromarray(strip).save(os.path.join(OUT_DIR, name + ".png"))
    os.makedirs(PREVIEW, exist_ok=True)
    big = Image.fromarray(strip).resize((strip.shape[1] * 4, strip.shape[0] * 4), Image.NEAREST)
    bg = Image.new("RGBA", big.size, (60, 90, 60, 255))
    bg.alpha_composite(big)
    bg.convert("RGB").save(os.path.join(PREVIEW, name + ".png"))
    print("%s: %dx%d x %d kare" % (name, w, h, len(frames)))


def main():
    ham = rgba(os.path.join(HARITA, "Hamam ev", "Exterrior_objects.png"))
    base = ham[5 * T:8 * T, 4 * T:6 * T]
    pack = rgba(os.path.join(HARITA, "Hamam ev", "Doors_windows.png"))
    best = None
    for col in range(0, pack.shape[1] // T - 1):
        r = [(col * T, k * 48, col * T + 2 * T, k * 48 + 48) for k in range(FRAMES)]
        sub = pack[0:48, col * T:col * T + 2 * T]
        s = find_offset(base, sub)
        if s is not None and (best is None or s[0] < best[0]):
            best = (s[0], r)
    save("hamam", pack_strip(pack, base, best[1], "hamam"), base)

    koy = rgba(os.path.join(HARITA, "köy insalar", "Tiled_files", "Exterior_house.png"))
    base = koy[11 * T:14 * T, 14 * T:17 * T]
    pack = rgba(os.path.join(HARITA, "köy insalar", "Tiled_files", "kapı açıp kapama.png"))
    best = (0, [(0, k * 48, pack.shape[1], k * 48 + 48) for k in range(FRAMES)])
    save("koy", pack_strip(pack, base, best[1], "koy"), base)

    avci = rgba(os.path.join(HARITA, "Avcı ev", "Avci_ev_dis.png"))
    base = door_from_cells(avci, [((0, 0), (6, 6)), ((1, 0), (7, 6)), ((0, 1), (8, 6)), ((1, 1), (9, 6))], 2, 2)
    pack = rgba(os.path.join(ICERIK, "yeni başlangıç evi", "PNG", "Doors.png"))
    best = None
    for y0 in range(0, pack.shape[0] - 32 + 1):
        sub = pack[y0:y0 + 32, 0:32]
        s = find_offset(base, sub)
        if s is not None and (best is None or s[0] < best[0]):
            best = (s[0], [(k * 32, y0, k * 32 + 32, y0 + 32) for k in range(FRAMES)])
    save("avci", pack_strip(pack, base, best[1], "avci"), base)

    col = rgba(os.path.join(HARITA, "Çöl ev", "Col_ev_dis.png"))
    base = door_from_cells(col, [((0, 0), (5, 4)), ((0, 1), (6, 4))], 1, 2)
    save("col", col_frames(base), base)


if __name__ == "__main__":
    sys.exit(main())
