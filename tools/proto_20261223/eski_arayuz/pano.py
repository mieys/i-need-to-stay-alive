import sys
from pathlib import Path
from PIL import Image
d = Path(__file__).parent / "out" / sys.argv[1]
names = sys.argv[2].split(",")
ims = [Image.open(d / f"{n}.png").convert("RGB").resize((960, 540), Image.LANCZOS) for n in names]
s = Image.new("RGB", (1930, 550 * ((len(ims) + 1) // 2)))
for i, m in enumerate(ims):
    s.paste(m, ((i % 2) * 970, (i // 2) * 550))
s.save(d / "_pano.png")
