"""DÜNYA HARİTASI dokuları: La Petite Tile Maps paketi (studio-garrigue.itch.io) altıgen karolarıyla. ÇİZİM YOK, her şey paketin parçası.
Çıktı assets/ui/dunya_haritasi/ (1 sanat px = 3 ekran px, 640x360):
  d_deniz.png        deniz + sığlık + pusula (opak)
  d_dalga.png        kıyı dalgası: r = ilk kare * 20, g = son kare * 20 (11 kare; shaders/dunya_dalga.gdshader)
  d_kara.png         kara + nesneler + adacıklar + deniz rotası (deniz saydam)
  d_bulut_<id>.png   kilitli bölgenin bulut örtüsü (assets/map/kis_ada_bulut.png, paletin tonuna çekilmiş)
  d_isaret_<durum>[_secili].png  18x18 numara rozeti (bitti / acik / kilit / kale)
  d_serit.png        parşömen şerit (NinePatch; pay SERIT_PAY)
  d_gemi_<n>.png     gemi şeritleri (yatay kareler)
  d_anahtar.png buradan ÜRETİLMEZ (Raven paketi, elle).
MK değişirse scripts/world_map_screen.gd MARKERS / CASTLE_ART_POS / SHIPS da değişir (betik değerleri yazdırır).
  python -I tools/dunya_haritasi/d_harita.py    -> dokular + tools/dunya_haritasi/out/d_kontrol.png
"""
import heapq, os, sys
from PIL import Image, ImageDraw
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from altigen import *
ROOT=os.path.normpath(os.path.join(HERE,'..','..'))
DST=os.path.join(ROOT,'assets','ui','dunya_haritasi')
rng=np.random.default_rng(7)
G='Tileset_Ground/Tileset_Ground_'; TG='Tileset_Ground/Tileset_'
n1,n2,n3=noise(3,26),noise(9,17),noise(21,34)
MAIN=[(282,74),(300,60),(335,62),(372,52),(410,58),(446,44),(486,34),(530,28),(575,36),(604,58),(610,92),(596,118),(606,146),(590,172),(556,184),(528,192),(516,214),(520,240),(500,268),(462,286),(420,292),(380,284),(350,262),(340,236),(322,220),(296,212),(272,224),(240,236),(206,226),(182,204),(160,176),(152,140),(162,106),(186,82),(222,68),(256,74)]
ISLE=[(36,232),(46,214),(70,206),(98,208),(120,220),(126,240),(116,260),(92,274),(62,272),(42,256)]
VOLC=[(560,258),(572,244),(590,240),(608,250),(612,264),(598,276),(576,278),(562,270)]
def blob(poly,amp=12):
    m=set()
    for x,y in V:
        if inpoly(poly,x+amp*n1(x,y)+4*n2(x,y),y+amp*n1(y+300,x)+4*n2(y+200,x)): m.add((x,y))
    return m
main=clean(blob(MAIN)); isle=clean(blob(ISLE,6)); volc=clean(blob(VOLC,4))
snow={v for v in main if v[0]>440+16*n3(v[1],5)+(v[1]-60)*0.28 and v[1]<176+10*n1(*v)}
sand={v for v in main if v[0]<296+16*n3(v[1],90)-(v[1]-140)*0.10}
swampz={v for v in main if v[1]>196+9*n1(*v) and v[0]>326}
# batakta golcukler
ponds=set()
PONDS=[(398,226,12),(456,240,13),(490,226,9)]
for px,py,rad in PONDS:
    ponds|={v for v in V if (v[0]-px)**2/1.7+(v[1]-py)**2<rad*rad}
