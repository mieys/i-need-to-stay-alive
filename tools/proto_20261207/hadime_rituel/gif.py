"""yakala_run.ps1 karelerinden izleme GIF'i. Kullanim: python gif.py <kare klasoru> <cikti.gif>"""
import sys
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
tags = ["gunduz_right", "gunduz_down", "gunduz_left", "gunduz_up", "gece_right", "kitap_down"]
frames = []
for i in range(26):
    c = Image.new("RGB", (340 * 3, 340 * 2))
    for k, t in enumerate(tags):
        im = Image.open(f"{src}/{t}_{i:02d}.png").convert("RGB").crop((70, 70, 410, 410))
        c.paste(im, ((k % 3) * 340, (k // 3) * 340))
    frames.append(c)
pal = frames[13].quantize(256, dither=0)
q = [f.quantize(palette=pal, dither=0) for f in frames]
q[0].save(out, save_all=True, append_images=q[1:], duration=[70] * 25 + [700], loop=0)
frames[13].save(sys.argv[3]) if len(sys.argv) > 3 else None
