# Parçalanma sesleri (madde 910): kullanıcının "Blood, Gore and Bones Sound Effects" dosyasını ses yüksekliğine göre kliplere böler
# -> assets/audio/gore/gore_NN.wav (mono 44,1 kHz, -3 dB tepe, 8 ms giriş / 40 ms çıkış yumuşatma) + ses_dinle.html.
# Kullanım: python ses_kes.py "<kaynak.m4a>"   (ffmpeg: imageio_ffmpeg paketi)
import json, os, subprocess, sys, tempfile, wave
import numpy as np
import imageio_ffmpeg

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'audio', 'gore')
HOP = 441


def envelope_db(x):
    n = len(x) // HOP
    return 20 * np.log10(np.array([np.sqrt(np.mean(x[i * HOP:(i + 1) * HOP] ** 2)) + 1e-9 for i in range(n)]))


def runs(mask, merge, min_len):
    out, i = [], 0
    while i < len(mask):
        if mask[i]:
            j = i
            while j < len(mask) and mask[j]:
                j += 1
            if out and i - out[-1][1] < merge:
                out[-1][1] = j
            else:
                out.append([i, j])
            i = j
        else:
            i += 1
    return [r for r in out if r[1] - r[0] >= min_len]


def main(src):
    tmp = os.path.join(tempfile.gettempdir(), 'gore_full.wav')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-hide_banner', '-loglevel', 'error', '-y', '-i', src, '-vn', '-ac', '1',
                    '-ar', '44100', tmp], check=True)
    w = wave.open(tmp)
    sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    db = envelope_db(x)
    segs = []
    for a, b in runs(db > db.max() - 40, 12, 12): ## -40 dB altı 0,12 sn boşluk = ayrı ses
        if (b - a) * HOP / sr < 2.5:
            segs.append([a * HOP, b * HOP])
            continue
        sub = runs(db[a:b] > db.max() - 26, 8, 10) ## uzun parça birden çok ses: -26 dB ile yeniden böl, kuyruk +0,15 sn
        for k, (s0, s1) in enumerate(sub):
            end = min(s1 + 15, sub[k + 1][0] if k + 1 < len(sub) else b - a)
            segs.append([(a + s0) * HOP, (a + end) * HOP])
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for k, (a, b) in enumerate(segs):
        a = max(0, a - int(0.01 * sr))
        y = x[a:b].copy()
        f, g = int(0.008 * sr), int(0.04 * sr)
        y[:f] *= np.linspace(0, 1, f)
        y[-g:] *= np.linspace(1, 0, g)
        y *= (10 ** (-3 / 20)) / max(1e-6, np.abs(y).max())
        name = 'gore_%02d.wav' % (k + 1)
        o = wave.open(os.path.join(OUT, name), 'wb')
        o.setnchannels(1)
        o.setsampwidth(2)
        o.setframerate(sr)
        o.writeframes((y * 32767).astype(np.int16).tobytes())
        o.close()
        rows.append((name, a / sr, len(y) / sr))
    html = ['<!DOCTYPE html><meta charset="utf-8"><title>Parçalanma sesleri</title>',
            '<style>body{font:15px sans-serif;background:#2b2f24;color:#eee;padding:16px}div{margin:6px 0}'
            'b{display:inline-block;width:70px}span{display:inline-block;width:170px;color:#bbb}</style>',
            '<h3>Parçalanma sesleri - uymayanların numarasını yaz</h3>']
    for k, (name, t0, d) in enumerate(rows):
        kind = 'parçalanma anı' if d >= 0.85 else 'çarpma / düşme'
        html.append('<div><b>%d</b><span>%.2f sn - %s</span><audio controls preload="none" src="../../../assets/audio/gore/%s">'
                    '</audio></div>' % (k + 1, d, kind, name))
    open(os.path.join(HERE, 'ses_dinle.html'), 'w', encoding='utf-8').write('\n'.join(html))
    print(len(rows), 'klip')


if __name__ == '__main__':
    main(sys.argv[1])