land0=main|isle|volc
land=clean(land0-ponds)
coast_sea=repair(land0)
snow=clean(snow&land,land); sand=clean((sand&land)-snow,land)
sandL=repair((sand|(grow(sand)&main))&land,land)
grass=repair(land-sand-snow-volc,land)
snowbase=repair((grass|(grow(snow,1)-sand))&land,land)
# --- deniz
def sea():
    img=Image.new('RGBA',(W,H),(89,113,135,255))
    layer(img,clean(grow(coast_sea,3)),G+'Ocean.png')
    for px,py,rad in PONDS:
        ImageDraw.Draw(img).ellipse((px-rad*1.6,py-rad*1.3,px+rad*1.6,py+rad*1.3),fill=(89,113,135,255))
    return img
def waves(k):
    img=Image.new('RGBA',(W,H),(0,0,0,0)); layer(img,land,G+'WavesAnimation.png',xoff=96*k); return img
def touches_sea(cell): return any(v not in coast_sea for v in CV[cell])
def ground():
    img=Image.new('RGBA',(W,H),(0,0,0,0))
    layer(img,sandL,G+'SandShore.png')
    layer(img,volc,G+'CliffRock.png')
    inner=lambda c: not touches_sea(c)
    layer(img,snowbase,G+'GroundGrass.png',only=inner); layer(img,snowbase,G+'CliffGrass.png',only=touches_sea)
    dark=repair({v for v in erode(grass) if n1(v[0]+70,v[1]+40)>0.12 and v not in swampz and v not in grow(sand|snow,1)},grass)
    layer(img,dark,TG+'Grass_Dark.png',full=[(4,5),(5,5),(4,6),(5,6),(4,7),(5,7)],rng=rng)
    sw=repair(swampz&grass,grass)
    big=repair({v for v in V if v[1]>196+9*n1(*v) and v[0]>326})
    tmp=Image.new('RGBA',(W,H),(0,0,0,0))
    layer(tmp,big,TG+'Grass_Dark.png',full=[(4,6),(5,6),(4,7),(5,7),(4,8)],rng=rng)
    mud=repair({v for v in erode(big,2) if n2(v[0]+10,v[1])>-0.45})
    layer(tmp,mud,'Tileset_Ground/Tileset_Underwater_Seaweed.png')
    ia=np.asarray(img); ta=np.asarray(tmp).copy()
    ta[...,3]=np.where((ia[...,3]==255)&(ia[...,0]==176)&(ia[...,1]==175),ta[...,3],0)
    img.alpha_composite(Image.fromarray(ta,'RGBA')); mud=mud&land
    layer(img,snow,G+'GroundSnow.png',only=inner); layer(img,snow,G+'CliffSnow.png',only=touches_sea)
    so=load(G+'SandOverlay.png'); sn=load(G+'SnowOverlay.png'); sp=load(G+'SwampOverlay.png')
    for c in CELLS:
        x,y=origin(*c)
        def ov(s,i,j): put(img,s.crop((i*16,j*16,i*16+16,j*16+16)),x,y)
        if code(erode(sand)-grow(grass),c)=='111111' and n2(x,y)>0.05: ov(so,4+int(rng.integers(2)),5)
        if code(erode(snow),c)=='111111' and n2(x+90,y)>0.1: ov(sn,4+int(rng.integers(2)),5)
        if code(mud,c)=='111111' and rng.random()<0.6: ov(sp,4+int(rng.integers(2)),5+int(rng.integers(3)))
    return img,dark,sw,mud
# --- nesneler
S_={}
def auto(im):
    b=im.getbbox(); return im.crop(b)
def st(kind,name,fr=None):
    im=load(f'Standalone_{kind}/{name}.png')
    if fr is not None: im=im.crop((fr*16,0,fr*16+16,16))
    return auto(im)
