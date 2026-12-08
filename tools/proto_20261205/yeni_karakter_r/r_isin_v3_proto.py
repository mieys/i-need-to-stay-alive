"""Freya R ışını v3 (2026-12-06): kök düzeltmesi + 4 gösterişli yön.
Kullanıcı: "ışının başlangıcı vücuduyla harmanlanmamış kesik bir şekilde çıkıyor ... vücudundan çıkıyor gibi görünmesi
gerekiyor" + "görünüşünü basit buluyorum daha gösterişli ... farklı farklı 4 prototip".
Neden kesik: oyunda ışın göğüs noktasında TAM genişlikte (22 px + 4 px cam halesi) düz kesilmiş bir bant olarak başlıyor,
göğüsteki küre ise 2,8-3,5 px; gövde göğüs hizasında ışından dar -> gövdenin önüne yapıştırılmış bir levha gibi.
Kök düzeltmesi (yeni panoların hepsinde): ışın küre boyunda YUVARLAK başlar, ilk ROOT_L px'de borazan gibi açılır;
cam halesi kökte 1 px (gövdeyi düz banda boyamasın), göğüste gövdeye taşan düz bantlı ışık (küre dışında 2 bant).
Panolar: Şu an / Kök (aynı stil, yalnız kök) / A Sarmal Şerit / B Büyü Çemberi / C Kristal Taç / D Güç Seli.
Çıktı: out/r_isin_v3.webp + out/r_isin_v3_ozet.png
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import r_form_proto as F  # noqa: E402

Q = F.Q
PINK = Q.PINK
TW, TH = F.TW, F.TH
F.W = 22.0  ## oyundaki PembeMath.R_BEAM_W
W = F.W
ROOT_L = 18.0
R0 = 3.6
HELIX_K = 0.085
HELIX_W = 9.5
TOOTH_P = 15.0
OUT = F.OUT


def ray_s(ox, oy, a):
    dx, dy = math.cos(a), math.sin(a)
    rx, ry = Q.XC - ox, Q.YC - oy
    return rx * dx + ry * dy, -rx * dy + ry * dx


def is_tick(t):
    return any(0 <= t - tk < 0.1 for tk in F.TICKS)


def grow_of(t):
    return F.clamp01((t - F.T_FIRE) / F.T_GROW) * 420


def geom(x, y, a, w, grow):
    along, ps = ray_s(x, y, a)
    perp = np.abs(ps)
    r0 = min(R0, w * 0.5)
    k = np.clip(along / ROOT_L, 0, 1)
    half = r0 + (w * 0.5 - r0) * (1 - (1 - k) ** 2)
    back = along < 0
    d = np.where(back, np.hypot(along, perp), perp)
    half = np.where(back, r0, half)
    ok = (along > -r0 - 1) & (along < grow)
    return along, ps, d, half, k, ok


def bands(cv, d, half, k, ok, extra_halo=0.0):
    cv.tint(ok & (d <= half + 1 + 3 * k + extra_halo), 0.9, 0.15)
    cv.over(PINK['mid'], np.where(ok & (d <= half), 1.0, 0.0))
    cv.over(PINK['lite'], np.where(ok & (d <= half * 0.64), 1.0, 0.0))
    cv.over(PINK['white'], np.where(ok & (d <= half * 0.28 + 0.6), 1.0, 0.0))


def seg_mask(x0, y0, x1, y1):
    m = np.zeros((TH, TW), bool)
    for xx, yy in Q.bresenham(x0, y0, x1, y1):
        if 0 <= xx < TW and 0 <= yy < TH:
            m[yy, xx] = True
    return m


def shard_masks(bx, by, ang, L, hw):
    dx, dy = math.cos(ang), math.sin(ang)
    rx, ry = Q.XC - bx, Q.YC - by
    s = rx * dx + ry * dy
    q = np.abs(-rx * dy + ry * dx)
    k0 = 0.35 * L
    h = np.where(s < k0, hw * s / k0, hw * (L - s) / (L - k0))
    inside = (s >= 0) & (s <= L) & (q <= h)
    ol = (s >= -0.8) & (s <= L + 0.8) & (q <= h + 1.0) & ~inside
    core = inside & (q <= 0.55) & (s < L * 0.8)
    return inside, ol, core


def draw_shard(cv, bx, by, ang, L, hw, a=1.0):
    inside, ol, core = shard_masks(bx, by, ang, L, hw)
    cv.over(PINK['rose'], np.where(ol, a, 0.0))
    cv.over(PINK['lite'], np.where(inside, a, 0.0))
    cv.over(PINK['white'], np.where(core, a, 0.0))


def fade3(age, life):
    f = age / life
    return 1.0 if f < 0.45 else (0.66 if f < 0.75 else 0.33)


class V3(F.Scene):
    def __init__(self, style):
        super().__init__()
        self.style = style

    def beam_A(self, cv, x, y, a, t, bk):
        if self.style == 'now':
            return F.Scene.beam_A(self, cv, x, y, a, t, bk)
        getattr(self, 'beam_' + self.style + '_')(cv, x, y, a, t, bk)

    def orb(self, cv, x, y, t, bk):
        if self.style == 'now':
            return F.Scene.orb(self, cv, x, y, t, bk)
        self.root_light(cv, x, y, t, bk, 1.25 if self.style == 'D' else 1.0)

    def _w(self, t, bk):
        return (W + (4 if is_tick(t) else 0)) * bk

    def root_light(self, cv, x, y, t, bk, scale=1.0):
        if bk <= 0:
            return
        tick = is_tick(t)
        rb = (7.0 + (1.5 if tick else 0.0) + (1.0 if math.sin(t * 8.0) > 0 else 0.0)) * scale * bk
        cv.tint(Q.ellipse(x, y, rb, rb), 0.5, 0.35)
        cv.over(PINK['lite'], np.where(Q.ellipse(x, y, rb * 0.62, rb * 0.62), 0.55, 0.0))
        r = (3.5 if tick else 2.8) * bk
        cv.over(PINK['lite'], np.where(Q.ellipse(x, y, r + 0.6, r + 0.6), 1.0, 0.0))
        cv.over(PINK['white'], np.where(Q.ellipse(x, y, r * 0.7, r * 0.7), 1.0, 0.0))
        Q.sparkle(cv, x, y, int(round(r + 2)), a=0.9)

    # ---------------------------------------------------------------- Kök: aynı kristal stil, yalnız kök
    def beam_K_(self, cv, x, y, a, t, bk):
        w = self._w(t, bk)
        grow = grow_of(t)
        along, ps, d, half, k, ok = geom(x, y, a, w, grow)
        bands(cv, d, half, k, ok)
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        rng = random.Random(3)
        for i in range(14):
            s = (rng.uniform(0, 400) + t * 180) % 400
            side = rng.choice((-1, 1))
            off = side * (w * 0.5 + rng.choice((0.0, 1.5)))
            if s > grow or s < ROOT_L:
                continue
            p0 = (x + dx * s + nx * off, y + dy * s + ny * off)
            cv.over(PINK['white'], np.where(seg_mask(p0[0], p0[1], p0[0] + dx * 4, p0[1] + dy * 4), 0.9, 0.0))
        for i in range(6):
            s = (rng.uniform(0, 400) + t * 120) % 400
            cyc = ((t * 3 + i * 0.37) % 1.0)
            r = int(round(math.sin(cyc * math.pi) * 2))
            side = rng.choice((-1, 1))
            if r > 0 and ROOT_L < s < grow:
                Q.sparkle(cv, x + dx * s + nx * side * (w * 0.5 + 2), y + dy * s + ny * side * (w * 0.5 + 2), r)

    # ---------------------------------------------------------------- A: çift sarmal ışık şeridi
    def _helix(self, along, ps, half, ok, t):
        out = []
        for i in (0, 1):
            ph = along * HELIX_K - t * HELIX_W + i * math.pi
            amp = half + 4.0
            s = amp * np.sin(ph)
            g = np.sqrt(1 + (amp * HELIX_K * np.cos(ph)) ** 2)
            m = ok & (along > -1) & (np.abs(ps - s) <= 0.95 * g)
            thin = ok & (along > -1) & (np.abs(ps - s) <= 0.45 * g)
            fr = np.cos(ph) > 0
            out.append((m & fr, m & ~fr, thin & fr))
        return out

    def beam_A_(self, cv, x, y, a, t, bk):
        w = self._w(t, bk)
        grow = grow_of(t)
        along, ps, d, half, k, ok = geom(x, y, a, w, grow)
        hel = self._helix(along, ps, half, ok, t)
        for front, back, _ in hel:
            cv.over(PINK['deep'], np.where(back, 1.0, 0.0))
        bands(cv, d, half, k, ok)
        for front, back, thin in hel:
            cv.over(PINK['pale'], np.where(front, 1.0, 0.0))
            cv.over(PINK['white'], np.where(thin, 1.0, 0.0))
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        for i in (0, 1):
            for j in range(3):
                s = (j * 70.0 + i * 35.0 + t * 100.0) % 210.0 + 8.0
                if s > grow:
                    continue
                ph = s * HELIX_K - t * HELIX_W + i * math.pi
                if math.cos(ph) <= 0:
                    continue
                hs = min(W * 0.5, R0 + (W * 0.5 - R0) * (1 - (1 - min(s / ROOT_L, 1.0)) ** 2)) * bk
                off = (hs + 4.0) * math.sin(ph)
                cyc = (t * 2.5 + j * 0.33 + i * 0.5) % 1.0
                r = int(round(math.sin(cyc * math.pi) * 2.5))
                if r > 0:
                    Q.sparkle(cv, x + dx * s + nx * off, y + dy * s + ny * off, r)

    # ---------------------------------------------------------------- B: büyü çemberi + yürüyen halkalar
    def beam_B_(self, cv, x, y, a, t, bk):
        w = self._w(t, bk)
        grow = grow_of(t)
        along, ps, d, half, k, ok = geom(x, y, a, w, grow)
        bands(cv, d, half, k, ok)
        hw = w * 0.5
        for n in range(40):
            t0 = F.T_FIRE + 0.1 + n * 0.28
            age = t - t0
            if not (0 <= age < 1.5) or t0 > F.T_END:
                continue
            c = 10 + age * 170
            if c > grow:
                continue
            rv = hw + 3 + age * 9
            ring = self._ring(along, ps, c, 2.6, rv, 1.6)
            al = fade3(age, 1.5) * bk
            cv.over(PINK['pale'], np.where(ring & (np.abs(ps) > hw), al, 0.0))
            cv.over(PINK['white'], np.where(ring & (np.abs(ps) <= hw), al, 0.0))
        c0 = 8.0
        tick = is_tick(t)
        rv0 = (18.0 + (2.0 if tick else 0.0)) * bk
        ru0 = 4.0 * bk
        if rv0 < 3:
            return
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        for cc, kr, spin in ((c0, 1.0, 1.8), (c0 + 15.0, 0.68, -2.6)):
            rv1, ru1 = rv0 * kr, ru0 * (0.85 + 0.15 * kr)
            outer = self._ring(along, ps, cc, ru1, rv1, 1.3)
            inner = self._ring(along, ps, cc, ru1 * 0.7, rv1 * 0.72, 1.0)
            cv.tint(Q.dilate(outer, 1) & ~outer, 0.8, 0.2)
            cv.over(PINK['lite'], np.where(inner, 0.85, 0.0))
            cv.over(PINK['pale'], np.where(outer, 1.0, 0.0))
            cv.over(PINK['white'], np.where(outer & (np.abs(ps) <= hw), 1.0, 0.0))
            nm = 10 if kr == 1.0 else 6
            for j in range(nm):
                th = j * math.tau / nm + t * spin
                u, v = ru1 * math.cos(th), (rv1 + 2.0) * math.sin(th)
                px_, py_ = x + dx * (cc + u) + nx * v, y + dy * (cc + u) + ny * v
                front = math.cos(th) > 0
                m = Q.ellipse(px_, py_, 0.9, 0.9)
                cv.over(PINK['white'] if front else PINK['lite'], np.where(m, 1.0 if front else 0.6, 0.0))
        for sgn in (-1, 1):
            cyc = (t * 2.2 + (0.5 if sgn > 0 else 0.0)) % 1.0
            r = int(round(math.sin(cyc * math.pi) * 2.5))
            if r > 0:
                Q.sparkle(cv, x + dx * c0 + nx * sgn * (rv0 + 1), y + dy * c0 + ny * sgn * (rv0 + 1), r)

    def _ring(self, along, ps, c, ru, rv, th):
        u = along - c
        e_out = (u / ru) ** 2 + (ps / rv) ** 2 <= 1
        e_in = (u / max(ru - th, 0.5)) ** 2 + (ps / max(rv - th, 0.5)) ** 2 <= 1
        return e_out & ~e_in

    # ---------------------------------------------------------------- C: kristal dişli kenar + taç
    def beam_C_(self, cv, x, y, a, t, bk):
        w = self._w(t, bk)
        grow = grow_of(t)
        along, ps, d, half, k, ok = geom(x, y, a, w, grow)
        tick = is_tick(t)
        side = np.where(ps >= 0, 0.0, 0.5)
        fr = ((along - t * 90.0) / TOOTH_P + side) % 1.0
        tooth = 5.0 * np.clip(1.0 - fr / 0.55, 0, 1) * np.clip((along - 6.0) / 14.0, 0, 1) * bk
        half_c = half + tooth
        cv.tint(ok & (d <= half_c + 1 + 2 * k), 0.9, 0.15)
        cv.over(PINK['rose'], np.where(ok & (d <= half_c + 1) & (d > half_c) & (along > 6), 1.0, 0.0))
        cv.over(PINK['mid'], np.where(ok & (d <= half_c), 1.0, 0.0))
        facet = ok & (d <= half_c) & (d > half * 0.64) & ((((along + np.abs(ps) * 0.7 - t * 90.0) / TOOTH_P + side) % 1.0) < 0.1)
        cv.over(PINK['pale'], np.where(facet & (along > 6), 1.0, 0.0))
        cv.over(PINK['lite'], np.where(ok & (d <= half * 0.64), 1.0, 0.0))
        cv.over(PINK['white'], np.where(ok & (d <= half * 0.28 + 0.6), 1.0, 0.0))
        for j, rel in enumerate((-74.0, -42.0, 42.0, 74.0)):
            ang = a + math.radians(rel)
            L = (10.0 + 2.0 * math.sin(t * 6.0 + j * 1.7) + (3.0 if tick else 0.0)) * bk
            if L >= 3:
                bx = x + math.cos(a) * 3.0 + math.cos(ang) * 2.0
                by = y + math.sin(a) * 3.0 + math.sin(ang) * 2.0
                draw_shard(cv, bx, by, ang, L, 2.2)
        for n in range(60):
            t0 = F.T_FIRE + 0.15 + n * 0.09
            age = t - t0
            life = 0.6
            if not (0 <= age < life) or t0 > F.T_END:
                continue
            rng = random.Random(n * 31 + 7)
            a0 = F.angle(t0)
            s0 = rng.uniform(30, 230)
            if s0 > grow_of(t0):
                continue
            sg = rng.choice((-1, 1))
            dx, dy = math.cos(a0), math.sin(a0)
            nx, ny = -dy * sg, dx * sg
            sx = x + dx * s0 + nx * (W * 0.5 + 2)
            sy = y + dy * s0 + ny * (W * 0.5 + 2)
            vx, vy = dx * 55 + nx * 45, dy * 55 + ny * 45
            px_, py_ = sx + vx * age, sy + vy * age
            ang = math.atan2(vy, vx) + age * 9.0
            draw_shard(cv, px_ - math.cos(ang) * 2.5, py_ - math.sin(ang) * 2.5, ang, 5.0, 1.3, fade3(age, life) * bk)

    # ---------------------------------------------------------------- D: nabız şişkinlikleri + ışık yıldızı + kıvılcım
    def beam_D_(self, cv, x, y, a, t, bk):
        w = self._w(t, bk)
        grow = grow_of(t)
        along, ps, d, half, k, ok = geom(x, y, a, w, grow)
        bulge = np.clip(np.sin(along * 0.085 - t * 15.0), 0, 1) ** 1.5 * k
        half_d = half * (1 + 0.3 * bulge)
        cv.tint(ok & (d <= half_d + 1 + 3 * k + 3 * bulge), 0.9, 0.15)
        cv.over(PINK['mid'], np.where(ok & (d <= half_d), 1.0, 0.0))
        cv.over(PINK['lite'], np.where(ok & (d <= half_d * 0.64), 1.0, 0.0))
        cv.over(PINK['white'], np.where(ok & (d <= half_d * 0.28 + 0.6 + 1.5 * bulge), 1.0, 0.0))
        for j, off in enumerate((-0.5, 0.5, -0.22, 0.22)):
            per = 34.0 + j * 7.0
            dash = (((along - t * 260.0 - j * 13.0) / per) % 1.0) < 0.2
            m = ok & (along > ROOT_L) & (np.abs(ps - off * half_d) <= 0.5) & dash
            cv.over(PINK['white'] if abs(off) < 0.3 else PINK['pale'], np.where(m, 1.0, 0.0))
        for n in range(80):
            t0 = F.T_FIRE + 0.15 + n * 0.06
            age = t - t0
            life = 0.42
            if not (0 <= age < life) or t0 > F.T_END:
                continue
            rng = random.Random(n * 17 + 5)
            a0 = F.angle(t0)
            s0 = rng.uniform(24, 260)
            if s0 > grow_of(t0):
                continue
            sg = rng.choice((-1, 1))
            dx, dy = math.cos(a0), math.sin(a0)
            nx, ny = -dy * sg, dx * sg
            sx, sy = x + dx * s0 + nx * (W * 0.5 + 1), y + dy * s0 + ny * (W * 0.5 + 1)
            sp = rng.uniform(0.7, 1.0)
            vx, vy = (dx * 110 + nx * 70) * sp, (dy * 110 + ny * 70) * sp
            hx, hy = sx + vx * age, sy + vy * age
            L = 0.035
            al = fade3(age, life) * bk
            cv.over(PINK['pale'], np.where(seg_mask(hx - vx * L * 2, hy - vy * L * 2, hx - vx * L, hy - vy * L), al * 0.7, 0.0))
            cv.over(PINK['white'], np.where(seg_mask(hx - vx * L, hy - vy * L, hx, hy), al, 0.0))
        self._flare(cv, x, y, t, bk)

    def _flare(self, cv, x, y, t, bk):
        tick = is_tick(t)
        fl = 1.0 + (0.3 if tick else 0.0) + 0.1 * math.sin(t * 21.0)
        Lh, Lv = 22.0 * fl * bk, 12.0 * fl * bk
        xi, yi = Q.XC - x, Q.YC - y
        for L, along_ax, cross_ax in ((Lh, xi, yi), (Lv, yi, xi)):
            ad = np.abs(along_ax)
            line = (np.abs(cross_ax) <= 0.5) & (ad <= L)
            al = np.where(ad < L * 0.4, 1.0, np.where(ad < L * 0.7, 0.66, 0.33))
            cv.over(PINK['white'], np.where(line, al, 0.0))
            thick = (np.abs(cross_ax) <= 1.5) & (np.abs(cross_ax) > 0.5) & (ad <= L * 0.25)
            cv.over(PINK['lite'], np.where(thick, 0.8, 0.0))
        dg = 4.0 * fl * bk
        diag = (np.abs(np.abs(xi) - np.abs(yi)) <= 0.5) & (np.abs(xi) <= dg) & (np.abs(xi) > 1)
        cv.over(PINK['pale'], np.where(diag, 0.66, 0.0))


STYLES = [('now', 'Şu an (oyunda)'), ('K', 'Yalnız kök düzeltmesi'), ('A', 'A Sarmal Şerit'),
          ('B', 'B Büyü Çemberi'), ('C', 'C Kristal Taç'), ('D', 'D Güç Seli')]


def main():
    os.makedirs(OUT, exist_ok=True)
    scenes = [(V3(s), name) for s, name in STYLES]
    SC, GAP, COLS = 2, 6, 3
    pw, ph = TW * SC, TH * SC
    rows = (len(scenes) + COLS - 1) // COLS
    frames = []
    n = int(F.LOOP / F.DT)
    for fi in range(n):
        t = fi * F.DT
        sheet = Image.new('RGB', (COLS * pw + (COLS - 1) * GAP, rows * ph + (rows - 1) * GAP), (24, 20, 26))
        for i, (sc, name) in enumerate(scenes):
            im = sc.render(t).convert('RGB').resize((pw, ph), Image.NEAREST)
            Q.label(im, name, 8, 4, 32)
            sheet.paste(im, ((i % COLS) * (pw + GAP), (i // COLS) * (ph + GAP)))
        Q.label(sheet, 'tuş: ' + F.key_at(t), COLS * pw + (COLS - 1) * GAP - 150, 4, 32)
        frames.append(sheet)
    frames[0].save(os.path.join(OUT, 'r_isin_v3.webp'), save_all=True, append_images=frames[1:],
                   duration=int(F.DT * 1000), loop=0, lossless=True, method=4)
    moments = [(1.07, 'sağa'), (3.62, 'aşağı-sağa')]
    gx, gy = int(F.GROUND[0]), int(F.GROUND[1])
    box = (gx - 30, gy - 60, gx + 50, gy - 4)
    ZS = 3
    cw, ch = (box[2] - box[0]) * ZS, (box[3] - box[1]) * ZS
    summ = Image.new('RGB', (len(scenes) * (cw + GAP) - GAP, len(moments) * (ch + GAP) - GAP + 30), (24, 20, 26))
    for r, (tm, mname) in enumerate(moments):
        for i, (sc, name) in enumerate(scenes):
            z = sc.render(tm).convert('RGB').crop(box).resize((cw, ch), Image.NEAREST)
            summ.paste(z, (i * (cw + GAP), 30 + r * (ch + GAP)))
            if r == 0:
                Q.label(summ, name, i * (cw + GAP) + 4, 2, 32)
    summ.save(os.path.join(OUT, 'r_isin_v3_ozet.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
