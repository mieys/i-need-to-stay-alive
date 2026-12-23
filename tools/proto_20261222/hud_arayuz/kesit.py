from PIL import Image
o=Image.new('RGB',(1410,4*300)); u=Image.new('RGB',(1200,620))
for i,v in enumerate('ABCD'):
    im=Image.open(f'out/kare_{v}.png').convert('RGB'); x=510 if v=='C' else 255
    o.paste(im.crop((x,785,x+1410,1080)),(0,i*300)); u.paste(im.crop((0,0,595,300)),((i%2)*600,(i//2)*310))
o.save('out/_alt.png'); u.save('out/_ust.png')