def cr(p,b): return auto(load(p).crop(b))
MB={'big':(278,0,314,33),'tall':(237,6,259,33),'group':(184,8,217,33),'pa':(96,12,112,33),'pb':(112,12,128,33),'sm':(144,14,160,33),'ha':(0,16,16,33),'hb':(16,16,32,33),'hc':(64,0,80,14),'hd':(64,16,80,33),'t1':(0,0,16,14),'t2':(16,0,32,14)}
def mt(k,kind): b=MB[k]; o={'rock':0,'grass':48,'cap':96,'snow':144}[kind]; return cr('Tileset_Rocks/Tileset_Rock_Mountains.png',(b[0],b[1]+o,b[2],b[3]+o))
def vil(b): return cr('Tileset_Buildings/Tileset_Buildings_Village.png',b)
def cas(b): return cr('Tileset_Buildings/Tileset_Buildings_Castles.png',b)
def veg(n): return st('Vegetation','Standalone_'+n)
def bld(n): return st('Buildings','Standalone_'+n)
def rock(n): return st('Rocks',n)
P=[]
def add(sp,x,y,z=0): P.append((y+z,x,y,sp))
def forest(img_items,mask,sheet):
    s=load('Tileset_Vegetation/Tileset_Tree_'+sheet+'.png')
    for c in CELLS:
        k=code(mask,c)
        if k=='000000': continue
        i,j=LUT[k]; x,y=origin(*c)
        P.append((y+13,x+8,y+16,s.crop((i*16,j*32,i*16+16,j*32+32))))
def ell(cx,cy,rx,ry,amp=.35):
    return {v for v in V if ((v[0]-cx)/rx)**2+((v[1]-cy)/ry)**2<1+amp*n2(v[0]*1.3,v[1]*1.3)}
def union(l): 
    m=set()
    for a in l: m|=ell(*a)
    return m
ROADC=[]
def road(img,pts,avoid=()):
    L=road_lut(); s=load('Tileset_Buildings/Tileset_Roads.png'); links={}
    av=[cell_at(*a) for a in avoid]
    for path in pts:
        cs=[cell_at(*p) for p in path]
        for a,b in zip(cs,cs[1:]):
            q=[(0,a)];D={a:0};prev={}
            while q:
                d,c=heapq.heappop(q)
                if c==b: break
                for n in nb(*c):
                    if n not in CV: continue
                    kk=code(land,n)
                    w=1+0.5*rng.random()+(60 if kk!='111111' else 0)+(20 if n in av else 0)
                    if n in links: w*=.4
                    if d+w<D.get(n,1e9): D[n]=d+w;prev[n]=c;heapq.heappush(q,(d+w,n))
            c=b
            while c!=a:
                p=prev[c]; links.setdefault(c,set()).add(nb(*c).index(p)); links.setdefault(p,set()).add(nb(*p).index(c)); c=p
    for c,l in links.items():
        k=''.join('1' if i in l else '0' for i in range(6)); i,j=L[k][0]
        put(img,s.crop((i*16,j*16,i*16+16,j*16+16)),*origin(*c)); ROADC.append((origin(*c)[0]+8,origin(*c)[1]+8))
