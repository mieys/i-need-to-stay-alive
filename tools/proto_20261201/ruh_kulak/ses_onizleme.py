# Ruh Kıymığı kulağı sayaç sesi ÖNİZLEMESİ (oyuna bağlı DEĞİL): hud_soul_tab.gd tick_plan ile AYNI dizi - events/crystal_collect.wav
# yalnız perdesi kaydırılarak (Godot pitch_scale gibi yeniden örnekleme, süre de kısalır) aynı aralık ve dB ile üst üste konur. Sentez YOK.
#   python -I tools/proto_20261201/ruh_kulak/ses_onizleme.py   -> out/ses/sure_2.wav, kademe_7.wav, toplu_22.wav
import os, wave
import numpy as np
import miniaudio

ROOT = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.abspath(os.path.join(ROOT, "..", "..", ".."))
SR = 44100
ROLL_SEC = 0.7
SCALE = [0, 2, 4, 5, 7, 9, 11]
TICK_MIN, TICK_MAX, GAP_MIN = 2, 8, 0.075
TICK_DB, FINAL_DB = -11.0, -7.0

src = os.path.join(PROJ, "assets", "audio", "events", "crystal_collect.wav")
d = miniaudio.decode(open(src, "rb").read(), output_format=miniaudio.SampleFormat.FLOAT32, nchannels=2, sample_rate=SR)
base = np.array(d.samples, dtype=np.float32).reshape(-1, 2)


def pitched(semi):
    r = 2.0 ** (semi / 12.0)
    n = int(len(base) / r)
    x = np.arange(n) * r
    out = np.empty((n, 2), dtype=np.float32)
    for c in range(2):
        out[:, c] = np.interp(x, np.arange(len(base)), base[:, c])
    return out


def plan(amount):
    n = max(TICK_MIN, min(TICK_MAX, amount))
    return [(SCALE[i], TICK_DB) for i in range(n - 1)] + [(12, FINAL_DB)]


def render(amount, name):
    p = plan(amount)
    gap = max(GAP_MIN, ROLL_SEC / len(p))
    total = int((gap * len(p) + 0.8) * SR)
    mix = np.zeros((total, 2), dtype=np.float32)
    for i, (semi, db) in enumerate(p):
        s = pitched(semi) * (10.0 ** (db / 20.0))
        o = int(i * gap * SR)
        mix[o:o + len(s)] += s[: total - o]
    peak = float(np.abs(mix).max())
    if peak > 0.98:  # yalnız ölçekle (tanh/doyurma YOK)
        mix *= 0.98 / peak
    out_dir = os.path.join(ROOT, "out", "ses")
    os.makedirs(out_dir, exist_ok=True)
    pcm = (mix * 32767).astype(np.int16)
    with wave.open(os.path.join(out_dir, name), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(name, len(p), "tik", f"{gap*1000:.0f} ms aralik", f"tepe {peak:.2f}")


render(2, "sure_2.wav")
render(7, "kademe_7.wav")
render(22, "toplu_22.wav")
