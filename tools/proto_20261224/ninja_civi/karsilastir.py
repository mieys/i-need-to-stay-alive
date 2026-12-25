import glob
from PIL import Image, ImageDraw, ImageFont
D='tools/proto_20261224/ninja_civi/out/'
F=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',22)
def yaz(im,x,t):
    ImageDraw.Draw(im).text((x+10,6),t,font=F,fill=(255,255,255),stroke_width=3,stroke_fill=(20,20,20))
o=Image.new('RGB',(1400,1040))
for c,(d,t) in enumerate((('once','ÖNCE'),('sonra','SONRA'))):
    for r,n in enumerate(('yer','yuru_015')): o.paste(Image.open(D+f'{d}/{n}.png').convert('RGB'),(c*700,r*520))
    yaz(o,c*700,t)
o.save(D+'once_sonra.png')
B=(240,60,700,400);k=[]
for i in range(50):
    z=Image.new('RGB',(924,340),(20,20,20))
    for c,(d,t) in enumerate((('once','ÖNCE'),('sonra','SONRA'))):
        z.paste(Image.open(D+f'{d}/yuru_{i:03d}.png').convert('RGB').crop(B),(c*464,0));yaz(z,c*464,t)
    k.append(z)
pal=k[20].quantize(255)
g=[z.quantize(palette=pal,dither=0) for z in k]
g[0].save(D+'once_sonra.gif',save_all=True,append_images=g[1:],duration=50,loop=0)
s=Image.new('RGB',(460*4,340*2))
for i,n in enumerate(range(4,28,3)): s.paste(Image.open(D+f'sonra/yuru_{n:03d}.png').convert('RGB').crop(B),(i%4*460,i//4*340))
s.save(D+'sekme.png')
