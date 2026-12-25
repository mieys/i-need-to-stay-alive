# Gorev penceresi prototip dokulari (1 sanat px = 3 ekran px). Pano = Wooden GUI paketi, renkler oyunun ahsap paleti.
import random, glob, os
from PIL import Image
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),"out","tex"); os.makedirs(O,exist_ok=True)
hx=lambda s:tuple(int(s[i:i+2],16) for i in (1,3,5))+(255,)
G=Image.open("C:/Users/perva/Desktop/I need to stay alive/Wooden Pixel Art GUI 32x32.png").convert("RGBA")
MAP={"#874f45":"#3b2517","#7d433d":"#342013","#8f6453":"#5c3b26","#8a584a":"#57351f","#a6846c":"#86623f","#2b1c23":"#1a120d","#522a2f":"#301c0f","#45212a":"#29170b","#966e59":"#6d4d37","#bbc2c7":"#a89a86","#e3e3e3":"#cfc2ac","#7080a1":"#6e6252"}
MAP={hx(k):hx(v) for k,v in MAP.items()}
def rc(im):
    im=im.copy();p=im.load()
    for y in range(im.height):
        for x in range(im.width):
            if p[x,y][3]: p[x,y]=MAP.get(p[x,y],p[x,y])
    return im
def trim(im): return im.crop(im.getbbox())
def nine(src,w,h,m):
    o=Image.new("RGBA",(w,h)); W,H=src.size; l,t,r,b=m
    def tile(box,dst):
        s=src.crop(box); dx0,dy0,dx1,dy1=dst
        for y in range(dy0,dy1,s.height):
            for x in range(dx0,dx1,s.width):
                c=s.crop((0,0,min(s.width,dx1-x),min(s.height,dy1-y))); o.paste(c,(x,y))
    xs=[(0,l,0,l),(l,W-r,l,w-r),(W-r,W,w-r,w)]; ys=[(0,t,0,t),(t,H-b,t,h-b),(H-b,H,h-b,h)]
    for a,b2,c,d in xs:
        for e,f,g,i in ys: tile((a,e,b2,f),(c,g,d,i))
    return o
board=rc(trim(G.crop((450,641,542,735)))); plank=rc(trim(G.crop((449,736,543,768)))); chain=rc(trim(G.crop((459,828,467,851))))
_p=Image.new("RGBA",(64,30)); _p.paste(plank.crop((0,0,8,30)),(0,0)); _p.paste(plank.crop((22,0,70,30)),(8,0)); _p.paste(plank.crop((plank.width-8,0,plank.width,30)),(56,0)); plank=_p
print("pano",board.size,"tahta",plank.size,"zincir",chain.size)
board.resize((board.width*4,board.height*4),0).save(O+"/_pano.png"); plank.resize((plank.width*4,plank.height*4),0).save(O+"/_tahta.png")
def save(n,im): im.save(f"{O}/{n}.png")
for n,w,h in [("pano_a",156,170),("pano_b",222,146)]: save(n,nine(board,w,h,(14,14,14,14)))
for n,w in [("tahta_a",156),("tahta_b",222)]: save(n,nine(plank,w,24,(8,8,8,8)))
save("zincir",chain)
def paper(w,h,seed,curl=True):
    r=random.Random(seed); im=Image.new("RGBA",(w,h)); p=im.load()
    base,lo,hi,edge=hx("#d9bf92"),hx("#c5a676"),hx("#e8d2a8"),hx("#8a6a42")
    def prof(n,amp):
        v,o=0,[]
        while len(o)<n:
            v=max(0,min(amp,v+r.choice([-1,0,0,1]))); o+= [v]*r.randint(3,9)
        return o[:n]
    T,B,L,R=prof(w,1),prof(w,2),prof(h,1),prof(h,1)
    ins=lambda x,y:0<=x<w and 0<=y<h and T[x]<=y<h-1-B[x] and L[y]<=x<w-R[y] and not (curl and (w-1-x)+(h-2-y)<6)
    for y in range(h):
        for x in range(w):
            if ins(x,y):
                n=[ins(x-1,y),ins(x+1,y),ins(x,y-1),ins(x,y+1)]
                c=base
                if not all(n): c=edge
                elif not ins(x,y-2): c=hi
                elif not ins(x,y+2) or not ins(x+2,y): c=lo
                p[x,y]=c
            elif ins(x,y-1) or ins(x-1,y-1): p[x,y]=(20,14,9,150)
    if curl:
        for y in range(h):
            for x in range(w):
                k=(w-1-x)+(h-2-y)
                if ins(x,y) and 6<=k<10 and x>w-12 and y>h-13: p[x,y]=hi if k>6 else edge
    for _ in range(2):
        x,y,n=r.randint(6,w-16),r.randint(6,h-8),r.randint(4,8)
        for i in range(n):
            if ins(x+i,y) : p[x+i,y]=hx("#d1b585")
    return im
