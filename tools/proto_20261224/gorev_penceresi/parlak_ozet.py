from PIL import Image
D="tools/proto_20261224/gorev_penceresi/out/"
o=Image.new("RGB",(1540,1090),(20,14,9))
for i,n in enumerate(["parlak_once","oyun_gunluk","oyun_harita"]):
    a=Image.open(D+n+".png").convert("RGB"); k=a.width/1920
    o.paste(a.crop((int(1450*k),0,int(1890*k),int(540*k))).resize((506,620),Image.LANCZOS),(i*513,0))
    if i<2: o.paste(a.resize((765,430),Image.LANCZOS),(i*772,640))
o.save(D+"parlak_ozet.png")
