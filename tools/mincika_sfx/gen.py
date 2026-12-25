import os, subprocess, wave
import numpy as np
import imageio_ffmpeg

FF = imageio_ffmpeg.get_ffmpeg_exe()
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "audio", "mincika")
FS = 44100


def load(name, tempo=1.0, pitch=1.0):
    cmd = [FF, "-loglevel", "error", "-i", os.path.join(HERE, name), "-ac", "1", "-ar", str(FS)]
    if tempo != 1.0 or pitch != 1.0:
        cmd += ["-af", "rubberband=tempo=%f:pitch=%f:transients=smooth:window=short" % (tempo, pitch)]
    return np.frombuffer(subprocess.run(cmd + ["-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)


def env(x, ms):
    k = np.hanning(int(FS * ms / 1000.0))
    return np.sqrt(np.convolve(x * x, k / k.sum(), "same"))


def cut(a, t, left, right, smooth, target, search):
    e = env(a, smooth)
    lo = max(0, int((t - search) * FS))
    p = lo + int(np.argmax(e[lo:int((t + search) * FS)]))
    i0, i1 = p - int(left * FS), p + int(right * FS)
    seg = np.array([a[i] if 0 <= i < len(a) else 0.0 for i in range(i0, i1)])
    n = len(seg)
    f_in, f_out = int(left * FS * 0.6), int(right * FS * 0.6)
    w = np.ones(n)
    w[:f_in] = 0.5 - 0.5 * np.cos(np.pi * np.arange(f_in) / f_in)
    w[n - f_out:] = 0.5 + 0.5 * np.cos(np.pi * np.arange(f_out) / f_out)
    seg *= w
    return level(seg, smooth, target)


def level(seg, smooth, target):
    seg = seg * target / env(seg, smooth).max()
    top = np.abs(seg).max()
    if top > 0.9:
        seg = np.where(np.abs(seg) > 0.6, np.sign(seg) * (0.6 + 0.35 * np.tanh((np.abs(seg) - 0.6) / 0.35)), seg)
    return seg


def save(name, seg, smooth):
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(FS)
        f.writeframes((np.clip(seg, -1, 1) * 32767).astype("<i2").tobytes())
    e = env(seg, smooth)
    print("%-10s sure %.3f  tepe %.4f  rms_tepe %.3f  tepe_genlik %.2f" % (name, len(seg) / FS, np.argmax(e) / FS, e.max(), np.abs(seg).max()))


os.makedirs(OUT, exist_ok=True)
SRC = "kaynak_savurus_donus.mp3"
raw = load(SRC)
for i, t in enumerate([1.521, 1.685, 2.671, 2.843, 3.019, 3.283]):
    save("donus_%d" % (i + 1), cut(raw, t, 0.045, 0.055, 20, 0.2, 0.02), 20)
for i, t in enumerate([0.345, 0.825]):
    save("savurus_%d" % (i + 1), cut(raw, t, 0.05, 0.09, 20, 0.2, 0.03), 20)

ST = 2.67
slow = load(SRC, 1.0 / ST, 0.85)
for i, t in enumerate([1.685, 2.671, 2.843, 3.019]):
    save("bosta_%d" % (i + 1), cut(slow, t * ST, 0.12, 0.15, 50, 0.2, 0.07), 50)
wide = load(SRC, 1.0 / 3.2, 0.95)
save("supurme", cut(wide, 0.825 * 3.2, 0.15, 0.22, 60, 0.2, 0.1), 60)
deep = load(SRC, 1.0 / 2.4, 0.75)
save("halka", cut(deep, 0.593 * 2.4, 0.11, 0.18, 50, 0.2, 0.08), 50)

hit = load("kaynak_vurus.mp3")
s = int(np.argmax(np.abs(hit) > 0.35 * np.abs(hit).max())) - int(0.003 * FS)
seg = hit[s:].copy()
seg[:60] *= np.linspace(0, 1, 60)
seg[-int(0.05 * FS):] *= np.linspace(1, 0, int(0.05 * FS))
seg *= 0.9 / np.abs(seg).max()
save("vurus", seg, 4)
print("vurus kaynakta baslangic %.3f sn" % (s / FS))
