import os, subprocess, sys, wave
import numpy as np
import imageio_ffmpeg

FF = imageio_ffmpeg.get_ffmpeg_exe()
RATE = 44100
ROOT = sys.argv[1]
SRC = sys.argv[2] if len(sys.argv) > 2 else r"C:\Users\perva\Desktop\ses"
OUT_DEATH = os.path.join(ROOT, "assets", "audio", "creature_death")
OUT_AMB = os.path.join(ROOT, "assets", "audio", "creature_ambient")
KEEP = {"minotaur_1.wav"}
TARGET_LUFS = -15.0

IB1 = "iblis/rasgele çıkaracağı ses parçaları ve sonlara doğru bazıları ölüm sesi .mp3"
IB2 = "iblis/rasgele çıkaracağı sesler ve ölüm sesleri.mp3"
RAT = "rat/ölmeye benzer sesler kırpılmalı.mp3"
ZD = "zombie/ölme.mp3"
ZR1 = "zombie/random çıkaracağı ses.mp3"

DEATH = [
    ("agac", "ağaç/ölme 2.mp3", None), ("agac", "ağaç/ölme.mp3", None),
    ("bitki", "bitki/ölme.mp3", None),
    ("demon", "demon/ölme.mp3", None),
    ("goblin", "Goblin/ölme.mp3", None), ("goblin", "Goblin/ölme 2 .mp3", (0.58, None)),
    ("golem", "Golem/ölme.ogg", None),
    ("hayalet", "Hayalet/ölme.mp3", None),
    ("iblis", IB1, (6.29, 6.87)), ("iblis", IB1, (7.29, 7.96)), ("iblis", IB1, (8.39, 8.99)),
    ("iblis", IB2, (13.18, 14.50)), ("iblis", IB2, (15.23, 16.54)), ("iblis", IB2, (16.94, 18.45)), ("iblis", IB2, (18.99, 20.37)),
    ("iskelet", "iskelet ve lich/ölme.mp3", None), ("iskelet", "iskelet ve lich/ölme 2.mp3", None), ("iskelet", "iskelet ve lich/ölme 3.mp3", None),
    ("mantar", "Mantar/ölme.mp3", None), ("mantar", "Mantar/ölme 1.mp3", None),
    ("ork", "ork/ölme.mp3", None),
    ("pelte1", "Pelteler/Pelte1.mp3", None),
    ("pelte2", "Pelteler/Pelte2 (1).mp3", None), ("pelte2", "Pelteler/Pelte2 (2).mp3", None),
    ("pelte3", "Pelteler/Pelte3 (1).ogg", None), ("pelte3", "Pelteler/Pelte3 (2).ogg", None),
    ("rat", RAT, (0.35, 0.47)), ("rat", RAT, (1.39, 1.58)), ("rat", RAT, (2.04, 2.15)),
    ("rontgen", "rontgen/ölme.mp3", (0.0, 1.69)),
    ("slime", "Slime/ölme.mp3", None), ("slime", "Slime/ölme 2.mp3", None),
    ("vampire", "Vampire/ölme 1.mp3", None), ("vampire", "Vampire/ölme 2.mp3", None),
    ("zombie", ZD, (6.09, 7.88)), ("zombie", ZD, (4.50, 5.35)), ("zombie", ZD, (3.71, 4.16)),
]

AMBIENT = [
    ("hayalet", "Hayalet/rasgele çıkaracağı sesler.wav", None),
    ("iblis", IB1, (0.15, 2.11)), ("iblis", IB1, (2.30, 3.18)),
    ("iblis", IB2, (0.20, 0.92)), ("iblis", IB2, (1.51, 2.29)), ("iblis", IB2, (2.85, 3.90)), ("iblis", IB2, (4.50, 5.71)),
    ("iblis", IB2, (6.26, 7.05)), ("iblis", IB2, (7.67, 8.40)), ("iblis", IB2, (9.03, 9.75)), ("iblis", IB2, (10.34, 11.08)),
    ("iblis", IB2, (11.72, 12.43)),
    ("vampire", "Vampire/random çıkaracağı ses.mp3", None), ("vampire", "Vampire/random çıkaracağı ses 2.mp3", None),
    ("zombie", "zombie/random çıkaracağı ses 2.mp3", None),
    ("zombie", ZR1, (0.10, 1.20)), ("zombie", ZR1, (1.68, 2.71)), ("zombie", ZR1, (3.11, 3.90)),
    ("zombie", ZR1, (4.38, 7.07)), ("zombie", ZR1, (7.32, 8.07)),
]

_cache = {}


