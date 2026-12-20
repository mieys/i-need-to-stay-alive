#!/usr/bin/env python3
"""Shaman R BITISI: golem tasa coker, kabuk catlayip dokulur, icinden Shaman cikar (2026-12-19, madde 1341 eki).

Ayni golem parcalari ve ayni kabuk taslari (donusum_proto.py); gidisin geri sarimi degil, kendi akisi (sn):
  0.00-0.32  dikenler kokune cekilir, tac / bas / kollar / bacaklar topraga coker, kabuk aciga cikar
  0.32-0.50  kabugun koru soner, titrer
  0.50-0.70  taslar bastan ayaga govdeden kopar (0.80'de Shaman serbest)
  0.70-1.33  yere dusen taslar topraga gomulur
Cikti out/: donus.gif, donus_kareler.png
"""
import math
import os
import random

from PIL import Image

import donusum_proto as D

G = D.G
SPEED = 1.5
T_SHELL = (D.T_STOMP - 1.12) / SPEED
T_DOWN = (D.T_STOMP - 0.88) / SPEED
T_BREAK = 0.50
STEP = 0.012
T_OFF = [T_BREAK + STEP * (D.N - 1 - i) for i in range(D.N)]
T_FREE = 0.80
EXIT_LEN = 4 / 3
GRAV = 540.0

_r = random.Random(21)
# tas -> indigi yer (ayaga gore): onde ve arkada iki yay, komsu taslar birbirinden uzaga duser
LAND = [(-16, 7), (17, 7), (-38, 3), (39, 2), (3, 10), (-26, -6), (28, 8), (15, -6), (-29, 9), (27, -5), (-40, -3), (41, -4), (-14, -7)]
FLIGHT = []
for _i, (_im, _tx, _ty, _an, _rad) in enumerate(D.SHELL):
    _lx, _ly = LAND[_i]
    _vy = -(58 + 9 * (_i % 4) + 0.9 * abs(_lx))
    _hit = (-_vy + math.sqrt(_vy * _vy + 2 * GRAV * max(0.0, _ly - _im.height / 2 + 1 - _ty))) / GRAV
    FLIGHT.append(((_lx - _tx) / _hit, _vy, _ly, _hit))
CHIPS = []
for _i, (_im, _tx, _ty, _an, _rad) in enumerate(D.SHELL):
    for _j in (-1, 1):
        CHIPS.append((T_OFF[_i], _tx + 3 * _j, _ty, _j * _r.uniform(24, 60), _r.uniform(-60, -24), _r.randrange(3)))
for _j in range(10):
    _a = 2 * math.pi * _j / 10 + _r.uniform(-0.2, 0.2)
    CHIPS.append((T_DOWN - 0.05, 13 * math.cos(_a), 3 * math.sin(_a), 46 * math.cos(_a), _r.uniform(-56, -30), _r.randrange(3)))


def stone(back, front, i, t):
    im, tx, ty = D.SHELL[i][:3]
    vx, vy, land, hit = FLIGHT[i]
    w = t - T_OFF[i]
    fl = land - im.height / 2 + 1
    lay = front if land > 0 else back
    if w < hit:
        D.put(lay, im, tx + vx * w, ty + vy * w + GRAV * w * w / 2)
        return
    u = w - hit
    sink = round(G.ease_in((u - 0.10) / 0.22) * (im.height + 1))
    D.put(lay, im, tx + vx * hit + math.copysign(1.5 * (1 - math.exp(-u * 12)), vx), fl + sink, land + 1)


