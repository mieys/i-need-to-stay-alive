import glob, sys
from PIL import Image
k, out = sys.argv[1], sys.argv[2]
ims = [Image.open(f).convert("RGB") for f in sorted(glob.glob(f"out/{k}_*.png"))]
ref = Image.new("RGB", (ims[0].width, ims[0].height * 6))
for i in range(6):
    ref.paste(ims[i * (len(ims) - 1) // 5], (0, i * ims[0].height))
pal = ref.quantize(255, dither=0)
q = [im.quantize(palette=pal, dither=0) for im in ims]
q[0].save(out, save_all=True, append_images=q[1:], duration=50, loop=0)
print(k, len(q))
