import glob,sys
from PIL import Image
nm=sys.argv[1]; a,b,s=map(int,sys.argv[2:5])
fs=sorted(glob.glob(f'out/oyun/{nm}_*.png'))[a:b:s]
W=630;ims=[Image.open(f).convert('RGB') for f in fs]; print(ims[0].size,len(fs))
H=W*ims[0].height//ims[0].width; c=3
k=Image.new('RGB',(W*c,H*((len(ims)+c-1)//c)))
for i,m in enumerate(ims): k.paste(m.resize((W,H),Image.LANCZOS),(i%c*W,i//c*H))
k.save(f'out/{nm}_k.png')