MK={'dort_kose':(80,246),'col_ada':(226,152),'kale':(374,144),'bataklik_ada':(424,248),'kis_ada':(526,132)}
base,dark,sw,mud=ground()
road(base,[[(196,216),(214,190),(262,164),(318,150),(366,138)],[(366,138),(398,172),(412,204),(422,238)],[(366,138),(420,132),(470,128),(520,128)],[(262,164),(258,134)]])
clear=set(ROADC)
def free(mask,r=10): return {v for v in mask if all(not(abs(v[0]-a)<11 and -8<v[1]-b<22) for a,b in clear) and all((v[0]-a)**2+((v[1]-b-8)*1.1)**2>26**2 for a,b in MK.values())}
# ormanlar
g_in=erode(grass-swampz)
forest(P,repair(free(union([(330,84,30,13),(408,84,26,12),(318,194,20,14),(454,176,22,12)])&g_in),g_in),'Pine1')
forest(P,repair(free(union([(362,206,14,10),(390,276,24,8),(486,218,20,11),(494,248,12,14),(356,240,10,14),(446,270,14,8)])&erode(grass&swampz)),erode(grass)),'Jungle1')
sn_in=erode(snow)
forest(P,repair(free(union([(484,164,18,9),(576,156,22,10),(478,84,12,14)])&sn_in),sn_in),'Pine1Snow')
# DORT KOSE (kullanici 2026-12-24: adada TEK ev var; tarla / koy / kumsal yok, oyundaki gibi cayir + kaya setleri + agacli adaciklar)
add(vil((48,448,60,461)),80,232)
for n,x,y in [('Tree_Oak1',52,230),('Tree_Ash3',60,240),('Tree_Oak3',66,214),('Tree_Oak2',96,216),('Tree_Ash3',112,236),('Tree_Bush11',70,272),('Tree_Bush12',104,226),('Tree_Bush9',58,254)]: add(veg(n),x,y)
add(mt('hb','grass'),110,254); add(mt('t2','grass'),62,228); add(mt('hd','grass'),84,214)
# COL
for n,x,y in [('1',190,108),('2',232,96),('4',182,140),('6',262,100),('3',270,204),('8',178,146),('7',272,190),('10',204,128),('9',284,128),('12',170,130)]: add(rock('Standalone_Rock_SandDunes'+n),x,y)
add(bld('Buildings_Pyramids2'),226,124); add(bld('Buildings_Pyramids9'),250,128); add(bld('Buildings_Pyramids18'),206,118)
add(auto(load('Standalone_Creatures/Standalone_Creatures_Sphinx.png')),268,140)
add(vil((134,294,154,319)),196,206); add(vil((96,303,128,319)),216,214); add(vil((194,293,204,318)),180,210)
for n,x,y in [('Tree_Palm8',238,218),('Tree_Palm5',168,172),('Tree_Palm6',204,226),('Tree_Cactus1',292,176),('Tree_Cactus6',280,166),('Tree_Cactus9',214,86),('Tree_Cactus11',200,146),('Tree_Cactus4',288,108)]: add(veg(n),x,y)
# KALE
add(cas((216,8,245,33)),374,132)
for p,x,y in [((0,16,16,31),344,132),((48,16,64,31),404,130),((130,12,142,28),396,116)]: add(vil(p),x,y)
for k,x,y in [('group',330,112),('pa',306,104),('hb',318,122),('big',432,104),('ha',410,108),('pb',420,72),('hd',300,84)]: add(mt(k,'grass'),x,y)
for n,x,y in [('Field_DarkGreen3',444,152),('Field_Yellow4',352,186),('Field_DarkGreen4',354,196),('Tree_Oak1',310,170),('Tree_Oak4',340,206),('Tree_Oak2',384,192),('Tree_Bush12',420,184),('Tree_Beech6',360,84),('Tree_Beech9',380,78),('Tree_Beech3',414,150)]: add(veg(n),x,y)
# BATAKLIK
add(vil((181,247,206,273)),424,238); add(vil((68,240,76,256)),396,244); add(cr('Tileset_Buildings/Tileset_Buildings_MayaTemple.png',(0,80,32,112)),476,232)
for n,x,y in [('Tree_Ash2',370,226),('Tree_Ash1',446,222),('Tree_Ash3',408,206),('Tree_Mushroom13',392,234),('Tree_Mushroom15',458,256),('Tree_Mushroom17',436,262),('Tree_Mushroom3',400,262),('Tree_Mushroom16',366,246),('Tree_Ash2',480,250)]: add(veg(n),x,y)
# KAR
for k,x,y in [('big',540,70),('group',510,62),('big',574,86),('tall',500,86),('pa',558,58),('pb',588,72),('group',596,104),('big',486,66),('sm',528,92),('hd',586,122),('ha',470,108),('pa',466,78)]: add(mt(k,'snow' if k in('big','tall') else 'cap'),x,y)
add(vil((160,197,176,223)),526,118); add(vil((96,206,128,223)),550,122); add(vil((0,207,16,223)),504,122)
for n,x,y in [('Tree_PineSnow1',548,172),('Tree_PineSnow9',520,164),('Tree_PineSnow3',470,148),('Tree_PineSnow8',594,140)]: add(veg(n),x,y)
# CANLILAR + DENIZ
C_=lambda n: auto(load('Standalone_Creatures/Standalone_Creatures_'+n+'.png'))
add(C_('CrabBig'),40,304); add(C_('GiantSandworm'),254,200); add(C_('Dragon2'),552,40,60); add(C_('Nessy'),458,246)
SEA_OBJ=[(C_('Kraken'),546,322),(C_('SnakeVeryBig'),596,214),(C_('SharkBig'),188,306),(C_('SharkSmall'),240,48)]
for sp,x,y in SEA_OBJ: add(sp,x,y)
add(bld('Wrek1'),352,306)
add(veg('Tree_Oak4'),137,220)
add(veg('Tree_Ash3'),128,284)
# VOLKAN ADASI
add(mt('pa','rock'),574,262); add(mt('pb','rock'),602,262); add(cr('Tileset_Rocks/Tileset_Rock_Volcano.png',(32,64,64,80)),588,264); add(mt('ha','rock'),580,270); add(mt('hb','rock'),598,271)
objs=Image.new('RGBA',(W,H),(0,0,0,0))
P.sort(key=lambda p:p[0])
for z,x,y,sp in P: put(objs,sp,x-sp.width//2,y-sp.height)
# kucuk adaciklar + buz + su alti
islet=Image.new('RGBA',(W,H),(0,0,0,0))
def isl(sheet,i,j,x,y):
    c=cell_at(x,y); put(islet,load(sheet).crop((i*16,j*16,i*16+16,j*16+16)),*origin(*c)); return c
for sh,i,j,x,y in [('CliffGrass',5,8,139,214),('CliffGrass',5,5,128,190),('CliffGrass',5,7,126,280),('CliffRock',4,6,506,304),('CliffGrass',4,6,346,302),('CliffRock',5,6,136,96),('CliffRock',4,5,150,84),('CliffSnow',5,7,430,24),('CliffSnow',5,5,410,16),('CliffSnow',5,6,628,30),('CliffSnow',4,5,620,16)]: isl(G+sh+'.png',i,j,x,y)
ice=load(G+'IceFloe.png')
for x,y in [(446,14),(462,20),(478,14),(500,10),(520,6),(548,8),(566,14),(584,12),(604,22),(620,40),(628,56),(622,76),(630,92),(426,34)]:
    k=int(rng.integers(3)); put(islet,ice.crop(((3+k)*16,(6+k%2+ (1 if y<12 else 0))*16,(3+k)*16+16,(7+k%2+(1 if y<12 else 0))*16)),*origin(*cell_at(x,y)))

def center(img,sp,x,y): put(img,sp,round(x-sp.width/2),round(y-sp.height/2))
# bulutlar
cs=Image.open(os.path.join(ROOT,'assets','map','kis_ada_bulut.png')).convert('RGBA')
CL=[auto(cs.crop(w)) for w in [(41,20,244,106),(291,19,458,85),(182,82,351,137),(65,117,189,176),(34,176,144,223),(368,90,472,134)]]
def tone(im):
    a=np.asarray(im).astype(float); l=a[...,:3].mean(2); v=l[a[...,3]>0]; q=np.quantile(v,[.25,.55,.85])
    R=np.array([(158,173,189),(180,194,206),(201,212,221),(222,230,236)]); i=np.digitize(l,q)
    return Image.fromarray(np.dstack([R[i],a[...,3]]).astype(np.uint8),'RGBA')
CL=[tone(c) for c in CL]
def clouds(mask,seed):
    r=np.random.default_rng(seed); im=Image.new('RGBA',(W,H),(0,0,0,0)); pts=[]
    vs=np.array(sorted(mask))
    for row,y in enumerate(range(0,H+20,20)):
        for x in range((row%2)*20,W+40,40):
            if np.min((vs[:,0]-x)**2+(vs[:,1]-y)**2)<9**2 and not (abs(x-374)<62 and abs(y-138)<44): pts.append((x+int(r.integers(-6,7)),y+int(r.integers(-5,6))))
    for x,y in sorted(pts,key=lambda p:p[1]): center(im,CL[int(r.choice([3,4,5]))],x,y)
    return im
# rota: paketin kucuk elmas simgesi
def route(img,pts,color):
    dot=auto(load(f'Icons/Icons_{color}.png').crop((16,48,32,64))); 
    xs=[]
    for t in np.linspace(0,1,200):
        (a,b,c)=pts; xs.append(((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*c[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*c[1]))
    last=None
    for p in xs:
        if last is None or np.hypot(p[0]-last[0],p[1]-last[1])>=8: center(img,dot,*p); last=p

SHIPS=[('Ship_East_SailsWhite',152,232),('GalleonShip_West_SailsBlack_FlagBlack',340,40),('VikingShip_East_SailsRedWhite_Oars',226,268)]
ROSE=(285,284)
SERIT_PAY=30
def marker(color,sel):
    im=Image.new('RGBA',(18,18),(0,0,0,0)); ic=auto(load(f'Icons/Icons_{color}.png').crop((160,96,176,112)))
    if sel:
        w=Image.new('RGBA',ic.size,(243,230,204,255)); w.putalpha(ic.split()[3])
        for dx in range(-2,3):
            for dy in range(-2,3):
                if dx*dx+dy*dy<=5: put(im,w,(18-ic.width)//2+dx,(18-ic.height)//2+dy)
    put(im,ic,(18-ic.width)//2,(18-ic.height)//2)
    return im
def wave_code():
    fr=[np.asarray(waves(k))[...,3]>0 for k in range(11)]; on=np.stack(fr); any_=on.any(0)
    first=on.argmax(0); last=10-on[::-1].argmax(0)
    assert (on.sum(0)[any_]==(last-first+1)[any_]).all()
    return Image.fromarray(np.dstack([first*20*any_,last*20*any_,0*first,255*any_]).astype(np.uint8),'RGBA')
def ribbon():
    p='Parchment&WindRoses/Parchments/Standalone_Parchment3_Part'
    im=Image.new('RGBA',(144,32),(0,0,0,0))
    for i,n in enumerate(('Left','Center','Right')): im.paste(load(p+n+'.png'),(i*48,0))
    return auto(im)
def uret():
    def save(im,n): im.save(os.path.join(DST,n+'.png'))
    d=sea(); center(d,load('Parchment&WindRoses/WindRoses/Standalone_WindRose_ReadyMade6.png'),*ROSE); save(d,'d_deniz')
    save(wave_code(),'d_dalga')
    k=islet.copy(); route(k,[(124,232),(150,246),(188,226)],'Yellow'); k.alpha_composite(base); k.alpha_composite(objs); save(k,'d_kara')
    cl={'col_ada':clouds(sand,11),'bataklik_ada':clouds({v for v in swampz&main if v[1]>204},12),'kis_ada':clouds(snow,13)}
    for i,im in cl.items(): save(im,'d_bulut_'+i)
    for n,c in {'bitti':'Green','acik':'Yellow','kilit':'Gray','kale':'Red'}.items():
        save(marker(c,False),'d_isaret_'+n)
        if n!='kilit': save(marker(c,True),'d_isaret_'+n+'_secili')
    rb=ribbon(); save(rb,'d_serit')
    for i,(n,x,y) in enumerate(SHIPS):
        im=load('Ship/'+n+'.png'); save(im,f'd_gemi_{i}'); print('GEMI',i,(x,y),im.size)
    print('SERIT',rb.size,'MARKERS',MK)
    f=d.copy(); f.alpha_composite(waves(5)); f.alpha_composite(k)
    os.makedirs(os.path.join(HERE,'out'),exist_ok=True); f.convert('RGB').resize((W*3,H*3),0).save(os.path.join(HERE,'out','d_kontrol.png'))
if __name__=='__main__': uret()
