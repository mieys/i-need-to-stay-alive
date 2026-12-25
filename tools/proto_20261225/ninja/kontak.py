import glob,sys
from PIL import Image
t=sys.argv[1];ks=[int(k) for k in sys.argv[2:]];fs=sorted(glob.glob(f"out/{t}_*.png"));print(t,len(fs))
o=Image.new("RGB",(525*3,354*((len(ks)+2)//3)))
for i,k in enumerate(ks): o.paste(Image.open(fs[min(k,len(fs)-1)]).convert("RGB").resize((525,354)),(i%3*525,i//3*354))
o.save(rf"C:\Users\perva\AppData\Local\Temp\claude\s\603079953201\scratchpad\k_{t}.png")
