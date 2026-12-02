"""SU YAŞAMI dokuları (2026-11-30, kullanıcı: "balık assetleri ... ada haritasının suyuna ekler misin animasyonlu hallerini yaratarak,
sadece sağ sol yüzme animasyonları olsa yeterli ... suyun içini başka şeylerle de süsle, asset depolarımızda su için asset araştır").

Kaynaklar (oyuna kopyalanmaz, yalnız bu üreteç okur):
  - balıklar: Desktop/free fish.zip -> "free fish.png" (48x48, 16x16'lık 9 ikon: 6 balık + yengeç + istiridye + salyangoz, ÇAPRAZ envanter ikonu)
  - deniz tabanı: Desktop/Arşiv/harita tasarım/Harita içerikleri/Deniz Tabani Tileseti/Tiled_files (Objects / Details / Animated_objects* / Bubbles;
    animasyonlar 6 kare x 150 ms, kare adımı Seabed.tmx'ten: obj2 64 px, obj3 32, obj4/obj5/Bubbles 48)

Çıktılar:
  assets/decor/su_yasami/baliklar.png  satır = balık türü, sütun 0-3 SOLA yüzme, 4-7 SAĞA (ayna) - kuyruk sallanması 4 kare
  assets/decor/su_yasami/deniz_tabani.png  seçilmiş taban parçaları (animasyonlular 6 kare yan yana)
  scripts/su_yasami_atlas.gd  bölgeler (ÜRETİLİR, elle düzenleme)

Kullanım: python -I tools/gen_su_yasami.py [--balik <png ya da zip>] [--taban <Tiled_files klasörü>]
"""
import argparse
import io
import os
import zipfile
from collections import Counter

from PIL import Image

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MASA = os.path.join(os.path.expanduser("~"), "Desktop")
VARSAYILAN_BALIK = os.path.join(MASA, "free fish.zip")
VARSAYILAN_TABAN = os.path.join(MASA, "Arşiv", "harita tasarım", "Harita içerikleri", "Deniz Tabani Tileseti", "Tiled_files")
CIKTI = os.path.join(KOK, "assets", "decor", "su_yasami")
ATLAS_GD = os.path.join(KOK, "scripts", "su_yasami_atlas.gd")

# ---------------------------------------------------------------- BALIKLAR
BALIK_HUCRE = [(0, 0), (16, 0), (0, 16), (0, 32), (16, 32), (32, 32)]  # 6 balık (16x16 ikon sol üst köşeleri)
# yengeç / istiridye / salyangoz -> durgun taban parçası (kıyıda, seyrek)
BALIK_PAKETI_TABAN = [((32, 17, 47, 31), 0, 0.6), ((18, 20, 31, 30), 0, 0.8), ((36, 5, 44, 11), 0, 0.6)]
OLCEK = 8          # döndürme için ara büyütme (RotSprite benzeri: büyüt, en yakın komşuyla döndür, blok çoğunluğuyla küçült)
KUYRUK_BAS = 0.6   # boyun bu oranından sonrası kuyruk (sallanır)
SALLANMA = [0, 1, 0, -1]  # 4 kare, kuyruk yüzgecinin dikey kayması (px; 2 px'te yüzgeç gövdeden kopuyordu)


def _dondur(ikon: Image.Image, aci: float) -> Image.Image:
    buyuk = ikon.resize((ikon.width * OLCEK, ikon.height * OLCEK), Image.NEAREST)
    r = buyuk.rotate(aci, resample=Image.NEAREST, expand=True)
    W, H = r.size[0] // OLCEK, r.size[1] // OLCEK
    out = Image.new("RGBA", (W, H))
    p = r.load()
    for y in range(H):
        for x in range(W):
            renk = [p[x * OLCEK + i, y * OLCEK + j] for i in range(OLCEK) for j in range(OLCEK)]
            dolu = [c for c in renk if c[3] > 0]
            if len(dolu) * 2 < len(renk):
                continue
            out.putpixel((x, y), Counter(dolu).most_common(1)[0][0])
    return out.crop(out.getbbox())


def _cizgi_rengi(ikon: Image.Image):
    """İkonun dış çizgi rengi = silüetin sınır piksellerinde en sık renk."""
    p = ikon.load()
    W, H = ikon.size
    say = Counter()
    for y in range(H):
        for x in range(W):
            if p[x, y][3] == 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < W and 0 <= ny < H) or p[nx, ny][3] == 0:
                    say[p[x, y]] += 1
                    break
    return say.most_common(1)[0][0]


