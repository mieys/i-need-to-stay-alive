import re, sys
from PIL import Image, ImageDraw
PAL = {'.': (0,0,0,0), 'o': (38,62,122,255), 's': (84,128,196,255), 'd': (112,160,220,245), 'm': (150,198,242,245), 'l': (200,230,255,250), 'w': (240,250,255,255)}
MAPS = {
"yumruk": """
...oooo....
..owllmo...
.owllmmsoo.
.ollmoossso
.olmowllmdo
.olmsssssdo
.ommollmmdo
.omdsssssdo
..omolmmdo.
...odddoo..
....ooo....
""",
"acik": """
....oo.oo....
...owoowo....
.ooowoowooo..
owoowoowoowo.
owlowlolowlo.
.owlllllllmo.
.owlllllllmo.
.oolllllmmmoo
.owolllmmmool
..owlllmmmoo.
...olmmmdo...
....ommdo....
....oddo.....
""",
"avuc": """
...............
.oo.........oo.
owlo.......olmo
owlo.......olmo
.owlo.ooo.olmo.
.owllolllolmmo.
..owllllllmmo..
...ommmmmmdo...
....odddddo....
.....ooooo.....
...............
""",
}
def make(name):
    rows = MAPS[name].strip("\n").split("\n"); w = max(map(len, rows))
    im = Image.new("RGBA", (w, len(rows)))
    for y, r in enumerate(rows):
        for x, c in enumerate(r): im.putpixel((x, y), PAL[c])
    return im
GRIP = {
 "uzunkilic": ("yumruk45", 5.5, 25.5), "dagger": ("yumruk45", 7.5, 24.5), "arcane": ("yumruk45", 8.5, 23), "fire_staff": ("yumruk45", 9, 23),
 "buz_asasi": ("yumruk45", 10, 20), "gokkusagi": ("yumruk45", 13, 21), "tuftuf": ("yumruk45", 9, 23), "yay": ("yumruk45", 12, 12),
 "crossbow": ("yumruk45", 9, 23), "topuz": ("yumruk45", 9, 22), "lightning_staff": ("yumruk45", 9, 22), "tabanca": ("yumruk", 7.5, 18.5),
 "tufek": ("yumruk", 18, 20), "pence": ("yumruk45", 8, 21), "boomerang": ("yumruk", 16, 22), "mizrak": ("yumruk45", 9.5, 22.5),
 "kalkan": ("avuc", 24, 41), "yinyang": ("avuc", 16, 31), "fisek": ("yumruk45", 11, 20), "pompali": ("yumruk", 18.5, 33.5), "makineli": ("yumruk", 24.5, 32),
}
BEHIND = ("kalkan", "yinyang")
if __name__ == "__main__":
    import os
    here = os.path.dirname(os.path.abspath(__file__))
    for n in MAPS: make(n).save(f"{here}/{n}.png")
    t = open('scripts/weapon_tier_art.gd', encoding='utf8').read()
    art = dict(re.findall(r'"(\w+)": "res://(assets/weapons/[^"]+)"', t.split('const ART')[1].split('}')[0]))
    C = 7; im = Image.new('RGB', (C*200, 3*200), (108,152,88))
    for i, (k, (pose, gx, gy)) in enumerate(GRIP.items()):
        s = Image.open(art[k]).convert('RGBA'); z = 5 if s.width == 32 else (4 if k == "kalkan" else 3)
        P = 10*z; cv = Image.new('RGBA', (s.width*z+2*P, s.height*z+2*P)); h = make(pose.replace("45", ""))
        h = h.resize((h.width*z, h.height*z), 0)
        if pose.endswith("45"): h = h.rotate(-45, 0, expand=True)
        pos = (int(gx*z - h.width/2)+P, int(gy*z - h.height/2)+P); s = s.resize((s.width*z, s.height*z), 0)
        for q, at in ([(h, pos), (s, (P, P))] if k in BEHIND else [(s, (P, P)), (h, pos)]): cv.alpha_composite(q, at)
        cv = cv.crop(cv.getbbox())
        im.paste(cv, (i%C*200 + (200-cv.width)//2, i//C*200 + (200-cv.height)//2), cv)
    im.save(sys.argv[1] if len(sys.argv) > 1 else f"{here}/out/tutuslar.png")
