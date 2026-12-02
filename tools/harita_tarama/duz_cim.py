import os, re, numpy as np, tmx_oku
from PIL import Image
H='../../harita/'
r,ts,L=tmx_oku.load(H+'Harita.tmx')
BASE=np.array([122,173,85])
cache={}
def tsinfo(src):
    if src in cache: return cache[src]
    p=H+src
    if not os.path.exists(p): cache[src]=None; return None
    t=open(p,encoding='utf-8').read()
    m=re.search(r'<image source="([^"]+)"',t)
    if not m: cache[src]=None; return None
    cols=int(re.search(r'columns="(\d+)"',t).group(1))
    tw=int(re.search(r'tilewidth="(\d+)"',t).group(1)); th=int(re.search(r'tileheight="(\d+)"',t).group(1))
    img=np.array(Image.open(os.path.join(os.path.dirname(p),m.group(1))).convert('RGBA')).astype(int)
    cache[src]=(cols,tw,th,img); return cache[src]
flat={}
def is_flat(gid):
    g=gid&0x1FFFFFFF
    if g in flat: return flat[g]
    src,lid=tmx_oku.tsname(ts,g); info=tsinfo(src); res=False
    if info:
        cols,tw,th,img=info
        if tw==16 and th==16:
            x=(lid%cols)*16; y=(lid//cols)*16
            t=img[y:y+16,x:x+16]
            if t.shape[:2]==(16,16):
                ok=(t[:,:,3]>127)&(np.linalg.norm(t[:,:,:3]-BASE,axis=2)<12)
                res=ok.sum()>=243
    flat[g]=res; return res
cim=[v for k,v in L.items() if k.endswith('Zemin \xc7imen')][0]
SKIP=('Yer/','Orman par\xe7alar\xc4\xb1/Orman par\xe7alar\xc4\xb1 2')
out={}
for k,v in L.items():
    if k.startswith('Yer/') or k.endswith('Orman par\xe7alar\xc4\xb1 2') or k.endswith('parçaları 2'): continue
    cells=[c for c,g in v.items() if is_flat(g) and c in cim]
    if cells: out[k]=cells
if __name__=='__main__':
    for k,c in out.items(): print(len(c), k.encode('ascii','replace').decode(), c[:5])
