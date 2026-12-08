"""Yeni karakter R v2 - kullanıcı A (Kristal Işın) seçti + değişiklikler (2026-12-05, madde 975):
- R boyunca karakter HAREKET ETMEZ; yön tuşları yalnız ışını yavaşça döndürür.
- FORM DEĞİŞİMİ: giysi, cilt, saç her şey parıltılı pembe tonlarında ("parıltılı bir üst varlık gibi"), gözler BEYAZ parlar,
  kollar AÇIK (shrug karesi 253: önden, kollar iki yana).
Form = sprite parlaklığı pembe rampaya (6 düz basamak, dither yok) + çapraz akan parıltı bandı + gövdede yanıp sönen yıldızlar +
silüet halesi (1 px açık pembe + 1 px cam rampası). Dönüşüm yükselirken yukarıdan aşağı süpürülür, inerken geri.
Sahne (5 sn): yerde idle -> yüksel + dönüş -> göğüste yük -> ışın sağa -> "aşağı" tuşu: ışın 25 derece/sn döner -> "yukarı" tuşu:
geri döner -> söner -> iner + eski hâl. Sağ üstte basılı tuş yazar.
Çıktı: out/r_form_v2.webp + out/r_form_ozet_v2.png
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'yeni_karakter_q'))
sys.path.insert(0, os.path.join(HERE, '..'))  ## gunduz_gece.py
import q_duvar_proto as Q  # noqa: E402

TW, TH = 300, 170
Q.TW, Q.TH = TW, TH
Q.YY, Q.XX = np.mgrid[0:TH, 0:TW].astype(np.float32)
Q.XC, Q.YC = Q.XX + 0.5, Q.YY + 0.5
XC, YC = Q.XC, Q.YC
PINK = Q.PINK
OUT = os.path.join(HERE, 'out')

DT, LOOP = 0.05, 6.0
T_UP0, T_UP1 = 0.25, 0.60
T_CHG, T_FIRE, T_GROW = 0.55, 0.80, 0.12
T_END, T_FADE = 5.20, 0.30
T_DN0, T_DN1 = 5.50, 5.80
R_HOVER = 14.0
CHEST = 13.0
W = 14.0
TURN_RATE = math.radians(25)
TICKS = [T_FIRE + 0.1 + k * 0.5 for k in range(20) if T_FIRE + 0.1 + k * 0.5 < T_END]
KEYS = [(0.0, 1.2, 'sağ', None), (1.2, 4.1, 'aşağı', math.radians(90)), (4.1, 99, '-', None)]
GROUND = (80.0, 118.0)      ## ekranda sabit (karakter yürümez, kamera sabit)
BG_OFF = (110, 300)

## shrug kareleri, her yönün 2. karesi = kollar en açık. Kullanıcı: "baktığı yöne doğru dönmeli, sabit durmamalı öne
## doğru" -> form karesi ışının yönüne (en yakın ana yön) döner.
FORM_FRAMES = {Q.DOWN: 253, Q.UP: 257, Q.LEFT: 261, Q.RIGHT: 265}
CHEST_DX = {Q.DOWN: 0, Q.UP: 0, Q.LEFT: -3, Q.RIGHT: 3}
RAMP = np.array([(118, 28, 88), (196, 66, 142), (238, 116, 188), (251, 164, 214), (255, 210, 236), (255, 242, 250)], np.float32)
LUM_CUTS = [0.20, 0.34, 0.50, 0.92, 0.97]  ## cilt (0,84-0,89) açık pembeye düşer -> BEYAZ gözler yüzde seçilir
TW_PHASE = [0.0, 0.45, 0.25, 0.7, 0.15, 0.55]


def clamp01(x):
    return min(1.0, max(0.0, x))


def hover(t):
    if t < T_UP0 or t > T_DN1:
        return 0.0
    if t < T_UP1:
        return R_HOVER * Q.ease_out((t - T_UP0) / (T_UP1 - T_UP0))
    if t > T_DN0:
        return R_HOVER * (1 - Q.ease_out((t - T_DN0) / (T_DN1 - T_DN0)))
    ## kullanıcı: "çok hareketsiz, uçma hissiyatı olmalı" -> yavaş süzülme salınımı (+-2 px, 1,1 sn), tam piksel
    return R_HOVER + round(2.0 * math.sin(math.tau * (t - T_UP1) / 1.1))


def jitter(t):
    """Hafif titreme (kullanıcı: "hafif titremeli"): ışın açıkken 0,08 sn'de bir 1 px yatay sarsıntı (yarı olasılık),
    hasar tikinde kesin 1 px. Işın kökü gövdeyle birlikte titrer."""
    if not (T_FIRE <= t < T_END):
        return 0
    if any(0 <= t - tk < 0.08 for tk in TICKS):
        return 1 if int(t / 0.04) % 2 else -1
    return random.Random(int(t / 0.08) * 7919).choice((-1, 0, 0, 1))


def hair_mask(a):
    """Saç pikselleri (kahverengi/turuncu: r > g > b, b küçük). Cilt (b büyük), elbise/kontur (g < b), göz (g > r) dışarıda."""
    r, g, b = a[:, :, 0].astype(int), a[:, :, 1].astype(int), a[:, :, 2].astype(int)
    return (a[:, :, 3] > 0) & (r > g) & (g > b) & (b < 60)


def flare_hair(fr, t, dirn, y0=12):
    """Saç havada uçuşur/dalgalanır (kullanıcı: "saçları havada uçmuyor dalgalanmıyor"): kafa tepesinin (y0) altındaki saç
    satırları dışa (önden/arkadan: iki yana; yandan: geriye) açılır + hafif yükselir; açılma satıra göre dalgalanır (bayrak
    gibi, uçlar en çok). Kaydırılmış saç katmanı ORİJİNALİN ARKASINA çizilir -> içte delik açılmaz, yalnız silüet dışına
    taşan dalgalı saç görünür."""
    a = np.array(fr)
    hm = hair_mask(a) & (_YY48 > y0)
    ys, xs = np.nonzero(hm)
    if len(ys) == 0:
        return fr
    ymax = max(int(ys.max()), y0 + 1)
    k = (ys - y0) / (ymax - y0)
    if dirn in (Q.DOWN, Q.UP):
        side = np.where(xs >= 24, 1, -1)
    else:
        side = np.full_like(xs, -1 if dirn == Q.RIGHT else 1)
    wav = np.sin(t * 7.0 + ys * 0.9 + (side > 0) * 1.3)
    dx = side * np.round(k * (3.0 + 2.0 * wav)).astype(int)  ## uçlarda 1..5 px (ilk deneme 0..3 px: fark edilmiyordu)
    dy = -np.round(k * (2.0 + 1.0 * np.sin(t * 5.0 + ys * 0.5))).astype(int)
    lay = np.zeros_like(a)
    for f in (0.34, 0.67, 1.0):  ## ara konum da: kaymış satırla orijinal arasında boşluk kalmasın
        nx = np.clip(xs + np.round(dx * f).astype(int), 0, 47)
        ny = np.clip(ys + np.round(dy * f).astype(int), 0, 47)
        lay[ny, nx] = a[ys, xs]
    out = Image.fromarray(lay, 'RGBA')
    out.alpha_composite(fr)
    return out


def beam_k(t):
    if t < T_FIRE or t > T_END + T_FADE:
        return 0.0
    return 1 - (t - T_END) / T_FADE if t > T_END else 1.0


## nişan: yön tuşu basılıyken hedefe doğru sabit hızla (sayısal)
_ts = np.arange(0, LOOP + 0.01, 0.005)
_ang = []
_a = 0.0
for _t in _ts:
    _ang.append(_a)
    for k0, k1, _, tgt in KEYS:
        if k0 <= _t < k1 and tgt is not None and T_FIRE <= _t < T_END:
            d = tgt - _a
            _a += max(-TURN_RATE * 0.005, min(TURN_RATE * 0.005, d))


def angle(t):
    return _ang[min(len(_ang) - 1, max(0, int(round(t / 0.005))))]


def facing(a):
    c, s = math.cos(a), math.sin(a)
    if abs(c) >= abs(s):
        return Q.RIGHT if c > 0 else Q.LEFT
    return Q.DOWN if s > 0 else Q.UP


def key_at(t):
    for k0, k1, name, _ in KEYS:
        if k0 <= t < k1:
            return name
    return '-'


def ray(ox, oy, a):
    dx, dy = math.cos(a), math.sin(a)
    rx, ry = XC - ox, YC - oy
    return rx * dx + ry * dy, np.abs(-rx * dy + ry * dx)


# ------------------------------------------------------------------ form
_YY48, _XX48 = np.mgrid[0:48, 0:48]


def form_sprite(fr, t, sweep=99.0, up=True):
    """Pembe üst varlık formu. sweep: dönüşümün ulaştığı satır (yukarıdan aşağı; up=False ise aşağıdan yukarı geri)."""
    a = np.array(fr).astype(np.float32)
    op = a[:, :, 3] > 0
    lum = (0.30 * a[:, :, 0] + 0.59 * a[:, :, 1] + 0.11 * a[:, :, 2]) / 255.0
    idx = np.digitize(lum, LUM_CUTS)
    idx = np.where(hair_mask(a), np.minimum(idx + 1, 4), idx)  ## saç gövdeden bir ton açık: dalgalanan saç pembe elbiseden ayrılsın
    ph = (t * 55.0) % 110.0 - 30.0  ## çapraz parıltı bandı (2 sn'de bir geçer)
    band = ((_XX48 + _YY48 - ph) >= 0) & ((_XX48 + _YY48 - ph) < 3)
    idx = np.where(band, np.minimum(idx + 1, len(RAMP) - 1), idx)
    eyes = op & (a[:, :, 1] > a[:, :, 0] + 10) & (a[:, :, 1] > a[:, :, 2])  ## yeşil göz pikselleri (arkadan yok)
    sel = op & ((_YY48 < sweep) if up else (_YY48 >= sweep))
    out = a.copy()
    out[:, :, :3][sel] = RAMP[idx][sel]
    p = np.pad(eyes, 1)
    glow = (p[1:-1, 2:] | p[1:-1, :-2]) & op & ~eyes  ## gözün iki yanına 1 px soluk ışıma
    out[:, :, :3][glow & sel] = RAMP[4]
    out[:, :, :3][eyes & sel] = 255
    ## dönüşüm cephesi: süpürme satırında beyaz çizgi
    if 0 <= sweep < 48:
        front = op & (np.abs(_YY48 - sweep) < 1)
        out[:, :, :3][front] = 255
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


class Scene:
    def __init__(self):
        rng = random.Random(11)
        ox, oy = GROUND[0], GROUND[1] - R_HOVER - CHEST
        self.crs = []
        tries = 0
        while len(self.crs) < 16 and tries < 4000:
            tries += 1
            th = math.radians(rng.uniform(-8, 55))
            s = rng.uniform(45, 240)
            j = rng.uniform(-20, 20)
            bx, by = ox + s * math.cos(th) - j * math.sin(th), oy + s * math.sin(th) + j * math.cos(th)
            c = (bx, by + 8)  ## gövde ortası -> ayak
            if not (8 < c[0] < TW - 8 and 26 < c[1] < TH - 2):
                continue
            if math.hypot(c[0] - GROUND[0], c[1] - GROUND[1]) < 40:
                continue
            if all(math.hypot(c[0] - d[0], c[1] - d[1]) > 17 for d in self.crs):
                self.crs.append(c)
        self.hits = []
        for tk in TICKS:
            a = angle(tk)
            dx, dy = math.cos(a), math.sin(a)
            for ci in range(len(self.crs)):
                cx, cy = self.cr_pos(ci, tk)
                rx, ry = cx - ox, (cy - 8) - oy
                along = rx * dx + ry * dy
                if along > 0 and abs(-rx * dy + ry * dx) < W * 0.5 + 6:
                    self.hits.append((tk, ci))

    def cr_pos(self, ci, t):
        c = self.crs[ci]
        dx, dy = GROUND[0] - c[0], GROUND[1] - c[1]
        L = math.hypot(dx, dy) or 1.0
        k = min(t * 6.0, max(0.0, L - 34.0))
        return (c[0] + dx / L * k, c[1] + dy / L * k)

    def sprite_at(self, t):
        """(resim, form mu)."""
        if t < T_UP0 or t >= T_DN1:
            return Q.anim_frame('idle', Q.DOWN, int(t / 0.25)), False
        fc = facing(angle(t))
        fr = flare_hair(Q.frame(FORM_FRAMES[fc]), t, fc)
        if t < T_UP1:   ## yükselirken yukarıdan aşağı dönüşüm
            return form_sprite(fr, t, sweep=7 + 34 * (t - T_UP0) / (T_UP1 - T_UP0)), True
        if t >= T_DN0:  ## inerken aşağıdan yukarı geri
            k = (t - T_DN0) / (T_DN1 - T_DN0)
            return form_sprite(fr, t, sweep=41 - 34 * k, up=True), True
        return form_sprite(fr, t), True

    def render(self, t, fx=True):
        """fx=False: yalnız zemin + yaratıklar + (form dışındaysa) normal karakter - gündüz parıltısı katmanını ayırmak için
        (gunduz_gece.py: fark = yetenek efekti, form hâlindeki karakter dahil)."""
        img = Q.BG.crop((BG_OFF[0], BG_OFF[1], BG_OFF[0] + TW, BG_OFF[1] + TH)).copy()
        cv = Q.Canvas(img)
        px, py = GROUND
        hh = hover(t)
        bk = beam_k(t)
        a = angle(t)
        fc = facing(a)
        jx = jitter(t)
        cx0, cy0 = px + jx + CHEST_DX[fc], py - hh - CHEST
        for t0, big in ((T_UP0, 1.0), (T_DN1 - 0.08, 0.7)):
            k = (t - t0) / 0.32
            if 0 <= k < 1 and fx:
                rx = (4 + 16 * Q.ease_out(k)) * big
                ring = Q.ellipse(px, py, rx, rx * 0.38) & ~Q.ellipse(px, py, rx - 1.6, rx * 0.38 - 1.2)
                cv.over(PINK['white'], np.where(ring, 0.95 if k < 0.45 else (0.6 if k < 0.75 else 0.3), 0.0))
        if hh > 0 and fx:
            cv.tint(Q.ellipse(px, py, 12, 4.2), 0.35 * hh / R_HOVER, 0.25)
        Q.ground_shadow(cv, px, py, 9 * (1 - 0.3 * hh / R_HOVER), 3.0 * (1 - 0.3 * hh / R_HOVER), 0.35 - 0.12 * hh / R_HOVER)
        draws = []
        for ci in range(len(self.crs)):
            c = self.cr_pos(ci, t)
            fl = any(0 <= t - th < 0.08 for th, cj in self.hits if cj == ci)
            sq = 0.4 if any(0 <= t - th < 0.14 for th, cj in self.hits if cj == ci) else 0.0
            draws.append((c[1], 'c', (c[0], c[1], fl, sq)))
        draws.append((py, 'p', None))
        beam_behind = fc == Q.UP  ## yukarı bakarken ışın kameradan uzağa: gövdenin arkasında
        for _, kind, d in sorted(draws, key=lambda z: z[0]):
            if kind == 'c':
                x, y, fl, sq = d
                Q.ground_shadow(cv, x, y, 8, 2.5, 0.3)
                cv.sprite(Q.creature_img(fl, sq), x - 11, y - 16)
            else:
                if bk > 0 and beam_behind and fx:
                    self.beam_A(cv, cx0, cy0, a, t, bk)
                fr, form = self.sprite_at(t)
                if form and not fx:
                    continue
                sx, sy = px + jx - 24, py - hh - Q.FEET
                if form and T_UP1 <= t < T_DN0:  ## ayaklardan süzülüp düşen pembe zerreler (havada durma hissi)
                    for i, ox_ in enumerate((-4, 3, -1, 5, -6)):
                        ph = (t * 1.3 + i / 5.0) % 1.0
                        mx, my = px + ox_, py - hh - 1 + ph * 13
                        m = (Q.XX == int(round(mx))) & (Q.YY == int(round(my)))
                        cv.over(PINK['pale'] if ph < 0.5 else PINK['lite'], np.where(m, 0.95 if ph < 0.6 else 0.5, 0.0))
                if form:
                    self.aura(cv, fr, sx, sy)
                cv.sprite(fr, sx, sy)
                if form and T_UP1 <= t < T_DN0:
                    for (tx, ty), ph in zip(self.twinkle_pts(fr), TW_PHASE):
                        cyc = ((t * 1.6 + ph) % 1.0)
                        r = int(round(math.sin(cyc * math.pi) * 2.2)) if cyc < 0.5 else 0
                        if r > 0:
                            Q.sparkle(cv, sx + tx, sy + ty, r)
                if T_UP0 <= t < T_UP0 + 0.06:  ## dönüşüm başı beyaz parlama
                    self.aura(cv, fr, sx, sy, white=True)
        if not fx:
            return img
        if T_CHG <= t < T_FIRE:
            k = (t - T_CHG) / (T_FIRE - T_CHG)
            for i in range(6):
                ang = i * math.tau / 6 + 0.5
                r = 14 * (1 - k)
                Q.sparkle(cv, cx0 + math.cos(ang) * r, cy0 + math.sin(ang) * r * 0.8, 1)
            cv.over(PINK['white'], np.where(Q.ellipse(cx0, cy0, 0.8 + 2.4 * k, 0.8 + 2.4 * k), 1.0, 0.0))
        if bk > 0:
            if not beam_behind:
                self.beam_A(cv, cx0, cy0, a, t, bk)
            self.orb(cv, cx0, cy0, t, bk)
        for th, ci in self.hits:
            age = t - th
            if 0 <= age < 0.22:
                c = self.cr_pos(ci, th)
                r = int(round(math.sin(age / 0.22 * math.pi) * 3))
                if r > 0:
                    Q.sparkle(cv, c[0] + (ci % 3 - 1) * 2, c[1] - 9, r)
        return img

    def lights(self, t):
        """Gece ışıkları (oyundaki night_glow kataloğu biçiminde, gunduz_gece.fx_light ölçekler): form gövdesi + ışın boyunca
        çizgi ışık (Gökkuşağı ışını gibi r 58 / e 1,1 / tavan 0,55)."""
        import gunduz_gece as GG
        px, py = GROUND
        hh = hover(t)
        out = [GG.player_light(px, py)]
        if T_UP0 <= t < T_DN1:
            k = 1.0 if T_UP1 <= t < T_DN0 else 0.6
            out.append(GG.fx_light('p', (px, py - hh - 20), (1.0, 0.62, 0.88), 46.0, 0.6 * k))
        bk = beam_k(t)
        if bk > 0:
            a = angle(t)
            fc = facing(a)
            x0, y0 = px + jitter(t) + CHEST_DX[fc], py - hh - CHEST
            grow = clamp01((t - T_FIRE) / T_GROW) * 420
            x1, y1 = x0 + math.cos(a) * grow, y0 + math.sin(a) * grow
            fl = 1.0 + 0.2 * math.sin(t * 23.0) * math.sin(t * 7.0)
            out.append(GG.fx_light('s', (x0, y0, x1, y1), (1.0, 0.55, 0.85), 58.0, 1.1 * bk * fl, cap=0.55))
        return out

    def twinkle_pts(self, fr):
        """Silüet kenarından 6 nokta (yüz bölgesi hariç: gözler okunur kalsın) - kol uçları, saç tepesi, etek."""
        al = np.array(fr)[:, :, 3] > 0
        p = np.pad(al, 1)
        edge = al & ~(p[1:-1, 2:] & p[1:-1, :-2] & p[2:, 1:-1] & p[:-2, 1:-1])
        ys, xs = np.nonzero(edge)
        keep = ~((ys >= 10) & (ys <= 21) & (xs >= 17) & (xs <= 30))
        ys, xs = ys[keep], xs[keep]
        pts = [(int(xs.argmin())), int(xs.argmax()), int(ys.argmin()), int(ys.argmax())]
        out = [(int(xs[i]), int(ys[i])) for i in pts]
        rng = random.Random(len(xs))
        while len(out) < 6:
            i = rng.randrange(len(xs))
            out.append((int(xs[i]), int(ys[i])))
        return out

    def aura(self, cv, fr, x, y, white=False):
        al = np.array(fr)[:, :, 3] > 0
        m = np.zeros((TH, TW), bool)
        x, y = int(round(x)), int(round(y))
        ys, xs = np.nonzero(al)
        ys, xs = ys + y, xs + x
        ok = (xs >= 0) & (xs < TW) & (ys >= 0) & (ys < TH)
        m[ys[ok], xs[ok]] = True
        if white:
            cv.over(PINK['white'], np.where(Q.dilate(m, 1), 1.0, 0.0))
            return
        r1 = Q.dilate(m, 1) & ~m
        r2 = Q.dilate(m, 2) & ~m & ~r1
        cv.tint(r2, 0.45, 0.25)  ## ince hale: kollar kalın bloğa dönmesin
        cv.over(PINK['lite'], np.where(r1, 0.85, 0.0))

    def orb(self, cv, x, y, t, bk):
        tick = any(0 <= t - tk < 0.1 for tk in TICKS)
        r = (3.5 if tick else 2.8) * bk  ## küçük: formun yüzünü/gövdesini örtmesin
        if r < 1:
            return
        cv.over(PINK['lite'], np.where(Q.ellipse(x, y, r, r), 1.0, 0.0))
        cv.over(PINK['white'], np.where(Q.ellipse(x, y, r * 0.55, r * 0.55), 1.0, 0.0))
        Q.sparkle(cv, x, y, int(round(r + 2)), a=0.9)

    def beam_A(self, cv, x, y, a, t, bk):
        """Kristal Işın (kullanıcı seçimi): cam rampası hale + düz bantlar; tikte +4 px nabız, kenarda akan cam pırıltıları."""
        tick = any(0 <= t - tk < 0.1 for tk in TICKS)
        w = (W + (4 if tick else 0)) * bk
        along, perp = ray(x, y, a)
        grow = clamp01((t - T_FIRE) / T_GROW) * 420
        ok = (along > 0) & (along < grow)
        cv.tint(ok & (perp <= w * 0.5 + 4), 0.9, 0.15)
        cv.over(PINK['mid'], np.where(ok & (perp <= w * 0.5), 1.0, 0.0))
        cv.over(PINK['lite'], np.where(ok & (perp <= w * 0.32), 1.0, 0.0))
        cv.over(PINK['white'], np.where(ok & (perp <= w * 0.14 + 0.6), 1.0, 0.0))
        dx, dy = math.cos(a), math.sin(a)
        nx, ny = -dy, dx
        rng = random.Random(3)
        for i in range(14):
            s = (rng.uniform(0, 400) + t * 180) % 400
            side = rng.choice((-1, 1))
            off = side * (w * 0.5 + rng.choice((0.0, 1.5)))
            if s > grow:
                continue
            px0, py0 = x + dx * s + nx * off, y + dy * s + ny * off
            m = np.zeros((TH, TW), bool)
            for (xx, yy) in Q.bresenham(px0, py0, px0 + dx * 4, py0 + dy * 4):
                if 0 <= xx < TW and 0 <= yy < TH:
                    m[yy, xx] = True
            cv.over(PINK['white'], np.where(m, 0.9, 0.0))
        for i in range(6):
            s = (rng.uniform(0, 400) + t * 120) % 400
            cyc = ((t * 3 + i * 0.37) % 1.0)
            r = int(round(math.sin(cyc * math.pi) * 2))
            side = rng.choice((-1, 1))
            if r > 0 and s < grow:
                Q.sparkle(cv, x + dx * s + nx * side * (w * 0.5 + 2), y + dy * s + ny * side * (w * 0.5 + 2), r)


def main():
    os.makedirs(OUT, exist_ok=True)
    sc = Scene()
    SC = 3
    frames = []
    n = int(LOOP / DT)
    for fi in range(n):
        t = fi * DT
        im = sc.render(t).convert('RGB').resize((TW * SC, TH * SC), Image.NEAREST)
        Q.label(im, 'tuş: ' + key_at(t), TW * SC - 170, 6, 32)
        frames.append(im)
    frames[0].save(os.path.join(OUT, 'r_form_v2.webp'), save_all=True, append_images=frames[1:],
                   duration=int(DT * 1000), loop=0, lossless=True)
    ## özet: form yakın çekim (6x) + iki an
    moments = [1.32, 3.70]
    parts = [sc.render(tm).convert('RGB').resize((TW * 2, TH * 2), Image.NEAREST) for tm in moments]
    zoom = sc.render(2.0).convert('RGB').crop((int(GROUND[0]) - 30, int(GROUND[1]) - 70, int(GROUND[0]) + 30, int(GROUND[1]) - 10))
    zoom = zoom.resize((zoom.width * 6, zoom.height * 6), Image.NEAREST)
    summ = Image.new('RGB', (TW * 2 * 2 + 6 + zoom.width + 6, TH * 2), (24, 20, 26))
    summ.paste(zoom, (0, (TH * 2 - zoom.height) // 2))
    for k, p in enumerate(parts):
        summ.paste(p, (zoom.width + 6 + k * (TW * 2 + 6), 0))
    Q.label(summ, 'form (yakın)', 6, 4, 32)
    Q.label(summ, 'ışın sağa', zoom.width + 12, 4, 32)
    Q.label(summ, '"aşağı" ile dönüp aşağı bakıyor', zoom.width + 12 + TW * 2 + 6, 4, 32)
    summ.save(os.path.join(OUT, 'r_form_ozet_v2.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
