from PIL import Image
D='tools/proto_20261224/ninja_civi/out/atis/'
o=Image.new('RGB',(2400,1040))
for r,n in enumerate(('sag','sol','asagi','yukari')):
    for k in range(8): o.paste(Image.open(D+f'{n}_{k}.png').convert('RGB'),(k*300,r*260))
o.save(D+'serit.png')
