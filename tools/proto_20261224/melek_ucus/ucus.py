"""python ucus.py CIKTI -> A (kanatli kosu) ve B (suzulme) sayfalari: 96x96 kare, 4 satir (down,left,right,up)"""
import os, sys
from PIL import Image, ImageOps
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kanat as K
SH = "assets/characters/melek/sheets/"
WINGC = {(0xd3, 0xcb, 0xf2), (0xe5, 0xde, 0xef), (0x9e, 0x97, 0xb6), (0x5c, 0x57, 0x64)}
PAL = {'H': 'a87f20', 'h': '784e0f', 's': '653925', 'o': '503615', 'G': 'd8b039', 'k': '2f1b0c', 'S': 'b9724b', 'g': '353011', 'L': 'e9b689', 'l': 'd89866', 'c': '605d20', 'K': '1a0e03', 'Y': 'eed767', 'C': '8e8336', 'e': '2f0f02', 'B': '3d1104', 't': '16422f', 'T': '0c2c1a', 'q': '081f0b', 'R': '8d3636', 'x': '571c1c'}
ROWS = {"down": 0, "left": 1, "right": 2, "up": 3}
C = 24


def rgb(ch):
    h = PAL[ch]
    return (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), 255)


def cell(sheet, f, d):
    im = Image.open(SH + sheet + ".png").convert("RGBA")
    return im.crop((f * 48, ROWS[d] * 48, f * 48 + 48, ROWS[d] * 48 + 48))


def strip(im):
    im = im.copy()
    p = im.load()
    for y in range(48):
        for x in range(48):
            if p[x, y][3] and p[x, y][:3] in WINGC:
                p[x, y] = (0, 0, 0, 0)
    return im


def paint(im, rows):
    p = im.load()
    for y, x0, t in rows:
        for i, ch in enumerate(t):
            if ch == '.':
                continue
            p[x0 + i, y] = (0, 0, 0, 0) if ch == '_' else rgb(ch)
    return im


def clear(im, y0):
    im.paste((0, 0, 0, 0), (0, y0, 48, 48))
    return im


BACK = [(22, 19, "gkSSSSSSkg"), (23, 18, "gcgkSRRSkgcg"), (24, 18, "gCcgkggkgcCg"), (25, 18, "sgccgCCgccgs"), (26, 18, "sSkgccgckgSs"), (27, 18, "sLSqTttTqSLs")]


def fly_body(d, k):
    if d == "down":
        b = clear(strip(cell("idle", 0, d)), 33)
        a = [(33, 18, "gkkkkkkkkkkg"), (34, 20, "sLlssSls"), (35, 20, "sLlssSls"), (36, 20, "sLlsKeeK"), (37, 20, "KeeKKBeK"), (38, 20, "KLBK.KK"), (39, 21, "KK")]
        c = [(33, 18, "gkkkkkkkkkkg"), (34, 20, "sLlssLls"), (35, 20, "sLlssLls"), (36, 20, "sLlssLls"), (37, 20, "KeeKKeeK"), (38, 20, "KLBKKBK"), (39, 21, "KK.KK")]
        return paint(b, c if k else a)
    if d == "up":
        b = clear(strip(cell("idle", 0, d)), 33)
        paint(b, BACK)
        a = [(33, 19, "gkkkkkkkkg"), (34, 20, "sLlssSSs"), (35, 20, "sLlssSSs"), (36, 20, "sLlsKeeK"), (37, 20, "KeeKKBBK"), (38, 20, "KBBK.KK"), (39, 21, "KK")]
        c = [(33, 19, "gkkkkkkkkg"), (34, 20, "sLlssLls"), (35, 20, "sLlssLls"), (36, 20, "sLlssLls"), (37, 20, "KeeKKeeK"), (38, 20, "KBBKKBK"), (39, 21, "KK.KK")]
        return paint(b, c if k else a)
    b = strip(cell("run", 2, "left"))
    clear(b, 28)
    paint(b, [(21, 24, "kkkg"), (22, 25, "sgCkg"), (23, 28, "gs")])
    s = [(28, 21, "hhHgggcgk"), (29, 21, "hHcccgCgk"), (30, 22, "hgcCgkcCgk"), (31, 23, "kgcgCcgkcCgk"), (32, 24, "kgkcCcgcCcggk"), (33, 26, "kkgkggcgkgk")]
    if k:
        s += [(34, 29, "sLLlskSSSs"), (35, 31, "sLLlsSSSKK"), (36, 33, "sLLlsKeBeK"), (37, 35, "sKeeKKKK"), (38, 36, "KBBeK"), (39, 37, "KKK")]
    else:
        s += [(34, 28, "sLLlskSSs"), (35, 30, "sLLlsSSSs"), (36, 32, "sLLlsSSKK"), (37, 34, "sLKKeeBeK"), (38, 35, "KeeBKKKK"), (39, 36, "KBeeK"), (40, 37, "KKK")]
    paint(b, s)
    return b if d == "left" else ImageOps.mirror(b)


