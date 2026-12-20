from PIL import Image, ImageDraw, ImageFont
F = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 16)
V = [("eski", "ESKİ (Örnek çayır)"), ("b", "B (şu an oyunda)"), ("piksel", "C - Piksel hâli")]
P = ["orta", "toprak_kuzey", "toprak_bati", "plato_bati"]
for suf, ad in (("", "ozet_piksel"), ("_yakin", "ozet_piksel_yakin")):
    w, h = 640, 360
    o = Image.new("RGB", (w * 3, (h + 24) * len(P)), (20, 20, 20))
    d = ImageDraw.Draw(o)
    for j, p in enumerate(P):
        for i, (v, t) in enumerate(V):
            im = Image.open(f"out/{p}_{v}{suf}.png").convert("RGB").resize((w, h), Image.NEAREST if suf else Image.BILINEAR)
            o.paste(im, (i * w, j * (h + 24) + 24))
            d.text((i * w + 6, j * (h + 24) + 3), f"{t}  ({p})", fill=(255, 255, 255), font=F)
    o.save(f"out/{ad}.png")
