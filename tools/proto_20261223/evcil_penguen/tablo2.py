import os, sys
from PIL import Image
T=os.environ["TEMP"]; d=sys.argv[2]; fr=[int(x) for x in sys.argv[3].split(",")]; g=[]
for f in fr:
    q=[f"{T}/{a}/kare/{d}_{f:03d}.png" for a in os.listdir(T) if a.startswith("pen_oyun_")]; g.append(Image.open(max((x for x in q if os.path.exists(x)),key=os.path.getmtime)).convert("RGB"))
w,h=g[0].size; k=int(sys.argv[4]) if len(sys.argv)>4 else 3
s=Image.new("RGB",(w*k,h*-(-len(g)//k)))
for i,x in enumerate(g): s.paste(x,(i%k*w,i//k*h))
s.save(sys.argv[1]); print(s.size)
