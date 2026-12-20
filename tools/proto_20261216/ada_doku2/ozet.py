from PIL import Image, ImageDraw, ImageFont
DIR = "C:/Users/perva/Desktop/I need to stay alive/I need to stay alive/tools/proto_20261216/ada_doku2/"
F = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 16)
V = [("su_an", "ŞU AN"), ("tur3/c", "C önceki (hepsi açık)"), ("tur3/d", "D önceki (hepsi açık)"), ("c", "C YENİ - parça parça koyu/açık"), ("d", "D YENİ - parça parça koyu/açık")]
for p in ("orta", "toprak_kuzey", "toprak_bati", "plato_bati"):
    for suf in ("", "_yakin"):
        w, h = 640, 360
        o = Image.new("RGB", (w * 3, (h + 24) * 2), (20, 20, 20))
        d = ImageDraw.Draw(o)
        for k, (v, t) in enumerate(V):
            i, j = (0, 0) if k == 0 else ((k - 1) % 2 + 1, (k - 1) // 2)
            if k == 0:
                j = 0
            im = Image.open(DIR + ("out/tur3/" + p + "_" + v[5:] if v.startswith("tur3/") else f"out/{p}_{v}") + f"{suf}.png").convert("RGB").resize((w, h), Image.NEAREST if suf else Image.BILINEAR)
            o.paste(im, (i * w, j * (h + 24) + 24))
            d.text((i * w + 6, j * (h + 24) + 3), t, fill=(255, 255, 255), font=F)
        t = Image.open(DIR + "kaynak.png").convert("RGB")
        kd = Image.new("RGB", (w, h), (20, 20, 20))
        for n, ad in enumerate("cd"):
            tile = Image.open(DIR + f"doku_{ad}.png").convert("RGB").resize((96, 96), Image.NEAREST)
            kd.paste(tile, (40 + n * 150, 150))
            ImageDraw.Draw(kd).text((40 + n * 150 + 40, 255), ad.upper(), fill=(255, 255, 255), font=F)
        ImageDraw.Draw(kd).text((40, 110), "Kaynak karolar (resimden, 16x16)", fill=(200, 200, 200), font=F)
        o.paste(kd, (0, h + 48))
        o.save(DIR + f"out/ozet_{p}{suf}.png")
