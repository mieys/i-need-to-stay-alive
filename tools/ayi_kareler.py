import os
from PIL import Image

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pet_kaynak", "ayi", "bears.png")
CW, CH, OX, OY = 48, 40, 8, 8
BASE = {"K": (46, 34, 47), "l": (159, 112, 90), "m": (132, 87, 80), "b": (99, 59, 63), "d": (63, 35, 35),
        "P": (195, 36, 84), "p": (240, 79, 120)}
FIX = {"W": (199, 220, 208), "X": (255, 255, 255), "Y": (155, 171, 178)}
sheet = Image.open(SRC).convert("RGBA")


def cell(v, r, f):
    x = v * 128 + f * 32
    return sheet.crop((x, r * 32, x + 32, r * 32 + 32))


def palette(v):
    a, b = cell(0, 6, 0), cell(v, 6, 0)
    votes = {k: {} for k in BASE}
    inv = {c: k for k, c in BASE.items()}
    for y in range(32):
        for x in range(32):
            p, q = a.getpixel((x, y)), b.getpixel((x, y))
            if p[3] and q[3] and (x < 21 or y < 20):
                k = inv[p[:3]]
                votes[k][q[:3]] = votes[k].get(q[:3], 0) + 1
    pal = {k: (max(d, key=d.get) if d else BASE[k]) for k, d in votes.items()}
    pal.update(FIX)
    return pal


def blank():
    return Image.new("RGBA", (CW, CH))


def put(dst, src, dx=0, dy=0):
    dst.paste(src, (OX + dx, OY + dy), src)
    return dst


def base(v, r, f, dx=0, dy=0):
    return put(blank(), cell(v, r, f), dx, dy)


def text(dst, pal, x0, y0, rows):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            p = (OX + x0 + i, OY + y0 + j)
            if 0 <= p[0] < CW and 0 <= p[1] < CH:
                dst.putpixel(p, (0, 0, 0, 0) if ch == "_" else pal[ch] + (255,))
    return dst


REAR = [
    "........KK......",
    ".......KbmKKK...",
    "......KbmmmmmK..",
    ".....KbmmllllmK.",
    ".....KbmlllllmmK",
    "....KbmllllllllK",
    "....KbmllllllllmK",
    "...KbmlllllllllmK",
    "...KbmlllllllllbK",
    "..KKbmlllllllllbK",
    ".KlKbmllllllllmbK",
    "KlmbKmlllllllmbK.",
    "KddKbmllllllmmbK.",
    ".KKKbmmllllmmbbK.",
    "...KbmllmmmbbbK..",
    "...KmlllmbbKKK...",
    "...KmlllmKKbmK...",
    "...KbmllmK.KmbK..",
    "....KbmllmKKbmlK.",
    "....KKKKKKKKKKKK.",
]


def head(v, acik):
    src = cell(v, 6, 1 if acik else 0)
    sx = 14 if acik else 18
    h = Image.new("RGBA", (13, 12))
    last = 11 if acik else 10
    for y in range(last + 1):
        for x in range(13):
            if y >= 5 and x < 1:
                continue
            if acik and y >= 9 and x < 4:
                continue
            if x + sx < 32:
                h.putpixel((x, y), src.getpixel((x + sx, 16 + y)))
    return h


ARM_UP = [".......X.X..", "......KKKKKX", "......KmllK.", ".....KmlllKX", "....KmlllmK.", "...KmlllbK..",
          "..KmlllbK...", "mmmlllbK....", "lllmmbK.....", "bmmbKK......"]
VURUS = ["KKKK........", "lllmKKK.....", "mllllllKKK..", "bmllllllllKX", ".KbmmlllllK.", "..KKKbmmllKX", ".....KKKKKK.", "..........X."]
PATI = [".KKKK", "KmlmK", "KllmK", "KKKKK", "X.X.X"]
AGIZ_YAN = ["KXPPPXK", "KPppPK.", "KbmmmK.", ".KKKK.."]
ARM_FWD = ["KKKKKKK..", "mllllmmKX", "bmlllllKX", "KbmmmmbKX", ".KKKKKK.."]