def dark(w):
    m = {K.LIGHT: K.MID, K.MID: (0xb8, 0xb0, 0xd6, 255), K.RIM: (0x86, 0x7f, 0xa0, 255), K.UNDER: K.UNDER}
    w = w.copy()
    p = w.load()
    for y in range(w.height):
        for x in range(w.width):
            if p[x, y][3]:
                p[x, y] = m[p[x, y]]
    return w


def put(cv, w, x, y, mir=False, half=None):
    """x, y: omuz pikseli (48'lik hucre koordinati)."""
    rx, ry = int(K.ROOT[0]), int(K.ROOT[1])
    if mir:
        w = ImageOps.mirror(w)
        rx = K.SZ[0] - 1 - rx
    lay = Image.new("RGBA", cv.size)
    lay.paste(w, (C + x - rx, C + y - ry))
    if half is not None:
        lay.paste((0, 0, 0, 0), (0, 0, C + half, 96) if not mir else (C + half, 0, 96, 96))
        p = lay.load()
        ex = C + half if not mir else C + half - 1
        for yy in range(96):
            if p[ex, yy][3] and p[ex, yy] != K.UNDER:
                p[ex, yy] = K.RIM
    cv.alpha_composite(lay)


SHOULDER = {"idle": 0}


def compose(d, body, ph, dy):
    """dy: govde kaymasi (asagi +); kanat omzu govdeyle gider."""
    cv = Image.new("RGBA", (96, 96))
    if d in ("down", "up"):
        if d == "up":
            cv.alpha_composite(body, (C, C))
        gap = 5 if d == "down" else 3
        w = K.flap(ph)
        put(cv, w, 24 + gap, 25 + dy, False, 25 if d == "up" else None)
        put(cv, w, 23 - gap, 25 + dy, True, 23 if d == "up" else None)
        if d == "down":
            cv.alpha_composite(body, (C, C))
        return cv
    m = d == "right"
    fx, nx = 25, 28
    sx = (lambda v: 47 - v) if m else (lambda v: v)
    put(cv, dark(K.flap_s(ph)), sx(fx), 23 + dy, m)
    cv.alpha_composite(body, (C, C))
    put(cv, K.flap_s(ph), sx(nx), 25 + dy, m)
    return cv


def shift(im, dy):
    o = Image.new("RGBA", im.size)
    o.paste(im, (0, dy))
    return o


BOB = [0, 1, 0, -1, -2, -2, -1, 0]
RUN_FLAP = [0, 2, 4, 5, 6, 7]
HEAD_Y = {}


def head_top(im):
    p = im.load()
    for y in range(48):
        if any(p[x, y][3] for x in range(48)):
            return y


def build():
    A, B = {}, {}
    for d in ROWS:
        ref = head_top(cell("idle", 0, d))
        A[d] = []
        for f in range(6):
            b = strip(cell("run", f, d))
            dy = head_top(cell("run", f, d)) - ref
            if d == "up":
                keep = b.copy()
                paint(b, [(y + dy, x, t) for y, x, t in BACK if y + dy < 48])
                b.alpha_composite(keep)
            A[d].append(compose(d, b, RUN_FLAP[f], dy + (0 if d in ("down", "up") else 0)))
        B[d] = []
        for i in range(8):
            b = fly_body(d, 1 if i in (2, 3, 4, 5) else 0)
            B[d].append(shift(compose(d, b, i, 0), BOB[i]))
    return A, B


def sheet(S):
    n = len(S["down"])
    o = Image.new("RGBA", (96 * n, 96 * 4))
    for d, r in ROWS.items():
        for i, im in enumerate(S[d]):
            o.paste(im, (i * 96, r * 96))
    return o


if __name__ == "__main__":
    O = sys.argv[1]
    A, B = build()
    for n, S in (("A", A), ("B", B)):
        s = sheet(S)
        s.save(f"{O}/ucus_{n}.png")
        Z = 3
        v = Image.new("RGBA", (len(S["down"]) * 64 * Z, 4 * 64 * Z), (96, 120, 72, 255))
        for d, r in ROWS.items():
            for i, im in enumerate(S[d]):
                v.alpha_composite(im.crop((16, 16, 80, 80)).resize((64 * Z, 64 * Z), 0), (i * 64 * Z, r * 64 * Z))
        v.save(f"{O}/bak_{n}.png")
