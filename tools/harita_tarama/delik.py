import tmx_oku
r,ts,L=tmx_oku.load('../../harita/Harita.tmx')
def lay(suffix): return [v for k,v in L.items() if k.endswith(suffix)][0]
toprak=lay('Zemin Toprak'); cim=lay('Zemin \xc7imen')
cover=set()
for k,v in L.items():
    if k.startswith('Su/') or k.startswith('Orman') or k.startswith('ev/') or k.startswith('K\xf6pr\xfc'):
        cover|=set(v)
res=[]
for c in toprak:
    if c in cim or c in cover: continue
    n4=sum((c[0]+dx,c[1]+dy) in cim for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)))
    n8=sum((c[0]+dx,c[1]+dy) in cim for dx in (-1,0,1) for dy in (-1,0,1) if dx or dy)
    if n4>=3 and n8>=6: res.append((c,n4,n8))
print(len(res))
for x in sorted(res): print(x)
