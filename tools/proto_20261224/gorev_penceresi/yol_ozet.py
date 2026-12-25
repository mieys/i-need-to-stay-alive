from PIL import Image,ImageDraw,ImageFont
D="tools/proto_20261224/gorev_penceresi/out/"
f=ImageFont.truetype("assets/fonts/m5x7.ttf",32); fr=[]
for i in range(16):
    s=Image.new("RGB",(1560,500),(20,14,9)); d=ImageDraw.Draw(s)
    for j,(n,t) in enumerate([("a","D  ISIKLI YOL"),("b","E  MENU YAZISI"),("c","F  RUH HEYKELI")]):
        s.paste(Image.open(f"{D}ykare_{n}_{i:02d}.png").convert("RGB").resize((510,452),Image.LANCZOS),(5+j*520,40)); d.text((10+j*520,4),t,font=f,fill=(240,192,112))
    fr.append(s)
fr[0].save(D+"yol_karsilastirma.png")
fr[0].save(D+"yol_hareketli.gif",save_all=True,append_images=fr[1:],duration=110,loop=0)
