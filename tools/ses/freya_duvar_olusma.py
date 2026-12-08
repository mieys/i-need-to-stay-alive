import subprocess
import sys
import wave

import imageio_ffmpeg
import numpy as np

SR = 44100
PITCH = 1.45
LOW_SHELF_HZ, LOW_SHELF_DB = 110.0, -5.0
EDGE_FADE = 0.02
PEAK_RMS_DB = -11.0
PEAK_LIMIT_DB = -1.0


def decode(path):
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", path, "-af",
           f"aresample=48000,asetrate={int(48000 * PITCH)},aresample={SR}:filter_size=64",
           "-f", "f32le", "-ac", "2", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def spectral(x, gain):
    n = len(x) + SR
    f = np.fft.rfftfreq(n, 1.0 / SR)
    return np.fft.irfft(np.fft.rfft(x, n, axis=0) * gain(f)[:, None], n, axis=0)[:len(x)]


def max_rms(x, win=2205):
    p = np.convolve((x ** 2).mean(1), np.ones(win) / win, "valid")
    return float(np.sqrt(p.max()))


def main(src, dst):
    x = decode(src)
    t = np.arange(len(x)) / SR
    shelf = 10.0 ** (LOW_SHELF_DB / 20.0)
    y = spectral(x, lambda f: shelf + (1.0 - shelf) * (f ** 4 / (f ** 4 + LOW_SHELF_HZ ** 4)))
    y *= np.clip(t / 0.003, 0.0, 1.0)[:, None]
    y *= np.clip((t[-1] - t) / EDGE_FADE, 0.0, 1.0)[:, None]
    g = min(10.0 ** (PEAK_RMS_DB / 20.0) / max_rms(y), 10.0 ** (PEAK_LIMIT_DB / 20.0) / np.abs(y).max())
    y *= g
    with wave.open(dst, "wb") as w_out:
        w_out.setnchannels(2)
        w_out.setsampwidth(2)
        w_out.setframerate(SR)
        w_out.writeframes(np.round(y * 32767.0).astype("<i2").tobytes())
    print("sure %.2f tepe %.1f dB  50ms rms %.1f dB" % (len(y) / SR, 20 * np.log10(np.abs(y).max()), 20 * np.log10(max_rms(y))))


main(sys.argv[1], sys.argv[2])
