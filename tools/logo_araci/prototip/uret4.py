import sys
from PIL import Image
import uret as u
import uret3 as w

im = w.yap(w.KOYU, True, (6, 7), True, [(3, 106, 22, False), (1, 125, 11, False), (2, 146, 24, True)], False)
bb = im.getbbox()
print("kutu", bb)
im = im.crop((0, 8, 170, 62))
im.save(u.CIK + "/F_en_karanlik_bosssuz.png")
o = Image.new("RGB", (170 * 6, 54 * 6 + 54 * 3 + 10), (33, 38, 36))
b = im.resize((170 * 6, 54 * 6), 0)
o.paste(b, (0, 0), b)
o.paste((0, 0, 0), (0, 54 * 6, 1020, o.height))
b = im.resize((170 * 3, 54 * 3), 0)
o.paste(b, (255, 54 * 6 + 5), b)
o.save(u.CIK + "/karsilastirma_4.png")
