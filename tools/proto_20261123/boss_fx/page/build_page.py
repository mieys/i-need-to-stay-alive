"""Onay sayfasini kurar: sayfa_kaynak.html + m5x7 (data URI) -> page/index.html, animasyonlar out/web/*.webp -> page/.

  python -I tools/proto_20261123/boss_fx/page/build_page.py
"""

import base64
import os
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
WEB = os.path.join(HERE, "..", "out", "web")

src = open(os.path.join(HERE, "sayfa_kaynak.html"), encoding="utf-8").read()
font = base64.b64encode(open(os.path.join(ROOT, "assets", "fonts", "m5x7.ttf"), "rb").read()).decode()
open(os.path.join(HERE, "index.html"), "w", encoding="utf-8", newline="\n").write(src.replace("__M5X7__", font))
for name in ["ring", "drain", "blink", "poison", "gaze", "snake", "dash", "petrify"]:
    p = os.path.join(WEB, name + ".webp")
    if os.path.exists(p):
        shutil.copyfile(p, os.path.join(HERE, name + ".webp"))
        print(name, "%.0f KB" % (os.path.getsize(p) / 1024))
print("index.html", "%.0f KB" % (os.path.getsize(os.path.join(HERE, "index.html")) / 1024))
