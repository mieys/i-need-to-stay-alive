import sys, os, glob
from PIL import Image
o, ks, fr = sys.argv[1], sys.argv[2], [int(x) for x in sys.argv[3].split(",")]
KR = sys.argv[4] if len(sys.argv) > 4 else '5'
s = None
for y, k in enumerate(ks):
    for x, f in enumerate(fr):
        yol = max(glob.glob(f"{os.environ['TEMP']}/ari_cap_*_{KR}/kare/{k}_sag_{f:03d}.png"), key=os.path.getmtime)
        im = Image.open(yol).convert("RGB"); w, h = im.size
        im = im.crop((w // 2 - 95, h // 2 - 75, w // 2 + 70, h // 2 + 90))
        if s is None: W, H = im.size; s = Image.new("RGB", (W * len(fr), H * len(ks)))
        s.paste(im, (x * W, y * H))
s.resize((s.width * 3 // 2, s.height * 3 // 2), 0).save(o)
