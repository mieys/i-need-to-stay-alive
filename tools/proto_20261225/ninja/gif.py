import glob,sys
from PIL import Image
t,step=sys.argv[1],int(sys.argv[2])
fs=sorted(glob.glob(f"out/{t}_*.png"))[::step]
im=[Image.open(f).convert("RGB") for f in fs]
w,h=im[0].size;ks=[len(im)*k//8 for k in range(8)]
ref=Image.new("RGB",(w*2,h*4))
for i,k in enumerate(ks): ref.paste(im[k],(i%2*w,i//2*h))
p=ref.quantize(255,dither=0)
g=[i.quantize(palette=p,dither=0) for i in im]
g[0].save(f"ninja_{t}.gif",save_all=True,append_images=g[1:],duration=[50*step]*(len(g)-1)+[700],loop=0)
print(t,len(g))
