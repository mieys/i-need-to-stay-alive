"""AHŞAP KÖPRÜ (2026-12-18, kullanıcı: "köprüyü şu asset ile yapar mısın sıfırdan" - harita/Kopru/Bridges.png'nin koyu korkuluklu ahşap köprüsü).
Köprü tuvali kaynak karoların PİKSELLERİNDEN kurulur (yeni çizim yok): yatay parça sütun 17 (sol uç) / 20..23 (tekrar) / 25 (sağ uç), satır 25 arka
korkuluk, 26 tahta, 27-28 ön korkuluk; dikey parça sütun 14-15, satır 21 (uç) / 22..25 (tekrar) / 27 (alt direk). Asset 2 hücre geniş, köprü 5 hücre:
tahtalar tek tek uzatılır. Ayaklar = korkuluk direğinin gövdesi, suya battıkça soluklaşır. Tuval 16'lık karolara bölünür, aynı karolar birleşir:
harita/Kopru/ahsap_kopru.png + harita/Ahşap köprü.tsx. gen_dort_kose.py place_bridges çağırır.
"""
import os
import random

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'harita', 'Kopru', 'Bridges.png')
OUT = os.path.join(ROOT, 'harita', 'Kopru', 'ahsap_kopru.png')
TSX = os.path.join(ROOT, 'harita', 'Ahşap köprü.tsx')
T = 16
COLS = 16
UZANTI = 3                      ## köprünün karaya giren hücre sayısı (uç karosu hariç)
SOL, SAG, TEKRAR = 17, 25, (21, 22, 23, 20)
DIREK = {17: 3, 20: 8, 22: 8, 25: 13}   ## direk ekseni (karo içi px)
DIKEY = (22, 23, 24, 25)
ON_UST = 2                      ## ön korkulukta direk başlarının güverteye taşan pikseli
ON_SATIR, ON_BOY = 27 * T + 11, 13  ## ön korkuluğun kaynaktaki üst satırı + direk dibine kadar boyu
SOLMA = (1.0, 0.75, 0.48, 0.2)


def _ayir(line):
    """koyu ayraç çizgileri -> tahta aralıkları [(a, b)]"""
    lum = line.astype(float).mean(axis=1)
    koyu = lum < lum.max() * 0.80
    out, a = [], None
    for i, k in enumerate(list(koyu) + [True]):
        if not k and a is None:
            a = i
        if k and a is not None:
            out.append((a, i))
            a = None
    return out


