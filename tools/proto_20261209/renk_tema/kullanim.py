import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
txt = []
for ext in ("*.gd", "*.tscn", "*.tres"):
    for p in ROOT.rglob(ext):
        r = p.relative_to(ROOT).as_posix()
        if r.startswith((".godot", "tools", "android", "addons")):
            continue
        try:
            txt.append(p.read_text(encoding="utf8"))
        except Exception:
            pass
big = "\n".join(txt)
for line in open(sys.argv[1], encoding="utf8"):
    rel = line.strip()
    if not rel:
        continue
    p = Path(rel)
    stem = p.stem
    d = p.parent.as_posix()
    direct = big.count(p.name)
    pre = re.sub(r"_(normal|hover|pressed|disabled)$", "", stem)
    dyn = big.count('"' + pre + "_") + big.count(pre + "_%s") + big.count('"' + pre + '"')
    dirref = big.count(d + '/"') + big.count('"res://' + d + '"') + big.count("res://" + d + "/%")
    print(f"{direct:3d} {dyn:3d} {dirref:3d} {rel}")
