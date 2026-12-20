import subprocess
import sys
import wave

import imageio_ffmpeg
import numpy as np

SR = 44100
BURST_SRC = 6.385
FIRE_T = 0.45
DURATION = 8.0
LOOP_FROM, LOOP_TO, XFADE = 10.0, 8.0, 0.5
END_FADE = 0.3
PEAK_LIMIT_DB = -1.0


def decode(path):
    cmd = [imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def rms(x):
    return float(np.sqrt((x ** 2).mean()))


def main(src, ref, dst):
    x = decode(src)
    a0 = int(round((BURST_SRC - FIRE_T) * SR))
    a1 = int(round(LOOP_FROM * SR))
    b0 = int(round(LOOP_TO * SR))
    xf = int(round(XFADE * SR))
    n = int(round(DURATION * SR))
    seg_a = x[a0:a1]
    seg_b = x[b0:b0 + n - (len(seg_a) - xf)]
    t = np.linspace(0.0, np.pi / 2.0, xf)[:, None]
    mid = seg_a[-xf:] * np.cos(t) + seg_b[:xf] * np.sin(t)
    y = np.concatenate([seg_a[:-xf], mid, seg_b[xf:]])[:n]
    fade = int(END_FADE * SR)
    y[-fade:] *= (0.5 + 0.5 * np.cos(np.linspace(0.0, np.pi, fade)))[:, None]
    r = decode(ref)
    lo, hi = int(FIRE_T * SR), int(7.0 * SR)
    y *= min(rms(r[lo:hi]) / rms(y[lo:hi]), 10.0 ** (PEAK_LIMIT_DB / 20.0) / np.abs(y).max())
    with wave.open(dst, "wb") as w_out:
        w_out.setnchannels(2)
        w_out.setsampwidth(2)
        w_out.setframerate(SR)
        w_out.writeframes(np.round(y * 32767.0).astype("<i2").tobytes())
    print("sure %.3f tepe %.1f dB  ort rms %.1f dB" % (len(y) / SR, 20 * np.log10(np.abs(y).max()), 20 * np.log10(rms(y[lo:hi]))))


main(sys.argv[1], sys.argv[2], sys.argv[3])
