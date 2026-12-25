import sys
from PIL import Image,ImageDraw
o,fr,out=sys.argv[1],[int(x) for x in sys.argv[2].split(',')],sys.argv[3]
w,h=570,410
s=Image.new('RGB',(w*len(fr),h*4))
for j,k in enumerate("0ABC"):
    for i,f in enumerate(fr):
        im=Image.open(f"{o}/{k}_{f:02d}.png").convert('RGB'); x=(im.width-w)//2; y=(im.height-h)//2
        s.paste(im.crop((x,y,x+w,y+h)),(i*w,j*h))
s.save(out)