def _incelt(s):
    """karo dikişinde yan yana gelen ayraçlar 1 px'e iner (kalanı komşu tahta olur); s: (n, k, 4) tahtaya dik eksen önde"""
    ref = s[:, s.shape[1] // 2]
    a = _ayir(ref[:, :3])
    for (_, z), (b, _2) in zip(a, a[1:]):
        for i in range(z + 1, b):
            s[i] = s[z - 1]
    return s


class Kopru:
    def __init__(self, yatay, dikey, seed=1218):
        self.src = np.array(Image.open(SRC).convert('RGBA'))
        self.y, self.d = yatay, dikey
        self.r = random.Random(seed)
        self.cx = yatay['x0'] - 1 - UZANTI
        self.cy = dikey['y0'] - 1 - UZANTI
        self.w = yatay['x1'] + 2 + UZANTI - self.cx
        self.h = yatay['y1'] + 7 - self.cy
        self.guverte, self.korkuluk, self.ayak = (np.zeros((self.h * T, self.w * T, 4), np.uint8) for _ in range(3))
        self._yatay()
        self._dikey()

    def _p(self, x, y):
        return (x - self.cx) * T, (y - self.cy) * T

    @staticmethod
    def _yapistir(dst, img, x, y):
        h, w = img.shape[:2]
        m = img[..., 3] > 0
        dst[y:y + h, x:x + w][m] = img[m]

    def _yatay(self):
        s, b = self.src, self.y
        n = self.w
        cols = [SOL] + [TEKRAR[i % 4] for i in range(n - 2)] + [SAG]
        self.direkler = [(self.cx + i, DIREK[c]) for i, c in enumerate(cols) if c in DIREK]
        al = lambda a, z: np.concatenate([s[a:z, c * T:(c + 1) * T] for c in cols], axis=1)
        boy = (b['y1'] - b['y0'] + 1) * T
        _, gy = self._p(0, b['y0'])
        ust, govde, kenar = al(26 * T, 26 * T + 4), al(26 * T + 4, 26 * T + 13), al(26 * T + 13, 26 * T + 15)
        dolu = govde[4, :, 3] > 0
        i0, i1 = int(np.nonzero(dolu)[0][0]), int(np.nonzero(dolu)[0][-1])
        govde[:, i0:i1 + 1] = _incelt(govde[:, i0:i1 + 1].transpose(1, 0, 2).copy()).transpose(1, 0, 2)
        deck = np.zeros((boy, n * T, 4), np.uint8)
        for y in range(0, boy, 9):
            deck[y:y + 9] = govde[:min(9, boy - y)]
        x_dolu = np.nonzero(dolu)[0]
        a0 = int(x_dolu[0])
        for a, z in _ayir(govde[4, a0:int(x_dolu[-1]) + 1, :3]):
            a, z = a + a0, z + a0
            y = -self.r.randrange(9)
            while y < boy:
                p = govde[:, a:z]
                if self.r.random() < 0.5:
                    p = p[::-1]
                if self.r.random() < 0.45:  ## parlak benek her tekrarda çıkmasın
                    p = np.repeat(p[int(np.argmin(p[..., :3].sum(axis=(1, 2)))):][:1], 9, axis=0)
                q0, q1 = max(0, y), min(boy, y + 9)
                deck[q0:q1, a:z] = p[q0 - y:q1 - y]
                y += 9
            if self.r.random() < 0.55:  ## tahta eki
                yy = self.r.randrange(14, boy - 12)
                deck[yy, a:z] = govde[4, a - 1] if a - 1 >= a0 else govde[4, a0]
        deck[:4] = ust
        self._yapistir(self.guverte, deck, 0, gy)
        self._yapistir(self.korkuluk, al(25 * T, 26 * T), 0, gy - T)
        on = al(ON_SATIR - ON_UST, ON_SATIR + ON_BOY)
        oy = gy + boy
        self._yapistir(self.guverte, on[:ON_UST], 0, oy - ON_UST)
        alt = np.concatenate([np.repeat(deck[-1:], 3, axis=0), np.zeros((ON_BOY - 3, n * T, 4), np.uint8)])
        self._yapistir(self.korkuluk, alt, 0, oy)  ## tahtalar korkuluğun altına girer (arada su görünmesin)
        self._yapistir(self.korkuluk, on[ON_UST:], 0, oy)
        self._ayaklar(oy + ON_BOY - 3)

    def _ayaklar(self, y):
        s = self.src
        govde = s[25 * T + 8:25 * T + 15, 20 * T + 5:20 * T + 11].copy()
        koyu = s[27 * T + 12, 17 * T].copy()
        for hx, eks in self.direkler:
            if not self.y['x0'] <= hx <= self.y['x1']:
                continue
            x = (hx - self.cx) * T + eks - 3
            n = 4 * T + T - (ON_BOY - 3)
            for j in range(n):
                row = np.concatenate([koyu[None], govde[j % 7], koyu[None]]).copy()
                k = 1.0
                su = T + T - (ON_BOY - 3)
                if j >= su:
                    i, f = divmod((j - su) / float(T), 1.0)
                    k = SOLMA[int(i)] + (SOLMA[int(i) + 1] - SOLMA[int(i)]) * f
                row[:, 3] = int(255 * k)
                self.ayak[y + j, x - 1:x + 7] = row

    def _dikey(self):
        s, b, yb = self.src, self.d, self.y
        x0, y0 = self._p(b['x0'], b['y0'] - 1 - UZANTI)
        _, y1 = self._p(0, b['y1'] + 1)
        sag = (b['x1'] - b['x0'] + 1) * T
        rows = [21] + [DIKEY[i % 4] for i in range((y1 - y0) // T - 1)]
        al = lambda a, z, rr: np.concatenate([s[r * T:(r + 1) * T, a:z] for r in rr], axis=0)
        ## ağız: yatay köprünün arka korkuluğu açılır, üst gölgesi düz tahtaya döner
        self.korkuluk[y1 - T:y1, x0:x0 + sag] = 0
        self.guverte[y1:y1 + 4, x0:x0 + sag] = self.guverte[y1 + 5:y1 + 9, x0:x0 + sag]
        orta = al(14 * T, 16 * T, rows)
        deck = np.zeros((y1 - y0, sag, 4), np.uint8)
        deck[:, :9] = orta[:, 7:16]
        deck[:, sag - 8:] = orta[:, 16:24]
        orta[21:] = _incelt(orta[21:].copy())
        ic = orta[:, 11:20]
        cizgi = ic[:, 4]
        ilk = int(np.nonzero(cizgi[:, 3])[0][0])
        for y in range(ilk, y1 - y0):
            deck[y, 9:sag - 8] = cizgi[y]
        for a, z in _ayir(cizgi[ilk:, :3]):
            a, z = a + ilk, z + ilk
            x = 9 - self.r.randrange(9)
            while x < sag - 8:
                p = ic[a:z]
                if self.r.random() < 0.5:
                    p = p[:, ::-1]
                if self.r.random() < 0.45:
                    p = np.repeat(p[:, int(np.argmin(p[..., :3].sum(axis=(0, 2)))):][:, :1], 9, axis=1)
                q0, q1 = max(9, x), min(sag - 8, x + 9)
                deck[a:z, q0:q1] = p[:, q0 - x:q1 - x]
                x += 9
            if self.r.random() < 0.5:
                deck[a:z, self.r.randrange(20, sag - 20)] = cizgi[a - 1] if a > ilk else cizgi[ilk]
        deck[-1] = s[26 * T + 14, 21 * T + 4]
        self._yapistir(self.guverte, deck, x0, y0)
        rr = rows[:-1] + [27]
        self._yapistir(self.korkuluk, al(14 * T, 14 * T + 7, rr), x0 - 7, y0)
        self._yapistir(self.korkuluk, al(15 * T + 8, 15 * T + 15, rr), x0 + sag, y0)

    def karo(self, tuval, x, y):
        px, py = self._p(x, y)
        return tuval[py:py + T, px:px + T]


class Atlas:
    def __init__(self):
        self.idx = {}
        self.tiles = [np.zeros((T, T, 4), np.uint8)]

    def ekle(self, t):
        """0 = boş karo"""
        if not t[..., 3].any():
            return 0
        k = t.tobytes()
        if k not in self.idx:
            self.idx[k] = len(self.tiles)
            self.tiles.append(t.copy())
        return self.idx[k]

    def yaz(self):
        rows = (len(self.tiles) + COLS - 1) // COLS
        a = np.zeros((rows * T, COLS * T, 4), np.uint8)
        for i, t in enumerate(self.tiles):
            a[i // COLS * T:(i // COLS + 1) * T, i % COLS * T:(i % COLS + 1) * T] = t
        Image.fromarray(a, 'RGBA').save(OUT)
        with open(TSX, 'w', encoding='utf-8', newline='\n') as f:
            f.write('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Ahşap köprü" tilewidth="16" tileheight="16" '
                    'tilecount="%d" columns="%d">\n <image source="Kopru/ahsap_kopru.png" width="%d" height="%d"/>\n</tileset>\n' % (rows * COLS, COLS, COLS * T, rows * T))
        return len(self.tiles)
