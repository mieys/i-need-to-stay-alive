"""Yeni karakter E - fırlatılan sihirli parçalar BIÇAK biçiminde (2026-12-05, madde 975).

Kullanıcı: "E yeteneği aktifken düşmanlara fırlattığı sihirli parçalar keskin uçlu bıçak benzeri şeyler olsun".
İtki/şerit = seçilmiş B (Işık Şeridi + kısa şerit, e_ucus_proto.py); yalnız parça + isabet değişir. Parçalar elle çizilmiş
sağa bakan piksel sprite'lar, uçuş yönüne rotsprite.py ile 16 yönde döndürülür (yeni renk üretmez).
  A Cam Hançer  : 12x5 kabzalı hançer (sap + balçak + 3 satır ağız, üst kenar beyaz, sivri uç); az kavisle uçar, isabette
                  0,1 sn saplanır sonra 3 cam kırıntısına dağılır + kesik çizgisi
  B Dönen Hilal : 9x9 iki sivri uçlu hilal bıçak, uçarken hızla döner, belirgin kavisli yol; isabette kavisli beyaz kesik
  C Kristal Bıçak: 12x4 kabzasız, üst kenarı düz beyaz, alt kenarı uca doğru eğik (tanto / kırık cam ağzı); dümdüz,
                  uzun iz, isabette saplanır, 2 kırıntı + kıvılcım
v2 (kullanıcı: "daha sivri keskin uçlu ve arkasında hafif iz olan atışlar olsun"): üçü de 14 px, uç 4-7 px boyunca tek
satıra incelir; hilal çıktı (sivri değil). A İnce Hançer (sap + balçak + uzun sivri ağız), B Diken (kabzasız iki ağızlı ince
eşkenar dörtgen), C Kristal Bıçak (tanto, eğik alt kenar uca kadar uzun). Hepsi neredeyse düz uçar ve saplanır. İz: bıçağın
arka ucundan 1 px ince açık pembe çizgi, 3 basamakta söner (eskisi 2-3 px pembe camdı, ağırdı).
Atış düzeni v2 (kullanıcı: "tick-tick toplu toplu değil hızlı hızlı ardışık sürekli devamlılığı olacak halde atsın"):
0,35 sn'de bir yakındaki HER yaratığa aynı anda birer parça yerine STREAM (0,07 sn) aralıkla TEK bıçak, hedef menzildeki
yaratıklar arasında yakından uzağa sırayla döner (havada aynı anda 3-4 bıçak, kesintisiz akış).
Satırlar: sağa (gündüz parıltısı), aşağı (gündüz parıltısı), sağa (gece ışığı). gunduz_gece.py ile oyundaki iki sistemin taklidi.
Çıktı: v1 out/e_bicak.webp + _ozet.png; v2 out/e_bicak_v2.webp (x2) + out/e_bicak_v2_ozet.png (x3).
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, '..', 'yeni_karakter_q'))
sys.path.insert(0, os.path.join(HERE, '..'))
import q_duvar_proto as Q  # noqa: E402
import e_ucus_proto as E  # noqa: E402
import rotsprite as RS  # noqa: E402
import gunduz_gece as GG  # noqa: E402

TW, TH = Q.TW, Q.TH
PINK = Q.PINK
PAL = {'r': PINK['rose'], 'd': PINK['deep'], 'm': PINK['mid'], 'l': PINK['lite'], 'p': PINK['pale'], 'w': PINK['white']}

BLADES = {   ## v2: daha sivri (v1: 12 px, uç 2-3 px; hilal sivri okunmadı)
    'A': ["..r...........",
          "..rwwwwwww....",
          "ddlpppppppppww",
          "..rmmmmmmd....",
          "..r..........."],
    'B': ["...wwwwwww....",
          "rmlppppppppwww",
          "...mmmmmmd...."],
    'C': ["rwwwwwwwwwwwww",
          "rlppppppppww..",
          "rmmmmmllpw....",
          "rddmmlw......."],
}
ARC = {'A': (2.5, 1.5), 'B': (2.5, 1.5), 'C': (2.5, 1.5)}   ## yan kavis, yukarı kavis (px): bıçak neredeyse düz uçar
BACK = 7.0   ## bıçağın arka ucu (sprite merkezinden px) - iz buradan başlar
STREAM = 0.07   ## ardışık atış aralığı (sn); hedefler sırayla döner
STYLES = [('A', 'A İnce Hançer'), ('B', 'B Diken'), ('C', 'C Kristal Bıçak')]
CELL = 17


def blade_base(kind):
    rows = BLADES[kind]
    h, w = len(rows), len(rows[0])
    a = np.zeros((CELL, CELL, 4), np.uint8)
    x0, y0 = CELL // 2 - w // 2, CELL // 2 - h // 2
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in PAL:
                a[y0 + y, x0 + x, :3] = PAL[ch]
                a[y0 + y, x0 + x, 3] = 255
    return Image.fromarray(a, 'RGBA')


_ROT = {}


def blade_img(kind, ang):
    """ang: ekran açısı (radyan, y aşağı). 16 yöne yuvarlanır."""
    k = int(round(ang / (math.tau / 16))) % 16
    key = (kind, k)
    if key not in _ROT:
        _ROT[key] = RS.rotate(blade_base(kind), -k * 22.5, pivot=(CELL // 2, CELL // 2))
    return _ROT[key]


class BladeScene(E.Scene):
    def __init__(self, dirn, blade):
        super().__init__(dirn, 'B')   ## itki + şerit = seçilen B
        self.blade = blade
        self._t = 0.0
        ## toplu dalga (E.VOLLEYS) yerine sürekli akış: her STREAM'de tek bıçak, menzildeki yaratıklar arasında sırayla
        self.shots = []
        sgn, k = 1, 0
        tv = E.T_UP1 + 0.05
        while tv < E.T_DN0:
            p = self.pos(tv)
            fire = (p[0] + (1.5 if k % 2 else -1.5), p[1] - E.HOVER - 8.0)
            near = []
            for ci in range(len(self.crs)):
                c = self.cr_pos(ci, tv)
                dd = math.hypot(c[0] - p[0], c[1] - p[1])
                if dd <= E.RANGE:
                    near.append((dd, ci))
            if near:
                near.sort()
                self.shots.append((tv, near[k % len(near)][1], fire, sgn))
                sgn, k = -sgn, k + 1
            tv += STREAM

    def render(self, t):
        self._t = t
        return super().render(t)

    def path(self, fire, tgt):
        side, lift = ARC[self.blade]

        def at(u):
            x = fire[0] + (tgt[0] - fire[0]) * u
            y = fire[1] + (tgt[1] - fire[1]) * u
            dx, dy = tgt[0] - fire[0], tgt[1] - fire[1]
            L = math.hypot(dx, dy) or 1.0
            return x, y, dx / L, dy / L

        def p(u, sg):
            x, y, ux, uy = at(u)
            off = math.sin(u * math.pi) * side * sg
            return (x - uy * off, y + ux * off - math.sin(u * math.pi) * lift)
        return p

    def shot_geom(self, tv, ci, fire, sg):
        tgt = self.cr_pos(ci, tv + E.SHARD_T)
        return fire, (tgt[0], tgt[1] - 7), sg

    def _put(self, cv, img, x, y, halo=0.45):
        cv.sprite(img, x - CELL // 2, y - CELL // 2)
        m = np.zeros((TH, TW), bool)
        al = np.asarray(img)[:, :, 3] > 0
        ys, xs = np.nonzero(al)
        xi, yi = int(round(x)) - CELL // 2, int(round(y)) - CELL // 2
        for yy, xx in zip(ys + yi, xs + xi):
            if 0 <= xx < TW and 0 <= yy < TH:
                m[yy, xx] = True
        cv.tint(Q.dilate(m, 1) & ~m, halo, 0.2)

    def draw_shard(self, cv, fire, tgt, s, sg, ox, oy, t):
        P = self.path(fire, tgt)
        x, y = P(s, sg)
        xp, yp = P(max(0.0, s - 0.08), sg)
        vx, vy = x - xp, y - yp
        if math.hypot(vx, vy) < 0.5:
            vx, vy = tgt[0] - fire[0], tgt[1] - fire[1]
        ang = math.atan2(vy, vx)
        # hafif iz: arka uçtan 1 px açık pembe çizgi, 3 basamakta söner (dither yok)
        bx, by = math.cos(ang) * BACK, math.sin(ang) * BACK
        for u0, u1, a in ((0.0, 0.07, 0.5), (0.07, 0.14, 0.28), (0.14, 0.21, 0.13)):
            if s - u0 <= 0:
                break
            tx0, ty0 = P(max(0.0, s - u0), sg)
            tx1, ty1 = P(max(0.0, s - u1), sg)
            m = np.zeros((TH, TW), bool)
            for (xx, yy) in Q.bresenham(tx0 - bx - ox, ty0 - by - oy, tx1 - bx - ox, ty1 - by - oy):
                if 0 <= xx < TW and 0 <= yy < TH:
                    m[yy, xx] = True
            cv.over(PINK['pale'], np.where(m, a, 0.0))
        self._put(cv, blade_img(self.blade, ang), x - ox, y - oy)

    def draw_hit(self, cv, x, y, age, seed):
        shot = None
        for (tv, ci, fire, sg) in self.shots:
            if ci == seed and abs(self._t - tv - E.SHARD_T - age) < 1e-6:
                shot = (tv, ci, fire, sg)
        if shot is None:
            return
        tv, ci, fire, sg = shot
        _, tgt, _ = self.shot_geom(tv, ci, fire, sg)
        P = self.path(fire, tgt)
        x1, y1 = P(1.0, sg)
        x0, y0 = P(0.9, sg)
        ang = math.atan2(y1 - y0, x1 - x0)
        ux, uy = math.cos(ang), math.sin(ang)
        if True:   ## v2: üçü de saplanır (hilal kesiği çıktı)
            stick = 0.10 if self.blade == 'A' else 0.12
            if age < stick:   ## saplanır: ucu yaratığın içinde
                self._put(cv, blade_img(self.blade, ang), x - ux * 2, y - uy * 2, halo=0.35)
                if age < 0.05:   ## kesik: uca dik kısa beyaz çizgi
                    m = np.zeros((TH, TW), bool)
                    for (xx, yy) in Q.bresenham(x + uy * 2.5 + ux, y - ux * 2.5 + uy, x - uy * 2.5 + ux, y + ux * 2.5 + uy):
                        if 0 <= xx < TW and 0 <= yy < TH:
                            m[yy, xx] = True
                    cv.over(PINK['white'], np.where(m, 1.0, 0.0))
                return
            k = (age - stick) / 0.18
            if k > 1:
                return
            n = 3 if self.blade == 'A' else 2
            for i in range(n):
                a = ang + math.pi + (i - (n - 1) / 2) * 0.9
                d = 2 + 8 * k
                bx, by = x + math.cos(a) * d, y + math.sin(a) * d * 0.8 + 9 * k * k
                m = np.zeros((TH, TW), bool)
                for (xx, yy) in Q.bresenham(bx, by, bx + math.cos(a) * 1.2, by + math.sin(a) * 1.2):
                    if 0 <= xx < TW and 0 <= yy < TH:
                        m[yy, xx] = True
                cv.over(PINK['lite'] if k < 0.5 else PINK['mid'], np.where(m, 1.0 if k < 0.6 else 0.5, 0.0))
            if self.blade == 'C' and k < 0.5:
                Q.sparkle(cv, x, y, 1, a=0.9)

    # ------------------------------------------------------------------ gündüz / gece
    def lights(self, t):
        ox, oy = self.origin(t)
        p = self.pos(t)
        out = [GG.player_light(p[0] - ox, p[1] - oy)]
        if E.flying(t) and t < E.T_DN0 + 0.1:
            ws = self.jet_world(t)
            jx = sum(w[0] for w in ws) / len(ws) - ox
            jy = sum(w[1] for w in ws) / len(ws) - oy
            out.append(GG.fx_light('p', (jx, jy), (1.0, 0.6, 0.86), 30.0, 0.8, cap=0.5))
        for (tv, ci, fire, sg) in self.shots:
            s = (t - tv) / E.SHARD_T
            _, tgt, _ = self.shot_geom(tv, ci, fire, sg)
            if 0 <= s <= 1:
                x, y = self.path(fire, tgt)(s, sg)
                out.append(GG.fx_light('p', (x - ox, y - oy), (1.0, 0.6, 0.86), 16.0, 0.7, cap=0.5))
            elif 1 < s and t - tv - E.SHARD_T < 0.15:
                out.append(GG.fx_light('p', (tgt[0] - ox, tgt[1] - oy), (1.0, 0.7, 0.9), 22.0, 0.9, cap=0.5))
        return out


def _noop(*a, **k):
    return None


def render_base(sc, t):
    saved = (BladeScene.draw_jets, BladeScene.draw_shard, BladeScene.draw_hit, Q.sparkle)
    BladeScene.draw_jets = BladeScene.draw_shard = BladeScene.draw_hit = _noop
    Q.sparkle = _noop
    try:
        return sc.render(t)
    finally:
        BladeScene.draw_jets, BladeScene.draw_shard, BladeScene.draw_hit, Q.sparkle = saved


def frames_at(sc, t):
    full = sc.render(t)
    base = render_base(sc, t)
    day = GG.day_glow(full, base, t)
    return day, GG.night(day, sc.lights(t))


def main():
    os.makedirs(E.OUT, exist_ok=True)
    rows = [(E.RIGHT, False, 'sağa - gündüz'), (E.DOWN, False, 'aşağı - gündüz'), (E.RIGHT, True, 'sağa - gece')]
    scenes = {(dn, b): BladeScene(dn, b) for dn in (E.RIGHT, E.DOWN) for b, _ in STYLES}
    SC, HEAD = 2, 28
    W = len(STYLES) * TW * SC + (len(STYLES) - 1) * 6
    H = HEAD + len(rows) * (TH * SC + 6)
    frames = []
    nfr = int(E.LOOP / E.DT)
    for fi in range(nfr):
        t = fi * E.DT
        out = Image.new('RGB', (W, H), (24, 20, 26))
        cache = {}
        for ci, (b, bname) in enumerate(STYLES):
            Q.label(out, bname, ci * (TW * SC + 6) + 8, 4, 32)
            for ri, (dn, night, rname) in enumerate(rows):
                if (dn, b) not in cache:
                    cache[(dn, b)] = frames_at(scenes[(dn, b)], t)
                im = cache[(dn, b)][1 if night else 0].resize((TW * SC, TH * SC), Image.NEAREST)
                x0, y0 = ci * (TW * SC + 6), HEAD + ri * (TH * SC + 6)
                out.paste(im, (x0, y0))
                if ci == 0:
                    Q.label(out, rname, x0 + 6, y0 + 4, 16)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', nfr)
    frames[0].save(os.path.join(E.OUT, 'e_bicak_v2.webp'), save_all=True, append_images=frames[1:],
                   duration=int(E.DT * 1000), loop=0, lossless=True)
    ## özet: sağa uçarken uçuşta + isabet anı (gündüz), x3
    moments = [(0.95, 'akış'), (1.06, 'isabet'), (1.30, 'akış sürüyor')]
    SC2, cw, chh = 3, 160, 100
    summ = Image.new('RGB', (110 + len(moments) * (cw * SC2 + 6) - 6, 34 + len(STYLES) * (chh * SC2 + 6) - 6), (24, 20, 26))
    for mi, (tm, mname) in enumerate(moments):
        Q.label(summ, mname, 110 + mi * (cw * SC2 + 6) + 8, 2, 32)
    for ri, (b, bname) in enumerate(STYLES):
        Q.label(summ, bname.split(' ', 1)[1], 4, 34 + ri * (chh * SC2 + 6) + chh * SC2 // 2 - 10, 16)
        sc = BladeScene(E.RIGHT, b)
        for mi, (tm, _) in enumerate(moments):
            day, _ = frames_at(sc, tm)
            cy0 = max(0, min(int(sc.cam[1]) - 62, day.height - chh))
            im = day.crop((30, cy0, 30 + cw, cy0 + chh)).resize((cw * SC2, chh * SC2), Image.NEAREST)
            summ.paste(im, (110 + mi * (cw * SC2 + 6), 34 + ri * (chh * SC2 + 6)))
    summ.save(os.path.join(E.OUT, 'e_bicak_v2_ozet.png'))
    print('tamam', E.OUT)


if __name__ == '__main__':
    main()
