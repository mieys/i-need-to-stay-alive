from PIL import Image
D="tools/proto_20261224/gorev_penceresi/out/oyun_"
sh=Image.new("RGB",(4*500,520),(20,14,9))
for i,n in enumerate(["gunluk","alindi","hafta","harita"]):
    a=Image.open(D+n+".png").convert("RGB").resize((1920,1080),Image.LANCZOS); sh.paste(a.crop((1430,0,1920,520)),(i*500,0))
sh.save(D+"sekmeler.png")
Image.open(D+"gunluk.png").convert("RGB").resize((1600,900),Image.LANCZOS).save(D+"menu.png")
