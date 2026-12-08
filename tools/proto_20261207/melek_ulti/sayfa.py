import sys
from PIL import Image
d = 'tools/proto_20261207/melek_ulti/out/'
tag, mode, out = sys.argv[1:4]
fr = [int(x) for x in sys.argv[4].split(',')]
W, H = (int(x) for x in (sys.argv[5] if len(sys.argv) > 5 else "640,600").split(","))
s = Image.new('RGB', (W * len(fr), H))
for i, f in enumerate(fr):
    m = Image.open(f'{d}{tag}_{mode}_{f:03d}.png').convert('RGB')
    w, h = m.size
    s.paste(m.crop((w // 2 - W // 2, h // 2 - H // 2, w // 2 + W // 2, h // 2 + H // 2)), (i * W, 0))
s.save(out)
