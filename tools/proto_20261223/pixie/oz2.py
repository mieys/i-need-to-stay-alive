import sys
from PIL import Image
S=sys.argv[1]
for nm,rows in (("q",{"q_isik":[18,34,62,90],"q_kurdele":[18,34,62,90],"q_peri":[18,34,62,90]}),("e",{"e_kanat":[8,14,26,40,60,72],"e_topuk":[8,14,26,40,60,72]}),("r",{"rq_alev":[30,42,60,90],"rq_kilic":[42,52,72,96],"re_cicek":[42,58,66,84],"re_sarmal":[56,62,70,90]})):
    ims=[[Image.open(f"out/{k}_{i:03d}.png").convert("RGB") for i in v] for k,v in rows.items()]
    w,h=ims[0][0].size
    o=Image.new("RGB",(w*len(ims[0]),h*len(ims)))
    for y,r in enumerate(ims):
        for x,im in enumerate(r): o.paste(im,(x*w,y*h))
    print(nm,o.size); o.save(f"{S}/o2_{nm}.png")
