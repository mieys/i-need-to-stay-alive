import sys
from PIL import Image
O="tools/proto_20261224/lyra_q/out/sheets/"
g=(30,101,72,255);W=Image.new("RGBA",(288*6,48*6*2),g)
for n,r in enumerate((1,2)):
    c=Image.open(O+"kk_run_right.png").crop((0,r*48,288,r*48+48));b=Image.new("RGBA",c.size,g);b.alpha_composite(c);W.paste(b.resize((1728,288),0),(0,n*288))
W.save(sys.argv[1])
