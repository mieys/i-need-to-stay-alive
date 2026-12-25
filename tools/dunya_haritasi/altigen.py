"""La Petite Tile Maps paketinin altıgen, köşe eşlemeli (6 köşe) karo döşeyicisi. Paket depoda YOK (lisans: dosyalar yeniden
dağıtılamaz), doğrudan zip'ten okunur: DUNYA_PAKET ortam değişkeni ya da masaüstündeki LaPetiteTile_Maps.zip.
Hücre 16x16, satır adımı 12, tek satırlar 8 px sağda. Köşe sırası: K, KD, GD, G, GB, KB.
"""
import os, io, math, zipfile
from PIL import Image
import numpy as np
W,H=640,360
ZIP_YOLU=os.environ.get('DUNYA_PAKET') or os.path.join(os.path.expanduser('~'),'Desktop','LaPetiteTile_Maps.zip')
_z=None
def _zip():
    global _z
    if _z is None: _z=zipfile.ZipFile(ZIP_YOLU)
    return _z
CELL=16; STR=12
COLS=W//16+2; ROWS=H//12+3
CORN=[(8,0),(16,4),(16,12),(8,16),(0,12),(0,4)]
PAT=[
['001100','000110',None,'110011','111001',None],
['011000','111111','000011','100111','000000','111100'],
['110000','100001',None,'001111','011110',None],
['001000','001110','000010','110111','111101',None],
['010000','110001','000001','101111','111110',None],
['000100','111011','001001','010010',None,None],
['011100','000111','100100',None,None,None],
['111000','100011',None,None,None,None],
['100000','011111',None,None,None,None]]
LUT={c:(i,j) for j,r in enumerate(PAT) for i,c in enumerate(r) if c}
def origin(c,r): return ((c-1)*16+(8 if r&1 else 0),(r-1)*12)
CELLS=[(c,r) for r in range(ROWS) for c in range(COLS)]
def verts(c,r):
    x,y=origin(c,r); return [(x+a,y+b) for a,b in CORN]
CV={cell:verts(*cell) for cell in CELLS}
V=set(v for vs in CV.values() for v in vs)
ADJ={v:set() for v in V}
for vs in CV.values():
    for i in range(6):
        ADJ[vs[i]].add(vs[(i+1)%6]); ADJ[vs[(i+1)%6]].add(vs[i])
def grow(m,n=1):
    m=set(m)
    for _ in range(n): m|={u for v in m for u in ADJ[v]}
    return m
def erode(m,n=1):
    return V-grow(V-set(m),n)
def smooth(m,within=None,n=6):
    m=set(m)
    for _ in range(n):
        d={v for v in m if sum(u in m for u in ADJ[v])<=1 and len(ADJ[v])==3}
        m-=d
        f={v for v in V-m if len(ADJ[v])==3 and sum(u in m for u in ADJ[v])>=3 and (within is None or v in within)}
        f={v for v in f if sum(u in m for u in ADJ[v])==3} if n%2 else f
        m|=f
        if not d and not f: break
    return m
def clean(m,within=None):
    for _ in range(3):
        m=repair(smooth(m,within),within)
        d={v for v in m if sum(u in m for u in ADJ[v])<=1}
        if not d: break
        m=m-d
    return repair(m,within)
def code(m,cell): return ''.join('1' if v in m else '0' for v in CV[cell])
def repair(m,within=None):
    m=set(m); within=V if within is None else within
    for _ in range(40):
        ch=False
        for cell in CELLS:
            k=code(m,cell)
            if k in LUT: continue
            best=None
            for l in LUT:
                cost=0
                for v,a,b in zip(CV[cell],k,l):
                    if a!=b: cost+= 1 if b=='0' else (0.9 if v in within else 50)
                if best is None or cost<best[0]: best=(cost,l)
            for v,b in zip(CV[cell],best[1]):
                (m.add if b=='1' else m.discard)(v)
            ch=True
        if not ch: break
    return m
_c={}
def load(p):
    if p not in _c: _c[p]=Image.open(io.BytesIO(_zip().read('LaPetiteTile_Maps/Textures/'+p))).convert('RGBA')
    return _c[p]
def layer(img,m,sheet,h=16,only=None,full=None,rng=None,xoff=0):
    s=load(sheet)
    for cell in CELLS:
        k=code(m,cell)
        if k=='000000' or (only and not only(cell)): continue
        i,j=LUT[k]
        if k=='111111' and full: i,j=full[int(rng.integers(len(full)))]
        x,y=origin(*cell)
        put(img,s.crop((i*16+xoff,j*h,i*16+16+xoff,j*h+h)),x,y+16-h)
def put(img,sp,x,y):
    x,y=int(x),int(y)
    cx,cy=max(0,-x),max(0,-y)
    if cx>=sp.width or cy>=sp.height or x>=img.width or y>=img.height: return
    img.alpha_composite(sp.crop((cx,cy,sp.width,sp.height)),(max(0,x),max(0,y)))
def noise(seed,scale):
    rng=np.random.default_rng(seed); g=rng.random((60,60))
    def f(x,y):
        u,v=x/scale+5,y/scale+5; i,j=int(math.floor(u)),int(math.floor(v)); a,b=u-i,v-j
        a=a*a*(3-2*a); b=b*b*(3-2*b)
        return ((g[j,i]*(1-a)+g[j,i+1]*a)*(1-b)+(g[j+1,i]*(1-a)+g[j+1,i+1]*a)*b)*2-1
    return f
def inpoly(p,x,y):
    ins=False
    for (x1,y1),(x2,y2) in zip(p,p[1:]+p[:1]):
        if (y1>y)!=(y2>y) and x<(x2-x1)*(y-y1)/(y2-y1)+x1: ins=not ins
    return ins
SIDE=[(16,8),(12,14),(4,14),(0,8),(4,2),(12,2)]
def road_lut():
    s=np.asarray(load('Tileset_Buildings/Tileset_Roads.png'))[...,3]>0; out={}
    for j in range(13):
        for i in range(6):
            t=s[j*16:j*16+16,i*16:i*16+16]
            if not t.any(): continue
            k=''
            ys,xs=np.nonzero(t)
            for (a,b) in SIDE:
                k+='1' if (np.hypot(xs+.5-a,ys+.5-b)).min()<2.6 else '0'
            out.setdefault(k,[]).append((i,j))
    return out
def cell_at(x,y): return min(CELLS,key=lambda c:(origin(*c)[0]+8-x)**2+(origin(*c)[1]+8-y)**2)
def nb(c,r):
    o=r&1
    return [(c+1,r),(c+o,r+1),(c-1+o,r+1),(c-1,r),(c-1+o,r-1),(c+o,r-1)]