def _temizle(img: Image.Image, cizgi) -> Image.Image:
    """Döndürmenin kırdığı dış çizgiyi onarır: tek başına kalan pikselleri atar, silüetin sınırını çizgi rengine boyar."""
    p = img.load()
    W, H = img.size
    dolu = {(x, y) for y in range(H) for x in range(W) if p[x, y][3] > 0}
    for (x, y) in list(dolu):
        komsu = sum((x + dx, y + dy) in dolu for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy)
        if komsu <= 1:
            dolu.discard((x, y))
    out = Image.new("RGBA", (W, H))
    for (x, y) in dolu:
        sinir = any((x + dx, y + dy) not in dolu for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        out.putpixel((x, y), cizgi if sinir else p[x, y])
    return out.crop(out.getbbox())


def _salla(img: Image.Image, genlik: int, h_hucre: int) -> Image.Image:
    """Kuyruk yüzgecinin sütunlarını dikey kaydırır (baş SOLDA): kuyruk bölgesinin arka yarısı genlik kadar."""
    W, H = img.size
    pay = (h_hucre - H) // 2
    out = Image.new("RGBA", (W, h_hucre))
    bas = int(W * KUYRUK_BAS)
    for x in range(W):
        t = 0.0 if x < bas else (x - bas + 1) / float(W - bas)
        kay = genlik if t >= 0.5 else 0
        sutun = img.crop((x, 0, x + 1, H))
        out.alpha_composite(sutun, (x, pay + kay))
    return out


def baliklar(kaynak: Image.Image):
    temiz = []
    for (x, y) in BALIK_HUCRE:
        ikon = kaynak.crop((x, y, x + 16, y + 16))
        # ikonlarda baş SOL ÜSTTE, kuyruk sağ altta: +45 derece döndürünce baş SOLA, sırt yukarı bakar
        temiz.append(_temizle(_dondur(ikon, 45), _cizgi_rengi(ikon)))
    gen = max(i.width for i in temiz)
    yuk = max(i.height for i in temiz) + 2 * int(max(abs(a) for a in SALLANMA) + 0.5)
    sayfa = Image.new("RGBA", (gen * 8, yuk * len(temiz)))
    for r, img in enumerate(temiz):
        ox = (gen - img.width) // 2
        for k, a in enumerate(SALLANMA):
            kare = _salla(img, a, yuk)
            sayfa.alpha_composite(kare, (k * gen + ox, r * yuk))
            ayna = kare.transpose(Image.FLIP_LEFT_RIGHT)
            sayfa.alpha_composite(ayna, ((4 + k) * gen + (gen - img.width - ox), r * yuk))
    return sayfa, gen, yuk, len(temiz)


# ---------------------------------------------------------------- DENİZ TABANI
# (dosya, (x0, y0, x1, y1) kare 0, kare adımı (0 = durgun), bölge, ağırlık)
# bölge: 0 = kıyıya yakın sığlık, 1 = her yer, 2 = açık su
SECIM = [
    # Objects.png - kayalar
    ("Objects", (20, 309, 76, 364), 0, 2, 0.5),
    ("Objects", (99, 322, 141, 366), 0, 2, 1.0),
    ("Objects", (162, 339, 189, 366), 0, 1, 1.5),
    ("Objects", (201, 345, 218, 363), 0, 1, 2.0),
    ("Objects", (226, 353, 238, 365), 0, 1, 2.0),
    # yeşil deniz çimi
    ("Objects", (258, 374, 302, 412), 0, 2, 0.6),
    ("Objects", (304, 386, 336, 416), 0, 1, 1.0),
    ("Objects", (339, 389, 364, 413), 0, 1, 1.5),
    # mercanlar (turuncu / sarı / mavi / beyaz / kırmızı tüp) + sünger
    ("Objects", (67, 385, 95, 414), 0, 2, 0.5),
    ("Objects", (102, 389, 120, 409), 0, 2, 0.8),
    ("Objects", (421, 387, 443, 413), 0, 2, 0.5),
    ("Objects", (450, 399, 465, 415), 0, 1, 0.8),
    ("Objects", (321, 326, 352, 365), 0, 2, 0.4),
    ("Objects", (358, 339, 378, 366), 0, 2, 0.7),
    ("Objects", (118, 422, 139, 442), 0, 2, 0.5),
    ("Objects", (145, 431, 160, 445), 0, 1, 0.7),
    ("Objects", (449, 274, 464, 301), 0, 2, 0.5),
    ("Objects", (424, 422, 442, 441), 0, 2, 0.5),
    ("Objects", (450, 429, 464, 445), 0, 1, 0.7),
    ("Objects", (408, 339, 427, 368), 0, 2, 0.5),
    ("Objects", (433, 343, 447, 365), 0, 1, 0.6),
    ("Objects", (452, 351, 461, 366), 0, 1, 0.7),
    ("Objects", (18, 273, 31, 288), 0, 1, 0.5),
    ("Objects", (36, 268, 62, 293), 0, 2, 0.3),
    ("Objects", (310, 260, 347, 299), 0, 2, 0.15),  # deniz kestanesi (seyrek)
    # mavi kabarcık yosun / kahve çakıl / koyu çubuk yosun / yeşil yassı yosun
    ("Objects", (233, 424, 248, 441), 0, 0, 1.0),
    ("Objects", (258, 433, 270, 447), 0, 0, 1.0),
    ("Objects", (292, 421, 314, 440), 0, 0, 1.0),
    ("Objects", (326, 424, 346, 441), 0, 0, 1.2),
    ("Objects", (353, 431, 366, 442), 0, 0, 1.5),
    ("Objects", (17, 420, 30, 443), 0, 0, 1.0),
    ("Objects", (34, 424, 45, 443), 0, 0, 1.0),
    ("Objects", (50, 423, 58, 443), 0, 0, 1.0),
    ("Objects", (261, 455, 286, 474), 0, 1, 0.8),
    ("Objects", (294, 458, 316, 473), 0, 1, 1.0),
    ("Objects", (328, 459, 345, 472), 0, 1, 1.2),
    # Details.png - yassı çakıl taşları + koyu taşlar
    ("Details", (25, 27, 37, 38), 0, 0, 1.5),
    ("Details", (83, 27, 95, 38), 0, 0, 1.5),
    ("Details", (68, 32, 80, 43), 0, 0, 1.5),
    ("Details", (48, 37, 60, 48), 0, 0, 1.5),
    ("Details", (54, 112, 77, 129), 0, 1, 1.0),
    ("Details", (16, 121, 39, 138), 0, 1, 1.0),
    ("Details", (29, 221, 52, 238), 0, 1, 1.0),
    ("Details", (21, 263, 43, 281), 0, 1, 0.8),
    ("Details", (53, 262, 73, 281), 0, 1, 0.8),
    ("Details", (112, 272, 127, 286), 0, 1, 1.0),
    # ANİMASYONLU yosunlar (6 kare)
    ("Animated_objects3", (7, 76, 23, 108), 32, 1, 1.5),
    ("Animated_objects3", (10, 133, 23, 174), 32, 2, 1.2),
    ("Animated_objects3", (9, 192, 27, 222), 32, 1, 1.5),
    ("Animated_objects3", (10, 256, 23, 286), 32, 1, 1.5),
    ("Animated_objects3", (7, 112, 22, 122), 32, 0, 1.5),
    ("Animated_objects2", (14, 184, 33, 237), 64, 2, 0.8),
    ("Animated_objects2", (15, 336, 31, 349), 64, 0, 1.5),
    ("Animated_objects2", (15, 448, 31, 461), 64, 0, 1.5),
    ("Animated_objects2", (20, 304, 40, 316), 64, 0, 1.2),
    ("Animated_objects5", (11, 190, 26, 235), 48, 2, 1.0),
    ("Animated_objects5", (14, 288, 31, 317), 48, 1, 1.2),
    ("Animated_objects5", (11, 240, 22, 250), 48, 0, 1.2),
    ("Animated_objects5", (13, 80, 34, 90), 48, 0, 1.0),
    ("Animated_objects4", (26, 181, 42, 238), 48, 2, 0.5),
    ("Animated_objects4", (27, 320, 41, 350), 48, 2, 0.6),
    ("Animated_objects4", (25, 288, 39, 301), 48, 1, 0.8),
    ("Animated_objects1", (21, 164, 58, 208), 96, 2, 0.15),  # pembe deniz şakayığı (seyrek)
    # kabarcık çıkan delikler / kabarcık sütunu
    ("Bubbles", (17, 448, 46, 496), 48, 2, 0.35),
    ("Bubbles", (10, 144, 22, 179), 48, 1, 0.3),
    ("Bubbles", (4, 240, 15, 268), 48, 1, 0.3),
]
KARE = 6


def _kes(img, kutu, adim):
    """Parçanın 6 karesinin birleşik sınır kutusu kare 0 koordinatında (sallanma kare 0'ın dışına taşabilir)."""
    x0, y0, x1, y1 = kutu
    if not adim:
        k = img.crop(kutu)
        bb = k.getbbox()
        return [k.crop(bb)]
    kareler = [img.crop((x0 + adim * i, y0, x1 + adim * i, y1)) for i in range(KARE)]
    bb = None
    for k in kareler:
        b = k.getbbox()
        if b is None:
            continue
        bb = b if bb is None else (min(bb[0], b[0]), min(bb[1], b[1]), max(bb[2], b[2]), max(bb[3], b[3]))
    return [k.crop(bb) for k in kareler]


def taban(klasor: str, balik_kaynak: Image.Image):
    sayfalar = {}
    parcalar = []  # (kareler, bölge, ağırlık)
    for ad, kutu, adim, bolge, agirlik in SECIM:
        if ad not in sayfalar:
            sayfalar[ad] = Image.open(os.path.join(klasor, ad + ".png")).convert("RGBA")
        parcalar.append((_kes(sayfalar[ad], kutu, adim), bolge, agirlik))
    for kutu, bolge, agirlik in BALIK_PAKETI_TABAN:
        k = balik_kaynak.crop(kutu)
        parcalar.append(([k.crop(k.getbbox())], bolge, agirlik))
    # raf paketleme (genişlik 512)
    GEN = 512
    x = y = raf = 0
    yer = []
    for kareler, _, _ in parcalar:
        w = kareler[0].width * len(kareler)
        h = kareler[0].height
        if x + w > GEN:
            x, y, raf = 0, y + raf + 1, 0
        yer.append((x, y))
        x += w + 1
        raf = max(raf, h)
    yuk = y + raf
    atlas = Image.new("RGBA", (GEN, yuk))
    satirlar = []
    for (kareler, bolge, agirlik), (px, py) in zip(parcalar, yer):
        w, h = kareler[0].size
        for i, k in enumerate(kareler):
            atlas.alpha_composite(k, (px + i * w, py))
        satirlar.append((px, py, w, h, len(kareler), bolge, agirlik))
    return atlas, satirlar


def _balik_kaynagi(yol: str) -> Image.Image:
    if yol.lower().endswith(".zip"):
        with zipfile.ZipFile(yol) as z:
            ad = next(n for n in z.namelist() if n.lower().endswith(".png"))
            return Image.open(io.BytesIO(z.read(ad))).convert("RGBA")
    return Image.open(yol).convert("RGBA")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--balik", default=VARSAYILAN_BALIK)
    ap.add_argument("--taban", default=VARSAYILAN_TABAN)
    a = ap.parse_args()
    os.makedirs(CIKTI, exist_ok=True)
    kaynak = _balik_kaynagi(a.balik)
    sayfa, bg, by, bs = baliklar(kaynak)
    sayfa.save(os.path.join(CIKTI, "baliklar.png"))
    atlas, satirlar = taban(a.taban, kaynak)
    atlas.save(os.path.join(CIKTI, "deniz_tabani.png"))
    sat = ",\n\t".join("[%d, %d, %d, %d, %d, %d, %.2f]" % s for s in satirlar)
    gd = (
        "extends RefCounted\n\n"
        "## ÜRETİLDİ: tools/gen_su_yasami.py (elle düzenleme - üreteci değiştirip yeniden koş). Kullanan: scripts/su_yasami.gd.\n\n"
        "const BALIK_TEX := \"res://assets/decor/su_yasami/baliklar.png\"\n"
        "## Balık sayfası: satır = tür, sütun 0-3 sola yüzme, 4-7 sağa yüzme (kuyruk sallanması).\n"
        "const BALIK_HUCRE := Vector2i(%d, %d)\n"
        "const BALIK_TUR := %d\n"
        "const TABAN_TEX := \"res://assets/decor/su_yasami/deniz_tabani.png\"\n"
        "## [x, y, w, h, kare_sayısı, bölge (0 kıyı sığlığı / 1 her yer / 2 açık su), ağırlık]; kareler yan yana (x + i * w), 150 ms.\n"
        "const PARCALAR := [\n\t%s,\n]\n" % (bg, by, bs, sat)
    )
    with open(ATLAS_GD, "w", encoding="utf-8", newline="\n") as f:
        f.write(gd)
    print("baliklar.png", sayfa.size, "hucre", (bg, by), "| deniz_tabani.png", atlas.size, "parca", len(satirlar))


if __name__ == "__main__":
    main()
