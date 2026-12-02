# Movie Maker AVI (MJPEG + PCM) -> H.264 MP4 (yuv420p, crf 16, +faststart), ses varsa AAC. imageio-ffmpeg'in gömülü ffmpeg'i.
#   python -I tools/fragman/sahneler/ev_aile_video.py <girdi.avi> <cikti.mp4> [--kare <sn,sn,...> klasör]
import subprocess
import sys

import imageio_ffmpeg

src, dst = sys.argv[1], sys.argv[2]
ff = imageio_ffmpeg.get_ffmpeg_exe()
cmd = [ff, "-y", "-loglevel", "error", "-i", src, "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p",
       "-movflags", "+faststart", "-c:a", "aac", "-b:a", "160k", dst]
subprocess.run(cmd, check=True)
print("MP4:", dst)
if "--kare" in sys.argv:
    i = sys.argv.index("--kare")
    times, folder = sys.argv[i + 1].split(","), sys.argv[i + 2]
    for t in times:
        subprocess.run([ff, "-y", "-loglevel", "error", "-ss", t, "-i", dst, "-frames:v", "1", f"{folder}/kare_{t}.png"], check=True)
    print("kareler:", folder)
