# -*- coding: utf-8 -*-
"""BUZ ASASI patlaması: soğuk duman (madde 1452, seçilen prototip B). Çizim kodu tools/proto_20261222/buz_patlama/duman.py.
  buz_patlama_<R> = yavaşlatan (B), buz_donma_<R> = donduran (D); R = 52 / 70 / 88, 18 kare 24 fps.
1 sanat pikseli = 1 dünya birimi, merkez = yaratığın ayağı = karenin ortası.
Kullanım (proje kökünden): python tools/gen_buz_patlama_fx.py   (sonra godot --headless --import)
"""
import os
import shutil
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROTO = os.path.join(ROOT, "tools", "proto_20261222", "buz_patlama")
OUT = os.path.join(ROOT, "assets", "fx", "enchant")
N, FPS = 18, 24.0
JOBS = [(v, name, r) for v, name in (("B", "buz_patlama"), ("D", "buz_donma")) for r in (52, 70, 88)]


def frames_tres(name, w, h):
    t = '[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://assets/fx/enchant/%s_sheet.png" id="1"]\n\n' % name
    for i in range(N):
        t += '[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1")\nregion = Rect2(%d, 0, %d, %d)\n\n' % (i, i * w, w, h)
    fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(N))
    return t + '[resource]\nanimations = [{\n"frames": [%s],\n"loop": false,\n"name": &"play",\n"speed": %.1f\n}]\n' % (fr, FPS)


if __name__ == "__main__":
    ps = [subprocess.Popen([sys.executable, os.path.join(PROTO, "duman.py"), v, str(r)]) for v, _n, r in JOBS]
    if any(p.wait() for p in ps):
        sys.exit("duman.py hata verdi")
    for v, name, r in JOBS:
        full = "%s_%d" % (name, r)
        src = os.path.join(PROTO, "out", "duman_%s_%d.png" % (v, r))
        shutil.copyfile(src, os.path.join(OUT, full + "_sheet.png"))
        w, h = Image.open(src).size
        with open(os.path.join(OUT, full + "_frames.tres"), "w", encoding="utf8", newline="\n") as fh:
            fh.write(frames_tres(full, w // N, h))
