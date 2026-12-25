import sys,glob
from PIL import Image,ImageDraw,ImageFont
root,out=sys.argv[1],sys.argv[2]
F=ImageFont.truetype('arialbd.ttf',18)
def panel(v,i):
    fs=sorted(glob.glob(f'{root}/felix_ip_{v}/k_*.png')); return Image.open(fs[min(i,len(fs)-1)]).convert('RGB')
def make(name,vs,rng,ms,cols):
    fr=[]
    for i in rng:
        ps=[panel(v,i) for v,_ in vs]; w,h=ps[0].size; rows=-(-len(vs)//cols)
        im=Image.new('RGB',(w*cols,(h+28)*rows),(24,20,28)); d=ImageDraw.Draw(im)
        for k,(p,(v,t)) in enumerate(zip(ps,vs)):
            x,y=k%cols*w,k//cols*(h+28); im.paste(p,(x,y+28)); d.text((x+8,y+4),t,font=F,fill=(240,230,250))
        fr.append(im)
    pal=fr[len(fr)//2].quantize(200); q=[f.quantize(palette=pal,dither=0) for f in fr]
    q[0].save(f'{out}/{name}.gif',save_all=True,append_images=q[1:],duration=ms,loop=0)
    return fr
R=make('ip_karsilastirma',[('oyun','ŞİMDİKİ'),('A','A - İnce tel'),('B','B - Gölge şerit'),('C','C - İnce ip + alçak perde')],range(4,68),67,2)
Q=make('q_kesik_karsilastirma',[('0','0 - Hamledeki X izi'),('1','1 - İnce çizgi'),('2','2 - Hilal')],range(0,37),50,3)
R[22].save(f'{out}/ip_kare.png'); Q[12].save(f'{out}/q_kare.png'); Q[9].save(f'{out}/q_kare2.png')
