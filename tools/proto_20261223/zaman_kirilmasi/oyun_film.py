import os,subprocess,imageio_ffmpeg
from PIL import Image,ImageDraw,ImageFont
K=os.path.join(os.environ["TEMP"],"zaman_kirilmasi_kare"); O=os.path.join(os.path.dirname(os.path.abspath(__file__)),"out")+"/"
G=ImageFont.truetype("arialbd.ttf",26)
p=subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(),"-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-r","30","-i","-","-c:v","libx264","-crf","22","-preset","fast","-pix_fmt","yuv420p","-movflags","+faststart",O+"zaman_kirilmasi_oyunda.mp4"],stdin=subprocess.PIPE)
for f in range(9,264):
    im=Image.open(f"{K}/G_{f:03d}.jpg").convert("RGB"); d=ImageDraw.Draw(im); a=(f*2-78)/60
    if 0<=a<6: d.text((24,20),f"kalan {6-a:.1f} sn",font=G,fill="white",stroke_width=4,stroke_fill="black")
    p.stdin.write(im.tobytes())
p.stdin.close(); print("ffmpeg",p.wait())
w,h=640,360; s=Image.new("RGB",(w*2,h*2)); d=ImageDraw.Draw(s)
for i,(f,t) in enumerate(((43,"basış anı"),(56,"dalga yayılır"),(150,"6 sn boyunca"),(228,"bitiş"))):
    x,y=i%2*w,i//2*h; s.paste(Image.open(f"{K}/G_{f:03d}.jpg").crop((320,180,960,540)),(x,y)); d.text((x+14,y+h-40),t,font=G,fill="white",stroke_width=4,stroke_fill="black")
s.save(O+"zaman_kirilmasi_oyunda.png")
