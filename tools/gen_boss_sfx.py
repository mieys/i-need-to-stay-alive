import os
import subprocess
import sys
import wave

import imageio_ffmpeg
import numpy as np

SR = 44100
FF = imageio_ffmpeg.get_ffmpeg_exe()


def load(path):
    raw = subprocess.run([FF, "-v", "quiet", "-i", path, "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0


def rms_db(x, win=0.05):
    n = int(SR * win)
    if len(x) < n:
        return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)
    c = np.cumsum(np.concatenate([[0.0], x ** 2]))
    m = (c[n:] - c[:-n]) / n
    return 20 * np.log10(np.sqrt(m.max()) + 1e-12)


def onset(x, below_peak_db=24.0):
    n = int(SR * 0.005)
    env = np.array([np.sqrt(np.mean(x[i:i + n] ** 2) + 1e-12) for i in range(0, len(x) - n, n)])
    db = 20 * np.log10(env)
    thr = db.max() - below_peak_db
    i = int(np.argmax(db >= thr))
    return max(0, i * n - int(SR * 0.008))


def peak_time(x):
    n = int(SR * 0.02)
    env = np.array([np.sqrt(np.mean(x[i:i + n] ** 2) + 1e-12) for i in range(0, max(1, len(x) - n), n)])
    return float(np.argmax(env)) * 0.02


def shape(x, fade_in=0.004, fade_out=0.12, target_db=-8.0, peak_db=-1.0):
    x = x.copy()
    a = int(SR * fade_in)
    b = min(int(SR * fade_out), len(x) // 2)
    if a > 0:
        x[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    if b > 0:
        x[-b:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, b))
    x -= np.mean(x)
    g = 10 ** ((target_db - rms_db(x)) / 20)
    pk = np.abs(x).max() * g
    lim = 10 ** (peak_db / 20)
    if pk > lim:
        g *= lim / pk
    return x * g


def save(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    d = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


def cut(x, t0, t1):
    return x[int(t0 * SR):int(t1 * SR) if t1 else len(x)]


def main():
    desk = sys.argv[1]
    root = sys.argv[2]
    pk = os.path.join(desk, "Balkabağı kafa")
    mn = os.path.join(desk, "Minotour")
    boss = os.path.join(root, "assets", "audio", "boss")
    out = []

    def emit(rel, x):
        p = os.path.join(root, "assets", "audio", rel)
        save(p, x)
        out.append((rel, len(x) / SR, peak_time(x)))

    x = load(os.path.join(mn, "normal saldırı.mp3"))
    s = onset(x)
    emit("boss/minotaur_attack.wav", shape(cut(x, s / SR, s / SR + 0.65), fade_out=0.25))

    x = load(os.path.join(mn, "boynuz saldırısı sesi.mp3"))
    s = onset(x) / SR
    emit("boss/minotaur_horn.wav", shape(cut(x, s, 2.85), fade_out=0.6))

    x = load(os.path.join(mn, "boynuz saldırısı öncesi ses.mp3"))
    s = onset(x, 30.0) / SR
    emit("boss/minotaur_windup.wav", shape(cut(x, s, 2.6), fade_out=0.5))

    x = load(os.path.join(mn, "Minotaur walk.mp3"))
    stomps = [0.48, 2.11, 3.77, 5.41, 7.14, 8.81, 10.44, 12.08, 13.77, 15.42, 17.08, 18.74]
    for i, t in enumerate(stomps):
        seg = cut(x, t - 0.06, t + 0.5)
        s = onset(seg) / SR
        emit("boss/minotaur_step_%d.wav" % (i + 1), shape(cut(seg, s, s + 0.42), fade_out=0.2, target_db=-10.0))

    for i, name in enumerate(["yodguard-fire-magic-3-378640.mp3", "yodguard-fire-magic-4-378637.mp3",
                              "yodguard-fire-magic-5-378639.mp3", "yodguard-fire-magic-6-378641.mp3"]):
        x = load(os.path.join(pk, "ateş topu salvoları", name))
        s = onset(x) / SR
        emit("boss/balkabagi_ates_%d.wav" % (i + 1), shape(cut(x, s, s + 0.95), fade_out=0.3))

    for i, name in enumerate(["universfield-fast-swoosh-04-192899.mp3", "universfield-fast-swoosh-05-192895.mp3"]):
        x = load(os.path.join(pk, "Balkabağı rush", name))
        s = onset(x, 40.0) / SR
        emit("boss/balkabagi_atilis_%d.wav" % (i + 1), shape(cut(x, s, s + 1.1), fade_out=0.35))

    x = load(os.path.join(pk, "Balkabağı summon", "book_open.wav"))
    s = onset(x, 30.0) / SR
    emit("boss/balkabagi_kitap.wav", shape(cut(x, s, None), fade_out=0.12))
    x = load(os.path.join(pk, "Balkabağı summon", "broom_sweep_1.wav"))
    s = onset(x, 30.0) / SR
    emit("boss/balkabagi_supurge.wav", shape(cut(x, s, None), fade_out=0.1))
    x = load(os.path.join(pk, "Balkabağı summon", "phatphrogstudio-lich-demonic-voice-come-closer-502312.mp3"))
    s = onset(x, 30.0) / SR
    emit("boss/balkabagi_ses.wav", shape(cut(x, s, 2.65), fade_out=0.3))

    x = load(os.path.join(pk, "Balkabağı ölüm", "dragon-studio-halloween-ghost-whisper-410557.mp3"))
    s = onset(x, 40.0) / SR
    emit("creature_death/balkabagi_1.wav", shape(cut(x, s, 2.3), fade_out=0.4))

    x = load(os.path.join(pk, "Balkağı doğum ses", "Balkabagı doğum.mp3"))
    emit("events/balkabagi_birth.wav", shape(cut(x, 0.0, 6.2), fade_in=0.02, fade_out=1.4))

    x = load(os.path.join(pk, "idle", "Balkağı idle.mp3"))
    s = onset(x, 40.0) / SR
    emit("creature_ambient/balkabagi_1.wav", shape(cut(x, s, 7.15), fade_in=0.05, fade_out=0.5))

    for rel, dur, pt in out:
        print("%-36s %.2fs peak %.2fs" % (rel, dur, pt))


if __name__ == "__main__":
    main()
