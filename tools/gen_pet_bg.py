# EVCILE OZEL ARKA PLANLAR (madde 585, 2026-11-11). Kullanici: "petlerin bu ikonlardaki ve secim ekranindaki gorunusleri icin arkaplanlarina
# kendilerine ozgu bir arkaplan tasarlar misin". Karakter portresi arka planlariyla (madde 464, tools/gen_portrait_bg.py) AYNI dil:
# 28x28 sanat pikseli, duz bantlar + hayvanin kitinden TEK basit motif, hayvanin baskin renginin KARSITI (turuncu kopek -> serin aksam,
# beyaz hayalet -> gece), dither / hale / parilti yok; sonra ayni bulaniklik (gen_portre_odak.blur: gauss r BLUR_R=0.7 - madde 621, eskiden 1.4, + kenar tekrari + x0.85),
# oyunda shader YOK, doku hazir. Cizim yardimcilari gen_portre_tema.py'den.
# Cikti: assets/ui/pet_bg/<anahtar>.png (28x28) + --onizleme: tools/proto_20261111/evcil_bg/out/ozet.png (gercek evcil karesiyle, HUD 1x + secim 2x)
#   python -I tools/gen_pet_bg.py [--yalniz fok,ari] [--onizleme <kare klasoru>]   (--yalniz: digerlerine dokunma; sonra Godot --headless --import)
import os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261108", "portre_tema"))
import gen_portre_tema as G
import gen_portre_odak as Od
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(ROOT, "assets", "ui", "pet_bg")
BLUR_R = 0.7  # madde 621: 1.4 -> 0.7 (kullanici "bulanikligi biraz kis", B secildi)
N = G.N  # 28


def kopek():  # turuncu-kizil kopek -> serin aksam camgobegi + koyu tepe + soluk ay (gece gezintisi)
    im = G.bands(["#6f9aa6", "#5f8a98", "#507a88", "#426a78"], [3, 3, 3, 2])
    G.disc(im, 6, 6, 3.4, "#ece6c8")
    G.disc(im, 7, 5, 1.2, "#d6cfae")
    h = [6, 6, 7, 7, 8, 8, 9, 9, 9, 10, 10, 10, 10, 9, 9, 8, 8, 8, 7, 7, 7, 8, 8, 9, 9, 9, 10, 10]
    G.silhouette(im, h, "#2f5246")
    G.silhouette(im, [max(0, v - 4) for v in h[::-1]], "#244236")
    return im


def papagan():  # kirmizi-mavi papagan -> tropik yesil gok + koselerden sarkan palmiye yapraklari (agac gagalar)
    im = G.bands(["#d4e6a0", "#bcd88a", "#a2c674", "#88b060"], [3, 3, 3, 2])
    for sx, d in [(0, 1), (27, -1)]:  # iki ust koseden asagi kivrilan yaprak demetleri
        for k in range(11):
            x = sx + d * k
            y = 1 + (k * k) // 12
            G.px(im, [(x, y), (x, y + 1)], "#3e7034")
            if k % 2 == 0 and k > 1:
                G.px(im, [(x, y + 2), (x - d, y + 3)], "#4e8640")
    G.rect(im, 0, 24, N, 4, "#6a9a4c")
    return im


def kelebek():  # lavanta-pembe kelebek -> altin saat cayiri + polen + alt kenarda cicek saplari
    im = G.bands(["#f4dca4", "#ecc886", "#ddb06a", "#c89654"], [3, 3, 3, 2])
    for (x, y) in [(4, 5), (20, 3), (24, 11), (9, 13)]:
        G.px(im, [(x, y)], "#fff6d8")
    for x in [3, 8, 14, 19, 25]:
        h = 5 + (x * 7) % 4
        G.rect(im, x, N - h, 1, h, "#9a7036")
        G.star(im, x, N - h - 1, "#f6f0e0")
        G.px(im, [(x, N - h - 1)], "#e09a3a")
    return im


