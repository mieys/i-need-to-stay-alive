#!/usr/bin/env python3
"""ARASHI-KEN R donusu prototipleri: kucuk 3B iskelet (bas elle cizilmis dort yonden silindire sarilir, govde / kol / bacak / at kuyrugu
kapsul), her kare derinlik tamponuyla karakterin kendi paletine cizilir. Hucre 96 px, ayak tabani y = 65 (flip_ ile ayni hizalama).
  python donus.py CIKTI_KLASORU"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from import_arashi import frame, load_small  # noqa: E402

SRC = os.path.join(os.path.expanduser("~"), "Desktop", "arashi ken", "arashi ken.png")
C, FLOOR, TILT = 96, 65.0, 0.32
HAIR = [(73, 76, 83), (107, 112, 131), (132, 134, 168), (178, 174, 201)]
CLOTH = [(86, 89, 96), (128, 132, 151), (158, 160, 194), (193, 196, 217)]
SKIN = [(135, 77, 54), (226, 171, 131), (240, 204, 180), (255, 240, 247)]
SHOE = [(69, 33, 1), (107, 57, 26), (135, 86, 20), (135, 86, 20)]
BELT = [(23, 18, 18), (25, 25, 30), (29, 29, 34), (58, 45, 56)]
LIGHT = np.array([0.45, 0.8, 0.4]) / np.linalg.norm([-0.45, 0.8, 0.4])


class Canvas:
    def __init__(self):
        self.gy, self.gx = np.mgrid[0:C, 0:C] + 0.5
        self.z = np.full((C, C), -1e9)
        self.rgb = np.zeros((C, C, 3), np.uint8)
        self.part = np.zeros((C, C), int)
        self.ink = {}
        self.under = np.zeros((C, C, 4), np.uint8)
        self.over = np.zeros((C, C, 4), np.uint8)

    def write(self, m, z, rgb, pid, ink):
        m = m & (z > self.z)
        self.z[m] = z[m]
        self.rgb[m] = rgb[m] if rgb.ndim == 3 else rgb
        self.part[m] = pid
        self.ink[pid] = ink

    def ball(self, p, r, ramp, pid, nudge=0.0):
        x, y, z = p
        dx, dy = self.gx - x, self.gy - y
        d2 = (dx * dx + dy * dy) / (r * r)
        m = d2 <= 1.0
        nz = np.sqrt(np.clip(1 - d2, 0, 1))
        lam = dx / r * LIGHT[0] - dy / r * LIGHT[1] + nz * LIGHT[2]
        tone = np.digitize(lam, [0.05, 0.62]) + 1
        self.write(m, z + nz * r + nudge, np.array(ramp, np.uint8)[tone], pid, ramp[0])

    def limb(self, pts, rs, ramp, pid, nudge=0.0):
        for (a, b, ra, rb) in zip(pts[:-1], pts[1:], rs[:-1], rs[1:]):
            a, b = np.array(a, float), np.array(b, float)
            n = max(2, int(np.linalg.norm(b - a) * 2.5))
            for t in np.linspace(0, 1, n):
                self.ball(a + (b - a) * t, ra + (rb - ra) * t, ramp, pid, nudge)

    def image(self):
        on = self.part > 0
        out = np.zeros((C, C, 4), np.uint8)
        out[on, :3] = self.rgb[on]
        out[on, 3] = 255
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            np_, nz = np.roll(self.part, (dy, dx), (0, 1)), np.roll(self.z, (dy, dx), (0, 1))
            edge = on & ((np_ == 0) | ((np_ != self.part) & (nz < self.z - 2.2)))
            for pid, ink in self.ink.items():
                out[edge & (self.part == pid), :3] = ink
        res = self.under.copy()
        res[on] = out[on]
        o = self.over[..., 3] > 0
        blend = o & on
        res[o & ~on] = self.over[o & ~on]
        a = self.over[..., 3:4] / 255.0
        res[blend, :3] = (self.over[..., :3] * a + res[..., :3] * (1 - a))[blend].astype(np.uint8)
        return res[:, ::-1]


class Rig:
    """dunya: x sag, y yukari, z izleyiciye. govde ekseni 'lean' ile yatar, her sey 'th' kadar doner (ustten bakinca saat yonunun tersi);
    image() sonunda yatay aynalar: donus yonu hortumla ve tasinan yaratiklarla ayni olsun (onde sola gider)."""

    def __init__(self, th, hover, lean=0.0, lean_dir=0.0, squash=1.0):
        self.th, self.hover, self.lean, self.ld, self.sq = th, hover, lean, lean_dir, squash
        self.cv = Canvas()

    def local(self, ang, r, h):
        """govdeye bagli silindirik nokta: ang 0 = on, r yaricap, h yerden yukseklik (px)."""
        a = self.th + ang
        x, z = r * math.sin(a), r * math.cos(a)
        k = self.lean * max(0.0, h - 9.0)
        return self.proj(x + k * math.sin(self.ld), h * self.sq, z + k * math.cos(self.ld))

    def proj(self, x, y, z):
        return np.array([C / 2 + x, FLOOR - self.hover - y + z * TILT, z])


def views(small):
    """on / sol / arka / sag bas goruntuleri (kuyruksuz) + govde yuzeyi; satir -> (sol, sag, renkler)."""
    f = {0: frame(small, 253), 1: frame(small, 261), 2: frame(small, 257)}
    hair = {c: i for i, c in enumerate(HAIR)}
    head = {}
    for k, im in f.items():
        rows = []
        for y in range(7, 20):
            xs = [x for x in range(48) if im[y, x, 3]]
            if k == 1:
                xs = [x for x in xs if x <= 29]
            rows.append([tuple(int(v) for v in im[y, x, :3]) for x in range(min(xs), max(xs) + 1)])
        head[k] = rows
    back = []
    for y, r in enumerate(head[2]):
        r = list(r)
        n = len(r)
        for i in range(n):
            if y >= 5 and n // 2 - 3 <= i <= n // 2 + 2:
                r[i] = HAIR[1 if (i % 3) else 2]
        back.append(r)
    head[2] = back
    head[3] = [list(reversed(r)) for r in head[1]]
    return head


HEAD_R = [2.6, 4.4, 5.4, 6.0, 6.4, 6.5, 6.5, 6.5, 6.4, 6.0, 5.6, 5.0, 3.6]


def draw_head(rig, head, top, pid=10, turn=0.0):
    """silindire sarma: ekran sutunu -> yuzey acisi -> en yakin elle cizilmis gorunus."""
    cv = rig.cv
    base = rig.local(0, 0, top)
    n = len(HEAD_R)
    for i, r in enumerate(HEAD_R):
        y = int(round(base[1])) + i
        k = rig.lean * (n / 2 - i) * 0.6
        cx = base[0] + k * math.sin(rig.ld)
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            u = (x + 0.5 - cx) / r
            if abs(u) >= 1.0 or not (0 <= x < C and 0 <= y < C):
                continue
            phi = math.asin(u) - rig.th - turn
            q = int(round(phi / (math.pi / 2))) % 4
            rel = (phi - round(phi / (math.pi / 2)) * math.pi / 2)
            # phi: 0 on, +90 ekranin saginda kalan yuz. onde duranin ekran sagi = kendi sol yani -> "sola bakan" gorunusun tersi
            src = head[{0: 0, 1: 3, 2: 2, 3: 1}[q]][i]
            if q == 1:
                src = head[1][i]
            elif q == 3:
                src = head[3][i]
            m = len(src)
            s = min(m - 2, max(1, int((math.sin(rel) * 0.5 + 0.5) * m)))
            c = src[s]
            z = base[2] + math.sqrt(1 - u * u) * r + 1.0
            if z > cv.z[y, x]:
                cv.z[y, x], cv.rgb[y, x], cv.part[y, x] = z, c, pid
    cv.ink[pid] = HAIR[0]


def torso(rig, waist, chest, rw=3.4, rc=4.6):
    cv = rig.cv
    cv.limb([rig.local(0, 0, waist), rig.local(0, 0, (waist + chest) / 2), rig.local(0, 0, chest)], [rw, rw + 0.7, rc - 0.6], CLOTH, 1)
    for s in (-1, 1):
        cv.ball(rig.local(s * math.pi / 2, 3.4, chest - 0.4), 2.6, CLOTH, 1)
    for a in np.linspace(0, 2 * math.pi, 40):
        cv.ball(rig.local(a, rw - 0.4, waist), 1.15, BELT, 2, 1.0)
    # yaka: ondeki acik ten
    for h, w in ((chest + 0.4, 0.34), (chest - 1.4, 0.2)):
        for a in (-w, 0, w):
            cv.ball(rig.local(a, 3.9, h), 0.8, [CLOTH[0], SKIN[1], SKIN[2], SKIN[2]], 1, 0.6)


def belt_tail(rig, h, lag, n=2, length=1.1, r0=3.6):
    for j in range(n):
        pts = [rig.local(math.pi * 0.5 - t * length - j * 0.35, r0 + t * (6.0 - j * 1.5), h - t * (1.0 + j * 1.6)) for t in np.linspace(0, 1, 6)]
        rig.cv.limb(pts, [0.9] * 6, BELT, 3 + j)


def pony(rig, h, sweep, length, drop, r_out, wave=0.0, pid=11, start=math.pi, fat=2.1):
    """at kuyrugu: kokten cikar, donus yonunun tersine yay cizerek savrulur (3B yay)."""
    pts, rs = [], []
    for t in np.linspace(0, 1, 22):
        a = start - sweep * t ** 1.7
        r = 5.6 + (r_out - 5.6) * math.sin(min(1.0, t * 1.7) * math.pi / 2)
        y = h + 1.6 * math.sin(math.pi * min(1.0, t * 2.2)) - drop * t ** 1.3 + wave * math.sin(t * 6.0)
        pts.append(rig.local(a, r, y))
        rs.append(fat * (0.62 + 0.45 * math.sin(math.pi * min(1.0, t * 1.2))) * (1.0 - 0.5 * t))
    rig.cv.limb(pts, rs, HAIR, pid)


def arm(rig, side, pts_l, hand=1.75, pid=4, fist=True):
    """pts_l: (aci, yaricap, yukseklik) dirsek + bilek; omuzdan baslar."""
    sh = rig.local(side * math.pi / 2, 4.6, rig.chest - 0.6)
    ps = [sh] + [rig.local(*p) for p in pts_l]
    rig.cv.limb(ps, [2.3, 2.15, 1.9][:len(ps)], CLOTH, pid)
    d = ps[-1] - ps[-2]
    d = d / max(1e-6, np.linalg.norm(d))
    rig.cv.ball(ps[-1] + d * 1.8, hand, SKIN, pid + 20, 0.6)


def legp(rig, pts, pid, rs=(2.7, 2.35, 1.8), foot=None, shoe=1.9):
    ps = [rig.local(*p) for p in pts]
    rig.cv.limb(ps, list(rs), CLOTH, pid)
    if foot is not None:
        f = rig.local(*foot)
        rig.cv.limb([ps[-1], f], [shoe * 0.85, shoe], SHOE, pid + 20, 0.5)


def arc(rig, r, h, head_ang, span, thick, cols, slope=0.0):
    """hareket izi: govdenin cevresinde dolanan hilal; uc bant (acik uc -> soluk kuyruk), arkada kalan yari govdenin altinda."""
    cv = rig.cv
    for t in np.linspace(0, 1, 160):
        a = rig.th + head_ang - span * t
        x, z = r * math.sin(a), r * math.cos(a)
        k = rig.lean * max(0.0, h - 9.0)
        p = rig.proj(x + k * math.sin(rig.ld), h - slope * t, z + k * math.cos(rig.ld))
        w = thick * (1 - t) ** 0.8 * min(1.0, 0.45 + t * 5.0)
        col, al = cols[min(len(cols) - 1, int(t * len(cols)))]
        lay = cv.over if z > 1.0 else cv.under
        m = ((cv.gx - p[0]) ** 2 + ((cv.gy - p[1]) * 1.25) ** 2 <= max(0.5, w) ** 2) & (lay[..., 3] < al)
        lay[m] = tuple(col) + (al,)


WIND = [((240, 250, 246), 225), ((198, 226, 224), 170), ((154, 192, 198), 110)]
CLOTH_TR = [((225, 228, 242), 215), ((193, 196, 217), 160), ((158, 160, 194), 100)]


def tekme(i, n, head):
    """A: kasirga tekmesi. havada, bir bacak yatay uzanir ve govdeyle birlikte doner."""
    th = 2 * math.pi * i / n
    # yatay bacagin tersine yaslanir
    kick = -0.25
    r = Rig(th, 7.0 + 1.2 * math.sin(th), 0.16, th + kick + math.pi)
    r.chest = 19.0
    torso(r, 12.0, 19.0)
    draw_head(r, head, 32.5)
    pony(r, 26.5, 2.1, 1, 7.0, 15.5, 0.9)
    belt_tail(r, 12.0, 0)
    legp(r, [(-0.5, 1.8, 10.0), (kick, 8.5, 10.5), (kick, 15.0, 11.2)], 6, (2.9, 2.5, 1.9), (kick + 0.02, 18.0, 12.2))
    legp(r, [(0.9, 1.8, 10.0), (0.6, 5.0, 5.6), (1.6, 3.0, 2.2)], 7, (2.7, 2.4, 1.8), (1.9, 3.6, 0.4), 1.6)
    arm(r, 1, [(1.9, 8.2, 17.5), (2.3, 11.5, 19.5)], pid=4)
    arm(r, -1, [(-1.1, 7.0, 15.0), (-0.5, 7.0, 18.5)], pid=5)
    arc(r, 18.5, 11.6, kick - 0.1, 3.3, 2.4, WIND, 1.0)
    return r.cv.image()


def topac(i, n, head):
    """B: topac. bacaklar bitisik, parmak ucu yere bakar, kollar gogse capraz, kuyruk ve kusak govdeyi sarar."""
    th = 2 * math.pi * i / n
    r = Rig(th, 6.0 + 1.2 * math.sin(th * 1.0), 0.05, th)
    r.chest = 20.5
    torso(r, 13.5, 20.5, 3.2, 4.4)
    draw_head(r, head, 34.0)
    pony(r, 28.0, 3.9, 1, 14.0, 10.0, fat=1.9)
    belt_tail(r, 13.5, 0, 2, 1.9)
    legp(r, [(1.3, 1.5, 11.5), (0.9, 1.6, 6.5), (0.2, 0.9, 2.5)], 6, (2.8, 2.4, 1.7), (0.1, 0.6, -0.8), 1.4)
    legp(r, [(-1.3, 1.5, 11.5), (-0.7, 2.0, 6.5), (-2.4, 0.9, 3.0)], 7, (2.8, 2.4, 1.7), (-2.6, 0.9, 0.2), 1.4)
    arm(r, 1, [(1.0, 6.2, 16.0), (-0.1, 5.0, 19.0)], 1.5, 4)
    arm(r, -1, [(-1.0, 6.2, 16.0), (0.1, 5.4, 17.6)], 1.5, 5)
    arc(r, 9.5, 7.0, 0.3, 3.4, 1.5, WIND, -3.0)
    arc(r, 10.5, 17.5, 0.3 + math.pi, 3.0, 1.5, WIND, -3.0)
    return r.cv.image()


def supurme(i, n, head):
    """C: alcak durus, kollar iki yana gergin, biri yukari biri asagi; kuyruk yatay savrulur."""
    th = 2 * math.pi * i / n
    r = Rig(th, 0.6, 0.10, th + 0.9)
    r.chest = 17.0
    torso(r, 10.0, 17.0)
    draw_head(r, head, 30.0)
    pony(r, 24.0, 2.1, 1, 6.5, 16.0, 0.9)
    belt_tail(r, 10.0, 0, 2, 1.3)
    legp(r, [(1.4, 2.0, 8.5), (1.2, 6.5, 5.2), (1.3, 8.0, 1.8)], 6, (2.9, 2.5, 1.9), (1.0, 9.5, 0.8))
    legp(r, [(-1.4, 2.0, 8.5), (-1.7, 5.5, 4.6), (-2.0, 9.0, 1.8)], 7, (2.9, 2.5, 1.9), (-1.9, 11.0, 0.8))
    arm(r, 1, [(1.45, 9.0, 18.0), (1.25, 13.5, 20.5)], pid=4)
    arm(r, -1, [(-1.75, 9.0, 14.5), (-1.95, 13.5, 12.5)], pid=5)
    arc(r, 15.5, 20.8, 1.15, 2.2, 1.7, WIND, 1.0)
    arc(r, 15.5, 12.2, -2.05, 2.2, 1.7, WIND, -1.0)
    return r.cv.image()


VARIANTS = {"A": (tekme, 12, 30.0), "B": (topac, 10, 36.0), "C": (supurme, 12, 30.0)}


def frames(key):
    head = views(load_small(SRC))
    fn, n, fps = VARIANTS[key]
    return [fn(i, n, head) for i in range(n)], fps


def sayfa(key, out):
    fr, fps = frames(key)
    Image.fromarray(np.concatenate(fr, 1)).save(os.path.join(out, f"spin_{key}.png"))


if __name__ == "__main__":
    out = sys.argv[1]
    small = load_small(SRC)
    head = views(small)
    Z = 4
    rows = [[np.pad(frame(small, k), ((24, 24), (24, 24), (0, 0))) for k in (254, 262, 258, 266)]]
    rows += [[fn(i, n, head) for i in range(n)] for fn, n, _f in VARIANTS.values()]
    sheet = Image.new("RGBA", (56 * Z * 6, 52 * Z * 7), (92, 118, 84, 255))
    y = 0
    for r in rows:
        for i, a in enumerate(r):
            im = Image.fromarray(a).crop((20, 20, 76, 72)).resize((56 * Z, 52 * Z), 0)
            sheet.alpha_composite(im, (i % 6 * 56 * Z, (y + i // 6) * 52 * Z))
        y += (len(r) + 5) // 6
    sheet.save(os.path.join(out, "donus_kareler.png"))
    for k in VARIANTS:
        sayfa(k, out)
