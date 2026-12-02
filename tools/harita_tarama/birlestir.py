import sys, os
from PIL import Image
d = sys.argv[1]
lines = open(os.path.join(d,'parcalar.txt')).read().split('\n')
r = list(map(int, lines[0].split()[1:5]))
W, H = r[2]-r[0], r[3]-r[1]
big = Image.new('RGB', (W, H))
for ln in lines[1:]:
    n, x, y = ln.split(); x=int(x)-r[0]; y=int(y)-r[1]
    big.paste(Image.open(os.path.join(d,n)).convert('RGB'), (x, y))
big.save(os.path.join(d,'tam.png'))
big.resize((W//4, H//4), Image.BOX).save(os.path.join(d,'kucuk.png'))
print(W,H)
