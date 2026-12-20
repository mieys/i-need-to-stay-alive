import os,re,sys,numpy as np, xml.etree.ElementTree as ET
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
def er(a):
    b=a.copy(); b[1:]&=a[:-1]; b[:-1]&=a[1:]; b[:,1:]&=a[:,:-1]; b[:,:-1]&=a[:,1:]; return b
def di(a): return ~er(~a)
ev=np.zeros_like(solid)
for n in('Ev','ev kapı','Ev ayrıntı'): ev|=layer(n)>0
for _ in range(3): ev=di(ev)
k8=np.ones((8,8),bool)
open_=~np.kron(solid,k8)
m=mud.reshape(H_*8,2,W_*8,2).sum(axis=(1,3))>=3
m&=~np.kron(solid|ev,k8)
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
out=np.where(m,1+np.round(D/12*254),0).astype(np.uint8)
Image.fromarray(out).save(sys.argv[1])
deep=(D>=12)
ys,xs=np.nonzero(deep); print('derin pay',deep.sum()/open_.sum(),[(int(x//8),int(y//8)) for x,y in list(zip(xs,ys))[::max(1,len(xs)//14)]])
prev=base.copy(); g=gr[...,3]>127; prev[g]=gr[g]; w=wa[...,3]>127; prev[w]=wa[w]
p=Image.fromarray(prev).convert('RGB').resize((W_*8,H_*8),0); a=np.array(p); a[m]=a[m]*0.4+np.array([40,90,160])*0.6; a[~open_]=a[~open_]//3
Image.fromarray(a).save('C:/Users/perva/AppData/Local/Temp/claude/s/314822919893/scratchpad/'+'prev.png')
