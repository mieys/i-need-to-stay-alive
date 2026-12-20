import sys, wave, json, numpy as np

SR = 44100
src_boom, src_loop, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]


def load(p):
    w = wave.open(p, 'rb')
    n = w.getnframes(); ch = w.getnchannels()
    a = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float64) / 32768.0
    return a.reshape(-1, ch).mean(axis=1)


def save(p, m):
    m = np.clip(m, -1.0, 1.0)
    w = wave.open(p, 'wb')
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((m * 32767.0).astype(np.int16).tobytes())
    w.close()


def env_db(m, hop):
    n = len(m) // hop
    r = np.sqrt(np.mean(m[:n * hop].reshape(n, hop) ** 2, axis=1))
    return 20 * np.log10(r + 1e-9)


def highpass(m, fc=60.0):
    rc = 1.0 / (2 * np.pi * fc); dt = 1.0 / SR; al = rc / (rc + dt)
    y = np.zeros_like(m); prev_x = 0.0; prev_y = 0.0
    for i, x in enumerate(m):
        prev_y = al * (prev_y + x - prev_x); prev_x = x; y[i] = prev_y
    return y


def fade(m, fin, fout):
    m = m.copy()
    a = int(fin * SR); b = int(fout * SR)
    if a > 0:
        m[:a] *= np.linspace(0, 1, a) ** 2
    if b > 0:
        m[-b:] *= np.linspace(1, 0, b) ** 2
    return m


boom = highpass(load(src_boom))
hop = int(SR * 0.01)
db = env_db(boom, hop)

def cut_burst(t0, t1, max_len, tail=0.12):
    i0, i1 = int(t0 * 100), int(t1 * 100)
    seg = db[i0:i1]
    on = i0 + int(np.argmax(seg > -38))
    peak = on + int(np.argmax(db[on:i1]))
    end = peak
    while end < i1 and db[end] > -40:
        end += 1
    end = min(end, on + int(max_len * 100))
    s = max(0, on - 1) * hop
    e = min(len(boom), end * hop + int(tail * SR))
    loud = (end - on) / 100.0
    return boom[s:e], loud

clips = []
open_seg, _ = cut_burst(0.1, 1.4, 1.15, 0.0)
open_seg = fade(open_seg, 0.004, 0.3)
open_seg = open_seg / np.abs(open_seg).max() * 0.89
save(out_dir + '/ulti_acilis.wav', open_seg)

windows = [(3.1, 4.0), (5.1, 5.9), (6.8, 7.7), (8.45, 9.0), (9.7, 10.4), (10.85, 11.75), (12.55, 13.5), (14.1, 14.75)]
meta = []
for k, (a, b) in enumerate(windows):
    seg, loud = cut_burst(a, b, 0.75)
    seg = fade(seg, 0.003, 0.12)
    rms = np.sqrt(np.mean(seg ** 2))
    seg = seg * (0.12 / rms)
    pk = np.abs(seg).max()
    if pk > 0.89:
        seg = seg * (0.89 / pk)
    save(out_dir + '/ulti_kivilcim_%d.wav' % (k + 1), seg)
    meta.append((k + 1, round(len(seg) / SR, 3), round(loud, 2)))
print('open', round(len(open_seg) / SR, 3))
print(meta)

loop = highpass(load(src_loop))
s = int(0.15 * SR); e = int(49.6 * SR)
loop = loop[s:e]
xf = int(0.5 * SR)
head = loop[:xf].copy()
body = loop[xf:].copy()
ramp = np.linspace(0, 1, xf)
body[-xf:] = body[-xf:] * np.sqrt(1 - ramp) + head * np.sqrt(ramp)
rms = np.sqrt(np.mean(body ** 2))
body = body * (0.1 / rms)
pk = np.abs(body).max()
if pk > 0.95:
    body = body * (0.95 / pk)
save(out_dir + '/ulti_dongu_src.wav', body)
print('loop', round(len(body) / SR, 2), 'rms_db', round(20 * np.log10(np.sqrt(np.mean(body ** 2))), 1))