def peri():  # camgobegi kanat, mavi elbise -> gul-seftali alacakaranlik + mantar halkasi (peri cemberi)
    im = G.bands(["#ecc0b4", "#e2aaa0", "#d4958e", "#bc7e7c"], [3, 3, 3, 2])
    for (x, w, h) in [(3, 5, 5), (11, 4, 4), (20, 5, 6)]:
        G.rect(im, x + w // 2 - 1, N - h + 2, 2, h - 2, "#f2e4cc")  # sap
        G.rect(im, x, N - h, w, 2, "#b0403a")  # sapka
        G.rect(im, x + 1, N - h - 1, w - 2, 1, "#b0403a")
        G.px(im, [(x + 1, N - h), (x + w - 2, N - h + 1)], "#f8ece0")  # benekler
    for (x, y) in [(6, 6), (22, 4), (15, 10)]:
        G.px(im, [(x, y)], "#fff4ea")
    return im


def kirpi():  # kahve kirpi -> serin gri-mavi gok + yosun zemin + dokulmus turuncu yapraklar (sonbahar orman tabani)
    im = G.bands(["#b8c6cc", "#a2b4bc", "#8aa28c", "#72906e"], [3, 3, 3, 3])
    for (x, y, c) in [(3, 23, "#d88a3e"), (9, 25, "#c0662e"), (17, 22, "#e0a04a"), (23, 25, "#d88a3e"), (13, 26, "#c0662e")]:
        G.px(im, [(x, y), (x + 1, y), (x + 1, y - 1)], c)
    for (x, y, c) in [(6, 6, "#d88a3e"), (21, 10, "#e0a04a")]:  # dusen yapraklar
        G.px(im, [(x, y), (x + 1, y + 1)], c)
    return im


def slime():  # acik yesil govde, pembe kulak -> mor buyu gecesi + altin yildizlar + kucuk iksir sisesi
    im = G.bands(["#3c2c5c", "#47346c", "#543e7c", "#302448"], [3, 3, 3, 2])
    for (x, y) in [(4, 4), (22, 6), (13, 2), (25, 16)]:
        G.star(im, x, y, "#f2d27a")
    G.rect(im, 3, 21, 5, 5, "#7a4a9a")  # sise govdesi
    G.rect(im, 4, 19, 3, 2, "#7a4a9a")
    G.rect(im, 4, 18, 3, 1, "#a07848")  # mantar tipa
    G.rect(im, 4, 23, 3, 2, "#c86ab8")  # iksir
    return im


def hayalet():  # beyaz hayalet -> gece mavisi + yerde sis bandi + uzakta sicak isikli perili pencere
    im = G.bands(["#2a3448", "#303c54", "#38465e", "#242c3e"], [3, 3, 3, 2])
    G.rect(im, 19, 4, 6, 7, "#e6b45c")
    G.rect(im, 21, 4, 1, 7, "#3a2c2a")
    G.rect(im, 19, 7, 6, 1, "#3a2c2a")
    G.rect(im, 18, 3, 8, 1, "#1c2232")
    G.rect(im, 18, 11, 8, 1, "#1c2232")
    for x in range(N):
        if x % 5 in (0, 1, 2):
            G.px(im, [(x, 21)], "#5a6a84")
    G.rect(im, 0, 22, N, 2, "#4a5872")
    return im


def uzayli():  # parlak yesil uzayli -> karsit gul-leylak uzay alacakaranligi + halkali gezegen + kraterli zemin
    im = G.bands(["#6a4a72", "#7a5680", "#8c6490", "#5a3e60"], [3, 3, 3, 2])
    G.disc(im, 20, 7, 3.6, "#e8b89a")
    G.px(im, [(19, 6), (21, 8), (18, 8)], "#d29e86")
    for k in range(-6, 7):
        G.px(im, [(20 + k, 7 + k // 3)], "#f4dcc0")
    for (x, y) in [(5, 4), (11, 9), (25, 15)]:
        G.px(im, [(x, y)], "#f6e8f0")
    G.rect(im, 0, 23, N, 5, "#4a3250")
    for (x, w) in [(4, 3), (15, 4), (23, 2)]:
        G.rect(im, x, 25, w, 1, "#3a2640")
    return im


def araknea():  # sari govde + siyah bacaklar -> acik serin magara mavisi + sol ust kosede soluk orumcek agi
    im = G.bands(["#a4b8c8", "#94aabc", "#8298ae", "#6e849c"], [3, 3, 3, 2])
    web = "#d8e2ea"
    for k in range(0, 11):
        G.px(im, [(k, 0), (0, k), (k, k)], web)
    for k in range(0, 7):
        G.px(im, [(k, k // 2 + 0), (k // 2, k)], web)
    for r in (4, 7, 10):
        for k in range(0, r + 1):
            G.px(im, [(k, r - k)], web)
    G.rect(im, 0, 24, N, 4, "#5e7288")
    return im


def cin():  # kahve ten, beyaz sac, mavi kuyruk -> sicak col alacakaranligi + kum tepesi siluetleri + hilal
    im = G.bands(["#e6b088", "#d89a7c", "#c4846e", "#a86c62"], [3, 3, 3, 2])
    G.disc(im, 7, 6, 3.2, "#f6e6c4")
    G.disc(im, 8, 5, 2.8, "#e6b088")
    h = [5, 5, 6, 6, 7, 7, 7, 7, 6, 6, 5, 5, 5, 6, 6, 7, 8, 8, 9, 9, 9, 9, 8, 8, 7, 7, 6, 6]
    G.silhouette(im, h, "#8a5650")
    G.silhouette(im, [max(0, v - 3) for v in h[::-1]], "#744444")
    return im


def paskalya():  # bej-kahve tavsan -> acik nane bahar gogu + cimen + boyali yumurtalar
    im = G.bands(["#d4ecd8", "#c0e2c6", "#aad4b0", "#7eb478"], [3, 3, 3, 2])
    for (x, c, s) in [(4, "#e89ab8", "#fff2f6"), (11, "#8ab8e6", "#f2f8ff"), (21, "#f0d070", "#fff8e0")]:
        G.rect(im, x, 21, 3, 4, c)
        G.rect(im, x + 1, 20, 1, 1, c)
        G.px(im, [(x, 22), (x + 1, 22), (x + 2, 22)], s)
    for x in range(0, N, 3):
        G.px(im, [(x, 23), (x + 1, 22)], "#5e9a58")
    return im


def balon():  # turuncu-sari balon -> berrak gok mavisi + iki kucuk piksel bulut
    im = G.bands(["#8ec6e8", "#9ccfec", "#acd8f0", "#bee2f4"], [3, 3, 3, 2])
    for (x, y, w) in [(2, 6, 7), (18, 16, 8)]:
        G.rect(im, x, y, w, 2, "#f2f8fc")
        G.rect(im, x + 2, y - 1, w - 4, 1, "#f2f8fc")
        G.rect(im, x + 1, y + 2, w - 2, 1, "#d8ecf6")
    return im


def damla():  # parlak mavi damla -> karsit sicak kehribar yagmur sonrasi + alttan yaprak sapciklari
    im = G.bands(["#f0d29c", "#e6bc82", "#d6a46c", "#c08c5c"], [3, 3, 3, 2])
    for (x, h) in [(2, 6), (6, 4), (21, 7), (25, 5)]:
        G.rect(im, x, N - h, 1, h, "#6e8a3e")
        G.px(im, [(x + 1, N - h), (x + 2, N - h + 1), (x - 1, N - h + 2)], "#86a24a")
    G.rect(im, 0, 26, N, 2, "#8a7040")
    return im


def ayi():  # kahverengi ayi -> serin arduvaz-camgobegi aksam + koyu cam ormani siluetleri + soluk yildizlar
    im = G.bands(["#7c9ea4", "#6c8e96", "#5c7e88", "#4c6e78"], [3, 3, 3, 2])
    for (x, y) in [(6, 3), (14, 6), (23, 2)]:
        G.px(im, [(x, y)], "#e2ecea")
    for (cx, base, top) in [(3, 28, 12), (10, 28, 15), (19, 28, 11), (25, 28, 14)]:
        for y in range(top, base):
            w = (y - top) // 3 + 1
            G.rect(im, cx - w, y, 2 * w + 1, 1, "#2c4a42")
    G.rect(im, 0, 26, N, 2, "#233c36")
    return im


def dovuscu():  # beyaz kedi + kirmizi bant -> karsit koyu bambu korusu yesili + acik bambu saplari ve yapraklari
    im = G.bands(["#4e7250", "#466846", "#3e5e3e", "#344e34"], [3, 3, 3, 2])
    for (x, h0) in [(3, 0), (9, 2), (20, 0), (25, 1)]:
        G.rect(im, x, h0, 2, N - h0, "#7ea064")
        for y in range(h0 + 5, N, 7):
            G.rect(im, x, y, 2, 1, "#5e8048")
    for (x, y, d) in [(5, 6, 1), (11, 13, 1), (19, 9, -1), (24, 17, -1)]:
        G.px(im, [(x, y), (x + d, y + 1), (x + 2 * d, y + 1), (x + 3 * d, y + 2)], "#8eb06a")
    return im


def fok():  # acik gri fok -> karsit canli turkuaz deniz + kopuklu dalga cizgileri + altta sicak kum sahil
    im = G.bands(["#a8dcd8", "#5cb4bc", "#469eac", "#3a8a9c"], [2, 3, 3, 3])
    for (x, y, w) in [(1, 10, 5), (20, 9, 6), (4, 16, 4), (22, 15, 5)]:  # dalga tepeleri
        G.rect(im, x, y, w, 1, "#c8ecea")
        G.px(im, [(x - 1, y + 1), (x + w, y + 1)], "#8ed0d2")
    h = [5, 5, 6, 6, 6, 5, 5, 4, 4, 4, 5, 5, 6, 6, 6, 6, 5, 5, 4, 4, 4, 5, 5, 6, 6, 6, 5, 5]
    G.silhouette(im, [v + 1 for v in h], "#eef8f4")  # kiyi kopugu
    G.silhouette(im, h, "#e2c48c")
    G.silhouette(im, [2] * N, "#cca86e")
    return im


def kaplumbaga():  # turuncu kabuk, koyu yesil bacak -> karsit acik mavi su alti + isik huzmeleri + koselerde mercan ve yosun
    im = G.bands(["#a4dcf0", "#84c6e6", "#68aed8", "#5496c4"], [3, 3, 3, 2])
    for x0 in (5, 17):  # yukaridan egik inen isik huzmeleri
        for y in range(0, 15):
            G.rect(im, x0 + y // 3, y, 3, 1, "#bce8f6" if y < 8 else "#92cee8")
    G.rect(im, 0, 25, N, 3, "#dcc896")
    for (x, y0) in [(2, 14), (3, 17), (5, 19)]:  # yosun
        for y in range(y0, 26):
            G.px(im, [(x + (y // 2) % 2, y)], "#3e8a6a")
    for (x, y, w, h) in [(23, 17, 2, 9), (21, 19, 1, 4), (21, 22, 3, 1), (26, 18, 1, 4), (24, 21, 3, 1)]:  # mercan
        G.rect(im, x, y, w, h, "#e87a8c")
    for (x, y) in [(3, 9), (24, 11), (25, 7)]:
        G.px(im, [(x, y)], "#eefafe")
    return im


def ari():  # sari govde, beyaz-mavi kanat -> karsit lavanta tarlasi: leylak gok + mor siralar + yesil saplar
    im = G.bands(["#b49cd0", "#a48ac4", "#9278b6", "#7c64a2"], [3, 3, 3, 3])
    G.silhouette(im, [10, 10, 11, 11, 11, 12, 12, 12, 11, 11, 10, 10, 9, 9, 9, 9, 10, 10, 11, 11, 12, 12, 12, 12, 11, 11, 10, 10], "#6e8a5a")
    G.rect(im, 0, 23, N, 5, "#567448")
    for (x, y) in [(1, 14), (5, 17), (9, 20), (14, 21), (18, 20), (22, 16), (26, 13)]:  # lavanta basaklari
        G.rect(im, x, y + 5, 1, N - y - 5, "#46643c")
        G.rect(im, x, y, 1, 6, "#8e4fd0")
        G.px(im, [(x - 1, y + 1), (x + 1, y + 2), (x - 1, y + 3), (x + 1, y + 4)], "#c08cf0")
    return im


def baykus():  # kahverengi baykus, turuncu goz -> karsit civit mavisi gece + kosede dolunay + altta tunedigi dal
    im = G.bands(["#4c62a0", "#5870ac", "#667eb6", "#7088bc"], [3, 3, 3, 3])
    G.disc(im, 5, 6, 4.2, "#f2ecce")
    G.px(im, [(4, 5), (6, 7), (6, 8), (3, 7)], "#d8d0ac")
    for (x, y) in [(24, 3), (25, 13), (14, 1), (2, 16)]:
        G.px(im, [(x, y)], "#e6ecfa")
    G.rect(im, 0, 24, N, 2, "#4a3440")  # dal
    G.rect(im, 0, 26, 17, 1, "#3a2834")
    for k in range(5):
        G.px(im, [(21 + k, 23 - k), (22 + k, 23 - k)], "#4a3440")
    for (x, y) in [(24, 17), (26, 21), (2, 22), (1, 27)]:  # yapraklar
        G.rect(im, x, y, 2, 1, "#2e5a5c")
        G.px(im, [(x + 1, y - 1)], "#2e5a5c")
    return im


def penguen():  # gri-mavi + beyaz yavru penguen -> karsit pembe-seftali kutup alacakaranligi + buzdaglari + golgeli kar
    im = G.bands(["#d88ca4", "#e4a0a4", "#eeb6a4", "#f4cca8"], [3, 3, 3, 2])
    for (cx, top, sl, c, lit) in [(4, 9, 2, "#7ea8cc", "#b4d6ea"), (24, 6, 3, "#7ea8cc", "#b4d6ea"), (15, 15, 1, "#90b4d2", "#b4d6ea")]:  # buzdaglari
        for y in range(top, 24):
            w = (y - top) // sl + 1
            G.rect(im, cx - w, y, 2 * w, 1, c)
            G.rect(im, cx - w, y, w, 1, lit)
    G.rect(im, 0, 22, N, 6, "#8cacd0")
    G.rect(im, 0, 22, N, 1, "#c4dcee")
    for (x, y, w) in [(2, 25, 5), (18, 26, 6)]:
        G.rect(im, x, y, w, 1, "#a8c4de")
    return im


PETS = [
    ("kopek", kopek, "Akşam camgöbeği + tepe + ay"),
    ("papagan", papagan, "Tropik yeşil + palmiye yaprakları"),
    ("kelebek", kelebek, "Altın saat çayırı + polen + çiçekler"),
    ("peri", peri, "Gül-şeftali alacakaranlık + mantar halkası"),
    ("kirpi", kirpi, "Gri-mavi gök + yosun + dökülmüş yapraklar"),
    ("slime", slime, "Mor büyü gecesi + altın yıldızlar + iksir"),
    ("hayalet", hayalet, "Gece mavisi + sis + ışıklı perili pencere"),
    ("uzayli", uzayli, "Gül-leylak uzay + halkalı gezegen + krater"),
    ("araknea", araknea, "Açık mağara mavisi + köşede örümcek ağı"),
    ("cin", cin, "Sıcak çöl alacakaranlığı + kum tepeleri + hilal"),
    ("paskalya", paskalya, "Nane bahar + çimen + boyalı yumurtalar"),
    ("balon", balon, "Berrak gök mavisi + iki küçük bulut"),
    ("damla", damla, "Kehribar yağmur sonrası + yaprak sapları"),
    ("ayi", ayi, "Arduvaz akşamı + çam ormanı + yıldızlar"),
    ("dovuscu", dovuscu, "Koyu bambu korusu"),
    ("fok", fok, "Turkuaz deniz + köpük + kum sahil"),
    ("kaplumbaga", kaplumbaga, "Açık mavi su altı + ışık huzmesi + mercan + yosun"),
    ("ari", ari, "Leylak gök + lavanta tarlası"),
    ("baykus", baykus, "Çivit gece + dolunay + dal"),
    ("penguen", penguen, "Pembe kutup alacakaranlığı + buzdağları + kar"),
]


def build(only=None):
    os.makedirs(OUT, exist_ok=True)
    out = {}
    for key, fn, _ in PETS:
        if only and key not in only:
            continue
        b = Od.blur(fn(), BLUR_R)
        b.save(os.path.join(OUT, "%s.png" % key))
        out[key] = b
    return out


def preview(bgs, pet_dir):
    # Her evcil: HUD yuvasi (28 ic alan, 1x, x3 sunum) + secim karosu (56 = 2x, x2 sunum). Evcil kareleri pet_dir/<anahtar>.png (Godot dokumu).
    here = os.path.join(ROOT, "tools", "proto_20261111", "evcil_bg", "out")
    os.makedirs(here, exist_ok=True)
    font = ImageFont.truetype(os.path.join(ROOT, "assets/fonts/m5x7.ttf"), 32)
    cw, ch = 260, 250
    sheet = Image.new("RGBA", (len(PETS) * cw + 24, ch + 60), G.C("#17110c"))
    d = ImageDraw.Draw(sheet)
    d.fontmode = "1"
    for i, (key, fn, desc) in enumerate(PETS):
        pet = Image.open(os.path.join(pet_dir, key + ".png")).convert("RGBA")
        x0 = 24 + i * cw
        d.text((x0, 8), key, font=font, fill=G.C("#f0c070"))
        # HUD 1x (28) -> x3
        hud = Image.new("RGBA", (36, 36), G.C("#2a1d14"))
        hud.alpha_composite(bgs[key], (4, 4))
        s = max(1, 32 // max(pet.size))
        p = pet.resize((pet.width * s, pet.height * s), Image.NEAREST)
        hud.alpha_composite(p, ((36 - p.width) // 2, (36 - p.height) // 2))
        sheet.alpha_composite(hud.resize((108, 108), Image.NEAREST), (x0, 50))
        # secim 56 (bg 2x) -> x2
        sel = bgs[key].resize((56, 56), Image.NEAREST)
        s2 = max(1, 56 // max(pet.size))
        p2 = pet.resize((pet.width * s2, pet.height * s2), Image.NEAREST)
        sel.alpha_composite(p2, ((56 - p2.width) // 2, (56 - p2.height) // 2))
        sheet.alpha_composite(sel.resize((112, 112), Image.NEAREST), (x0 + 120, 50))
        sheet.alpha_composite(fn().resize((112, 112), Image.NEAREST), (x0 + 120, 170))
        sheet.alpha_composite(bgs[key].resize((112, 112), Image.NEAREST), (x0, 170))
    sheet.save(os.path.join(here, "ozet.png"))
    print("onizleme", os.path.join(here, "ozet.png"))


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--yalniz") + 1].split(",") if "--yalniz" in sys.argv else None
    if only:
        PETS = [p for p in PETS if p[0] in only]
    bgs = build(only)
    if "--onizleme" in sys.argv:
        preview(bgs, sys.argv[sys.argv.index("--onizleme") + 1])
    print("ok", len(bgs))
