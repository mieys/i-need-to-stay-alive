import glob, os, subprocess, sys, wave
import numpy as np
import imageio_ffmpeg

FF = imageio_ffmpeg.get_ffmpeg_exe()
RATE = 44100
ROOT = sys.argv[1]
DESK = r"C:\Users\perva\Desktop"


def load(path):
    raw = subprocess.run([FF, "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def find(pattern):
    hits = glob.glob(os.path.join(DESK, pattern))
    assert len(hits) == 1, (pattern, hits)
    return hits[0]


def norm(a, peak_db):
    return a * (10 ** (peak_db / 20.0) / np.abs(a).max())


def fade(a, in_s, out_s):
    a = a.copy()
    i, o = int(in_s * RATE), int(out_s * RATE)
    a[:i] *= np.linspace(0, 1, i)
    a[-o:] *= np.linspace(1, 0, o) ** 2
    return a


def save(rel, a):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    assert not os.path.exists(path), path
    pcm = (np.clip(a, -1, 1) * 32767).astype(np.int16).tobytes()
    if path.endswith(".wav"):
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm)
    else:
        subprocess.run([FF, "-v", "error", "-f", "s16le", "-ac", "1", "-ar", str(RATE), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", path], input=pcm, check=True)
    act = a[np.abs(a) > np.abs(a).max() * 0.02]
    print("%-42s %.2fs rms=%.1f" % (rel, len(a) / RATE, 20 * np.log10(np.sqrt(np.mean(act ** 2)))))


def onset(a, db_below):
    return int(np.argmax(np.abs(a) > np.abs(a).max() * 10 ** (-db_below / 20.0)))


def tail_end(a, db_below):
    return len(a) - int(np.argmax(np.abs(a[::-1]) > np.abs(a).max() * 10 ** (-db_below / 20.0)))


for name, pattern in [("q_citirti_1", "matthew  Q ç*.mp3"), ("q_citirti_2", "matthew Q ç*.mp3")]:
    a = load(find(pattern))
    a = a[max(0, onset(a, 30) - 200):tail_end(a, 34)]
    save("assets/audio/matthew/%s.wav" % name, norm(fade(a, 0.004, 0.12), -1.0))

a = load(find("matthew Q vuru*.mp3"))
save("assets/audio/matthew/q_savurma.wav", norm(fade(a[int(0.075 * RATE):int(0.212 * RATE)], 0.004, 0.03), -1.0))
save("assets/audio/matthew/q_vurus.wav", norm(fade(a[int(0.203 * RATE):tail_end(a, 40)], 0.002, 0.05), -1.0))

a = load(find("*asas* at*.mp3"))
part = a[int(2.5 * RATE):int(6.9 * RATE)]
x = int(0.35 * RATE)
t = np.linspace(0, np.pi / 2, x)
loop = part[:-x].copy()
loop[:x] = part[:x] * np.sin(t) + part[-x:] * np.cos(t)
save("assets/audio/lightning/isin_dongu.ogg", norm(loop, -1.5))

a = load(find("*asas* s*rama.mp3"))
hop = RATE // 100
rms = np.array([np.sqrt(np.mean(a[i:i + hop] ** 2)) for i in range(0, len(a) - hop, hop)])
thr = rms.max() * 10 ** (-24 / 20.0)
events = []
i = 0
while i < len(rms):
    if rms[i] > thr:
        start = i * hop
        seg = a[max(0, start - hop):start + int(0.55 * RATE)]
        body = np.sqrt(np.mean(seg[:int(0.3 * RATE)] ** 2))
        events.append((body, start / RATE, seg))
        i += 90
    else:
        i += 1
events.sort(key=lambda e: -e[0])
chosen = sorted(events[:5], key=lambda e: e[1])
print("olay sayisi", len(events), "secilen sn:", [round(e[1], 2) for e in chosen])
for k, (_, _, seg) in enumerate(chosen):
    seg = seg[max(0, onset(seg, 26) - 220):]
    seg = fade(seg, 0.005, 0.18)
    seg = seg * (10 ** (-17.0 / 20.0) / np.sqrt(np.mean(seg[:int(0.3 * RATE)] ** 2)))
    peak = np.abs(seg).max()
    if peak > 0.89:
        seg = np.tanh(seg / 0.89) * 0.89 if False else seg * (0.89 / peak)
    save("assets/audio/lightning/sicrama_%d.wav" % (k + 1), seg)
