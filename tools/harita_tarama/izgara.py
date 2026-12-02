import sys
from PIL import Image, ImageDraw
d,cx0,cy0,cx1,cy1,out=sys.argv[1],*map(int,sys.argv[2:6]),sys.argv[6]
ox,oy=-514,-299; S=int(sys.argv[7]) if len(sys.argv)>7 else 3
im=Image.open(d+'/tam.png')
x0,y0=cx0*16-2-ox, cy0*16+21-oy
w,h=(cx1-cx0+1)*16,(cy1-cy0+1)*16
c=im.crop((x0,y0,x0+w,y0+h)).resize((w*S,h*S),Image.NEAREST); dr=ImageDraw.Draw(c)
for i in range(cx1-cx0+1):
    dr.line((i*16*S,0,i*16*S,h*S),fill=(255,0,0)); dr.text((i*16*S+2,2),str(cx0+i),fill=(255,255,0))
for j in range(cy1-cy0+1):
    dr.line((0,j*16*S,w*S,j*16*S),fill=(255,0,0)); dr.text((2,j*16*S+2),str(cy0+j),fill=(255,255,0))
c.save(out)
