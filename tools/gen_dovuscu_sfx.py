import os
import subprocess
import wave

import imageio_ffmpeg
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "pet_kaynak", "dovuscu_kedi", "vuruslar.mp3")
OUT = os.path.join(ROOT, "assets", "audio", "pets", "dovuscu")
SR = 44100
PEAK = 10 ** (-2.0 / 20)
HIGHPASS_HZ = 45.0
FADE_IN = 0.002
LEAD = 0.004
ONSET_DB = -22.0

CUTS = {
    "yumruk_1": (3.05, 3.45, 0.17),
    "yumruk_2": (4.95, 5.40, 0.18),
    "seri": (17.11, 17.24, 0.07),
    "alt_tekme": (8.68, 9.18, 0.22),
    "yan_tekme": (2.04, 2.65, 0.23),
    "donus_tekme": (6.75, 7.20, 0.24),
    "kuyruk": (0.20, 0.65, 0.24),
    "ucan_tekme": (12.25, 12.70, 0.28),
    "bitirici": (10.40, 10.90, 0.34),
}


def decode():
    raw = subprocess.run(
        [imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", SRC, "-f", "f32le", "-ac", "1", "-ar", str(SR),
         "-af", "highpass=f=%d:poles=2" % HIGHPASS_HZ, "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def cut(x, start, end, length):
    s = x[int(start * SR):int(end * SR)]
    onset = int(np.argmax(np.abs(s) > np.abs(s).max() * 10 ** (ONSET_DB / 20)))
    onset = max(0, onset - int(LEAD * SR))
    s = s[onset:onset + int(length * SR)].copy()
    fi = int(FADE_IN * SR)
    s[:fi] *= np.linspace(0.0, 1.0, fi)
    fo = int(len(s) * 0.4)
    s[-fo:] *= np.linspace(1.0, 0.0, fo) ** 2
    return s * (PEAK / np.abs(s).max())


def main():
    x = decode()
    os.makedirs(OUT, exist_ok=True)
    for name, (start, end, length) in CUTS.items():
        s = cut(x, start, end, length)
        path = os.path.join(OUT, "kedi_%s.wav" % name)
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes((s * 32767).astype(np.int16).tobytes())
        print(name, "%.3f s, tepe %.0f ms" % (len(s) / SR, np.argmax(np.abs(s)) / SR * 1000))


if __name__ == "__main__":
    main()
