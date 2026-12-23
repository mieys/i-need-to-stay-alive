import os, sys
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
PAL = {'.': (0,0,0,0), 'o': (38,62,122,255), 's': (84,128,196,255), 'd': (112,160,220,245), 'm': (150,198,242,245), 'l': (200,230,255,250), 'w': (240,250,255,255)}
SETS = {
"orta": {
"yumruk": """
..ooo....
.owlmo...
owlmmsoo.
olmowlmdo
olmssssdo
ommolmmdo
omdssssdo
.omolmdo.
..odddo..
...ooo...
""",
"acik": """
...o.oo....
..owowo....
.oowowooo..
owowowowo..
olwlolowlo.
.owllllmo..
.owlllmmoo.
.oollmmmoo.
..owllmmoo.
...olmmdo..
....oddo...
""",
"avuc": """
.oo.......oo.
owlo.....olmo
.owlo.oo.olmo
.owllollolmo.
..owllllmmo..
...ommmmmdo..
....oddddo...
.....oooo....
""",
},
"kucuk": {
"yumruk": """
..ooo...
.owlmo..
owlmsoo.
olmowldo
omssssdo
omolmmdo
.omddso.
..oddo..
...oo...
""",
"acik": """
..o.oo...
.owowo...
oowowooo.
owowowowo
olwllllmo
.owllmmoo
.oolmmmoo
..olmmdo.
...oddo..
""",
"avuc": """
oo.......oo
owo.....omo
owlo.o.olmo
.owlllllmo.
..ommmmmdo.
...odddo...
....ooo....
""",
},
}
def make(m):
    rows = m.strip("\n").split("\n"); w = max(map(len, rows))
    im = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, c in enumerate(r.ljust(w, '.')): im.putpixel((x, y), PAL[c])
    return im
os.makedirs(f"{here}/el", exist_ok=True)
Z = 12
cols = [("su_an", {n: Image.open(f"{here}/../../../assets/fx/ruh_eli/{n}.png").convert("RGBA") for n in ["yumruk", "acik", "avuc"]})]
for k, d in SETS.items():
    ims = {n: make(m) for n, m in d.items()}
    for n, im in ims.items(): im.save(f"{here}/el/{k}_{n}.png"); print(k, n, im.size)
    cols.append((k, ims))
sheet = Image.new("RGBA", (len(cols) * 17 * Z, 3 * 15 * Z), (70, 110, 70, 255))
for ci, (k, ims) in enumerate(cols):
    for ri, n in enumerate(["yumruk", "acik", "avuc"]):
        im = ims[n].resize((ims[n].width * Z, ims[n].height * Z), 0)
        sheet.alpha_composite(im, (ci * 17 * Z + (17 * Z - im.width) // 2, ri * 15 * Z + (15 * Z - im.height) // 2))
sheet.save(f"{here}/out/el_taslak.png")
