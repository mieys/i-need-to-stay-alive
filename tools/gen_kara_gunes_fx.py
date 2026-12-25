"""ARCANE finali "Kara Güneş" (kullanıcı seçimi, 2026-12-24; çizim kodu tools/proto_20261224/arcane_yarik/ciz.py).
assets/fx/enchant/kara_gunes_open (1,6 sn) + kara_gunes_pop (80 birim). 1 px = 1 dünya birimi.
Kullanım (proje kökünden): python tools/gen_kara_gunes_fx.py ; sonra Godot --headless --import"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261224", "arcane_yarik"))
import ciz  # noqa: E402
from gen_asa_efekt_fx import ENCH, save_anim  # noqa: E402

for ad, (w, h), n, fps, fn in (
        ("kara_gunes_open", (216, 190), 32, 20, lambda i: ciz.a_open(i, 32, 24, 58, 1.5)),
        ("kara_gunes_pop", (190, 170), 13, 25, lambda i: ciz.a_pop(i, 81, 13))):
    ciz.tuval(w, h)
    save_anim(ENCH, "res://assets/fx/enchant/", ad, [fn(i) for i in range(n)], fps)
