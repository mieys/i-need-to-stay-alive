"""Yeni karakter E "süper kahraman uçuşu" - görünüş prototipi (2026-12-05, Q'da A Pembe Cam seçildikten sonra).

Kullanıcı: "Karakter 6 saniye boyunca süper kahraman uçuşu pozisyonuna geçer ve ayaklarından sihirli atışlar sayesinde uçuş
pozisyonunda yüzü ileri doğru bakarak durur. Bu esnada %30 hareket hızı kazanır ve yakınlarındaki tüm düşmanlara pembe sihir
parçaları göndererek her saldırı başına %30 saldırı gücü kadar hasar verir (saldırı hızına bağlı olarak daha çok atış)".
Poz: ucus_pozu.py (sayfada uçuş karesi yok; yanda gövde yatırılır, baş dik, kol öne; yukarı/aşağıda kol kalkık ön/arka kare).

Sütunlar (itki + parça):
  A Cam Alev   : ayaklardan beyaz çekirdekli pembe alev konisi + geriye savrulan kısa kıvılcım çizgileri; parça = cam kıymığı
                 (Q'nun camıyla aynı dil), kısa iz, isabette küçük yıldız + 3 cam kırıntısı
  B Işık Şeridi: kısa alev + ayaklardan uzanan, uca doğru incelip sönen dalgalı ışık şeritleri; parça = dönen 4 kollu yıldız
  C Halka İtki : kısa alev + geriye kayıp büyüyerek sönen itki halkaları (roket botu); parça = pembe sihir yaprağı (döner)
Satırlar: sağa / aşağı / yukarı uçarken (kamera karakteri izler).
Senaryo (4,2 sn döngü): 0,3 sn bekle -> kalkış (yerde pembe halka, 0,2 sn'de 10 px yükselir) -> uçuş (hız x1,3, hafif salınım,
altında pembe ışık + küçülen gölge) -> 0,35 sn'de bir YAKINDAKİ HER yaratığa (72 px) birer parça -> 3,5'te iniş (küçük halka).
Kurallar: dither YOK, 1 px = karakterin sanat pikseli, cam rengi = zemin parlaklığı pembe rampaya (Q dersi, yeşilde grileşmesin).
Çıktı: out/e_karsilastirma.webp (x2) + out/e_ozet.png (x3).
Kullanım (proje kökünden): python -I tools/proto_20261205/yeni_karakter_e/e_ucus_proto.py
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
import q_duvar_proto as Q  # noqa: E402  (Canvas/tint/sparkle/yaratık/arka plan/etiket)
import ucus_pozu as U  # noqa: E402

TW, TH = Q.TW, Q.TH
XC, YC, XX, YY = Q.XC, Q.YC, Q.XX, Q.YY
PINK = Q.PINK
OUT = os.path.join(HERE, 'out')
DOWN, UP, RIGHT = U.DOWN, U.UP, U.RIGHT

DT, LOOP = 0.05, 4.2
T_UP0, T_UP1 = 0.30, 0.50
T_DN0, T_DN1 = 3.50, 3.75
HOVER = 10.0
SPEED = 118.0     ## karakter pikseli / sn (yürüme ~91 x 1,3)
RANGE = 72.0
VOLLEY = 0.35
SHARD_T = 0.24
VOLLEYS = [0.8 + k * VOLLEY for k in range(8)]


def flying(t):
    return T_UP0 <= t < T_DN1


def hover_h(t):
    if t < T_UP0 or t >= T_DN1:
        return 0.0
    if t < T_UP1:
        return HOVER * Q.ease_out((t - T_UP0) / (T_UP1 - T_UP0))
    if t >= T_DN0:
        return HOVER * (1.0 - Q.ease_out((t - T_DN0) / (T_DN1 - T_DN0)))
    return HOVER + math.sin((t - T_UP1) * math.tau * 2.2) * 1.0


def travel(t):
    """Başlangıçtan alınan yol (px): uçuşta SPEED, kalkış/inişte yarım hız."""
    s = 0.0
    if t > T_UP0:
        s += min(t, T_UP1) - T_UP0
        s *= 0.5
    if t > T_UP1:
        s += min(t, T_DN0) - T_UP1
    if t > T_DN0:
        s += (min(t, T_DN1) - T_DN0) * 0.5
    return s * SPEED


class Scene:
    def __init__(self, dirn, style):
        self.dirn, self.style = dirn, style
        if dirn == RIGHT:
            self.start = (180.0, 420.0)
            self.d = (1.0, 0.0)
            self.cam = (70.0, 80.0)
        elif dirn == DOWN:
            self.start = (630.0, 60.0)
            self.d = (0.0, 1.0)
            self.cam = (110.0, 80.0)  ## dikey dalışta itki yukarı uzanır, karede yer kalsın
        else:
            self.start = (630.0, 470.0)
            self.d = (0.0, -1.0)
            self.cam = (110.0, 110.0)
        self.pose, self.jets, jd = U.pose(dirn)
        self.jd = jd
        rng = random.Random(41 + dirn)
        self.crs = []
        for k in range(12):
            along = 70 + k * 34 + rng.uniform(-8, 8)
            sd = rng.choice((-1, 1))  ## üst taraf (eksi) uzak tutulur: havadaki gövdenin başıyla aynı hizaya gelmesin
            side = -rng.uniform(42, 62) if sd < 0 else rng.uniform(26, 58)
            n = (-self.d[1], self.d[0])
            self.crs.append([self.start[0] + self.d[0] * along + n[0] * side, self.start[1] + self.d[1] * along + n[1] * side])
        # olayları önceden hesapla: (atış anı, yaratık, başlangıç dünya noktası, yay işareti)
        self.shots = []
        sgn = 1
        for tv in VOLLEYS:
            if tv >= T_DN0:
                break
            p = self.pos(tv)
            fire = (p[0], p[1] - HOVER - 8.0)
            for ci in range(len(self.crs)):
                c = self.cr_pos(ci, tv)
                if math.hypot(c[0] - p[0], c[1] - p[1]) <= RANGE:
                    self.shots.append((tv, ci, fire, sgn))
                    sgn = -sgn
        self.fx = []   ## kıvılcım / halka / şerit geçmişi dünya uzayında (render sırasında yeniden üretilir)

    def pos(self, t):
        s = travel(t)
        return (self.start[0] + self.d[0] * s, self.start[1] + self.d[1] * s)

    def cr_pos(self, ci, t):
        c = self.crs[ci]
        p = self.pos(t)
        dx, dy = p[0] - c[0], p[1] - c[1]
        L = math.hypot(dx, dy) or 1.0
        k = min(t * 6.0, max(0.0, L - 20.0))
        return (c[0] + dx / L * k, c[1] + dy / L * k)

    # ------------------------------------------------------------------ dünya -> karo
    def origin(self, t):
        p = self.pos(t)
        return (p[0] - self.cam[0], p[1] - self.cam[1])

    def jet_world(self, t):
        """İtki noktaları (dünya) - karakter karesindeki ayak noktalarından."""
        p = self.pos(t)
        hh = hover_h(t)
        if t >= T_DN0 + 0.1:  ## inişte dik: ayak altı
            return [(p[0] - 2, p[1] - hh), (p[0] + 2, p[1] - hh)]
        ax, ay = self.sprite_anchor()
        return [(p[0] + jx - ax, p[1] - hh + jy - ay) for jx, jy in self.jets]

    def jet_dir(self, t):
        if t >= T_DN0 + 0.1:
            return (0.0, 1.0)
        return self.jd

    def sprite_anchor(self):
        """Pozun karesinde 'yer' noktası: gövde kutusunun ortasının 9 px altı (yanda satır 32; dikey dalışta gövde ortası)."""
        a = np.array(self.pose)[:, :, 3] > 0
        ys, xs = np.nonzero(a)
        lift = 13.0 if self.vertical() else 9.0  ## dikeyde gövde gölgenin üstünü örtüyor -> biraz daha yüksek (gölge çeneye yapışmasın)
        return (24.0, float(round((ys.min() + ys.max()) / 2)) + lift)

    def vertical(self):
        return self.dirn in (UP, DOWN)

    # ------------------------------------------------------------------ çizim
    def render(self, t):
        ox, oy = self.origin(t)
        img = Q.BG.crop((int(round(ox)), int(round(oy)), int(round(ox)) + TW, int(round(oy)) + TH)).copy()
        cv = Q.Canvas(img)
        ox, oy = int(round(ox)), int(round(oy))
        p = self.pos(t)
        px, py = p[0] - ox, p[1] - oy
        hh = hover_h(t)
        fly = flying(t)
        # kalkış / iniş halkası (yerde)
        for t0, big in ((T_UP0, 1.0), (T_DN1 - 0.08, 0.7)):
            k = (t - t0) / 0.32
            if 0 <= k < 1:
                rx = (4 + 14 * Q.ease_out(k)) * big
                gx, gy = self.pos(t0)
                gx, gy = gx - ox, gy - oy
                ring = Q.ellipse(gx, gy, rx, rx * 0.38) & ~Q.ellipse(gx, gy, rx - 1.6, rx * 0.38 - 1.2)
                a = 0.95 if k < 0.45 else (0.6 if k < 0.75 else 0.3)
                cv.over(PINK['white'], np.where(ring, a, 0.0))
                cv.tint(Q.ellipse(gx, gy, rx + 2, rx * 0.38 + 1.5) & ~ring, 0.35 * a, 0.3)
        # uçarken altında pembe ışık + gölge
        if fly:
            gl = min(1.0, hh / HOVER)
            if self.vertical():  ## dikey dalış: gövde kuzey-güney uzanır -> ışık + gölge dikey elips
                cv.tint(Q.ellipse(px, py, 6, 9), 0.30 * gl, 0.2)
                cv.tint(Q.ellipse(px, py, 3.5, 5.5), 0.45 * gl, 0.5)
            else:
                cv.tint(Q.ellipse(px, py, 12, 4.2), 0.30 * gl, 0.2)
                cv.tint(Q.ellipse(px, py, 7, 2.6), 0.45 * gl, 0.5)
        sh = 1 - 0.25 * hh / HOVER
        if fly and self.vertical():
            Q.ground_shadow(cv, px, py, 5.0 * sh, 7.0 * sh, 0.35 - 0.12 * hh / HOVER)
        else:
            srx = 12.0 if fly else 9.0
            Q.ground_shadow(cv, px, py, srx * sh, 3.0 * sh, 0.35 - 0.12 * hh / HOVER)
        # yaratıklar + karakter (y sırası)
        hit_at = {}
        for (tv, ci, fire, sg) in self.shots:
            hit_at.setdefault(ci, []).append(tv + SHARD_T)
        draws = []
        for ci in range(len(self.crs)):
            c = self.cr_pos(ci, t)
            fl = any(0 <= t - th < 0.08 for th in hit_at.get(ci, []))
            sq = 0.4 if any(0 <= t - th < 0.12 for th in hit_at.get(ci, [])) else 0.0
            draws.append((c[1] - oy, 'c', (c[0] - ox, c[1] - oy, fl, sq)))
        draws.append((py, 'p', None))
        for y, kind, data in sorted(draws, key=lambda z: z[0]):
            if kind == 'c':
                cx, cy, fl, sq = data
                if -20 < cx < TW + 20 and -10 < cy < TH + 24:
                    Q.ground_shadow(cv, cx, cy, 8, 2.5, 0.3)
                    cv.sprite(Q.creature_img(fl, sq), cx - 11, cy - 16)
            else:
                if fly and t < T_DN0 + 0.1:
                    self.draw_jets(cv, t, ox, oy)
                ax, ay = self.sprite_anchor()
                if fly and t < T_DN0 + 0.1:  ## inerken dik poza döner (yatay poz yere yakın "yatıyor" gibi duruyordu)
                    cv.sprite(self.pose, px - ax, py - hh - ay)
                elif fly:
                    fr = Q.anim_frame('idle', self.dirn, 0)
                    cv.sprite(fr, px - 24, py - hh - Q.FEET)
                else:
                    fr = Q.anim_frame('idle', self.dirn, int(t / 0.25))
                    cv.sprite(fr, px - 24, py - Q.FEET)
                if fly and t >= T_DN0 + 0.1:
                    self.draw_jets(cv, t, ox, oy)
        # kalkışta birkaç parıltı
        if 0 <= t - T_UP0 < 0.3:
            k = (t - T_UP0) / 0.3
            rng = random.Random(9)
            for i in range(4):
                a = i * math.tau / 4 + 0.6
                r = int(round(math.sin(k * math.pi) * 2.2))
                if r > 0:
                    Q.sparkle(cv, px + math.cos(a) * (8 + 10 * k), py - 4 - math.sin(a) * 3 - 8 * k, r)
        # parçalar
        for (tv, ci, fire, sg) in self.shots:
            s = (t - tv) / SHARD_T
            if s < 0 or s > 1.0 + 0.2 / SHARD_T:
                continue
            tgt = self.cr_pos(ci, tv + SHARD_T)
            tgt = (tgt[0], tgt[1] - 7)
            if s <= 1.0:
                self.draw_shard(cv, fire, tgt, s, sg, ox, oy, t)
            else:
                self.draw_hit(cv, tgt[0] - ox, tgt[1] - oy, (t - tv - SHARD_T), ci)
        return img

    # ------------------------------------------------------------------ itki
    def draw_jets(self, cv, t, ox, oy):
        jd = self.jet_dir(t)
        nx, ny = -jd[1], jd[0]
        st = self.style
        for j, (wx, wy) in enumerate(self.jet_world(t)):
            x0, y0 = wx - ox + jd[0] * 0.5, wy - oy + jd[1] * 0.5
            flick = (math.sin(t * 47 + j * 2.1) + math.sin(t * 29 + j)) * 0.5
            L = {'A': 14.0, 'B': 6.0, 'C': 7.0}[st] + flick * 1.8
            along = (XC - x0) * jd[0] + (YC - y0) * jd[1]
            perp = (XC - x0) * nx + (YC - y0) * ny
            wdt = np.maximum(0.0, (2.3 if st == 'A' else 1.7) * (1 - along / L)) + 0.35
            cone = (along >= -0.5) & (along <= L) & (np.abs(perp) <= wdt)
            cv.tint(cone, 0.95, 0.2)
            cv.over(PINK['pale'], np.where(cone & (along <= L * 0.55) & (np.abs(perp) <= wdt * 0.7), 0.95, 0.0))
            cv.over(PINK['white'], np.where(cone & (along <= L * 0.28) & (np.abs(perp) <= 0.8), 1.0, 0.0))
        if st == 'A':
            self.jets_sparks(cv, t, ox, oy)
        elif st == 'B':
            self.jets_ribbons(cv, t, ox, oy)
        else:
            self.jets_rings(cv, t, ox, oy)

    def jets_sparks(self, cv, t, ox, oy):
        jd = self.jet_dir(t)
        life = 0.28
        k0 = int((t - life) / 0.04)
        for k in range(max(0, k0), int(t / 0.04) + 1):
            ts = k * 0.04
            if not flying(ts) or ts > t:
                continue
            age = t - ts
            if age > life:
                continue
            rng = random.Random(k * 7 + self.dirn)
            j = k % len(self.jets)
            wx, wy = self.jet_world(ts)[j]
            sp = rng.uniform(55, 85)
            spread = rng.uniform(-0.45, 0.45)
            dx = jd[0] * math.cos(spread) - jd[1] * math.sin(spread)
            dy = jd[0] * math.sin(spread) + jd[1] * math.cos(spread)
            x = wx + dx * (sp * age + 6) - ox
            y = wy + dy * (sp * age + 6) - oy + 22 * age * age * (1 if abs(jd[0]) > 0.5 else 0)
            a = 1.0 if age < life * 0.4 else (0.6 if age < life * 0.75 else 0.3)
            ln = 2 if age < life * 0.5 else 1
            m = np.zeros((TH, TW), bool)
            for q in range(ln + 1):
                xx, yy = int(round(x + dx * q)), int(round(y + dy * q))
                if 0 <= xx < TW and 0 <= yy < TH:
                    m[yy, xx] = True
            cv.over(PINK['white'] if age < life * 0.4 else PINK['lite'], np.where(m, a, 0.0))

    def jets_ribbons(self, cv, t, ox, oy):
        jd = self.jet_dir(t)
        nx, ny = -jd[1], jd[0]
        span = 0.22  ## KULLANICI B'yi seçti, "ışık şeridi daha kısa olsun" (0,42 sn ~50 px -> 0,22 sn ~26 px)
        for j in range(len(self.jets)):
            pts = []
            n = 8
            for i in range(n + 1):
                ts = t - span * i / n
                if not flying(ts):
                    break
                wx, wy = self.jet_world(ts)[j]
                age = t - ts
                wob = math.sin(ts * 14.0 + j * math.pi) * (age / span) * 4.0
                pts.append((wx - ox + nx * wob + jd[0] * 1.5, wy - oy + ny * wob + jd[1] * 1.5, age / span))
            for i in range(len(pts) - 1):
                x0, y0, a0 = pts[i]
                x1, y1, _ = pts[i + 1]
                m = np.zeros((TH, TW), bool)
                for (xx, yy) in Q.bresenham(x0, y0, x1, y1):
                    if 0 <= xx < TW and 0 <= yy < TH:
                        m[yy, xx] = True
                core = m.copy()
                if a0 < 0.45:
                    m = Q.dilate(m, 1)
                a = 1.0 if a0 < 0.3 else (0.7 if a0 < 0.6 else 0.35)
                cv.tint(m & ~core, 0.9 * a, 0.25)
                cv.over(PINK['white'] if a0 < 0.5 else PINK['pale'], np.where(core, a, 0.0))
            # şerit üstünde 1 yıldız (kısa şeritte 2'si kalabalık)
            for k, ph in ((0.5, 0.0),):
                if len(pts) > 3:
                    i = int(k * (len(pts) - 1))
                    cyc = ((t + ph + j * 0.2) % 0.5) / 0.5
                    r = int(round(math.sin(cyc * math.pi) * 2))
                    if r > 0:
                        Q.sparkle(cv, pts[i][0], pts[i][1], r, a=0.9)

    def jets_rings(self, cv, t, ox, oy):
        jd = self.jet_dir(t)
        life = 0.32
        for k in range(max(0, int((t - life) / 0.1)), int(t / 0.1) + 1):
            ts = k * 0.1
            if not flying(ts) or ts > t:
                continue
            age = t - ts
            if age > life:
                continue
            ws = self.jet_world(ts)
            cx = sum(w[0] for w in ws) / len(ws) + jd[0] * (6 + 40 * age) - ox
            cy = sum(w[1] for w in ws) / len(ws) + jd[1] * (6 + 40 * age) - oy
            r = 3.0 + 5.0 * Q.ease_out(age / life)
            if abs(jd[0]) > 0.5:
                rx, ry = r * 0.42, r
            else:
                rx, ry = r, r * 0.42
            ring = Q.ellipse(cx, cy, rx, ry) & ~Q.ellipse(cx, cy, max(0.1, rx - 1.1), max(0.1, ry - 1.1))
            a = 1.0 if age < life * 0.4 else (0.6 if age < life * 0.7 else 0.3)
            cv.over(PINK['white'], np.where(ring, a, 0.0))
            cv.tint(Q.dilate(ring, 1) & ~ring, 0.6 * a, 0.2)

    # ------------------------------------------------------------------ parçalar
    def draw_shard(self, cv, fire, tgt, s, sg, ox, oy, t):
        def at(u):
            x = fire[0] + (tgt[0] - fire[0]) * u
            y = fire[1] + (tgt[1] - fire[1]) * u
            dx, dy = tgt[0] - fire[0], tgt[1] - fire[1]
            L = math.hypot(dx, dy) or 1.0
            off = math.sin(u * math.pi) * 7.0 * sg
            return (x - dy / L * off - ox, y + dx / L * off - oy - math.sin(u * math.pi) * 5.0)
        x, y = at(s)
        xp, yp = at(max(0.0, s - 0.12))
        vx, vy = x - xp, y - yp
        L = math.hypot(vx, vy)
        if L < 0.5:  ## ilk karede iz yok -> hedef yönü (yoksa yön sıfır, maske tüm karoyu kaplıyordu)
            vx, vy = tgt[0] - fire[0], tgt[1] - fire[1]
            L = math.hypot(vx, vy) or 1.0
        vx, vy = vx / L, vy / L
        st = self.style
        # iz
        for i, (u, a) in enumerate(((0.12, 0.55), (0.24, 0.3))):
            tx, ty = at(max(0.0, s - u))
            tx0, ty0 = at(max(0.0, s - u + 0.12))
            m = np.zeros((TH, TW), bool)
            for (xx, yy) in Q.bresenham(tx, ty, tx0, ty0):
                if 0 <= xx < TW and 0 <= yy < TH:
                    m[yy, xx] = True
            cv.tint(m, a, 0.4)
        if st == 'A':
            # cam kıymığı: hız boyunca 5 px, ortası 3 px kalın; beyaz uç, pembe gövde
            along = (XC - x) * vx + (YC - y) * vy
            perp = (XC - x) * (-vy) + (YC - y) * vx
            body = (along >= -3.2) & (along <= 2.2) & (np.abs(perp) <= (1.3 - np.abs(along + 0.5) * 0.28))
            cv.tint(Q.dilate(body, 1) & ~body, 0.5, 0.2)
            cv.tint(body, 1.0, 0.1)
            cv.over(PINK['white'], np.where(body & (along >= 0.2), 1.0, 0.0))
            cv.over(PINK['white'], np.where(body & (np.abs(perp) <= 0.5), 0.9, 0.0))
        elif st == 'B':
            r = 2
            xi, yi = int(round(x)), int(round(y))
            diag = int(t / DT) % 2 == 0
            m = np.zeros((TH, TW), bool)
            for k in range(-r, r + 1):
                pts = ((xi + k, yi + k), (xi + k, yi - k)) if diag else ((xi + k, yi), (xi, yi + k))
                for (qx, qy) in pts:
                    if 0 <= qx < TW and 0 <= qy < TH:
                        m[qy, qx] = True
            cv.tint(Q.dilate(m, 1) & ~m, 0.7, 0.2)
            cv.over(PINK['white'], np.where(m, 1.0, 0.0))
        else:
            # yaprak: 4x2 damla, uçtan dönerek
            ang = t * 14.0 + sg
            ca, sa = math.cos(ang), math.sin(ang)
            u = (XC - x) * ca + (YC - y) * sa
            v = -(XC - x) * sa + (YC - y) * ca
            leaf = (u / 2.6) ** 2 + (v / 1.4) ** 2 <= 1.0
            cv.tint(Q.dilate(leaf, 1) & ~leaf, 0.75, -0.3)
            cv.tint(leaf, 1.0, 0.25)
            cv.over(PINK['white'], np.where(leaf & (u > 0.6) & (np.abs(v) < 0.8), 0.9, 0.0))

    def draw_hit(self, cv, x, y, age, seed):
        if age > 0.2:
            return
        k = age / 0.2
        r = 3 if k < 0.35 else (2 if k < 0.7 else 1)
        Q.sparkle(cv, x, y, r, a=1.0 if k < 0.6 else 0.6)
        if self.style == 'A':
            rng = random.Random(seed * 13 + int(age * 1000) // 200)
            for i in range(3):
                a = i * math.tau / 3 + 0.7
                d = 3 + 9 * k
                bx, by = x + math.cos(a) * d, y + math.sin(a) * d * 0.7 + 10 * k * k
                m = np.zeros((TH, TW), bool)
                for (xx, yy) in Q.bresenham(bx, by, bx + math.cos(a) * 1.5, by + math.sin(a) * 1.5):
                    if 0 <= xx < TW and 0 <= yy < TH:
                        m[yy, xx] = True
                cv.over(PINK['white'] if k < 0.5 else PINK['lite'], np.where(m, 1.0 if k < 0.6 else 0.5, 0.0))
        elif self.style == 'C':
            for i in range(3):
                a = i * math.tau / 3 + 0.3
                d = 2 + 8 * k
                lf = Q.ellipse(x + math.cos(a) * d, y + math.sin(a) * d + 6 * k * k, 1.6, 1.0)
                cv.tint(lf, 0.9 if k < 0.6 else 0.5, 0.3)


STYLES = [('A', 'A Cam Alev + cam kıymığı'), ('B', 'B Işık Şeridi + yıldız')]  ## 2. tur: kullanıcı A ile B arasında
DIRS = [(RIGHT, 'sağa uçarken'), (DOWN, 'aşağı uçarken'), (UP, 'yukarı uçarken')]


def main():
    os.makedirs(OUT, exist_ok=True)
    scenes = {(dn, st): Scene(dn, st) for dn, _ in DIRS for st, _ in STYLES}
    SC, HEAD = 2, 28
    frames = []
    nfr = int(LOOP / DT)
    for fi in range(nfr):
        t = fi * DT
        W = len(STYLES) * TW * SC + (len(STYLES) - 1) * 6
        H = HEAD + len(DIRS) * (TH * SC + 6)
        out = Image.new('RGB', (W, H), (24, 20, 26))
        for ci, (st, sname) in enumerate(STYLES):
            Q.label(out, sname, ci * (TW * SC + 6) + 8, 4, 32)
            for ri, (dn, dname) in enumerate(DIRS):
                im = scenes[(dn, st)].render(t).convert('RGB').resize((TW * SC, TH * SC), Image.NEAREST)
                x0, y0 = ci * (TW * SC + 6), HEAD + ri * (TH * SC + 6)
                out.paste(im, (x0, y0))
                if ci == 0:
                    Q.label(out, dname, x0 + 6, y0 + 4, 16)
        frames.append(out)
        if fi % 20 == 0:
            print('kare', fi, '/', nfr)
    frames[0].save(os.path.join(OUT, 'e_karsilastirma_v2.webp'), save_all=True, append_images=frames[1:],
                   duration=int(DT * 1000), loop=0, lossless=True)
    # özet: sağa uçuş anları x3
    moments = [(1.0, 'sağa'), (1.0, 'aşağı'), (1.0, 'yukarı')]
    SC2 = 3
    cw, chh = 160, 110
    W = len(moments) * cw * SC2 + (len(moments) - 1) * 6
    H = 30 + len(STYLES) * (chh * SC2 + 6)
    summ = Image.new('RGB', (W, H), (24, 20, 26))
    for ri, (st, sname) in enumerate(STYLES):
        for mi, (tm, mname) in enumerate(moments):
            sc = scenes[((RIGHT, DOWN, UP)[mi], st)]
            fr = sc.render(tm)
            cy0 = max(0, min(int(sc.cam[1]) - 72, fr.height - chh))  ## karaktere göre, kare dışına taşmadan
            im = fr.crop((20, cy0, 20 + cw, cy0 + chh)).convert('RGB').resize((cw * SC2, chh * SC2), Image.NEAREST)
            x0, y0 = mi * (cw * SC2 + 6), 30 + ri * (chh * SC2 + 6)
            summ.paste(im, (x0, y0))
            if ri == 0:
                Q.label(summ, mname, x0 + 8, 2, 32)
            if mi == 0:
                Q.label(summ, sname, x0 + 6, y0 + 4, 32)
    summ.save(os.path.join(OUT, 'e_ozet_v2.png'))
    print('tamam', OUT)


if __name__ == '__main__':
    main()
