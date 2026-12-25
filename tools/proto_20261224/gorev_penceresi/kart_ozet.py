from PIL import Image,ImageDraw,ImageFont
D="tools/proto_20261224/gorev_penceresi/out/"
f=ImageFont.truetype("assets/fonts/m5x7.ttf",32); fr=[]
for i in range(16):
    s=Image.new("RGB",(1540,310),(20,14,9)); d=ImageDraw.Draw(s)
    for j,(n,t) in enumerate([("a","A  YOLUN KENDISI"),("b","B  RUH ATESI"),("c","C  YOLDAKI KAHRAMAN")]):
        s.paste(Image.open(f"{D}kare_{n}_{i:02d}.png").convert("RGB").resize((500,264),Image.LANCZOS),(10+j*510,40)); d.text((14+j*510,4),t,font=f,fill=(240,192,112))
    fr.append(s)
fr[0].save(D+"kart_karsilastirma.png")
fr[0].save(D+"kart_hareketli.gif",save_all=True,append_images=fr[1:],duration=110,loop=0)
