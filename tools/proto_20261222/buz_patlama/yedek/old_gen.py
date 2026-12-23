# -*- coding: utf-8 -*-
"""BUZ ASASI "KIRAĞI PATLAMASI" oyun sayfaları (madde 914, kullanıcı: "buz asası isabet edince patlayıp alan olarak yavaşlatsın, geliştirmelerde
dondursun, efektler de buna uygun olsun; efekt prototipleri vardı"). Görsel dil = madde 729 prototip "B - Kar Tanesi" (konturSUZ, yumuşak temiz
sis bulutu + dışa dönen kar taneleri + yerde genişleyen halka; titreşim / dither YOK, düz alfa bantları). Çizim kodu prototipten
(tools/proto_20261116/asa_efekt_proto.py: Layer / ICE renkleri / _snowflake).

Sayfalar (assets/fx/enchant/, fx_enchant_sprite "sprite", tek seferlik "play"; ölçekleme YOK - her yarıçap ayrı sayfa, NEAREST iri piksel olmasın):
  buz_patlama_<R>   yavaşlatan patlama (sis + halka + kar taneleri)           R = 52 temel, 70 Geniş Soğuk, 88 Buzul Patlaması
  buz_donma_<R>     DONDURAN patlama = aynı sis + halkanın kenarından fırlayan kırağı sarkıtları (kırağı kabuğu, prototip A'nın keskin dili)
Merkez = yaratığın AYAĞI (kökü); sis gövde hizasına (6 px yukarı) kabarır, halka yerde (dikey x0,6).
1 sanat pikseli = 1 DÜNYA birimi (fx_enchant_sprite TEXEL 1,212 ile çarpar; kullanan davranış SHEET_SCALE verir).
Kullanım (proje kökünden): python -I tools/gen_buz_patlama_fx.py
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "proto_20261116"))
import asa_efekt_proto as A  # noqa: E402
import gen_asa_efekt_fx as G  # noqa: E402

TAU = math.tau
ENCH = os.path.join(ROOT, "assets", "fx", "enchant")
RADII = (52, 70, 88)
N_FRAMES = 12
FPS = 25
DUR = N_FRAMES / float(FPS)  # 0,48 sn
RY = 0.6  # yer düzlemi dikey sıkışması (kamera eğimi)
LIFT = 6.0  # sis gövde hizası
SHARD_H = 24.0
SHARDS = 9

CLOUD = ((0.0, 0.0, 0.34), (-0.26, 0.05, 0.3), (0.26, 0.04, 0.3), (-0.1, -0.2, 0.28), (0.14, -0.18, 0.27),
         (-0.5, -0.02, 0.22), (0.5, 0.0, 0.22), (0.0, 0.24, 0.26))


def dims(R, freeze):
    w = int(2 * R + 24)
    top = SHARD_H + 10 if freeze else 18
    h = int(2 * R * RY + top + 22)
    cx = w / 2.0
    cy = top + R * RY + 6  # halka merkezi (yer)
    return w, h, cx, cy


def burst(R, freeze):
    W, H, cx, cy = dims(R, freeze)

    def draw(L, i):
        t = i / float(FPS)
        q = t / DUR
        g = A.ease_out(q / 0.55)  # genişleme
        fade = A.B(1.0 - max(0.0, q - 0.45) / 0.55)  # sonlara doğru 1/12 basamakla söner
        sh = 1.0 - 0.5 * max(0.0, (q - 0.4) / 0.6)  # sis önce kabarır, sonra küçülerek söner
        my = cy - LIFT
        if i < 3:  # ilk kareler: parlak çarpma çakması
            k = 1.0 - i / 3.0
            L.disc(cx, my, 3.0 + 5.0 * k, A.WHITE, A.B(0.85 * k))
        rr = R * (0.25 + 0.75 * g)
        L.ring(cx, cy, rr, rr * RY, 2, A.ICE[1], A.B(0.8 * fade, 3))
        L.ring(cx, cy, rr * 0.78, rr * 0.78 * RY, 1, A.WHITE, A.B(0.5 * fade, 2))
        circ = [(cx + ox * R * (0.4 + 0.6 * g), my + oy * R * RY * (0.4 + 0.6 * g) * 1.4,
                 r0 * R * (0.45 + 0.55 * g) * sh) for (ox, oy, r0) in CLOUD]
        L.cloud(circ, (A.ICE[2], A.ICE[1], A.WHITE), (A.B(0.30 * fade), A.B(0.46 * fade), A.B(0.58 * fade)), grow=(1.0, 0.8, 0.58))
        if q < 0.9:
            for j in range(6):
                aa = j * TAU / 6 + 0.3
                r = R * (0.15 + 0.7 * A.ease_out(q / 0.8))
                A._snowflake(L, cx + math.cos(aa) * r, my + math.sin(aa) * r * RY, 3, t * 8 + j, a=A.B(fade))
        if freeze:  # kırağı sarkıtları halkanın kenarından yükselir, sonra erir
            grow = A.ease_out(q / 0.3) * (1.0 - max(0.0, (q - 0.55) / 0.45))
            hh = SHARD_H * grow
            if hh >= 3.0:
                for j in range(SHARDS):
                    aa = j * TAU / SHARDS + 0.2
                    bx, by = cx + math.cos(aa) * rr * 0.92, cy + math.sin(aa) * rr * 0.92 * RY
                    k = hh * (0.7 + 0.3 * math.sin(j * 2.3 + 1.0) ** 2)
                    pts = [(k, 0.0), (-1.5, 3.2), (-1.5, -3.2)]
                    L.shape(pts, -math.pi / 2, bx, by,
                            lambda LX, LY: np.where((LY < 0)[..., None], np.array(A.ICE_C[0], A.f32), np.array(A.ICE_C[1], A.f32)),
                            a=A.B(fade))

    return G.frames_of(N_FRAMES, W, H, draw)


def main():
    for R in RADII:
        G.save_anim(ENCH, "res://assets/fx/enchant/", "buz_patlama_%d" % R, burst(R, False), FPS)
        G.save_anim(ENCH, "res://assets/fx/enchant/", "buz_donma_%d" % R, burst(R, True), FPS)


if __name__ == "__main__":
    main()
