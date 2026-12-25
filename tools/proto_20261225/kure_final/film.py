import glob, subprocess
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg
P='../../../assets/fonts/m5x7.ttf'; F=ImageFont.truetype(P,48)
S=[('simdi','ŞİMDİKİ: Tai Chi Mührü',0),('A','A  KAYAN YILDIZ',0),('B','B  DEV KÜRE',0),('C','C  YILDIZ KUŞAĞI',40)]
W,H=840,560; TW,TH=2*W+8,2*H+8; TH+=TH%2
fr={n:sorted(glob.glob(f'out/oyun/{n}_*.png'))[o:o+125] for n,_,o in S}
ff=subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{TW}x{TH}','-r','30','-i','-','-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart','out/kure_final.mp4'],stdin=subprocess.PIPE)
buf=[]
for i in range(125):
    c=Image.new('RGB',(TW,TH),(24,20,18)); 
    for j,(n,t,_) in enumerate(S):
        m=Image.open(fr[n][i]).convert('RGB').resize((W,H),Image.LANCZOS)
        ImageDraw.Draw(m).text((16,6),t,font=F,fill=(255,240,205),stroke_width=3,stroke_fill=(24,16,20))
        c.paste(m,((j%2)*(W+8),(j//2)*(H+8)))
    if i in (24,34,52): c.save(f'out/kontrol_{i}.png')
    b=c.tobytes(); buf.append(b); ff.stdin.write(b)
for b in buf: ff.stdin.write(b)
ff.stdin.close(); ff.wait()
