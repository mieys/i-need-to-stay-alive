import glob
from PIL import Image
clips = ["idle", "walk", "run", "power", "strike", "chop", "shrug", "dash", "odak", "hurt", "downed", "death"]
dirs = ["down", "left", "up", "right"]
fs = {(c, d): sorted(glob.glob(f"out/poz_{c}_{d}_*.png")) for c in clips for d in dirs}
im0 = Image.open(fs["idle", "down"][0]); print(im0.size)
T = (200, 166)
load = lambda f: Image.open(f).convert("RGB").resize(T, 0)
s = Image.new("RGB", (T[0] * 8, T[1] * 6))
for i, c in enumerate(clips):
    for j, d in enumerate(dirs):
        f = fs[c, d]
        s.paste(load(f[len(f) * 2 // 3]), ((i % 2 * 4 + j) * T[0], i // 2 * T[1]))
s.save("out/1_pozlar.png")
g = Image.new("RGB", (480, 400 * 1))
sa = sorted(glob.glob("out/saat_*.png"))
n = Image.new("RGB", (480 * len(sa), 400))
for i, f in enumerate(sa):
    n.paste(Image.open(f).convert("RGB").resize((480, 400), 0), (480 * i, 0))
n.save("out/1_gece.png")
ims = [Image.open(f).convert("RGB") for f in sorted(glob.glob("out/kos_*.png"))]
for c in ["power", "strike", "chop", "shrug"]:
    for d in dirs:
        ims += [Image.open(f).convert("RGB") for f in fs[c, d]]
ims = [i.resize((480, 400), 0) for i in ims]
ref = Image.new("RGB", (480, 2400))
for i in range(6):
    ref.paste(ims[i * (len(ims) - 1) // 5], (0, i * 400))
p = ref.quantize(255, dither=0)
q = [i.quantize(palette=p, dither=0) for i in ims]
q[0].save("out/1_ninja.gif", save_all=True, append_images=q[1:], duration=[50] * 55 + [85] * (len(q) - 55), loop=0)
