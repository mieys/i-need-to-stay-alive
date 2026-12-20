import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BACKUP = HERE / "yedek"
_src = (HERE / "uygula.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(HERE / "uygula.py"), "__name__": "x"}
exec(_src, G)
conv_line, conv = G["conv_line"], G["conv"]
dry = "--dry" in sys.argv


def revert_text(rel):
    b = (BACKUP / rel).read_bytes().decode("utf8")
    cp = ROOT / rel
    c = cp.read_bytes().decode("utf8")
    nl_c = "\r\n" if "\r\n" in c else "\n"
    nl_b = "\r\n" if "\r\n" in b else "\n"
    blines = b.split(nl_b)
    clines = c.split(nl_c)
    pairs = {}
    for bl in blines:
        cv = conv_line(bl)
        if cv != bl:
            pairs[cv] = bl
    n = 0
    for i, cl in enumerate(clines):
        if cl in pairs:
            clines[i] = pairs[cl]
            n += 1
    if n and not dry:
        cp.write_bytes(nl_c.join(clines).encode("utf8"))
    left = sum(1 for cl in clines if cl in pairs)
    print(f"  metin {rel}: {n} satir geri ({len(pairs)} donusturulebilir satir vardi)")
    return n


def revert_png(rel):
    bp, cp = BACKUP / rel, ROOT / rel
    bi = Image.open(bp)
    a = np.asarray(bi.convert("RGBA")).astype(np.float64) / 255.0
    vis = a[..., 3] > 0
    exp = a.copy()
    out, _w = conv(a[..., :3][vis])
    exp[..., :3][vis] = out
    exp8 = (np.clip(exp, 0, 1) * 255 + 0.5).astype(np.int16)
    cur = np.asarray(Image.open(cp).convert("RGBA")).astype(np.int16)
    if cur.shape != exp8.shape or np.abs(cur - exp8).max() > 1:
        print(f"  ATLANDI (baskasi degistirmis) {rel}")
        return 0
    if not dry:
        shutil.copy2(bp, cp)
    return 1


tot_png = 0
for line in (BACKUP.parent / "yedek_list.txt").read_text(encoding="utf8").splitlines():
    rel = line.strip()
    if not rel or rel.endswith((".import", ".uid")):
        continue
    if rel.endswith(".png"):
        tot_png += revert_png(rel)
    else:
        revert_text(rel)
print("png geri:", tot_png)
