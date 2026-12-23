import os,sys
from PIL import Image
K=os.path.join(os.environ["TEMP"],"zaman_kirilmasi_kare")
v=sys.argv[1]; fs=[int(x) for x in sys.argv[2].split(",")]
s=[Image.open(f"{K}/{v}_{f:03d}.jpg") for f in fs]
if len(sys.argv)>4:
    c=int(sys.argv[4]); W,H=s[0].size; s=[x.crop((W//2-c,H//2-c*3//4,W//2+c,H//2+c*3//4)) for x in s]
w=760; h=s[0].size[1]*w//s[0].size[0]
im=Image.new("RGB",(w*2,h*((len(s)+1)//2)))
for i,x in enumerate(s): im.paste(x.resize((w,h),0 if len(sys.argv)>4 else 1),(i%2*w,i//2*h))
im.save(sys.argv[3])
