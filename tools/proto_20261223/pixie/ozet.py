import sys
from PIL import Image
sets={"q":[0,12,16,20,26,40,55,75],"e":[8,12,22,34,50,66,84,104],"rq":[8,14,25,30,34,38,44,80],"re":[25,31,38,44,48,56,64,80]}
for k in sys.argv[2:]:
    ims=[Image.open(f"out/{k}_{i:03d}.png").convert("RGB") for i in sets[k]]
    w,h=ims[0].size; print(k,w,h)
    o=Image.new("RGB",(w*4,h*2))
    for j,im in enumerate(ims): o.paste(im,(j%4*w,j//4*h))
    o.save(f"{sys.argv[1]}/oz_{k}.png")
