import math
from PIL import Image, ImageDraw
S=56;N=7
BK=(10,4,18,235);CO=(118,68,178,255);LI=(188,150,240,255);WH=(247,237,255,255);DK=(34,14,56,255)
def lens(d,c,ang,x0,x1,w,col,bow=0.0):
    if x1-x0<2 or w<0.5: return
    up=[];dn=[];m=(x0+x1)/2;h=(x1-x0)/2
    for i in range(25):
        u=-1+2*i/24;x=m+u*h;b=1-u*u
        up.append((x,-w*b-bow*b));dn.append((x,w*b-bow*b))
    ca,sa=math.cos(ang),math.sin(ang)
    d.polygon([(c+x*ca-y*sa,c+x*sa+y*ca) for x,y in up+dn[::-1]],fill=col)
for name in '12':
    im=Image.new('RGBA',(S*N,S*8),(0,0,0,0))
    for r in range(8):
        for f in range(N):
            t=Image.new('RGBA',(S,S),(0,0,0,0));d=ImageDraw.Draw(t);a=r*math.pi/4
            if name=='1':
                head=[4,18,23,25,26,26,26][f];tail=[-20,-23,-20,-10,1,11,18][f];w=[.8,1.5,1.5,1.3,1.0,.8,.6][f];bow=1.0;ang=a
            else:
                ang=a+math.pi/2;h=[9,17,20,20,19,17,14][f];head,tail=h,-h;w=[2,4.2,4.4,3.4,2.4,1.5,.8][f];bow=[2,6,8,9,9.5,10,10][f]
            lens(d,S/2,ang,tail-2,head+2,w+(.8 if name=='1' else 1.3),BK,bow)
            lens(d,S/2,ang,tail,head,w,CO,bow)
            if f<5: lens(d,S/2,ang,tail+3,head-1,w*.6,LI,bow)
            if f<3: lens(d,S/2,ang,tail+6,head-3,max(.8,w*.32),WH,bow)
            im.paste(t,(S*f,S*r))
    im.save(f'kesik_{name}.png')
