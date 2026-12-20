"""Sisli Bataklık çamur ISLANMA maskesi -> assets/map/bataklik_ada_camur_islanma.png (harita/bataklik_ada.tmx değişirse yeniden koş, sonra import).
L8, 2 dünya px / teksel: 0 = hiç ıslanmaz (çimen, su, çit, orman, ev çevresi, ince şerit), 51..255 = ıslanma sırası (büyük = önce ıslanır, derin).
Su kuralı (shader + scripts/wade_fx.gd aynı): deger / 255 >= lerp(1.05, 0.15, islak)."""
import os,numpy as np, xml.etree.ElementTree as ET
from PIL import Image
H='harita/'
r=ET.parse(H+'bataklik_ada.tmx').getroot()
W_,H_=154,130
ts=[]
for t in r.findall('tileset'):
    src=H+t.get('source'); x=ET.parse(src).getroot(); im=x.find('image')
    if im is None: continue
    p=os.path.join(os.path.dirname(src),im.get('source'))
    ts.append((int(t.get('firstgid')),int(x.get('columns')),int(x.get('tilewidth')),np.array(Image.open(p).convert('RGBA'))))
ts.sort(key=lambda a:a[0])
def layer(n):
    for l in r.iter('layer'):
        if l.get('name')==n:
            return np.array([int(v) for v in l.find('data').text.replace('\n','').split(',') if v.strip()],np.int64).reshape(H_,W_)
def draw(n):
    a=layer(n); out=np.zeros((H_*16,W_*16,4),np.uint8)
    for (y,x) in zip(*np.nonzero(a)):
        g=int(a[y,x]); fl=g>>29; g&=0x1FFFFFFF
        t=[q for q in ts if q[0]<=g][-1]
        i=g-t[0]; sx,sy=(i%t[1])*16,(i//t[1])*16
        c=t[3][sy:sy+16,sx:sx+16]
        if fl&4:c=c[:,::-1]
        if fl&2:c=c[::-1]
        out[y*16:y*16+16,x*16:x*16+16]=c
    return out
base=draw('Zemin Toprak'); gr=draw('Zemin Çimen'); wa=draw('Su'); sh=draw('Su ayrıntılar 2')
camur=np.array([0.486,0.459,0.220])*255
d=np.sqrt((((base[...,:3]-camur)/255.0)**2).sum(-1))
mud=(base[...,3]>127)&(d<0.045)&(gr[...,3]<=127)&(wa[...,3]<=127)&(sh[...,3]<=127)
print('mud px',mud.mean(), 'base colors', np.unique(base[base[...,3]>0][:,:3],axis=0)[:6])

solid=(layer('Orman parçaları')>0)|(layer('Sis ormanı')>0)|(layer('Çit')>0)
def vn(shape,scale,seed):
    h,w=shape; gh,gw=int(h*scale)+3,int(w*scale)+3
    r_=np.random.default_rng(seed).random((gh,gw))
    y=np.arange(h)*scale; x=np.arange(w)*scale; yi=y.astype(int); xi=x.astype(int)
    fy=(y-yi); fx=(x-xi); fy=(fy*fy*(3-2*fy))[:,None]; fx=(fx*fx*(3-2*fx))[None,:]
    a=r_[yi][:,xi]; b=r_[yi][:,xi+1]; c=r_[yi+1][:,xi]; d_=r_[yi+1][:,xi+1]
    return (a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d_*fx)*fy
def er(a):
    b=a.copy(); b[1:]&=a[:-1]; b[:-1]&=a[1:]; b[:,1:]&=a[:,:-1]; b[:,:-1]&=a[:,1:]; return b
def di(a): return ~er(~a)
ev=np.zeros_like(solid)
for n in('Ev','ev kapı','Ev ayrıntı'): ev|=layer(n)>0
for _ in range(3): ev=di(ev)
k8=np.ones((8,8),bool)
open_=~np.kron(solid,k8)
m=mud.reshape(H_*8,2,W_*8,2).sum(axis=(1,3))>=3
m&=~np.kron(solid,k8)
uzak=np.zeros(m.shape,np.int32); bos=~np.kron(ev,k8)
for _ in range(12): uzak+=bos; bos=er(bos)
m&=uzak>1+vn(m.shape,0.11,13)*10
core=m
for _ in range(6): core=er(core)
grow=core
for _ in range(9): grow=di(grow)&m
m=grow
cells=m[4::8,4::8]
seen=np.zeros_like(cells); leke=[]
keep=np.zeros_like(cells)
for y0,x0 in zip(*np.nonzero(cells)):
    if seen[y0,x0]: continue
    st=[(y0,x0)]; seen[y0,x0]=1; c=[]
    while st:
        y,x=st.pop(); c.append((y,x))
        for v,u in((y+1,x),(y-1,x),(y,x+1),(y,x-1)):
            if 0<=v<H_ and 0<=u<W_ and cells[v,u] and not seen[v,u]: seen[v,u]=1; st.append((v,u))
    leke.append(len(c))
D=np.zeros(m.shape,np.int32); cur=m
for i in range(12):
    cur=er(cur); D+=cur
print('acik hucre',open_.sum()/64,'camur pay %.3f'%(m.sum()/open_.sum()),'leke',len(leke),sorted(leke))
n=vn(m.shape,0.09,11)*0.6+vn(m.shape,0.18,12)*0.4
v=D/12.0
e=np.clip((v+(n-0.5)*0.5+0.2)/1.4,0,1)
out=np.where(D>=1,51+np.round(e*204),0).astype(np.uint8)
Image.fromarray(out).save('assets/map/bataklik_ada_camur_islanma.png')
print('islanan hucre',(D>=1).sum()/64)
