# Pembe (karakter 16) ikonlarını oyuna yazar - kullanıcı seçimi 2026-12-05 (artifact "Pembe Yetenek İkonları", db pembe_secim2):
#   Q Pembe Cam   : "e piksel"  2-52b  (skill icon 2/skill 52(1).png) -> pembe, piksel
#   E Süper Uçuş  : "A pembe"   FAI-E3 (Genel iconlar paketi) -> pembeye toplanmış ton (pembe_sayfa.gather), paket ikonu zaten piksel
#   R Kristal Işın: "a · 1-31"  1-31   (skill icon 1/skill 31.png) ORİJİNAL renk (zaten pembe) -> piksel
#   P Pembe Zırh  : "f piksel"  2-7b   (skill icon 2/skill 7(1).png) -> pembe, piksel
# Piksel çevirme (boyalı 256 px -> oyunun 48x48 sanat x3 = 144 kuralı, uygula.py ile aynı biçim): koyu zemine düzleştir ->
# (seçime göre) pembeye topla -> 48 px alan ortalaması -> 24 renk, DİTHER YOK -> tek kalan pikselleri komşu çoğunluğuna çek
# (gürültü "parazit" olmasın, kullanıcı kuralı) -> x3 en yakın. Eski geçici ikonlar out/pembe_yedek/'e kopyalanır.
# Kullanım: python -I pembe_ikon_yaz.py   (çıktı + out/pembe_son.png karşılaştırma)
import os, sys, shutil
from collections import Counter
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ikon_secim as K  # noqa: E402
import pembe_sayfa as P  # noqa: E402
import pembe_efekt_sayfa as PE  # noqa: E402

SKILLS = os.path.join(K.ROOT, "assets", "skills")
YEDEK = os.path.join(HERE, "out", "pembe_yedek")
ART, SCALE, COLORS = 48, 3, 24
SECIM = [  # (dosya, kaynak, anahtar, pembe mi)
    ("pembe_cam_duvar_icon", "efekt", "2-52b", True),
    ("pembe_ucus_icon", "paket", "FAI-E3", True),
    ("pembe_kristal_isin_icon", "efekt", "1-31", False),
    ("pembe_passive_icon", "efekt", "2-7b", True),
]


def despeckle(a):
    """8 komşusundan hiçbiri kendi renginde olmayan pikseli komşuların en sık rengine çeker (tek geçiş)."""
    h, w, _ = a.shape
    out = a.copy()
    for y in range(h):
        for x in range(w):
            nb = [tuple(a[yy, xx]) for yy in range(max(0, y - 1), min(h, y + 2)) for xx in range(max(0, x - 1), min(w, x + 2))
                  if (yy, xx) != (y, x)]
            me = tuple(a[y, x])
            if me not in nb:
                out[y, x] = Counter(nb).most_common(1)[0][0]
    return out


def pixelate(rgb, pink):
    if pink:
        rgb = P.gather(rgb, P.PINK, 0.5)
    small = rgb.resize((ART, ART), Image.BOX)
    q = small.quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    a = despeckle(np.asarray(q))
    return Image.fromarray(a, "RGB").resize((ART * SCALE, ART * SCALE), Image.NEAREST)


def build():
    items = PE.load_items()
    gicons = K.load_icons()
    out = {}
    for name, src, key, pink in SECIM:
        if src == "efekt":
            im = Image.open(items[key]).convert("RGBA")
            bg = Image.new("RGBA", im.size, (20, 14, 9, 255))
            bg.alpha_composite(im)
            out[name] = pixelate(bg.convert("RGB"), pink).convert("RGBA")
        else:  # paket ikonu: uygula.make_icon ile aynı yol (144 LANCZOS -> ton -> 48 LANCZOS -> x3)
            im = gicons[key].convert("RGB").resize((144, 144), Image.LANCZOS)
            im = P.gather(im, P.PINK) if pink else im
            out[name] = im.resize((ART, ART), Image.LANCZOS).resize((ART * SCALE, ART * SCALE), Image.NEAREST).convert("RGBA")
    return out


def main():
    icons = build()
    os.makedirs(YEDEK, exist_ok=True)
    sheet = Image.new("RGB", (4 * 160 + 10, 2 * 160 + 10), (36, 28, 22))
    for i, (name, _src, _key, _p) in enumerate(SECIM):
        path = os.path.join(SKILLS, name + ".png")
        if os.path.exists(path) and not os.path.exists(os.path.join(YEDEK, name + ".png")):
            shutil.copy2(path, os.path.join(YEDEK, name + ".png"))
        old = Image.open(os.path.join(YEDEK, name + ".png")).convert("RGBA").resize((144, 144), Image.NEAREST)
        sheet.paste(old, (10 + i * 160, 10), old)
        icons[name].save(path)
        sheet.paste(icons[name].convert("RGB"), (10 + i * 160, 170))
    sheet.save(os.path.join(HERE, "out", "pembe_son.png"))
    print("yazıldı:", ", ".join(n for n, *_ in SECIM))


if __name__ == "__main__":
    main()
