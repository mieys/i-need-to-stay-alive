import re
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image

sys.argv = ["x", "--none"]
_src = (Path(__file__).parent / "renklendir.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(Path(__file__).parent / "renklendir.py")}
exec(_src, G)
rgb_to_lab = G["rgb_to_lab"]
brown_mask = G["brown_mask"]

ROOT = Path(__file__).resolve().parents[3]
HEX = re.compile(r'Color(?:\.html)?\(\s*"#?([0-9a-fA-F]{6})([0-9a-fA-F]{2})?"')
FLT = re.compile(r'(?<![A-Za-z_])Color\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*(?:,\s*([0-9.]+)\s*)?\)')
C8 = re.compile(r'Color8\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)')
VEC = re.compile(r'vec[34]\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)')


def w_of(rgb):
    return float(brown_mask(rgb_to_lab(np.array(rgb, dtype=np.float64)[None]))[0])


def scan_text():
    res = defaultdict(list)
    for ext in ("*.gd", "*.tscn", "*.tres", "*.gdshader"):
        for p in ROOT.rglob(ext):
            rel = p.relative_to(ROOT).as_posix()
            if rel.startswith((".godot/", "tools/", "addons/", "build/", "export")):
                continue
            try:
                txt = p.read_text(encoding="utf8")
            except Exception:
                continue
            for ln, line in enumerate(txt.splitlines(), 1):
                for m in HEX.finditer(line):
                    c = [int(m.group(1)[i:i + 2], 16) / 255 for i in (0, 2, 4)]
                    if w_of(c) > 0.5:
                        res[rel].append((ln, m.group(0)))
                for m in FLT.finditer(line):
                    try:
                        c = [float(m.group(i)) for i in (1, 2, 3)]
                    except ValueError:
                        continue
                    if max(c) <= 1.0 and w_of(c) > 0.5:
                        res[rel].append((ln, m.group(0)))
                for m in C8.finditer(line):
                    c = [int(m.group(i)) / 255 for i in (1, 2, 3)]
                    if w_of(c) > 0.5:
                        res[rel].append((ln, m.group(0)))
                if ext == "*.gdshader":
                    for m in VEC.finditer(line):
                        try:
                            c = [float(m.group(i)) for i in (1, 2, 3)]
                        except ValueError:
                            continue
                        if max(c) <= 1.0 and w_of(c) > 0.5:
                            res[rel].append((ln, m.group(0)))
    for rel, hits in sorted(res.items(), key=lambda kv: -len(kv[1])):
        print(f"{len(hits):4d} {rel}")


def scan_png(dirs):
    rows = []
    for d in dirs:
        for p in (ROOT / d).rglob("*.png"):
            try:
                im = np.asarray(Image.open(p).convert("RGBA")).astype(np.float64) / 255.0
            except Exception:
                continue
            a = im[..., 3] > 0.5
            n = int(a.sum())
            if n == 0:
                continue
            w = brown_mask(rgb_to_lab(im[..., :3][a]))
            b = int((w > 0.5).sum())
            rows.append((b / n, b, n, p.relative_to(ROOT).as_posix(), im.shape[1], im.shape[0]))
    rows.sort(key=lambda r: -r[0])
    for f, b, n, rel, W, H in rows:
        if f >= 0.25 and b >= 40:
            print(f"{f:5.2f} {b:7d}/{n:<7d} {W}x{H} {rel}")


if __name__ == "__main__":
    if "png" in sys.argv[1:] or len(sys.argv) > 1 and sys.argv[-1] == "png":
        pass
    mode = sys.argv[-1] if len(sys.argv) > 1 else "text"


if __name__ == "__main__":
    import os
    m = os.environ.get("TARA", "text")
    if os.environ.get("DETAY"):
        m = "none"
    if m == "text":
        scan_text()
    elif m != "none":
        scan_png(m.split(","))


def detail(files):
    for rel in files:
        p = ROOT / rel
        for ln, line in enumerate(p.read_text(encoding="utf8").splitlines(), 1):
            hit = False
            for m in HEX.finditer(line):
                c = [int(m.group(1)[i:i + 2], 16) / 255 for i in (0, 2, 4)]
                hit = hit or w_of(c) > 0.5
            for m in FLT.finditer(line):
                try:
                    c = [float(m.group(i)) for i in (1, 2, 3)]
                except ValueError:
                    continue
                hit = hit or (max(c) <= 1.0 and w_of(c) > 0.5)
            for m in C8.finditer(line):
                hit = hit or w_of([int(m.group(i)) / 255 for i in (1, 2, 3)]) > 0.5
            if hit:
                print(f"{rel}:{ln}: {line.strip()[:150]}")


if __name__ == "__main__" and os.environ.get("DETAY"):
    detail(os.environ["DETAY"].split(","))
