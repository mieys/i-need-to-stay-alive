#!/usr/bin/env python3
"""Kale Vadisi işçileri (erkek / kadın; masaüstü "isciler" klasörü, Bram şablonu) -> assets/characters/isci_{erkek,kadin}/sheets + _frames.tres.
carry = walk karelerinden kucakta odun taşıma
(kale_vadisi/odun_tasima/uret.py, A). Kullanım: python -I tools/import_isci.py (--tasima: masaüstü kaynağı olmadan yalnız carry + _frames.tres)"""
import importlib.util
import os
import sys

import numpy as np
from PIL import Image

YER = os.path.dirname(os.path.abspath(__file__))


def modul(ad, yol):
    sp = importlib.util.spec_from_file_location(ad, os.path.join(YER, yol))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


D = modul("imp_demirci", "import_demirci.py")
U = modul("odun_tasima", os.path.join("kale_vadisi", "odun_tasima", "uret.py"))
SRC = os.path.join(os.path.expanduser("~"), "Desktop", "isciler")
D.BLOCKS = [b for b in D.BLOCKS if b[0] in ("idle", "walk")] + [("chop", 96, 4, True, 7.0)]
D.ALIASES = []


def tasima():
    temel = D.BLOCKS
    D.BLOCKS = temel + [("carry", None, 6, True, 8.0)]
    for cins in ("erkek", "kadin"):
        D.KEY = "isci_" + cins
        yer = os.path.join(D.CHAR_DIR, D.KEY, "sheets")
        yuru = Image.open(os.path.join(yer, "walk.png")).convert("RGBA")
        s = Image.new("RGBA", yuru.size, (0, 0, 0, 0))
        for satir, yon in enumerate(U.YONLER):
            for i in range(6):
                s.paste(U.kare_yap(yuru, cins, U.PROTOLAR[0], yon, i), (i * U.FR, satir * U.FR))
        s.save(os.path.join(yer, "carry.png"))
        D.write_frames({b[0]: b[2] for b in D.BLOCKS})
    D.BLOCKS = temel


def main():
    for cins, dosya in (("erkek", "erkek isci.png"), ("kadin", "kadin isci.png")):
        small = D.load_small(os.path.join(SRC, dosya))
        D.KEY = "isci_" + cins
        yer = os.path.join(D.CHAR_DIR, D.KEY, "sheets")
        os.makedirs(yer, exist_ok=True)
        for name, start, n, _l, _f in D.BLOCKS:
            s = D.build_sheet(small, start, n)
            Image.fromarray(s).save(os.path.join(yer, name + ".png"))
    tasima()


if __name__ == "__main__":
    tasima() if "--tasima" in sys.argv else main()
