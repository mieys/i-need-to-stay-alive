"""Yeni karakter R "pembe ışın" görünüş prototipi (2026-12-05, madde 975).

R: 8 sn havaya yükselir, gövdesinden büyük parıltılı pembe ışın; ışın sonsuz hat, her şeyi deler, 0,5 sn'de bir %120 SG gerçek
hasar. Hasar görmez, %80 hız, YAVAŞ döner (hedeflemek için). Fare yok -> ışın yönü hareket yönüne yavaşça döner.

Sahne (5 sn döngü, sıkıştırılmış): yerde dur -> yüksel (pembe halka) -> göğüste yük topu -> ışın çıkar -> sağa yürür, 1,6 sn'de
hareket 30 derece sağ-aşağı döner, ışın 20 derece/sn ile yetişir (yavaş dönüş görünsün) -> ışın incelip söner -> iner.
Işın havada (göğüs yüksekliği z): ekranda göğüsten çıkan düz çizgi; isabet ekran uzayında yaratık GÖVDE ortasıyla ölçülür
(yer çizgisiyle ölçülürse ışın yaratıkların üstünden geçiyormuş gibi durur - oyuna geçerken aynısı).
Stiller: A Kristal Işın (cam rampası hale + bantlar, kenarda cam pırıltısı, tikte nabız) / B Yıldız Seli (çekirdek + ışın boyunca
akan 4 kollu yıldızlar) / C Nabız Dalgası (dalgalı kenar, her tikte gövdeden çıkan parlak boncuk; isabet boncuk varınca).
Çıktı: out/r_karsilastirma.webp + out/r_ozet.png
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'yeni_karakter_q'))
import q_duvar_proto as Q  # noqa: E402

## Q'nun kanvası modül globallerini çağrı anında okur -> daha geniş karo
TW, TH = 300, 170
Q.TW, Q.TH = TW, TH
Q.YY, Q.XX = np.mgrid[0:TH, 0:TW].astype(np.float32)
Q.XC, Q.YC = Q.XX + 0.5, Q.YY + 0.5
XC, YC = Q.XC, Q.YC
PINK = Q.PINK
OUT = os.path.join(HERE, 'out')

DT, LOOP = 0.05, 5.0
T_UP0, T_UP1 = 0.25, 0.55
T_CHG = 0.45           ## göğüste yük topu
T_FIRE = 0.70          ## ışın çıkar
T_GROW = 0.12          ## ışının ekrana uzanması
T_END, T_FADE = 4.25, 0.30
T_DN0, T_DN1 = 4.60, 4.85
T_TURN = 1.60          ## hareket yönü burada değişir
TURN_TO = math.radians(30)
TURN_RATE = math.radians(20)   ## sn başına
SPEED = 32.0
R_HOVER = 14.0
CHEST = 12.0           ## ayak satırından göğse
W = 14.0               ## ışın genişliği
TICK = 0.5
TICKS = [T_FIRE + 0.1 + k * TICK for k in range(20) if T_FIRE + 0.1 + k * TICK < T_END]
BEAD_V = 520.0
START, CAM = (180.0, 400.0), (70.0, 100.0)


def clamp01(x):
    return min(1.0, max(0.0, x))


def hover(t):
    if t < T_UP0 or t > T_DN1:
        return 0.0
    if t < T_UP1:
        return R_HOVER * Q.ease_out((t - T_UP0) / (T_UP1 - T_UP0))
    if t > T_DN0:
        return R_HOVER * (1 - Q.ease_out((t - T_DN0) / (T_DN1 - T_DN0)))
    return R_HOVER


def beam_k(t):
    """0..1 ışın gücü (uzama + sönme)."""
    if t < T_FIRE or t > T_END + T_FADE:
        return 0.0
    if t > T_END:
        return 1 - (t - T_END) / T_FADE
    return 1.0


# ------------------------------------------------------------------ hareket + nişan (sayısal integral)
_ts = np.arange(0, LOOP + 0.01, 0.005)
_pos, _ang = [], []
_p = list(START)
_a = 0.0
for _t in _ts:
    _pos.append(tuple(_p))
    _ang.append(_a)
    if T_FIRE <= _t < T_END:
        mv = 0.0 if _t < T_TURN else TURN_TO
        _p[0] += math.cos(mv) * SPEED * 0.005
        _p[1] += math.sin(mv) * SPEED * 0.005
        if _t >= T_TURN:
            _a = min(mv, _a + TURN_RATE * 0.005)


def at(t):
    i = min(len(_ts) - 1, max(0, int(round(t / 0.005))))
    return _pos[i], _ang[i]


def ray(ox, oy, a):
    dx, dy = math.cos(a), math.sin(a)
    rx, ry = XC - ox, YC - oy
    return rx * dx + ry * dy, np.abs(-rx * dy + ry * dx)


class Scene:
    def __init__(self, style):
        self.style = style
        rng = random.Random(7)
        self.crs = []
        while len(self.crs) < 17:
            c = (START[0] + rng.uniform(60, 250), START[1] + rng.uniform(-48, 98))
            if all(math.hypot(c[0] - d[0], c[1] - d[1]) > 17 for d in self.crs):
                self.crs.append(c)
        ## isabetler: (an, yaratık) - ekran uzayı: gövde ortası ışın çizgisine yakınsa
        self.hits = []
        for tk in TICKS:
            for ci in range(len(self.crs)):
                (px, py), a = at(tk)
                cx, cy = self.cr_pos(ci, tk)
                ox, oy = px + 3, py - R_HOVER - CHEST
                dx, dy = math.cos(a), math.sin(a)
                rx, ry = cx - ox, (cy - 8) - oy
                along = rx * dx + ry * dy
                if along > 0 and abs(-rx * dy + ry * dx) < W * 0.5 + 6:
                    th = tk + (along / BEAD_V if style == 'C' else 0.0)
                    self.hits.append((th, ci))

    def cr_pos(self, ci, t):
        c = self.crs[ci]
        (px, py), _ = at(t)
        dx, dy = px - c[0], py - c[1]
        L = math.hypot(dx, dy) or 1.0
        k = min(t * 6.0, max(0.0, L - 24.0))
        return (c[0] + dx / L * k, c[1] + dy / L * k)

    def render(self, t):
        (wx, wy), a = at(t)
        ox, oy = int(round(wx - CAM[0])), int(round(wy - CAM[1]))
        img = Q.BG.crop((ox, oy, ox + TW, oy + TH)).copy()
        cv = Q.Canvas(img)
        px, py = wx - ox, wy - oy
        hh = hover(t)
        bk = beam_k(t)
        cx0, cy0 = px + 3, py - hh - CHEST   ## göğüs (ışın kökü)
        # kalkış / iniş halkası
        for t0, big in ((T_UP0, 1.0), (T_DN1 - 0.08, 0.7)):
            k = (t - t0) / 0.32
            if 0 <= k < 1:
                rx = (4 + 16 * Q.ease_out(k)) * big
                ring = Q.ellipse(px, py, rx, rx * 0.38) & ~Q.ellipse(px, py, rx - 1.6, rx * 0.38 - 1.2)
                cv.over(PINK['white'], np.where(ring, 0.95 if k < 0.45 else (0.6 if k < 0.75 else 0.3), 0.0))
        ## (ışının yerdeki izdüşümü denendi: gri patika gibi duruyordu + ikinci ışın gibi okunuyordu -> yok)
        # altında ışık + gölge
        if hh > 0:
            g = hh / R_HOVER
            cv.tint(Q.ellipse(px, py, 11, 4), 0.3 * g, 0.2)
        Q.ground_shadow(cv, px, py, 9 * (1 - 0.3 * hover(t) / R_HOVER), 3.0 * (1 - 0.3 * hh / R_HOVER), 0.35 - 0.12 * hh / R_HOVER)
        # yaratıklar + karakter (y sırası)
        draws = []
        for ci in range(len(self.crs)):
            c = self.cr_pos(ci, t)
            fl = any(0 <= t - th < 0.08 for th, cj in self.hits if cj == ci)
            sq = 0.4 if any(0 <= t - th < 0.14 for th, cj in self.hits if cj == ci) else 0.0
            draws.append((c[1] - oy, 'c', (c[0] - ox, c[1] - oy, fl, sq)))
        draws.append((py, 'p', None))
        for _, kind, d in sorted(draws, key=lambda z: z[0]):
            if kind == 'c':
                x, y, fl, sq = d
                if -20 < x < TW + 20 and -10 < y < TH + 24:
                    Q.ground_shadow(cv, x, y, 8, 2.5, 0.3)
                    cv.sprite(Q.creature_img(fl, sq), x - 11, y - 16)
            else:
                fr = Q.anim_frame('idle', Q.RIGHT, int(t / 0.25))
                if T_UP0 <= t <= T_END + T_FADE:  ## hasar görmez: ince pembe hale
                    self.aura(cv, fr, px - 24, py - hh - Q.FEET, t)
                cv.sprite(fr, px - 24, py - hh - Q.FEET)
        # yük topu
        if T_CHG <= t < T_FIRE:
            k = (t - T_CHG) / (T_FIRE - T_CHG)
            for i in range(6):
                ang = i * math.tau / 6 + 0.5
                r = 14 * (1 - k)
                Q.sparkle(cv, cx0 + math.cos(ang) * r, cy0 + math.sin(ang) * r * 0.8, 1)
            cv.over(PINK['lite'], np.where(Q.ellipse(cx0, cy0, 1.5 + 2.5 * k, 1.5 + 2.5 * k), 1.0, 0.0))
            cv.over(PINK['white'], np.where(Q.ellipse(cx0, cy0, 0.8 + 1.2 * k, 0.8 + 1.2 * k), 1.0, 0.0))
        if bk > 0:
            getattr(self, 'beam_' + self.style)(cv, cx0, cy0, a, t, bk)
            self.orb(cv, cx0, cy0, t, bk)
        # isabet pırıltısı
        for th, ci in self.hits:
            age = t - th
            if 0 <= age < 0.22:
                c = self.cr_pos(ci, th)
                r = int(round(math.sin(age / 0.22 * math.pi) * 3))
                if r > 0:
                    Q.sparkle(cv, c[0] - ox + (ci % 3 - 1) * 2, c[1] - oy - 9, r)
        return img

    # ------------------------------------------------------------------ parçalar
    def aura(self, cv, fr, x, y, t):
        a = np.array(fr)[:, :, 3] > 0
        p = np.pad(a, 1)
        ring = (p[1:-1, 2:] | p[1:-1, :-2] | p[2:, 1:-1] | p[:-2, 1:-1]) & ~a
        m = np.zeros((TH, TW), bool)
        x, y = int(round(x)), int(round(y))
        ys, xs = np.nonzero(ring)
        ys, xs = ys + y, xs + x
        ok = (xs >= 0) & (xs < TW) & (ys >= 0) & (ys < TH)
        m[ys[ok], xs[ok]] = True
        cv.over(PINK['lite'], np.where(m, 0.75 if int(t / 0.15) % 2 == 0 else 0.55, 0.0))

    def orb(self, cv, x, y, t, bk):
        tick = any(0 <= t - tk < 0.1 for tk in TICKS)
        r = (5.5 if tick else 4.5) * bk
        if r < 1:
            return
        cv.tint(Q.ellipse(x, y, r + 2.5, r + 2.5), 0.85, 0.3)
        cv.over(PINK['lite'], np.where(Q.ellipse(x, y, r, r), 1.0, 0.0))
        cv.over(PINK['white'], np.where(Q.ellipse(x, y, r * 0.55, r * 0.55), 1.0, 0.0))
        Q.sparkle(cv, x, y, int(round(r + 3)), a=0.9)

    def _grow(self, t):
        return clamp01((t - T_FIRE) / T_GROW) * 420

    def _bands(self, cv, along, perp, w, grow, halo=4.0):
        ok = (along > 0) & (along < grow)
        cv.tint(ok & (perp <= w * 0.5 + halo), 0.9, 0.15)
        cv.over(PINK['mid'], np.where(ok & (perp <= w * 0.5), 1.0, 0.0))
        cv.over(PINK['lite'], np.where(ok & (perp <= w * 0.32), 1.0, 0.0))
        cv.over(PINK['white'], np.where(ok & (perp <= w * 0.14 + 0.6), 1.0, 0.0))

    def beam_A(self, cv, x, y, a, t, bk):
        """Kristal Işın: cam rampası hale + düz bantlar; tikte genişler, kenarda cam pırıltıları akar."""
        tick = any(0 <= t - tk < 0.1 for tk in TICKS)
        w = (W + (4 if tick else 0)) * bk
        along, perp = ray(x, y, a)
        grow = self._grow(t)
        self._bands(cv, along, perp, w, grow)
        ## kenarda cam yüzey parlaması: kısa beyaz çizgiler ışın boyunca dışa akar
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        rng = random.Random(3)
        for i in range(14):
            s = (rng.uniform(0, 400) + t * 180) % 400
            if s > grow:
                continue
            side = rng.choice((-1, 1))
            off = side * (w * 0.5 + rng.choice((0.0, 1.5)))
            px0, py0 = x + dx * s + nx * off, y + dy * s + ny * off
            m = np.zeros((TH, TW), bool)
            for (xx, yy) in Q.bresenham(px0, py0, px0 + dx * 4, py0 + dy * 4):
                if 0 <= xx < TW and 0 <= yy < TH:
                    m[yy, xx] = True
            cv.over(PINK['white'], np.where(m, 0.9, 0.0))
        for i in range(6):  ## kenar pırıltıları
            s = (rng.uniform(0, 400) + t * 120) % 400
            cyc = ((t * 3 + i * 0.37) % 1.0)
            r = int(round(math.sin(cyc * math.pi) * 2))
            if r > 0 and s < grow:
                side = rng.choice((-1, 1))
                Q.sparkle(cv, x + dx * s + nx * side * (w * 0.5 + 2), y + dy * s + ny * side * (w * 0.5 + 2), r)

    def beam_B(self, cv, x, y, a, t, bk):
        """Yıldız Seli: biraz ince gövde + ışın boyunca dışa akan, yanıp sönen yıldızlar."""
        w = (W - 2) * bk
        along, perp = ray(x, y, a)
        grow = self._grow(t)
        self._bands(cv, along, perp, w, grow, halo=3.0)
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        rng = random.Random(5)
        for i in range(34):
            s = (rng.uniform(0, 420) + t * 260 * rng.uniform(0.8, 1.2)) % 420
            if s > grow or s < 8:
                continue
            off = rng.uniform(-1, 1) * (w * 0.5 + 8)
            cyc = (t * 2.5 + rng.random()) % 1.0
            r = int(round(math.sin(cyc * math.pi) * (3 if abs(off) > w * 0.4 else 1.6)))
            if r > 0:
                col = PINK['white'] if abs(off) > w * 0.5 else PINK['pale']
                Q.sparkle(cv, x + dx * s + nx * off, y + dy * s + ny * off, r, col=col)

    def beam_C(self, cv, x, y, a, t, bk):
        """Nabız Dalgası: kenar dalgalanır; her tikte gövdeden çıkan parlak boncuk ışın boyunca koşar (isabet varınca)."""
        along, perp = ray(x, y, a)
        grow = self._grow(t)
        wave = 1.5 * np.sign(np.sin(along * 0.16 - t * 26.0))  ## dalga: iki düz seviye (yumuşak değil, piksel basamak)
        w = W * bk + wave
        for tk in TICKS:
            s = (t - tk) * BEAD_V
            if 0 <= s < 420:
                bump = np.clip(1 - np.abs(along - s) / 9.0, 0, 1)
                w = w + np.round(bump * 6.0)
        ok = (along > 0) & (along < grow)
        cv.tint(ok & (perp <= w * 0.5 + 4), 0.9, 0.15)
        cv.over(PINK['mid'], np.where(ok & (perp <= w * 0.5), 1.0, 0.0))
        cv.over(PINK['lite'], np.where(ok & (perp <= w * 0.32), 1.0, 0.0))
        cv.over(PINK['white'], np.where(ok & (perp <= w * 0.14 + 0.6), 1.0, 0.0))
        dx, dy = math.cos(a), math.sin(a)
        for tk in TICKS:
            s = (t - tk) * BEAD_V
            if 0 <= s < min(grow, 420):
                Q.sparkle(cv, x + dx * s, y + dy * s, 4)


STYLES = [('A', 'A Kristal Işın'), ('B', 'B Yıldız Seli'), ('C', 'C Nabız Dalgası')]


def main():
    os.makedirs(OUT, exist_ok=True)
    scenes = {st: Scene(st) for st, _ in STYLES}
    SC = 2
    frames = []
    n = int(LOOP / DT)
    for fi in range(n):
        t = fi * DT
        out = Image.new('RGB', (TW * SC, len(STYLES) * (TH * SC + 6) - 6), (24, 20, 26))
        for ri, (st, name) in enumerate(STYLES):
            im = scenes[st].render(t).convert('RGB').resize((TW * SC, TH * SC), Image.NEAREST)
            out.paste(im, (0, ri * (TH * SC + 6)))
            Q.label(out, name, 8, ri * (TH * SC + 6) + 4, 32)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', n)
    frames[0].save(os.path.join(OUT, 'r_karsilastirma.webp'), save_all=True, append_images=frames[1:],
                   duration=int(DT * 1000), loop=0, lossless=True)
    ## özet: tikten hemen sonra (ışın dönerken)
    moments = [(1.25, 'düz (sağa)'), (2.82, 'dönerken')]
    summ = Image.new('RGB', (len(moments) * (TW * SC + 6) - 6, 30 + len(STYLES) * (TH * SC + 6) - 6), (24, 20, 26))
    for mi, (tm, mname) in enumerate(moments):
        Q.label(summ, mname, mi * (TW * SC + 6) + 8, 2, 32)
        for ri, (st, name) in enumerate(STYLES):
            im = scenes[st].render(tm).convert('RGB').resize((TW * SC, TH * SC), Image.NEAREST)
            y0 = 30 + ri * (TH * SC + 6)
            summ.paste(im, (mi * (TW * SC + 6), y0))
            if mi == 0:
                Q.label(summ, name, 8, y0 + 4, 32)
    summ.save(os.path.join(OUT, 'r_ozet.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