for i in range(3): save(f"kagit_a{i}",paper(138,44,11+i)); save(f"kagit_b{i}",paper(64,112,31+i))
RAV=Image.open("C:/Users/perva/Desktop/I need to stay alive/Genel iconlar/Free - Raven Fantasy Icons/Full Spritesheet/16x16.png").convert("RGBA")
_m=trim(RAV.crop((0,128,16,144))); _q=_m.load(); print("muhur",_m.size)
for y in range(3,_m.height-3):
    for x in range(3,_m.width-3): _q[x,y]=hx("#b8343c")
for y,row in enumerate([".....#","....##","#..##.","####..",".##..."]):
    for x,ch in enumerate(row):
        if ch=="#": _q[_m.width//2-3+x,_m.height//2-2+y]=hx("#ffd9c0")
save("muhur",_m); save("tac",trim(RAV.crop((14*16,0,240,16))))
def nosh(im):
    im=im.copy();p=im.load()
    for y in range(im.height):
        for x in range(im.width):
            if p[x,y][3]<250: p[x,y]=(0,0,0,0)
    return trim(im)
gob=nosh(Image.open(glob.glob("visuals/Yarat*/T*/Goblin 1/PNG/Goblin1/With_shadow/Idle0_with_shadow.png")[0]).convert("RGBA").crop((0,0,64,64)))
wen=nosh(Image.open("assets/enemies/wendigo/wendigo_idle.png").convert("RGBA").crop((0,0,100,100)))
her=trim(Image.open("assets/characters/sovalye_portrait.png").convert("RGBA"))
save("r_goblin",gob);save("r_wendigo",wen);save("r_kahraman",her)
ramp=[hx(c) for c in ["#3a2212","#5a3a20","#7c5732","#a37d4e","#c4a273"]]
def sepia(im):
    im=im.copy();p=im.load(); L=sorted(sum(p[x,y][:3]) for y in range(im.height) for x in range(im.width) if p[x,y][3])
    import bisect
    for y in range(im.height):
        for x in range(im.width):
            if p[x,y][3]: p[x,y]=ramp[min(4,int(bisect.bisect_left(L,sum(p[x,y][:3]))/len(L)*5))]
    return im
for n,i in [("goblin",gob),("wendigo",wen),("kahraman",her)]: save("s_"+n,sepia(i)); print(n,i.size)
for n,f in [("lyra","buyucu"),("aldric","sovalye"),("oakley","oyku"),("elara","elara")]: 
    i=trim(Image.open(f"assets/characters/{f}_portrait.png").convert("RGBA")); save("k_"+n,i.crop((0,0,i.width,22)));print(n,i.size)
save("sandik",trim(Image.open("assets/sprites/chests/sandik_normal.png").convert("RGBA").crop((0,0,32,32))))
for f in glob.glob(O+"/kagit_*"): pass
