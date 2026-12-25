import numpy as np, glob
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
bg=Image.open(sorted(glob.glob('out/qA_*.png'))[12]).convert('RGB').convert('RGBA')
W,H=330,222
Y,X=np.mgrid[0:H,0:W].astype(float)
def parts(seed,n,wind,life,rmin,rmax):
    R=np.random.default_rng(seed);o=[]
    for bi,(bx,by) in enumerate(((66,92),(148,92),(70,132),(144,132))):
        for i in range(n):
            u=(i+R.random())/n; t=u*life
            ox,oy=R.normal(0,30),R.normal(0,17); k=1-(1-min(1,u*1.7))**2
            cx,cy=(107-bx)*.45,(112-by)*.45
            x=bx+(ox+cx)*k+wind*t*max(0,min(1,t/1.0));y=by-10-12*min(1,u*8)*(1-k)+(oy+cy)*k+3*np.sin(t*2+i)
            r=R.uniform(rmin,rmax)*min(1,.22+u*4)*min(1,(1-u)*3.2)
            o.append((x,y,r,u,R.random()))
    return o
def cov(x,y,r,ph):
    a=np.arctan2(Y-y,X-x); w=1+.07*np.sin(3*a+ph*6)+.05*np.sin(5*a-ph*9)
    return (X-x)**2+((Y-y)*1.12)**2<=(r*w)**2
C=lambda s:np.array([int(s[i:i+2],16) for i in (0,2,4)])
def render(ps,pal,alpha,inner,order,rim):
    ps=sorted(ps,key=order); o=np.zeros((H,W,4),np.uint8); halo=np.zeros((H,W),bool)
    for x,y,r,u,ph in ps:
        if r<2.5: continue
        halo|=cov(x,y,r+4,ph)
        g=u+ (ph-.5)*.34; k=int(np.clip(g*len(pal),0,len(pal)-1))
        m=cov(x,y,r,ph); o[m,:3]=C(pal[k]); o[m,3]=int(alpha*255)
        if inner and r>6:
            m=cov(x-r*.16,y-r*.2,r*.62,ph); o[m,:3]=(C(pal[k])*.72+C(pal[max(0,k-1)])*.28)
    if rim:
        h=halo&(o[...,3]==0); o[h]=tuple(C(pal[-1]))+(int(alpha*255*.5),)
    return Image.fromarray(o)
P1=['b4f07a','6cc85c','3f8f52','2b6147','204238','1a2c2e']
P2=['c6f56e','7fbf4e','4d7a4a','3b4f48','2b3438','20262b']
P3=['b9f27c','62b85e','3c7a5a','3a4a63','2e3350','232540']
pp=parts(5,24,26,3.2,11,21);pq=parts(8,30,26,3.4,8,16)
by=lambda p:p[1]; old=lambda p:-p[3]
V=[(pp,P1,.58,0,old,1),(pp,P1,.58,1,old,1),(pp,P2,.62,1,old,1),(pp,P3,.60,1,old,1),(pq,P2,.62,0,old,1),(pq,P1,.55,1,by,1)]
def one(v):
    i=render(*v).resize((W*2,H*2),0);b=bg.crop((0,0,W*2,H*2));b.alpha_composite(i);return b.convert('RGB')
with ThreadPoolExecutor(6) as ex: rs=list(ex.map(one,V))
o=Image.new('RGB',(W*4,H*6))
for i,r in enumerate(rs): o.paste(r,(i%2*W*2,i//2*H*2))
o.save(r"C:\Users\perva\AppData\Local\Temp\claude\s\603079953201\scratchpad\dene.png")
