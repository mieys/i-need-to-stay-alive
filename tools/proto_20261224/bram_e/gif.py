from PIL import Image,ImageDraw,ImageFont
f=ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf",22)
L={"0":"ŞU AN","A":"A  Toprak Dalgası","B":"B  Alev Burnu","C":"C  Şok Dalgası"}
w,h=620,440; fr=[]
for i in range(42):
    s=Image.new('RGB',(w*2+6,h*2+6),(15,15,15))
    for j,k in enumerate("0ABC"):
        im=Image.open(f"out/tur3/{k}_{i:02d}.png").convert('RGB'); x=(im.width-w)//2; y=(im.height-h)//2
        im=im.crop((x,y,x+w,y+h)); d=ImageDraw.Draw(im); d.text((12,h-38),L[k],font=f,fill='white',stroke_width=3,stroke_fill='black')
        s.paste(im,((w+6)*(j%2),(h+6)*(j//2)))
    fr.append(s)
pal=fr[14].quantize(255)
sm=Image.new('RGB',(fr[0].width*3,fr[0].height)); [sm.paste(fr[n],(q*fr[0].width,0)) for q,n in enumerate((8,18,33))]
pal=sm.quantize(255)
g=[x.quantize(palette=pal,dither=0) for x in fr]
g[0].save("out/bram_e_secenekler.gif",save_all=True,append_images=g[1:],duration=70,loop=0)
