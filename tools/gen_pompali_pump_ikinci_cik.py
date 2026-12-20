# Pompalı şarjör sonu "çekiş" sesi (assets/audio/gun/reload/pompali_pump.wav), 2026-12-12.
# Kullanıcı: "şarjör doldurduktan sonraki çekiş sesi yanlış kırpılmış, sadece bir kere çik liyor; pompada çekip bırakınca 2 kez çik çik gelir".
# Neden: kullanıcının "pompalı tüfek şarjör sesi.mp3" dosyasının son pompası (3,33-3,74 sn) = kayma + TEK keskin tık (3,465) + tıksız bir sürtünme
# (3,575-3,71); bırakma tıkı kayıtta yok. Animasyon ise iki vuruş çizer (gun_reload_math.gd: geri ls+0.29, ileri ls+0.425; sesin anahtar anı 0.285).
# Çözüm: aynı kayıttan, dosyanın başındaki gerçek bir tıkı (0,1725-0,2175 sn) 0,285 sn'ye (ikinci vuruşa) bindirir; başka ses üretilmez.
# Kaynak masaüstünden okunur; yoksa tools/proto_20261113/sarjor/assets.js içine gömülü kopyadan çıkarılır.
# Kullanım (proje kökünden): python -I tools/gen_pompali_pump_ikinci_cik.py
import base64, os, re, subprocess, tempfile, wave
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC_NAME = "pompalı tüfek şarjör sesi.mp3"
OUT = os.path.join(ROOT, "assets", "audio", "gun", "reload", "pompali_pump.wav")
SR = 44100
PUMP_A, PUMP_B = 3.33, 3.715      # mevcut kesit (sondaki sessizlik atıldı)
CLICK_A, CLICK_B = 0.1725, 0.2175  # dosya başındaki tık (tepe ~0,011 sn sonra)
CLICK_PEAK_AT = 0.285              # kesit içinde ikinci tık (sound_key_offset)
CLICK_GAIN = 0.85


def source_path():
    p = os.path.join(os.path.expanduser("~"), "Desktop", SRC_NAME)
    if os.path.exists(p):
        return p
    js = open(os.path.join(ROOT, "tools", "proto_20261113", "sarjor", "assets.js"), encoding="utf-8").read()
    m = re.search(r'"s_pompali": "([^"]+)"', js)
    out = os.path.join(tempfile.mkdtemp(), "pompali_src.mp3")
    open(out, "wb").write(base64.b64decode(m.group(1)))
    return out


def decode(path, ff):
    raw = subprocess.run([ff, "-loglevel", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "s16le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0


def main():
    import imageio_ffmpeg
    x = decode(source_path(), imageio_ffmpeg.get_ffmpeg_exe())
    pump = x[int(PUMP_A * SR):int(PUMP_B * SR)].copy()
    click = x[int(CLICK_A * SR):int(CLICK_B * SR)].copy()
    fi = int(0.002 * SR)
    click[:fi] *= np.linspace(0.0, 1.0, fi)
    fo = int(0.012 * SR)
    click[-fo:] *= np.linspace(1.0, 0.0, fo)
    peak_in_click = int(np.argmax(np.abs(click)))
    start = int(CLICK_PEAK_AT * SR) - peak_in_click
    pump[start:start + len(click)] += click * CLICK_GAIN
    pump = pump - pump.mean()
    fi, fo = int(0.004 * SR), int(0.025 * SR)
    pump[:fi] *= np.linspace(0.0, 1.0, fi)
    pump[-fo:] *= np.linspace(1.0, 0.0, fo)
    pump *= (10 ** (-1.0 / 20.0)) / max(1e-6, np.abs(pump).max())
    with wave.open(OUT, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((pump * 32767.0).astype(np.int16).tobytes())
    print("pompali_pump %.3f sn, ikinci tık %.3f sn'de ->" % (len(pump) / SR, CLICK_PEAK_AT), OUT)


if __name__ == "__main__":
    main()
