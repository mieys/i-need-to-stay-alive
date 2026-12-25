from PIL import Image,ImageDraw,ImageFont
D="tools/proto_20261224/gorev_penceresi/out/"
f=ImageFont.truetype("assets/fonts/m5x7.ttf",48)
P=[("simdi","ŞU AN",540),("a","A  İLAN PANOSU",540),("b","B  ARANIYOR AFİŞLERİ",730),("c","C  KAMPIN İSTEKLERİ",540)]
W=sum(p[2] for p in P)+20*5
sh=Image.new("RGB",(W,790),(20,14,9)); d=ImageDraw.Draw(sh); x=20
for n,t,w in P:
    i=Image.open(f"{D}tam_{n}.png").convert("RGB").resize((1920,1080),Image.LANCZOS)
    sh.paste(i.crop((1920-w,0,1920,700)),(x,70)); d.text((x,8),t,font=f,fill=(240,192,112)); x+=w+20
sh.save(D+"karsilastirma.png")
Image.open(D+"tam_a.png").convert("RGB").resize((1600,900),Image.LANCZOS).save(D+"menude_a.png")
