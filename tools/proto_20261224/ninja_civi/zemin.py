from PIL import Image
o=Image.new('RGB',(2880,1620))
for y in range(3):
    for x in range(3):
        im=Image.open(f'out/zemin/z{y}{x}.png').convert('RGB')
        xs=im.resize((960,540),Image.NEAREST)
        o.paste(xs,(x*960,y*540))
o.save('out/genis.png'); o.resize((1440,810)).save('out/genis_k.png')
