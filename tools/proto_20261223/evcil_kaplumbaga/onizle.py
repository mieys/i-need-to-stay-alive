import sys
from PIL import Image
P, O = sys.argv[1:3]; fr = [int(x) for x in sys.argv[3].split(",")]; ks = sys.argv[4].split(",")
s = Image.new("RGBA", (96 * len(fr), 96 * len(ks)), (45, 105, 78, 255))
k = Image.open(sys.argv[5]).convert("RGBA")
for j, a in enumerate(ks):
    on, ar = (Image.open(f"{P}/{a}_{t}.png") for t in ("on", "arka"))
    for i, f in enumerate(fr):
        b = (f % 8 * 96, f // 8 * 96, f % 8 * 96 + 96, f // 8 * 96 + 96)
        s.alpha_composite(ar.crop(b), (i * 96, j * 96)); s.alpha_composite(k, (i * 96 + 48 - k.width // 2, j * 96 + 83 - k.height)); s.alpha_composite(on.crop(b), (i * 96, j * 96))
s.resize((s.width * 2, s.height * 2), 0).save(O); print(s.size)
