import os,subprocess,imageio_ffmpeg
from PIL import Image,ImageDraw,ImageFont
K=os.path.join(os.environ["TEMP"],"zaman_kirilmasi_kare"); O="out/"
N={"A":"A  Kırık Saat","B":"B  Cam Çatlağı","C":"C  Kum Saati"}
F=ImageFont.truetype("arialbd.ttf",34); G=ImageFont.truetype("arialbd.ttf",24)
def yaz(p,xy,s,f): p.text(xy,s,font=f,fill="white",stroke_width=4,stroke_fill="black")
ff=imageio_ffmpeg.get_ffmpeg_exe()
p=subprocess.Popen([ff,"-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-r","30","-i","-","-c:v","libx264","-crf","24","-preset","medium","-pix_fmt","yuv420p","-movflags","+faststart",O+"zaman_kirilmasi.mp4"],stdin=subprocess.PIPE)
for v in "ABC":
    for f in range(12,274):
        im=Image.open(f"{K}/{v}_{f:03d}.jpg").convert("RGB"); d=ImageDraw.Draw(im); yaz(d,(24,20),N[v],F)
        a=f*2/60-78/60-0.32
        if 0<=a<6: yaz(d,(24,64),f"kalan {6-a:.1f} sn",G)
        p.stdin.write(im.tobytes())
p.stdin.close(); print("ffmpeg",p.wait())
c=(320,150,960,510); w,h=640,360
s=Image.new("RGB",(w*3,h*3)); d=ImageDraw.Draw(s)
for i,v in enumerate("ABC"):
    for j,f in enumerate((43,56,150)):
        s.paste(Image.open(f"{K}/{v}_{f:03d}.jpg").crop(c),(i*w,j*h))
    yaz(d,(i*w+16,12),N[v],F)
for j,t in enumerate(("basış anı","dalga yayılır","6 sn boyunca")): yaz(d,(16,j*h+h-40),t,G)
s.save(O+"zaman_kirilmasi_kareler.png")
R="C:/Users/perva/Desktop/I need to stay alive/Genel iconlar/"
m=Image.open(R+"Monk-Skills-32x32-Pixel-Icon-Pack2-720x480.webp").convert("RGB").crop((610,384,694,468)); m.resize((336,336),0).save("out/ikon.png")
