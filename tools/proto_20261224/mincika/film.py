"""python film.py normal|agir  -> out/mincika_*.mp4 (A ve B yan yana)"""
import os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg
D = os.path.dirname(os.path.abspath(__file__)); O = D + "/out"
F = ImageFont.truetype(D + "/../../../assets/fonts/m5x7.ttf", 48); G = ImageFont.truetype(D + "/../../../assets/fonts/m5x7.ttf", 32)
AD = {"a": "A  DÖVÜŞ USTASI", "b": "B  PERVANE"}
VUR = {"a": [(388, "1. Kırbaç"), (445, "2. Ters sekiz"), (502, "3. Kaldıran")], "b": [(405, "1. Dalış"), (462, "2. Yay süpürmesi"), (519, "3. Uzayan zincir")]}
def kare(s, i):
    im = Image.open(f"{O}/kare_{s}/{s}_{i:04d}.png").convert("RGB")
    return im.crop((50, 30, 630, 570))
def sayfa(i, agir):
    p = Image.new("RGB", (1168, 600), (24, 20, 18)); d = ImageDraw.Draw(p)
    for j, s in enumerate("ab"):
        x = j * 588; k = i + VUR[s][0][0] - 6 if agir else i
        p.paste(kare(s, k), (x, 60)); d.text((x + 12, 6), AD[s], font=F, fill=(245, 226, 184))
        if agir:
            ad = [n for f, n in VUR[s] if k >= f - 3]
            if ad: d.text((x + 568, 16), ad[-1], font=G, fill=(232, 176, 90), anchor="ra")
    return p
agir = sys.argv[1] == "agir"
n = 178 if agir else 756
ff = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1168x600", "-r", "18" if agir else "60", "-i", "-", "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", f"{O}/mincika_{sys.argv[1]}.mp4"], stdin=subprocess.PIPE)
for i in range(n):
    p = sayfa(i, agir); ff.stdin.write(p.tobytes())
    if i == n * 2 // 3: p.save(f"{O}/kontrol_{sys.argv[1]}.png")
ff.stdin.close(); ff.wait()
