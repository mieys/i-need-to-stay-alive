import sys,glob,os
from PIL import Image
src,out,x,y,w,h,z,t0,t1,step,cols=sys.argv[1],sys.argv[2],*map(int,sys.argv[3:12])
fs=sorted(glob.glob(os.path.join(src,"f_*.png")))
pick=[];nxt=t0
for f in fs:
    t=int(os.path.basename(f)[2:7])
    if t>=nxt and t<=t1: pick.append(f);nxt=t+step
rows=-(-len(pick)//cols)
S=Image.new("RGB",(cols*(w*z+4),rows*(h*z+4)))
for i,f in enumerate(pick):
    im=Image.open(f).convert("RGB").crop((x,y,x+w,y+h)).resize((w*z,h*z),0)
    S.paste(im,((i%cols)*(w*z+4),(i//cols)*(h*z+4)))
S.save(out);print(len(pick),S.size,[os.path.basename(f)[2:7] for f in pick])
