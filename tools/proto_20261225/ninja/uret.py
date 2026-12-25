import math, random, sys
import numpy as np
from PIL import Image
TAU=math.tau
GREEN=[None,(112,88,150),(140,178,108),(182,214,132),(228,246,186),(200,227,152)]
DARK=[None,(24,16,36),(40,30,56),(62,48,80),(112,92,132),(80,64,100)]
SQ=0.92
def cloud(W,H,puffs,pal,under=3,shade=8,min_r=3.0):
    Y,X=np.mgrid[0:H,0:W].astype(float); sil=np.zeros((H,W),bool); tone=np.zeros((H,W),np.uint8)
    for x,y,r in puffs:
        if r<min_r: continue
        d=(X-x)**2+((Y-y)/SQ)**2<=r*r; tone[d]=3
        if r>=5:
            tx,ty=.06*r+.5,.11*r+.9
            tone[d&~((X-x-tx)**2+((Y-y-ty)/SQ)**2<=r*r)]=5
        sil|=d
    tone[sil&~np.roll(sil,(2,1),(0,1))]=4
    tone[sil&~np.roll(sil,-shade,0)&(tone!=4)]=2
    tone[sil&~np.roll(sil,-under,0)]=1
    o=np.zeros((H,W,4),np.uint8)
    for k in range(1,6): o[tone==k]=pal[k]+(255,)
    return Image.fromarray(o)
def sheet(name,fr):
    w,h=fr[0].size; s=Image.new('RGBA',(w*len(fr),h))
    for i,f in enumerate(fr):
        a=np.array(f)[...,3]
        if a[0].any() or a[-1].any() or a[:,0].any() or a[:,-1].any(): print('KENAR',name,i)
        s.paste(f,(i*w,0))
    s.save(f'sayfa/{name}.png'); print(name,len(fr),w,h)
def mass(rx,ry,n,rmin,rmax,seed):
    R=random.Random(seed); P=[]
    for i in range(n):
        q=math.sqrt((i+.5)/n); a=i*2.39996+R.random()*.35
        P.append((math.cos(a)*q*rx,math.sin(a)*q*ry,rmax+(rmin-rmax)*q+R.uniform(-1.5,1.5),R.random()))
    return sorted(P,key=lambda p:p[1])
def poison():
    W,H=240,170;cx,cy=120,92;P=mass(76,36,17,17,31,4)
    def fr(g,t,e):
        out=[]
        for x,y,r,ph in P:
            k=max(0.,1-max(0.,e*1.7-ph*.7)); a=TAU*(t+ph)
            out.append((cx+x*g+math.cos(a)*2.4,cy+y*g+math.sin(a)*1.8-7*e,r*(.5+.5*min(1,g))*(1+.07*math.sin(a+2))*k))
        return cloud(W,H,out,GREEN,4,13,6.)
    f=[fr(g,i/16,0) for i,g in enumerate((.18,.45,.74,.95,1.06,1.05,1.01))]
    f+=[fr(1,(i+7)/16,0) for i in range(16)]
    f+=[fr(1,(i+7)/16,(i+1)/7) for i in range(7)]
    sheet('zehir',f)
def puff():
    W,H=72,72;P=mass(15,13,9,6,10,7);f=[]
    for i in range(9):
        u=i/8;g=.35+.9*(1-(1-u)**3);k=1 if u<.3 else max(0,1-(u-.3)/.7)**.7
        f.append(cloud(W,H,[(36+x*g,38+y*g-8*u,r*(.55+.6*min(1,u*3))*k) for x,y,r,ph in P],DARK,2,5,2.2))
    sheet('duman',f)
OUT=(26,8,14);RED=(206,34,44);STEEL=(168,182,206);WH=(250,250,255);DRED=(112,14,30)
def paint(rho_in,mask):
    # rho_in: 0 dis kenar, 1 ic kenar
    H,W=mask.shape;o=np.zeros((H,W,4),np.uint8)
    d=mask.copy()
    for s,a in ((1,0),(-1,0),(1,1),(-1,1)): d|=np.roll(mask,s,a)
    o[d]=OUT+(255,)
    o[mask]=WH+(255,); o[mask&(rho_in>.42)]=STEEL+(255,); o[mask&(rho_in>.68)]=RED+(255,); o[mask&(rho_in>.88)]=DRED+(255,)
    return Image.fromarray(o)
def arc():
    W,H=170,130;cx,cy=85,65;Y,X=np.mgrid[0:H,0:W].astype(float)
    rx,ry=74,50; rho=np.hypot((X-cx)/rx,(Y-cy)/ry); A=np.degrees(np.arctan2((Y-cy)/ry,(X-cx)/rx))
    f=[]
    # sagа bakan: arka-usttan one, one-alttan arkaya
    for tail,head,T in ((-165,-95,.16),(-160,-10,.27),(-135,75,.34),(-85,140,.31),(-10,165,.22),(70,175,.13),(130,178,.07)):
        a=(A-tail)%360; L=head-tail; u=a/L; ok=(u>=0)&(u<=1)
        th=T*np.where(ok,np.sin(np.pi*np.clip(u,0,1)**1.35)**.75,0)
        q=(1-rho)/np.maximum(th,1e-6)
        f.append(paint(q,ok&(q>=0)&(q<=1)&(th*rx>1)))
    sheet('yay',f)
def lens(W,H,x0,x1,w,bow):
    Y,X=np.mgrid[0:H,0:W].astype(float);m=(x0+x1)/2;h=(x1-x0)/2
    u=(X-m)/h;b=np.clip(1-u*u,0,1);c=H/2-bow*b;t=np.maximum(w*b**.8,1e-6)
    q=(Y-(c-t))/(2*t);return paint(q,(np.abs(u)<1)&(q>=0)&(q<=1)&(t>.6))
def line():
    W,H=190,50
    sheet('hat',[lens(W,H,*v) for v in ((4,90,2.6,3),(6,150,4.6,6),(14,184,5.4,8),(60,186,4.2,7),(110,187,2.8,5),(150,187,1.6,3))])
    sheet('kesik',[lens(48,20,*v) for v in ((6,28,2.5,1),(4,44,3.6,2),(6,44,3,2),(20,45,2,2),(34,45,1.2,1))])
    f=[]
    i=np.array(lens(40,10,3,37,1.5,0));i[(i[...,:3]==OUT).all(-1)]=0;m=i[...,3]>0;i[m]=(214,228,242,255);sheet('iz',[Image.fromarray(i)])
poison();puff();arc();line()
def view():
    ims=[Image.open(f'sayfa/{n}.png') for n in ('zehir','duman','yay','hat','kesik')]
    z=ims[0]; pick=[0,1,2,4,10,24,26,28]; a=Image.new('RGBA',(240*4,340))
    for i,k in enumerate(pick): a.paste(z.crop((240*k,0,240*k+240,170)),((i%4)*240,i//4*170))
    ims[0]=a; W=1240;y=0;o=Image.new('RGB',(W,340+72+130+50+20),(52,104,80))
    for i in ims: o.paste(i,(0,y),i); y+=i.height
    o.save(sys.argv[1])
if len(sys.argv)>1: view()
