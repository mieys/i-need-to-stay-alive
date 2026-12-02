import numpy as np, cv2, sys
from PIL import Image
d=sys.argv[1]; ox,oy=-514,-299
a=np.array(Image.open(d+'/tam.png').convert('RGB')).astype(int)
m=((a[:,:,0]>a[:,:,1]+8)&(a[:,:,0]>120)).astype(np.uint8)
n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=4)
found=[]
for i in range(1,n):
    x,y,w,h,ar=st[i]
    if 150<=ar<=1100 and w<=48 and h<=48 and ar>0.55*w*h:
        found.append((x,y,w,h,ar))
print(len(found))
tiles=[]
for x,y,w,h,ar in found:
    cx,cy=x+w//2,y+h//2
    crop=Image.fromarray(a[max(0,cy-40):cy+40, max(0,cx-40):cx+40].astype(np.uint8)).resize((160,160),Image.NEAREST)
    tiles.append(crop); print('world',x+ox,y+oy,w,h,ar,'hucre',(x+ox+2)//16,(y+oy-21)//16)
cols=8; rows=(len(tiles)+cols-1)//cols
sheet=Image.new('RGB',(cols*164,rows*164),(0,0,0))
for i,t in enumerate(tiles): sheet.paste(t,((i%cols)*164,(i//cols)*164))
sheet.save(d+'_kucuk_toprak.png')