def rear(v, pal, acik=False, kol="ileri"):
    im = blank()
    text(im, pal, 4, 11, REAR)
    put(im, head(v, acik), 13, 5)
    if acik:
        text(im, pal, 18, 14, AGIZ_YAN)
    if kol == "yukari":
        text(im, pal, 18, 8, ARM_UP)
    elif kol == "ileri":
        text(im, pal, 17, 18, ARM_FWD)
    elif kol == "geri":
        text(im, pal, 14, 18, ["KmllK", "KmlllK", ".KbmlmK", "..KbmmKX", "...KKKX."])
    return im


def nefes(im, satir):
    o = Image.new("RGBA", im.size)
    o.paste(im.crop((0, satir + 1, im.width, im.height)), (0, satir + 1))
    o.paste(im.crop((0, 0, im.width, satir)), (0, 1))
    return o


GOZ = ["KKKKKKKKK", "KWWWKWWWK", "KXKXKXKXK", "KYYYKYYYK"]


def korku_bas(v, r, f, ofs):
    im = cell(v, r, f)
    kork = cell(v, 18, 0)
    for y in range(32):
        for x in range(18, 32):
            if (x >= 20 and y <= 23 + ofs) or y <= 14 + ofs:
                im.putpixel((x, y), (0, 0, 0, 0))
    for y in range(11, 24):
        for x in range(19 if y < 15 else 20, 32):
            q = kork.getpixel((x, y))
            if q[3] and 0 <= y + ofs < 32 and (y < 23 or x < 22):
                im.putpixel((x, y + ofs), q)
    return im


def korku_kosu(v, pal):
    sag = [put(blank(), korku_bas(v, 2, 3, 4)), put(blank(), korku_bas(v, 14, 2, -3), 0, 5),
           put(blank(), korku_bas(v, 2, 1, 4), 0, -2), base(v, 18, 0, 0, 3)]
    k = pal["K"] + (255,)
    for x in (22, 23, 24):
        sag[0].putpixel((OX + x, OY + 27), k)
    for x, y in ((17, 11), (17, 12), (18, 12), (19, 12)):
        sag[1].putpixel((OX + x, OY + 5 + y), (0, 0, 0, 0))
    for x in (18, 19):
        sag[1].putpixel((OX + x, OY + 5 + 13), k)
    sira = ((1, 0), (0, -1), (3, 0), (0, -1))
    return {"korku_right": sag, "korku_left": [i.transpose(Image.FLIP_LEFT_RIGHT) for i in sag],
            "korku_down": [text(base(v, 0, f, 0, dy), pal, 11, 22 + (1 if f else 0) + dy, GOZ) for f, dy in sira],
            "korku_up": [base(v, 3, f) for f, _ in sira]}


