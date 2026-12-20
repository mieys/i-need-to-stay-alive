# Bram efekt prototipi v2: out/fx/<S>_<V>_<NN>.png karelerinden secenek GIF'leri (ust = oyun gorunumu, alt = yakin).
#   python tools/proto_20261215/demirci/fx_gif.py
import os
from PIL import Image, ImageDraw, ImageFont

D = os.path.join(os.path.dirname(__file__), "out", "fx")
W, H = 2560, 1440
CX, CY = W // 2, H // 2
NAMES = {
    "Q": ["A  Öfke buharı", "B  Öfke halesi", "C  Öfke damarı"],
    "E": ["A1  Sade piksel", "A2  + yükselen kor", "A3  + kenar alevcikleri"],
    "R": ["A  Şifa artıları", "B  Şifa sarmalı", "C  Şifa sütunu"],
}
VIEW = {"Q": 430, "E": 220, "R": 300}
FONT = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 18)
CW, TOP, BOT, LAB = 320, 280, 300, 30

for sk, names in NAMES.items():
    n = len([f for f in os.listdir(D) if f.startswith(sk + "_A_") and f.endswith(".png")])
    frames = []
    for f in range(n):
        sheet = Image.new("RGB", (CW * 3, LAB + TOP + BOT), (24, 20, 22))
        dr = ImageDraw.Draw(sheet)
        for c, v in enumerate("ABC"):
            im = Image.open(os.path.join(D, "%s_%s_%02d.png" % (sk, v, f))).convert("RGB")
            hw = VIEW[sk]
            hh = int(hw * TOP / CW)
            sheet.paste(im.crop((CX - hw, CY - hh, CX + hw, CY + hh)).resize((CW, TOP), Image.LANCZOS), (c * CW, LAB))
            zw, zh = 80, 75
            sheet.paste(im.crop((CX - zw, CY - 62, CX + zw, CY - 62 + 2 * zh)).resize((CW, BOT), Image.NEAREST), (c * CW, LAB + TOP))
            dr.text((c * CW + 10, 5), names[c], fill=(240, 225, 200), font=FONT)
            if c:
                dr.line([(c * CW, 0), (c * CW, LAB + TOP + BOT)], fill=(24, 20, 22), width=3)
        frames.append(sheet)
    frames[0].save(os.path.join(D, "%s_secenekler.gif" % sk), save_all=True, append_images=frames[1:], duration=100, loop=0)
    print(sk, n)
