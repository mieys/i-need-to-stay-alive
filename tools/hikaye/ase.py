import struct,zlib
from PIL import Image
def read(p):
    b=open(p,'rb').read(); n,w,h=struct.unpack_from('<HHH',b,6); pos=128; lay=[]; cel={}
    for f in range(n):
        size,mg,old,dur=struct.unpack_from('<IHHH',b,pos); nc=struct.unpack_from('<I',b,pos+12)[0] or old; q=pos+16
        for _ in range(nc):
            cs,ct=struct.unpack_from('<IH',b,q)
            if ct==0x2004:
                ln=struct.unpack_from('<H',b,q+22)[0]; lay.append(b[q+24:q+24+ln].decode('utf8'))
            elif ct==0x2005:
                li,cx,cy,op,ty=struct.unpack_from('<HhhBH',b,q+6)
                if ty==1:
                    fr=struct.unpack_from('<H',b,q+22)[0]; cel[(f,li)]=cel[(fr,li)]
                else:
                    cw,ch=struct.unpack_from('<HH',b,q+22); d=zlib.decompress(b[q+26:q+cs]); im=Image.new('RGBA',(w,h)); im.paste(Image.frombytes('RGBA',(cw,ch),d),(cx,cy)); cel[(f,li)]=im
            q+=cs
        pos+=size
    return n,w,h,lay,cel
