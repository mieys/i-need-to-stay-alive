from PIL import Image
O="tools/proto_20261224/gorev_penceresi/out/tex/"
a=Image.open("assets/ui/ana_menu/nehir_kamp.png").convert("RGB")
W,H=140,41
bg=a.crop((190,4,190+W,4+H))
yol=a.crop((530,0,582,96)).rotate(90,expand=True)
cim=yol.getpixel((2,2))
s=Image.new("RGB",(W,yol.height)); s.paste(yol,(0,0)); s.paste(yol.transpose(Image.FLIP_LEFT_RIGHT),(yol.width,0))
bg.paste(s.crop((0,6,W,yol.height)),(0,9))
bg=bg.crop((0,0,W,H)); p=bg.load()
for y in range(H):
    for x in range(W):
        r,g,b=p[x,y]; l=(r*3+g*6+b)/10; k=.75
        r,g,b=[l+(c-l)*k for c in (r,g,b)]
        p[x,y]=(int(r*.50),int(g*.52),int(b*.72))
bg.save(O+"yol_gece.png")
