import glob, os, sys
from PIL import Image
t = os.path.join(os.environ['LOCALAPPDATA'], 'Temp', 'flint_gemi_kare')
o = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
v = sys.argv[1]
ims = [Image.open(f).convert('RGB') for f in sorted(glob.glob(t + '/' + v + '_*.png'))]
ims = [i.resize((960, 960 * i.height // i.width), Image.LANCZOS) for i in ims]
pal = ims[len(ims) // 2].quantize(255)
q = [i.quantize(palette=pal, dither=0) for i in ims]
nm = {'A': 'A_ahsap', 'B': 'B_kendi_suyu', 'C': 'C_hayalet'}[v]
q[0].save(o + '/' + nm + '.gif', save_all=True, append_images=q[1:], duration=67, loop=0)
z = Image.new('RGB', (960, ims[0].height))
for n, k in enumerate([14, 34, 56, 80]):
    i = ims[k].resize((480, ims[0].height // 2), 1)
    z.paste(i, (n % 2 * 480, n // 2 * i.height))
z.save(o + '/ozet_' + v + '.png')
print(nm, len(ims), os.path.getsize(o + '/' + nm + '.gif') // 1024, 'KB')
