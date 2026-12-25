#!/usr/bin/env python3
"""Shaman R - Elemental Golem efektleri (pixel-art sprite sayfalari + SpriteFrames .tres).

Kullanici istegi (2026-09-30): golem formu + formdayken degisen Q/E. Butun efektler onceden pisirilmis sayfa (performans,
bkz. hafiza "Heavy FX sprite bake") ve DUNYA konumunda oynayan tek seferlik sahneler (scenes/fx_shaman_golem_*.tscn,
scripts/fx_oneshot_sprite.gd) - diger oyunculara sahne yoluyla "hitscan_impact" yayiniyla gider.
Olcek: 1 sanat pikseli = PixelDraw.TEXEL (1.212) dunya birimi -> karakterin pikseliyle ayni irilik. Yaricaplar
scripts/shaman_golem_math.gd'deki oyun yaricaplariyla ayni (dunya birimi / 1.212):
  slam (AUTO_RADIUS 90) 160x88, quake (Q_RADIUS 140) 256x144, land (E_RADIUS 150) 272x152: toz_dalgasi()
  transform (R donusum / formdan cikis)        -> 128x160, 11 kare, 18 fps: ayak altinda rün halkasi, yukari toplanan taslar, amber parlama, toz
transform oyunda cagrilmiyor, yalniz --transform ile uretilir.
Kullanim: python tools/gen_shaman_golem_fx.py   (sonra Godot: --headless --import)
"""
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_perf_sprite_fx_tres import write_sprite_frames  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "fx", "shaman_golem")
RES = "res://assets/fx/shaman_golem/"
TEXEL = 1.212
SQUASH = 0.5  # yer duzlemi (ust-asagi bakis) elips orani


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


DUST = [hexc("#8a7a5e"), hexc("#b9a682"), hexc("#e3d4b3")]
STONE = [hexc("#2b2420"), hexc("#433932"), hexc("#5c5147"), hexc("#786c5f"), hexc("#978a78")]
GLOW = [hexc("#7a2a10"), hexc("#b04a18"), hexc("#e07a26"), hexc("#ffb347"), hexc("#ffe08a"), hexc("#fff8e0")]
CRACK = hexc("#1f1814")
DUST_EDGE = hexc("#6e604a")
ALPHA_STEPS = 5  # sönme kademesi (düz yarı saydam bant; nokta / dama deseni YOK - kullanıcı 2026-12-19)


class Frame:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = {}

    def put(self, x, y, c, alpha=1.0):
        """alpha < 1: kademeli düz yarı saydamlık. Aynı rengin üst üste binen noktaları koyulaşmaz (en yüksek alfa kalır)."""
        x, y = int(round(x)), int(round(y))
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        a = round(max(0.0, min(1.0, alpha)) * ALPHA_STEPS) / ALPHA_STEPS
        if a <= 0.0:
            return
        old = self.px.get((x, y))
        if old is None:
            self.px[(x, y)] = (c, a, c)
            return
        oc, oa, last = old
        if last == c:
            if a > oa:
                self.px[(x, y)] = (c, a, c)
            return
        na = a + oa * (1.0 - a)
        mix = tuple(int(round((c[k] * a + oc[k] * oa * (1.0 - a)) / na)) for k in range(3)) + (255,)
        self.px[(x, y)] = (mix, na, c)

    def image(self):
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for (x, y), (c, a, _last) in self.px.items():
            im.putpixel((x, y), (c[0], c[1], c[2], int(round(a * 255))))
        return im


def ring(f, cx, cy, r, c, alpha=1.0, thick=1, squash=SQUASH, gap=0.0, seed=0):
    """Kesintisiz halka; gap artık delik açmaz, yalnız hattı o kadar soluklaştırır."""
    alpha *= 1.0 - gap
    if r <= 0:
        return
    n = max(24, int(2 * math.pi * r * 2.0))
    for i in range(n):
        a = 2 * math.pi * i / n
        for t in range(thick):
            rr = r - t
            f.put(cx + math.cos(a) * rr, cy + math.sin(a) * rr * squash, c, alpha)


def rock(f, x, y, size, shade=2):
    """Kaya parcasi: s x s govde (ust-sol isik, alt koyu) + 1 px koyu kontur."""
    s = int(size)
    x, y = int(round(x)), int(round(y))
    for dy in range(-1, s + 1):
        for dx in range(-1, s + 1):
            if dx in (-1, s) or dy in (-1, s):
                if not ((dx in (-1, s)) and (dy in (-1, s))):
                    f.put(x + dx, y + dy, CRACK)
                continue
            lvl = shade + (1 if dy == 0 else 0) + (1 if dx == 0 and dy == 0 else 0) - (1 if dy == s - 1 and s > 1 else 0)
            f.put(x + dx, y + dy, STONE[max(0, min(4, lvl))])


