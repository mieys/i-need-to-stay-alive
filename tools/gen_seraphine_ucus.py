"""Seraphine pasif ucusu: glide (8 kare suzulme) + takeoff (6 kare kanatli kosu) sayfalari, 96x96 hucre, 4 satir (down,left,right,up).
python tools/gen_seraphine_ucus.py   (repo kokunden) -> assets/characters/melek/sheets/{glide,takeoff}.png + melek_frames.tres klipleri + melek_halo_table.gd"""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
sys.path[:0] = [os.path.join(ROOT, "tools"), os.path.join(ROOT, "tools", "proto_20261224", "melek_ucus")]
import import_ek_animasyonlar as imp
import ucus

FRAMES = "assets/characters/melek_frames.tres"
A, B = ucus.build()
for name, s in (("takeoff", A), ("glide", B)):
    ucus.sheet(s).save(f"assets/characters/melek/sheets/{name}.png")
imp.CELL = 96
for name, n, fps in (("takeoff", 6, 18.0), ("glide", 8, 16.0), ("landing", 6, 18.0)):
    src = "takeoff" if name == "landing" else name
    print(name, imp.patch_frames_add_clips(FRAMES, f"res://assets/characters/melek/sheets/{src}.png", f"{name}_sheet", name, n, True, fps))
import gen_melek_bond_fx as bond
print("hale", bond.halo_table())
