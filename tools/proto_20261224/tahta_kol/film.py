import os, sys, glob, subprocess, bisect
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg
D = os.path.dirname(os.path.abspath(__file__)); O = os.path.join(D, "out")
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 26)
AD = {"0": "ŞİMDİKİ (ruhani el)", "a": "A  Mafsallı kol", "b": "B  Makaslı kol", "c": "C  Boğumlu kol"}
BIG = "mp4" in " ".join(sys.argv)
def load(who):
    r = {}
    for s in "0abc":
        fs = sorted(glob.glob(os.path.join(O, who + "_*", "s%s_*.png" % s)))
        if fs: r[s] = ([int(f[-9:-4]) for f in fs], fs)
    return r
def at(r, s, t):
    ts, fs = r[s]; i = max(0, min(len(ts) - 1, bisect.bisect_right(ts, t) - 1))
    im = Image.open(fs[i]).convert("RGB")
    return im.crop((120, 105, 400, 375)).resize((560, 540), 0) if BIG else im
def page(r, t, keys):
    a = [at(r, s, t) for s in keys]; w, h = a[0].size
    p = Image.new("RGB", (w * len(a) + 8 * (len(a) - 1), h + 40), (24, 22, 20)); d = ImageDraw.Draw(p)
    for i, (s, im) in enumerate(zip(keys, a)):
        p.paste(im, (i * (w + 8), 40)); d.text((i * (w + 8) + 10, 3), AD[s], font=F, fill=(240, 225, 190))
    return p
if __name__ == "__main__":
    who = sys.argv[1]; r = load(who); keys = [k for k in "0abc" if k in r]
    if sys.argv[2] == "sheet":
        ps = [page(r, int(t), keys) for t in sys.argv[3].split(",")]
        s = Image.new("RGB", (ps[0].width, sum(p.height for p in ps))); y = 0
        for p in ps: s.paste(p, (0, y)); y += p.height
        s.save(os.path.join(O, sys.argv[4]))
    else:
        end = min(r[k][0][-1] for k in keys); p0 = page(r, 0, keys); w, h = p0.width // 2 * 2, p0.height // 2 * 2
        ff = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (w, h), "-r", "20", "-i", "-", "-c:v", "libx264", "-crf", "17", "-pix_fmt", "yuv420p", "-movflags", "+faststart", os.path.join(O, sys.argv[3])], stdin=subprocess.PIPE)
        for t in range(0, end, 50): ff.stdin.write(page(r, t, keys).crop((0, 0, w, h)).tobytes())
        ff.stdin.close(); ff.wait()
