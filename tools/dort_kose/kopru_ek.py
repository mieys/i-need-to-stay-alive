"""Taş köprü ek karoları (2026-12-16, Kale Kuşatması): harita/Kopru/Bridges.png'nin piksellerinden üretilir, yeni çizim yok.
  0      ayak üstü (kemer + gövde başı; suyun üstünde, "Köprü üst")
  1..3   ayak gövdesi, suya battıkça soluklaşır ("Su altı"); gövdenin 3 satırlık deseni karolar arasında kesintisiz sürer
  16..   köprü ucu -> ada geçişi: güverte parke taşları tek tek seyrelir (batı 3x7, doğu 3x7, kuzey 7x3; gecis_index())
Kullanıcı: "köprünün kolonları suyun altında değil ve çok kısa", "köprülerin adayla birleştiği yerlere doğal bir geçiş".
Çalıştır: python tools/dort_kose/kopru_ek.py  ->  harita/Kopru/kopru_ek.png
"""
import os
import random

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'harita', 'Kopru', 'Bridges.png')
OUT = os.path.join(ROOT, 'harita', 'Kopru', 'kopru_ek.png')
T = 16
COLS = 16
AYAK_SUTUN, AYAK_SATIR = 6, 23
GOVDE_Y0 = 5
GUVERTE = ((6, 14), (7, 14))
HARC = {(56, 61, 86), (61, 68, 94)}
GECIS_EN, GECIS_BOY = 3, 7
BATI0, DOGU0, KUZEY0 = 16, 48, 80
GOVDE_SOLMA = (1.0, 0.72, 0.45, 0.2)


def gecis_index(yon, d, k):
    """yon 'bati'/'dogu': d = köprü ucundan uzaklık 1..3, k = satır 0..6 (0 = arka korkuluk satırı); 'kuzey': d = 1..3, k = sütun 0..6"""
    if yon == 'bati':
        return BATI0 + k * GECIS_EN + (d - 1)
    if yon == 'dogu':
        return DOGU0 + k * GECIS_EN + (d - 1)
    return KUZEY0 + (d - 1) * GECIS_BOY + k


def _tile(img, c, r):
    return np.array(img.crop((c * T, r * T, c * T + T, r * T + T)))


def ayak_karolari(img):
    src = _tile(img, AYAK_SUTUN, AYAK_SATIR)
    per = 3

    def govde_satiri(g):
        return src[GOVDE_Y0 + ((g - GOVDE_Y0) % per)]

    out = []
    top = src.copy()
    top[15] = govde_satiri(15)
    out.append(top)
    for j in range(1, 4):
        t = np.zeros_like(src)
        for y in range(T):
            g = j * T + y
            row = govde_satiri(g).copy()
            a0, a1 = GOVDE_SOLMA[j - 1], GOVDE_SOLMA[j]
            k = a0 + (a1 - a0) * (y / float(T))
            row[:, 3] = (row[:, 3].astype(np.float32) * k).astype(np.uint8)
            t[y] = row
        out.append(t)
    return out


def _tas_etiketleri(canvas):
    h, w = canvas.shape[:2]
    stone = np.zeros((h, w), bool)
    for y in range(h):
        for x in range(w):
            stone[y, x] = tuple(canvas[y, x, :3]) not in HARC
    lab = np.zeros((h, w), np.int32)
    n = 0
    for y in range(h):
        for x in range(w):
            if not stone[y, x] or lab[y, x]:
                continue
            n += 1
            st = [(y, x)]
            lab[y, x] = n
            while st:
                cy, cx = st.pop()
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and stone[ny, nx] and not lab[ny, nx]:
                        lab[ny, nx] = n
                        st.append((ny, nx))
    harc = np.zeros((h, w), np.int32)
    for y in range(h):
        for x in range(w):
            if lab[y, x]:
                continue
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and lab[ny, nx]:
                        harc[y, x] = lab[ny, nx]
    return lab, harc, n


def _seyrelt(canvas, uzak, seed):
    """uzak(y, x) -> 0 (köprü ucu) .. 1 (en uç); taşın ağırlık merkezinin uzaklığına göre taş bütün olarak kalır ya da kalkar"""
    r = random.Random(seed)
    lab, harc, n = _tas_etiketleri(canvas)
    keep = {}
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) == 0:
            continue
        u, kenar = uzak(float(ys.mean()), float(xs.mean()))
        p = max(0.0, min(1.0, 1.08 - 1.25 * u + r.uniform(-0.18, 0.18)))
        if kenar:
            p *= 0.45 if u < 0.5 else 0.15
        if len(ys) < 6:
            p *= 0.6
        keep[i] = r.random() < p
    out = canvas.copy()
    alive = np.vectorize(lambda v: bool(v) and keep.get(int(v), False))
    m = alive(lab) | alive(harc)
    out[..., 3] = np.where(m, canvas[..., 3], 0)
    return out


def _guverte_tuvali(img, en, boy, faz=0):
    tiles = [_tile(img, c, r) for c, r in GUVERTE]
    canvas = np.zeros((boy * T, en * T, 4), np.uint8)
    for j in range(boy):
        for i in range(en):
            canvas[j * T:(j + 1) * T, i * T:(i + 1) * T] = tiles[(i + faz) % 2]
    return canvas


def gecis_karolari(img):
    out = {}
    w = _guverte_tuvali(img, GECIS_EN, GECIS_BOY)
    wt = _seyrelt(w, lambda y, x: ((GECIS_EN * T - x) / (GECIS_EN * T), y < T or y >= (GECIS_BOY - 1) * T), 7)
    et = _seyrelt(w[:, ::-1].copy(), lambda y, x: (x / (GECIS_EN * T), y < T or y >= (GECIS_BOY - 1) * T), 11)
    n = _guverte_tuvali(img, GECIS_BOY, GECIS_EN)
    nt = _seyrelt(n, lambda y, x: ((GECIS_EN * T - y) / (GECIS_EN * T), x < T or x >= (GECIS_BOY - 1) * T), 13)
    for k in range(GECIS_BOY):
        for d in range(1, GECIS_EN + 1):
            cw = GECIS_EN - d
            out[gecis_index('bati', d, k)] = wt[k * T:(k + 1) * T, cw * T:(cw + 1) * T]
            out[gecis_index('dogu', d, k)] = et[k * T:(k + 1) * T, (d - 1) * T:d * T]
            ry = GECIS_EN - d
            out[gecis_index('kuzey', d, k)] = nt[ry * T:(ry + 1) * T, k * T:(k + 1) * T]
    return out


def build():
    img = Image.open(SRC).convert('RGBA')
    tiles = {i: t for i, t in enumerate(ayak_karolari(img))}
    tiles.update(gecis_karolari(img))
    rows = max(tiles) // COLS + 1
    atlas = np.zeros((rows * T, COLS * T, 4), np.uint8)
    for i, t in tiles.items():
        c, r = i % COLS, i // COLS
        atlas[r * T:(r + 1) * T, c * T:(c + 1) * T] = t
    Image.fromarray(atlas, 'RGBA').save(OUT)
    return OUT, atlas.shape


if __name__ == '__main__':
    print(build())
