#!/usr/bin/env python3
"""Pembe karakter (madde 975) E bıçak sayfası: kullanıcının seçtiği "B Diken" (tools/proto_20261205/yeni_karakter_e/e_bicak_proto.py
BLADES['B']), rotsprite ile 16 yön (k * 22,5 derece, ekran açısı y aşağı) - prototipteki blade_img ile AYNI kareler.
Hale (bıçağın 1 px çevresi, prototipte tint 0,45 kayma 0,2) shaders/pembe_px.gdshader'ın cam işaretiyle kodlanır:
saf yeşil piksel, g = (kayma + 0,5) / 1,5, a = opaklık.
Çıktı: assets/fx/pembe/diken_16.png (17x17 hücre, 16 sütun yatay şerit).
Kullanım (repo kökünden): python -I tools/gen_pembe_fx.py
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROTO = os.path.join(ROOT, "tools", "proto_20261205")
sys.path.insert(0, os.path.join(PROTO, "yeni_karakter_e"))
sys.path.insert(0, os.path.join(PROTO, "yeni_karakter_q"))
sys.path.insert(0, PROTO)
import e_bicak_proto as EB  # noqa: E402

OUT = os.path.join(ROOT, "assets", "fx", "pembe")
CELL = EB.CELL
HALO_A = 0.45
HALO_SHIFT = 0.2


def encode_tint(shift, a):
    return (0, int(round((shift + 0.5) / 1.5 * 255)), 0, int(round(a * 255)))


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet = np.zeros((CELL, CELL * 16, 4), np.uint8)
    for k in range(16):
        ang = k * (np.pi * 2 / 16)
        im = np.array(EB.blade_img("B", ang).convert("RGBA"))
        m = im[:, :, 3] > 0
        p = np.pad(m, 1)
        ring = (p[1:-1, 2:] | p[1:-1, :-2] | p[2:, 1:-1] | p[:-2, 1:-1]) & ~m
        cell = np.zeros((CELL, CELL, 4), np.uint8)
        cell[ring] = encode_tint(HALO_SHIFT, HALO_A)
        cell[m] = im[m]
        cell[m, 3] = 255
        sheet[:, k * CELL:(k + 1) * CELL] = cell
    Image.fromarray(sheet, "RGBA").save(os.path.join(OUT, "diken_16.png"))
    print("yazildi:", os.path.join(OUT, "diken_16.png"))


if __name__ == "__main__":
    main()
