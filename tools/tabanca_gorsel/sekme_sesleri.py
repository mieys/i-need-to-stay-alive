import subprocess, sys, wave
import numpy as np, imageio_ffmpeg
FF = imageio_ffmpeg.get_ffmpeg_exe(); R = 44100
D = sys.argv[1].rstrip("/") + "/"; OUT = "assets/audio/gun/sekme/"
LONG = "Auto Bullets Flyby - Short - Free Sound Effects.mp3"
CUTS = [(LONG, 2.02, 2.27, .012, .05), (LONG, 2.545, 2.70, .006, .06), (LONG, 3.02, 3.72, .015, .30),
        ("freesound_community-080884_bullet-hit-39872.mp3", .05, .80, .002, .30),
        ("freesound_community-080998_bullet-hit-39870.mp3", .045, .58, .002, .15)]


def load(p):
    r = subprocess.run([FF, "-v", "error", "-i", p, "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(r, np.float32).astype(float)


def loud(x):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); f *= q / np.sqrt(q * q + 250.0 ** 2)
    y = np.fft.irfft(f, len(x)); h = 1323
    return 20 * np.log10(max(np.sqrt(np.mean(y[i:i + h] ** 2)) for i in range(0, max(1, len(y) - h), 441)) + 1e-9)


if __name__ == "__main__":
    for i in range(1, 8):
        print("isabet", i, round(loud(load(f"assets/audio/tabanca_hit_{i}.mp3")), 1))
    for k, (f, a, b, fi, fo) in enumerate(CUTS, 1):
        x = load(D + f)[int(a * R):int(b * R)].copy(); n, m = int(fi * R), int(fo * R)
        x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 2
        g = min(10 ** ((-15.0 - loud(x)) / 20), .89 / abs(x).max()); x *= g
        with wave.open(f"{OUT}sekme_{k}.wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
        print(k, "sn", round(len(x) / R, 2), "kazanc dB", round(20 * np.log10(g), 1), "yukseklik", round(loud(x), 1), "tepe", round(abs(x).max(), 2))