def build(v):
    pal = palette(v)
    out = {}
    for yon, r in (("down", 0), ("left", 1), ("right", 2), ("up", 3)):
        out["walk_" + yon] = [base(v, r, f) for f in range(4)]
        out["run_" + yon] = [base(v, r + 12, f, 0, 2 if f > 1 else 0) for f in range(4)]
    out.update(korku_kosu(v, pal))
    out["otur"] = [base(v, 20, 0), nefes(base(v, 20, 0), OY + 19)]
    for yon, r in (("left", 21), ("right", 22)):
        im = base(v, r, 0)
        bb = im.getbbox()
        im = base(v, r, 0, 0, OY + 31 - bb[3])
        bb = im.getbbox()
        out["uyku_" + yon] = [im, nefes(im, (bb[1] + bb[3]) // 2)]
    out["korku_otur"] = [base(v, 16, 0, dx, 1) for dx in (0, 1)]
    pence = text(rear(v, pal, False, "yok"), pal, 18, 16, VURUS)
    ez = text(base(v, 14, 3, 3, 3), pal, 22, 26, ["mmKKK...", "mlllmKX.", "KbmllmKX", ".KKKKKX."])
    yan = {"hazir": base(v, 6, 1), "kalk": rear(v, pal, False, "geri"), "yukari": rear(v, pal, False, "yukari"),
           "pence": pence, "ez": ez, "son": base(v, 6, 2, 1), "kukre": rear(v, pal, True, "ileri")}
    ayna = {k: i.transpose(Image.FLIP_LEFT_RIGHT) for k, i in yan.items()}
    for k in yan:
        out[k + "_right"] = [yan[k]]
        out[k + "_left"] = [ayna[k]]

    o = base(v, 20, 0)
    kolsuz = text(o.copy(), pal, 9, 20, ["__K", "__K", "__Kb", "__Kb", "__Kd"])
    text(kolsuz, pal, 20, 20, [".K__"[1:], "K__", "bK_"[1:] + "_", "K__", "K__"])
    KOL_L = ["X.X.X..", "KKKKK..", "KmllmK.", "KbmllmK", ".KbmllK", "..KbmlK", "...KbmK", "....KKK"]
    KOL_R = [s[::-1] for s in KOL_L]
    yuk = kolsuz.copy()
    text(yuk, pal, 4, 13, KOL_L)
    text(yuk, pal, 21, 13, KOL_R)
    agiz = ["KmllmK", "KKKKKK", "KPPPPK", "KPppPK", ".KKKK."]
    kuk = yuk.copy()
    text(kuk, pal, 13, 16, agiz)
    tek = kolsuz.copy()
    text(tek, pal, 21, 13, KOL_R)
    text(tek, pal, 9, 20, [".bmd", "KblK", "KmlK", "KbmK", ".KK."])
    vur = kolsuz.copy()
    text(vur, pal, 9, 20, [".bmd", "KblK", "KmlK", "KbmK", ".KK."])
    text(vur, pal, 13, 20, [".....KKKmK", "..KKmmllmK", ".KmlllllbK", "KmlllmbKK.", "KbmmbKK...", "KKKKK.....", "X.X.X....."])
    out["hazir_down"] = [o]
    out["kalk_down"] = [tek]
    out["yukari_down"] = [yuk]
    out["pence_down"] = [vur]
    out["ez_down"] = [text(text(base(v, 4, 2, 0, -1), pal, 6, 26, PATI), pal, 20, 26, [q[::-1] for q in PATI])]
    out["son_down"] = [base(v, 4, 2)]
    out["kukre_down"] = [kuk]

    u = base(v, 7, 0)
    uy = base(v, 7, 0, 0, 0)
    KU_L = ["X.X.X.", "KKKKK.", "KbmmbK", ".KbmmK", "..KbmK", "...KKK"]
    KU_R = [s[::-1] for s in KU_L]
    text(uy, pal, 6, 12, KU_L)
    text(uy, pal, 20, 12, KU_R)
    ut = base(v, 7, 0)
    text(ut, pal, 20, 12, KU_R)
    uv = base(v, 7, 2, 0, -2)
    text(uv, pal, 17, 7, ["X.X.X", "KKKKK", "KmllK", "KbmmK", ".KbmK", "..KK."])
    out["hazir_up"] = [u]
    out["kalk_up"] = [ut]
    out["yukari_up"] = [uy]
    out["pence_up"] = [uv]
    out["ez_up"] = [base(v, 7, 2, 0, -1)]
    out["son_up"] = [base(v, 7, 2)]
    out["kukre_up"] = [uy]
    return out


def atlas(v):
    fr = build(v)
    n = sum(len(x) for x in fr.values())
    cols = 12
    im = Image.new("RGBA", (cols * CW, ((n + cols - 1) // cols) * CH))
    idx, i = {}, 0
    for k, lst in fr.items():
        idx[k] = []
        for f in lst:
            im.paste(f, (i % cols * CW, i // cols * CH))
            idx[k].append(i)
            i += 1
    return im, idx


if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    fr = build(0)
    names = ["hazir", "kalk", "yukari", "pence", "ez", "son", "kukre"]
    S = 6
    o = Image.new("RGBA", (len(names) * CW * S, 3 * CH * S), (85, 110, 60, 255))
    for j, y in enumerate(("right", "down", "up")):
        for i, k in enumerate(names):
            f = fr[k + "_" + y][0].resize((CW * S, CH * S), 0)
            o.paste(f, (i * CW * S, j * CH * S), f)
    o.save(out)
    o = Image.new("RGBA", (4 * CW * S, 3 * CH * S), (85, 110, 60, 255))
    for j, y in enumerate(("right", "down", "up")):
        for i, f in enumerate(fr["korku_" + y]):
            f = f.resize((CW * S, CH * S), 0)
            o.paste(f, (i * CW * S, j * CH * S), f)
    o.save(out.replace(".png", "_korku.png"))
