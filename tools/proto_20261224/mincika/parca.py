"""Icon42'nin sag sapini 32x32 dokuya ayirir (baslik sol ustte, 45 derece); sap.png"""
import os
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
im = Image.open("../Genel iconlar/ıvır zıvır/PNG/Transperent/Icon42.png").convert("RGBA")
o = Image.new("RGBA", (16, 16))
for y in range(13, 27):
    for x in range(16, 31):
        p = im.getpixel((x, y))
        if p[3] > 10 and not (x < 23 and y > 21):
            o.putpixel((x - 16, y - 12), p)
o.save(D + "/sap.png")
print(o.getbbox())