def load(rel):
    if rel not in _cache:
        raw = subprocess.run([FF, "-v", "error", "-i", os.path.join(SRC, rel), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                             capture_output=True, check=True).stdout
        a = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
        _cache[rel] = a - a.mean()
    return _cache[rel]


def env_db(a, ref, win=0.01):
    w = int(win * RATE)
    n = max(1, len(a) // w)
    e = np.sqrt(np.mean(a[: n * w].reshape(n, w) ** 2, axis=1) + 1e-12)
    return 20 * np.log10(e / ref), w


def cut(a, rng):
    s = 0 if rng is None else int(rng[0] * RATE)
    e = len(a) if rng is None or rng[1] is None else int(rng[1] * RATE)
    part = a[s:e]
    ref = np.abs(part).max()
    db, w = env_db(part, ref)
    on = np.nonzero(db > -40)[0]
    i0 = max(0, on[0] * w - int(0.015 * RATE))
    i1 = (on[-1] + 1) * w
    if rng is not None and rng[1] is not None:
        tail = a[e: e + int(0.6 * RATE)]
        tdb, tw = env_db(tail, ref)
        quiet = np.nonzero(tdb < -48)[0]
        i1 = len(part) + (quiet[0] * tw if len(quiet) else len(tail))
        part = np.concatenate([part, tail])
    else:
        on2 = np.nonzero(db > -50)[0]
        i1 = max(i1, (on2[-1] + 1) * w)
    return part[i0:i1].copy()


def biquad(b, a, x):
    y = np.zeros(len(x))
    x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        xi = x[i]
        yi = b[0] * xi + b[1] * x1 + b[2] * x2 - a[1] * y1 - a[2] * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def kweight(x):
    k = np.tan(np.pi * 1681.974450955533 / RATE)
    q = 0.7071752369554196
    vh = 10 ** (3.999843853973347 / 20.0)
    vb = vh ** 0.4996667741545416
    a0 = 1.0 + k / q + k * k
    y = biquad([(vh + vb * k / q + k * k) / a0, 2.0 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
               [1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0], x)
    k = np.tan(np.pi * 38.13547087602444 / RATE)
    q = 0.5003270373238773
    a0 = 1.0 + k / q + k * k
    return biquad([1.0, -2.0, 1.0], [1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0], y)


def loudness(x):
    y = kweight(x)
    w, h = int(0.4 * RATE), int(0.1 * RATE)
    if len(y) < w:
        y = np.concatenate([y, np.zeros(w - len(y))])
    ms = max(np.mean(y[i:i + w] ** 2) for i in range(0, len(y) - w + 1, h))
    return -0.691 + 10 * np.log10(ms + 1e-12)


def limit(a, ceil_db=-1.0):
    ceil = 10 ** (ceil_db / 20.0)
    look = int(0.003 * RATE)
    need = np.minimum(1.0, ceil / (np.abs(a) + 1e-12))
    m = np.lib.stride_tricks.sliding_window_view(np.concatenate([need, np.ones(look)]), look + 1).min(axis=1)
    avg = np.convolve(np.concatenate([np.ones(look - 1), m]), np.ones(look) / look, "valid")
    rc = np.exp(-1.0 / (0.08 * RATE))
    g = np.empty(len(a))
    prev = 1.0
    for i in range(len(a)):
        prev = min(avg[i], prev + (1.0 - prev) * (1.0 - rc))
        g[i] = prev
    return a * g


def finish(a):
    a = a * 10 ** ((TARGET_LUFS - loudness(a)) / 20.0)
    a = limit(a)
    for _ in range(2):
        miss = TARGET_LUFS - loudness(a)
        if miss < 0.3:
            break
        a = limit(a * 10 ** (miss / 20.0))
    fi = int(0.004 * RATE)
    fo = min(int(0.07 * RATE), len(a) // 4)
    a[:fi] *= np.linspace(0, 1, fi)
    a[-fo:] *= np.linspace(1, 0, fo) ** 2
    return a


def save(path, a):
    pcm = (np.clip(a, -1, 1) * 32767).astype(np.int16).tobytes()
    with wave.open(path, "wb") as wv:
        wv.setnchannels(1)
        wv.setsampwidth(2)
        wv.setframerate(RATE)
        wv.writeframes(pcm)
    pk = 20 * np.log10(np.abs(a).max())
    print("%-48s %.2fs pk=%.1f lufs=%.1f" % (os.path.relpath(path, ROOT), len(a) / RATE, pk, loudness(a)))


def build(out_dir, spec):
    os.makedirs(out_dir, exist_ok=True)
    count = {}
    for key, rel, rng in spec:
        count[key] = count.get(key, 0) + 1
        name = "%s_%d.wav" % (key, count[key])
        assert name not in KEEP
        save(os.path.join(out_dir, name), finish(cut(load(rel), rng)))


build(OUT_DEATH, DEATH)
build(OUT_AMB, AMBIENT)