def render(t):
    ground, back, front = D.stage(), D.stage(), D.stage()
    tf = D.T_STOMP - 1e-4 - t * SPEED
    r = D.DIRS.index(D.YON) * 48
    trem = [0, 1, 0, -1][int(t * 33) % 4] if T_DOWN <= t < T_BREAK else 0
    lift = D.shell_lift(tf) if t < T_DOWN else 0
    sha = None
    if t >= 0.72:
        sha = (D.IDLE.crop((0, r, 48, r + 48)), 0, 0)
    elif t >= T_SHELL + 0.06:
        f = int(t * 10) % 6
        sha = (D.ODAK.crop((f * 48, r, f * 48 + 48, r + 48)), trem * D.TG, lift * D.TG)
    if not D.OYUN:
        k = G.smooth(t / 0.4)
        D.shadow(ground, 0, 0, G.lerp(23, 7, k), G.lerp(6, 3, k), 66)
    if t >= T_SHELL:
        shell = D.stage()
        for i, (im, tx, ty, an, rad) in enumerate(D.SHELL):
            if i >= 7 and tf > 1.07:
                continue
            if t >= T_OFF[i]:
                stone(back, front, i, t)
                continue
            sp = 1 + 0.10 * (1 - G.smooth((t - T_SHELL) / 0.2))
            D.put(shell, D.tone(im, 2) if T_OFF[i] - t < 0.035 else im, tx * sp + trem, ty * sp + lift)
        g = 1 - G.smooth((t - T_DOWN) / (T_BREAK - T_DOWN))
        if g > 0.12:
            shell = D.ember(shell, g)
        front.alpha_composite(shell)
    for k in D.ORDER:
        if k in D.SPIKE_T:
            t0, d = D.SPIKE_T[k]
            q = (tf - t0) / d
            if q <= 0:
                continue
            b = D.SEG[k].copy()
            b[D.SPK[k] > G.ease_out(q) * 1.01] = 0
            D.paste_cell(front, Image.fromarray(b, "RGBA"), 0, 0)
            continue
        t0, d, (dx, dy), soil = D.JOIN[k]
        q = (tf - t0) / d
        if q > 0:
            e = G.ease_out(q)
            D.paste_cell(front, Image.fromarray(D.SEG[k], "RGBA"), dx * (1 - e), dy * (1 - e), soil)
    for k, hx in D.HOLE_X.items():
        if hx is not None:
            on = (D.T_STOMP - sum(D.JOIN[k][:2])) / SPEED
            D.hole(ground, hx, 0, min(1.0, (t - on) / 0.05) * (1 - G.smooth((t - 0.55) / 0.4)), 9, 2)
    for c in CHIPS:
        u = t - c[0]
        if 0 <= u < 0.45:
            y = min(c[2] + c[4] * u + 95 * u * u * 2, max(c[2], 1))
            if u < 0.37 or int(u * 60) % 2:
                D.put(front, D.PEB[c[5]], c[1] + c[3] * u, y)
    return ground, back, sha, front


def frame(t, z=4):
    gir = D.render
    if t >= 0:
        D.render = render
    try:
        if t < 0:
            D.render = lambda _t: gir(D.T_STOMP + 1.2 + (_t + 1))
        return D.panel(t, z, 124, 104, (62, 82))
    finally:
        D.render = gir


def main():
    os.makedirs(D.OUT, exist_ok=True)
    ts = [-0.4 + i / 30 for i in range(int((0.4 + EXIT_LEN + 0.5) * 30))]
    rows = []
    for t in ts:
        W = []
        for d in D.DIRS:
            D.set_dir(d)
            W.append(frame(t, 3))
        im = Image.new("RGBA", (W[0].width * 2, W[0].height * 2))
        for i, w in enumerate(W):
            im.paste(w, (i % 2 * w.width, i // 2 * w.height))
        rows.append(im)
    D.save_gif(os.path.join(D.OUT, "donus.gif"), rows, 30)
    D.set_dir("down")
    keys = [0.0, 0.07, 0.13, 0.18, 0.23, 0.28, 0.34, 0.44, 0.53, 0.60, 0.68, 0.76, 0.86, 0.96, 1.08, 1.25]
    sh = Image.new("RGBA", (4 * 378, 4 * 318), (24, 18, 14, 255))
    for i, t in enumerate(keys):
        p = frame(t, 3)
        G.text(p, (6, -2), "%.2f sn" % t)
        sh.paste(p, ((i % 4) * 378 + 3, (i // 4) * 318 + 3))
    sh.convert("RGB").save(os.path.join(D.OUT, "donus_kareler.png"))


if __name__ == "__main__":
    main()
