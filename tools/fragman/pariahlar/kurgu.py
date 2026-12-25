"""18 pariahin karelerinden (hepsi.sh) tek tek klipleri ve toplu gecisi kurar.

    python tools/fragman/pariahlar/kurgu.py [kare_koku] [17,5]   (ikinci: yalniz bu idlerin klipleri yenilenir, toplu hep kurulur)

Cikis: out/NN_Ad.mp4 (tam klip, sesli), out/pariahlar_toplu.mp4 (yazili), out/pariahlar_toplu_yazisiz.mp4
"""
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import trailer_build as tb

FF = imageio_ffmpeg.get_ffmpeg_exe()
OUT = os.path.join(HERE, "out")
KOK = sys.argv[1] if len(sys.argv) > 1 else os.path.join(tempfile.gettempdir(), "pariah_kare")
VF = "scale=in_range=pc:out_range=tv,format=yuv420p"
X264 = ["-c:v", "libx264", "-preset", "medium", "-pix_fmt", "yuv420p", "-color_range", "tv", "-r", "30", "-threads", "3"]
AAC = ["-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2"]
ADLAR = {1: "Talon", 2: "Oakley", 3: "Matthew", 4: "Lyra", 5: "Felix", 7: "Aldric", 8: "Elara", 9: "Flint", 10: "Seraphine",
         11: "Morgana", 12: "Ulric", 13: "Damian", 14: "Hadime", 15: "Hazel", 16: "Freya", 17: "Bram", 18: "Arashi-Ken", 19: "Pixie"}
SIRA = [1, 7, 14, 10, 5, 8, 11, 18, 12, 15, 2, 9, 4, 13, 3, 17, 16, 19]
# id: (yuva, basistan kac sn sonra basla) - toplu videoda her karakterin gorunecegi an
AN = {1: ("skill", 0.0), 2: ("skill3", 0.2), 3: ("skill3", 0.2), 4: ("skill3", 0.2), 5: ("skill2", -0.2), 7: ("skill3", 0.1),
      8: ("skill", 0.0), 9: ("skill3", 0.1), 10: ("skill3", 0.1), 11: ("skill3", 0.3), 12: ("skill3", 0.6), 13: ("skill3", 0.2),
      14: ("skill3", 0.2), 15: ("skill3", 0.1), 16: ("skill3", 0.3), 17: ("skill2", -0.45), 18: ("skill3", 0.3), 19: ("skill3", 0.2)}
PARCA = 1.2
YAZI = "Pick from *18 pariahs*"


def kos(cmd):
    r = subprocess.run([FF, "-y", "-loglevel", "error"] + cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode:
        raise SystemExit(r.stderr)


def klip(id_):
    d = os.path.join(KOK, "%02d" % id_)
    o = json.load(open(os.path.join(d, "olay.json"), encoding="utf-8"))
    sure = o["kare"] / 30.0
    n = SIRA.index(id_) + 1
    dst = os.path.join(OUT, "%02d_%s.mp4" % (n, ADLAR[id_]))
    giris = ["-framerate", "30", "-i", os.path.join(d, "f_%04d.jpg"), "-i", os.path.join(d, "ses.wav")]
    af = "loudnorm=I=-17:TP=-1.5:LRA=11,afade=t=in:d=0.06,afade=t=out:st=%.3f:d=0.15,aresample=48000,apad" % (sure - 0.15)
    kos(giris + ["-vf", VF, "-af", af, "-t", "%.4f" % sure, "-crf", "17"] + X264 + AAC + ["-movflags", "+faststart", dst])
    yuva, kay = AN[id_]
    bas = round(min(max(0.0, o["olay"][yuva] + kay), sure - PARCA) * 30) / 30.0
    par = os.path.join(KOK, "parca_%02d.mov" % id_)
    af2 = "loudnorm=I=-17:TP=-1.5:LRA=11,aresample=48000,atrim=%.4f:%.4f,asetpts=PTS-STARTPTS,afade=t=in:d=0.03,afade=t=out:st=%.3f:d=0.08,apad" % (
        bas, bas + PARCA, PARCA - 0.08)
    kare = round(PARCA * 30)
    kos(giris + ["-vf", "trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS,%s" % (round(bas * 30), round(bas * 30) + kare, VF), "-af", af2,
                 "-t", "%.4f" % PARCA, "-crf", "10"] + X264 + ["-c:a", "pcm_s16le", "-ar", "48000", "-ac", "2", par])
    return par


def main():
    os.makedirs(OUT, exist_ok=True)
    with ThreadPoolExecutor(3) as ex:
        list(ex.map(klip, [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else SIRA))
    liste = os.path.join(KOK, "liste.txt")
    with open(liste, "w", encoding="utf-8") as f:
        for i in SIRA:
            f.write("file '%s'\n" % os.path.join(KOK, "parca_%02d.mov" % i).replace("\\", "/"))
    yazi = os.path.join(KOK, "yazi.png")
    tb.caption_frame({"text": YAZI, "size": 6, "pos": "alt"}).save(yazi)
    ham = ["-f", "concat", "-safe", "0", "-i", liste]
    son = ["-crf", "16"] + X264 + AAC + ["-movflags", "+faststart"]
    top = PARCA * len(SIRA)
    isler = [
        ham + son + [os.path.join(OUT, "pariahlar_toplu_yazisiz.mp4")],
        ham + ["-loop", "1", "-framerate", "30", "-t", "%.3f" % top, "-i", yazi, "-filter_complex",
               "[1:v]format=rgba,fade=t=in:d=0.3:alpha=1[y];[0:v][y]overlay=0:0:format=auto,format=yuv420p[v]", "-map", "[v]", "-map", "0:a",
               "-t", "%.3f" % top] + son + [os.path.join(OUT, "pariahlar_toplu.mp4")],
    ]
    with ThreadPoolExecutor(2) as ex:
        list(ex.map(kos, isler))


if __name__ == "__main__":
    main()
