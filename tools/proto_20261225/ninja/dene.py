import numpy as np, glob
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
bg=Image.open(sorted(glob.glob('out/qA_*.png'))[4]).convert('RGB')
W,H=330,222
Y,X=np.mgrid[0:H,0:W].astype(float)
def h(x,y,s=0):
    n=(x.astype(np.int64)*374761393+y.astype(np.int64)*668265263+s*1274126177)&0xffffffff
    n=((n^(n>>13))*1274126177)&0xffffffff; n^=n>>16
    return (n&0xffff)/65535.
def vn(x,y,s=0):
    i,j=np.floor(x),np.floor(y);f,g=x-i,y-j;f=f*f*(3-2*f);g=g*g*(3-2*g)
    a=h(i,j,s)*(1-f)+h(i+1,j,s)*f;b=h(i,j+1,s)*(1-f)+h(i+1,j+1,s)*f
    return a*(1-g)+b*g
R=np.random.default_rng(3)
B=[(70+R.normal(0,26)+r*78,100+R.normal(0,21)+r*8,R.uniform(20,30),R.uniform(.5,.95)*(1-.45*r)) for r in R.random(58)]
def dens(x,y):
    d=0
    for a,b,r,w in B: d=d+w*np.exp(-((x-a)**2+((y-b)*1.35)**2)/r**2)
    return 1-np.exp(-d*1.15)
def fb(x,y,s): return vn(x,y,s)*.5+vn(x*2.03,y*2.03,s+1)*.28+vn(x*4.1,y*4.1,s+2)*.15+vn(x*8.2,y*8.2,s+3)*.07
def field(x,y,k):
    a=fb(x/34,y/34,3)-.5;b=fb(x/34,y/34,9)-.5
    qx,qy=x+a*k['warp'],y+b*k['warp']
    a2=fb(qx/30,qy/30,21)-.5;b2=fb(qx/30,qy/30,33)-.5
    qx,qy=x+a2*k['warp']*1.3,y+b2*k['warp']*1.3
    n=fb(qx/k['s'],qy/(k['s']*.75),50)
    if k['bil']: n=n*.45+.55*(np.abs(vn(qx/21,qy/16,70)*2-1)**.6*.65+np.abs(vn(qx/10,qy/8,80)*2-1)**.6*.35)
    return dens(x,y)*1.12-(1-n)*k['er'],n
def img(k):
    e,n=field(X,Y,k);e2,_=field(X-2.5,Y-3.5,k);li=(e-e2)
    o=np.zeros((H,W,4))
    P=k['pal'];T=k['t']
    for t,c in zip(T[:3],P[:3]): o[e>t]=c
    for t,l,c in ((T[2],.03,P[3]),(T[2]+.04,.085,P[4]),(T[2]+.08,.15,P[5])): o[(e>t)&(li>l)]=c
    return Image.fromarray((o*255).astype(np.uint8))
C=lambda s,a:tuple(int(s[i:i+2],16)/255 for i in (0,2,4))+(a,)
KY=[C('141a1c',.30),C('17191f',.46),C('1d2026',.60),C('2c4438',.62),C('4f8a4c',.64),C('a6dc72',.66)]
MR=[C('1a1420',.30),C('1f1628',.46),C('2a1d38',.60),C('45305c',.62),C('6f9a58',.64),C('b8e87c',.68)]
YS=[C('1c3a2a',.28),C('24523a',.42),C('2f6c45',.54),C('4a9150',.56),C('86c263',.58),C('cdf094',.62)]
V=[dict(warp=26,s=26,bil=0,er=.62,pal=KY,t=(.10,.20,.31)),dict(warp=26,s=26,bil=1,er=.62,pal=KY,t=(.10,.20,.31)),
   dict(warp=44,s=20,bil=0,er=.75,pal=MR,t=(.06,.16,.27)),dict(warp=44,s=20,bil=1,er=.75,pal=MR,t=(.06,.16,.27)),
   dict(warp=26,s=26,bil=1,er=.7,pal=YS,t=(.08,.18,.29)),dict(warp=60,s=24,bil=0,er=.7,pal=YS,t=(.08,.18,.29))]
def one(k):
    i=img(k).resize((W*2,H*2),0);b=bg.crop((0,0,W*2,H*2)).convert('RGBA');b.alpha_composite(i);return b.convert('RGB')
with ThreadPoolExecutor(6) as ex: rs=list(ex.map(one,V))
o=Image.new('RGB',(W*4,H*6))
for i,r in enumerate(rs): o.paste(r,(i%2*W*2,i//2*H*2))
o.save(r"C:\Users\perva\AppData\Local\Temp\claude\s\603079953201\scratchpad\dene.png")
