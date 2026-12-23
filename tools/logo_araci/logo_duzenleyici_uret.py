import base64
import io
import json
import os
import sys

from PIL import Image

sys.dont_write_bytecode = True
BURASI = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.normpath(os.path.join(BURASI, "../.."))
sys.path.insert(0, os.path.join(BURASI, "prototip"))

import uret as u
import uret3 as w

u.T, u.W, u.H = 24, 200, 62
u.UST = 16 + u.T
u.ON = u.katman("on")


def paket(im):
    return {"w": im.width, "h": im.height, "d": base64.b64encode(im.tobytes()).decode("ascii")}


def ac(yol):
    return Image.open(os.path.join(KOK, yol)).convert("RGBA")


def logo(ad):
    return ac("tools/logo_araci/kaynak/logo_potpourri_%s.png" % ad)


arka, yazi, on = logo("arka"), logo("yazi"), logo("on")
kutu = arka.getbbox()

harfler = []
for i, (x0, gen) in enumerate(u.HARF):
    parca = Image.new("RGBA", (gen, 26))
    parca.paste(yazi.crop((x0, 16, x0 + gen, min(42, yazi.height))), (0, 0))
    harfler.append({"harf": "POTPOURRI"[i], "x": x0, "y": 24, "img": paket(parca)})

yildizlar = []
for im, (cx, cy) in zip(u.yildizlar(), [(47, 11), (37, 20), (40, 6), (58, 16)]):
    yildizlar.append({"x": cx - im.width // 2, "y": cy - 4 - im.height // 2, "img": paket(im)})

SILAHLAR = [
    ("Bıçak", "yeni/bicak"), ("Ateş Asası", "yeni/fire_staff"), ("Yıldırım Asası", "yeni/yildirim_asasi"),
    ("Tabanca", "yeni/tabanca"), ("Zehir Asası", "yeni/zehir_asasi"), ("Tüfek", "yeni/tufek_menu"),
    ("Arcane Asası", "yeni/arcane"), ("Yay", "yeni/yay"), ("Arbalet", "yeni/arbalet"), ("Çakram", "yeni/chakram"),
    ("Buz Asası", "yeni/buz_asasi"), ("Dinamit", "yeni/dinamit"), ("Tırpan", "yeni/tirpan"), ("Balyoz", "yeni/topuz"),
    ("Uzunkılıç", "yeni/uzunkilic"), ("Gökkuşağı Asası", "yeni/gokkusagi"), ("Mızrak", "zanaat/mizrak_L1"),
    ("Kalkan", "zanaat/kalkan_L1"), ("Sihirli Küre", "yeni/yinyang_kure"), ("Pompalı Tüfek", "pompali/menu"),
    ("Hafif Makineli Tüfek", "makineli/menu"),
]
silahlar = []
for ad, yol in SILAHLAR:
    im = ac("assets/weapons/%s.png" % yol)
    silahlar.append({"k": "w:" + yol, "ad": ad, "img": paket(im.crop(im.getbbox()))})

with open(os.path.join(BURASI, "logo_araci.html"), encoding="utf-8") as f:
    eski = f.read()
bas = eski.index("const IKON=") + len("const IKON=")
ikon = json.JSONDecoder().raw_decode(eski[bas:])[0]
ADLAR = {
    "arti": "Artı", "kirmizi": "Kırmızı", "turuncu": "Turuncu", "sari": "Sarı", "yesil": "Yeşil", "mavi": "Mavi",
    "mor": "Mor", "kirpisma": "Kırpışma", "yildiz": "Yıldız", "serpinti": "Serpinti", "patlama": "Patlama",
    "fa": "Simge ", "isin": "Işın", "kivilcim": "Kıvılcım", "halka": "Halka", "isik": "Işık", "flas": "Flaş",
    "gunes": "Güneş", "kalpisik": "Kalp ışığı", "havai": "Havai", "buyukserpinti": "Büyük serpinti",
}
pariltilar = []
for ad, url in ikon["Parıltılar"]:
    kok = ad.rstrip("0123456789")
    etiket = (ADLAR.get(kok, kok).strip() + " " + ad[len(kok):]).strip()
    im = Image.open(io.BytesIO(base64.b64decode(url.split(",")[1]))).convert("RGBA")
    pariltilar.append({"k": "p:" + ad, "ad": etiket, "img": paket(im)})

renkler = set()
for im in (arka, yazi, on):
    for x in range(im.width):
        for y in range(im.height):
            p = im.getpixel((x, y))
            if p[3]:
                renkler.add(p[:3])
renkler |= {(7, 3, 11), (255, 58, 44), (24, 9, 34), (18, 10, 24), (255, 255, 255), (0, 0, 0)}
palet = ["#%02x%02x%02x" % c for c in sorted(renkler, key=lambda c: (c[0] * 3 + c[1] * 6 + c[2]))]

veri = {
    "asa": {"x": kutu[0], "y": 8 + kutu[1], "img": paket(arka.crop(kutu))},
    "harfler": harfler,
    "yildizlar": yildizlar,
    "silahlar": silahlar,
    "pariltilar": pariltilar,
    "palet": palet,
    "karanlik": list(w.KARANLIK),
    "orta": w.ORTA,
    "catlak": w.CATLAK,
    "damla": w.DAMLA,
}

with open(os.path.join(BURASI, "logo_duzenleyici_sablon.txt"), encoding="utf-8") as f:
    sablon = f.read()
cikti = sablon.replace("__VERI__", json.dumps(veri, ensure_ascii=False, separators=(",", ":")))
with open(os.path.join(BURASI, "logo_duzenleyici.html"), "w", encoding="utf-8", newline="\n") as f:
    f.write(cikti)
print("yazildi", len(cikti), "bayt,", len(silahlar), "silah,", len(pariltilar), "parilti")