def dust_puff(f, x, y, r, alpha, seed):
    """Dolu, golgeli toz bulutu: ust acik / orta / alt koyu ton + alt kenarda 1 px koyu hat; sonmede duz saydamlasir."""
    rnd = random.Random(seed)
    rx, ry = r, r * 0.72
    wob = [rnd.uniform(0.82, 1.08) for _ in range(8)]
    for yy in range(int(-ry) - 1, int(ry) + 2):
        for xx in range(int(-rx) - 1, int(rx) + 2):
            a = math.atan2(yy, xx)
            k = wob[int((a + math.pi) / (2 * math.pi) * 8) % 8]
            e = (xx / (rx * k)) ** 2 + (yy / (ry * k)) ** 2
            if e > 1.0:
                continue
            below = ((xx) / (rx * k)) ** 2 + ((yy + 1) / (ry * k)) ** 2 > 1.0
            tone = DUST_EDGE if below else DUST[2] if yy < -ry * 0.25 + xx * 0.15 else DUST[1] if yy < ry * 0.35 else DUST[0]
            f.put(x + xx, y + yy, tone, alpha)


def spark(f, x, y, lvl):
    f.put(x, y, GLOW[min(5, lvl + 1)])
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        f.put(x + dx, y + dy, GLOW[max(0, lvl - 1)])


# ------------------------------------------------------------------ darbe / Q / E inisi: toz dalgasi
def toz_dalgasi():
    """Cizim tools/proto_20261224/golem_fx/golem_fx.py aile "a" (kullanici secimi 2026-12-24): dolu toz cephesi, nokta / ince halka yok."""
    sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261224", "golem_fx"))
    import golem_fx as T
    for name, spec in T.SHEETS.items():
        frames = [T.frame("a", name, i) for i in range(spec[5])]
        while frames[-1].getbbox() is None:
            frames.pop()
        for i, fr in enumerate(frames):
            lab, n = T.components(T.np.asarray(fr)[..., 3] > 0)
            assert n == 0 or T.np.bincount(lab.ravel())[1:].min() >= 20, "kirinti: %s kare %d" % (name, i)
        save(name, frames, spec[6])


# ------------------------------------------------------------------ R: donusum
def transform():
    W, H, cx, gy = 128, 160, 64, 124   # gy = yer (ayak) satiri
    body_y = gy - 30
    n = 11
    rnd = random.Random(77)
    shards = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(26, 44), rnd.choice((2, 2, 3, 3, 4)), rnd.uniform(0, 0.25)) for _ in range(16)]
    frames = []
    for i in range(n):
        t = i / (n - 1)
        f = Frame(W, H)
        fade = 1.0 - max(0.0, (t - 0.65) / 0.35)
        # ayak altinda amber run halkasi (elips) - acilir, sonra soner
        rr = 12 + 26 * min(1.0, t * 2.5)
        ring(f, cx, gy, rr, GLOW[3] if t < 0.5 else GLOW[2], fade, 1, gap=0.0, seed=i)
        ring(f, cx, gy, rr - 4, GLOW[1], fade * 0.7, 1, gap=0.4, seed=i + 7)
        for k in range(6):  # halkadaki runler
            a = k * 2 * math.pi / 6 + t * 1.5
            x, y = cx + math.cos(a) * (rr - 2), gy + math.sin(a) * (rr - 2) * SQUASH
            f.put(x, y - 1, GLOW[4], fade)
            f.put(x, y + 1, GLOW[4], fade)
            f.put(x - 1, y, GLOW[3], fade)
            f.put(x + 1, y, GLOW[3], fade)
        # yerden kopup govdeye toplanan tas parcalari (t 0..0.55)
        for (a, dist, s, delay) in shards:
            tt = min(1.0, max(0.0, (t - delay) / 0.5))
            if tt >= 1.0:
                continue
            e = tt * tt
            x = cx + math.cos(a) * dist * (1 - e)
            y = gy + math.sin(a) * dist * SQUASH * (1 - e) - (gy - body_y) * e - 8 * math.sin(tt * math.pi)
            rock(f, x, y, s, shade=2)
        # govdede amber parlama (dikey elips)
        g = max(0.0, 1.0 - abs(t - 0.5) / 0.3)
        if g > 0:
            for yy in range(-26, 27):
                for xx in range(-14, 15):
                    e = (xx / 14.0) ** 2 + (yy / 26.0) ** 2
                    if e <= 1.0:
                        lvl = 5 if e < 0.12 else 4 if e < 0.35 else 3 if e < 0.7 else 2
                        f.put(cx + xx, body_y + yy, GLOW[lvl], g * (1.0 - e * 0.6))
        # toz patlamasi (sonda)
        if t > 0.45:
            tt = (t - 0.45) / 0.55
            for k in range(8):
                a = k * 2 * math.pi / 8
                dust_puff(f, cx + math.cos(a) * (14 + tt * 30), gy + math.sin(a) * (14 + tt * 30) * SQUASH - tt * 6,
                          3 + tt * 3, 0.8 * (1 - tt), k * 11 + i)
        if i in (4, 5, 6):
            for (sx, sy) in ((-20, -40), (22, -30), (-12, -60), (16, -54)):
                spark(f, cx + sx, body_y + sy + 30, 3 + (i % 2))
        frames.append(f.image())
    save("transform", frames, 18.0)


def save(name, frames, fps):
    os.makedirs(OUT, exist_ok=True)
    w, h = frames[0].size
    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * w, 0))
    sheet.save(os.path.join(OUT, name + "_sheet.png"))
    write_sprite_frames(os.path.join(OUT, name + "_frames.tres"), RES + name + "_sheet.png", w, h,
                        [("play", (0, 0), len(frames), False, fps)])


if __name__ == "__main__":
    if "--transform" in sys.argv:
        transform()
    else:
        toz_dalgasi()
