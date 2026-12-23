from PIL import Image
import uret as u
import uret3 as w

im = w.yap(w.ORTA, True, (6, 7), False, [(1, 131, 19, False)], False)
print("kutu", im.getbbox())
im = im.crop((0, 16, 170, 62))
im.save(u.CIK + "/G_catlak_gozlu_bosssuz.png")
G, Y = im.size
o = Image.new("RGB", (G * 6, Y * 9 + 10), (33, 38, 36))
b = im.resize((G * 6, Y * 6), 0)
o.paste(b, (0, 0), b)
o.paste((0, 0, 0), (0, Y * 6, G * 6, o.height))
b = im.resize((G * 3, Y * 3), 0)
o.paste(b, (255, Y * 6 + 5), b)
o.save(u.CIK + "/karsilastirma_5.png")
