from PIL import Image, ImageDraw, ImageFont
O = "tools/proto_20261219/hava/out/"
F = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
def sayfa(k, yol):
    W = Image.new("RGB", (1936, (len(k) + 1) // 2 * 580), (26, 22, 18)); d = ImageDraw.Draw(W)
    for i, (ad, p) in enumerate(k):
        x, y = i % 2 * 968, i // 2 * 580
        d.text((x + 8, y + 5), ad, font=F, fill=(240, 225, 190))
        W.paste(Image.open(O + "oyun/" + p + ".png").convert("RGB").resize((960, 540), Image.LANCZOS), (x, y + 36))
    W.save(O + yol)
k = []
for ad, h in (("Ada", "dort_kose"), ("Çöl", "col_ada"), ("Bataklık", "bataklik_ada"), ("Kış", "kis_ada")):
    k += [(ad + " - önce", h + "_once"), (ad + " - sonra", h + "_sonra")]
sayfa(k, "oyunda.png")
sayfa([("Öğle", "dort_kose_sonra"), ("İkindi sonu", "dort_kose_saat330"), ("Gün batımı", "dort_kose_saat360"), ("Gece", "dort_kose_saat450")], "saatler.png")
