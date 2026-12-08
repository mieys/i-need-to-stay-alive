# ÇÖL EVİ (2026-12-05, kullanıcı: "masaüstünde craftpix ... glassblowers workshop ... var. bununla yeni bir ev ve ev iç dizaynı yapar mısın.
# iç dizaynı başka assetler aracılığı ile yap ama dışı bunun gibi olsun. iç tasarımı diğer evlerden farklı yap hafif cozy ve sıcakta hayatta
# kalmaya çalışan bir çöl evi gibi tasarla. bu ev mini çöldeki ev ile değiştirilecek"):
#  - DIŞ: craftpix "Free Glassblower's Workshop" paketinin kiremit çatılı, taş tabanlı evi + yanında gölgelik TENTE + tentenin altında su
#    fıçısı / sandıklar (paketin kendi Tiled örneğindeki gibi). Parçalar katman katman PİKSEL olarak birleştirilip 16 px karolara kesilir
#    (tente çatı saçağının altına, sandıklar tentenin altına doğru oturur; karo ızgarasına bağlı kalmadan) -> harita/Çöl ev/Col_ev_dis.png.
#    Çöl Yarımadası (tools/col_ada/gen_col_ada.py) eski kütük evin yerine bunu basar (kapı aynı sütunda, taban aynı satırda).
#  - İÇ ("E"): duvar kabuğu + döşeme evin dışıyla aynı paketten (paketin iç duvarları, kendi Tiled örneği Interior.tmx'teki dizilişle:
#    kenarı tutan şerit dizileri; ÜÇ ODA: paketin sütun parçasından uzatılmış dikey duvar + yatay bölme, ahşap / mavi-gri taş döşeme),
#    EŞYALAR başka paketlerden:
#    Pazar (örtülü sofra + tabureler, kavun / karpuz kasaları, testiler, kırmızı halı), Kamp alanı (yer yatakları, baharat
#    çuvalları, bavul, kilim), Tüccar (kavanoz rafı, su leğeni, deri germe çerçevesi, fıçılar) + oyunun İŞLEVSEL eşyaları (babaanne: çift
#    yatak, kazan, tezgah, tabak rafı; tabureler oturma yeri; ışık: mum, fener). Kitaplık / mavi koltuk YOK (kullanıcı 2026-12-05).
#
# Çıktılar:
#   harita/Çöl ev/{Exterior_house,Walls_interior}.png               ham sayfalar (--paket ile yeniden kopyalanır)
#   harita/Çöl ev/Col_ev_dis.png + .tsx                              dış ev karoları (gen_col_ada.py load_house_col())
#   harita/Ev içi/col/Col_duvar.png + .tsx                            iç duvar / döşeme karoları
#   harita/Ev içi/col/Pencere.png + .tsx                              pencere: kare 0 gece, kare 1 gündüz (ad "Pencere.png" şart)
#   harita/Ev içi/col/Col_esya.png + .tsx                             başka paketlerden kesilmiş eşyalar (temiz ızgarada)
#   harita/col_ev_ici.tmx                                             iç mekan "E" -> bake: Godot --headless --path . -s res://tools/bake_ev_ici.gd -- e
#   tools/col_ev/out/col_ev_ici{,_aksam,_gunduz}.png + col_ev_dis.png önizleme
#
#   python tools/col_ev/gen_col_ev.py [--paket <glassblower PNG klasörü>] [--kaynak <"Harita içerikleri" klasörü>]
import os
import shutil
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
HARITA = os.path.join(ROOT, "harita")
CEV = os.path.join(HARITA, "Çöl ev")
EVC = os.path.join(HARITA, "Ev içi", "col")
OUT = os.path.join(HERE, "out")
TMX_OUT = os.path.join(HARITA, "col_ev_ici.tmx")
ICERIK_VARSAYILAN = os.path.abspath(os.path.join(ROOT, "..", "Harita içerikleri"))

sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261019", "cozy_ev"))
import gen_cozy_ev as G  # noqa: E402

T = 16


def arg(name):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else None


def tsx(path, name, img_name, w, h, cols):
    n = (w // T) * (h // T)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<tileset version="1.10" tiledversion="1.12.2" name="{name}" tilewidth="16" tileheight="16" tilecount="{n}" columns="{cols}">\n'
                f' <image source="{img_name}" width="{w}" height="{h}"/>\n'
                '</tileset>\n')


# ---------------------------------------------------------------- ham sayfalar
# (repo adı, paket klasörüne göre kaynak) - glassblower paketi --paket'ten
RAW_PAKET = [("Exterior_house.png", "Exterior_house.png"), ("Walls_interior.png", "Walls_interior.png")]
RAW_ICERIK = []


def copy_raw():
    os.makedirs(CEV, exist_ok=True)
    os.makedirs(EVC, exist_ok=True)
    pk, ic = arg("--paket"), arg("--kaynak")
    if pk:
        for dst, src in RAW_PAKET:
            shutil.copyfile(os.path.join(pk, src), os.path.join(CEV, dst))
    if ic:
        for dst, src in RAW_ICERIK:
            shutil.copyfile(os.path.join(ic, src), os.path.join(CEV, dst))
    for dst, _ in RAW_PAKET + RAW_ICERIK:
        assert os.path.exists(os.path.join(CEV, dst)), "ham sayfa yok: %s (--paket / --kaynak)" % dst


def raw(name):
    return Image.open(os.path.join(CEV, name)).convert("RGBA")


# ---------------------------------------------------------------- DIŞ EV
# Ev bloğu = Exterior_house.png hücre 0..8 x 0..9 (144x160 px; 0. sütun soldaki saçak + tabela, 8. sütun sağ saçak, 0. satır baca).
# Katmanlar (gen_dort_kose HOUSE_LAYERS adları): "Ev" = gövde (hücre 1..7 x 1..9, kapı hariç) + tentenin altındaki fıçı/sandıklar
# (oyunda çarpışma, house_interior.gd evi bu katmanın en büyük kümesinden bulur), "ev kapı" = kapı (sütun 4, satır 8..9), "Ev Çatı 1" =
# saçaklar + baca + tabela + TENTE (çarpışmasız; tentenin altından yürünür).
EXT_HOUSE = (0, 0, 144, 160)            # sayfa px dikdörtgeni (ev bloğu, hedefte 0,0)
EXT_BODY = (16, 16, 128, 160)           # bu dikdörtgendeki ev pikselleri "Ev"
EXT_DOOR = (64, 128, 80, 160)           # "ev kapı" (giriş sütunu 4)
EXT_DOOR_COL, EXT_BOTTOM_ROW = 4, 9
EXT_TENT = ((256, 0, 320, 80), (112, 80))     # tente (sayfa sütun 16..19, satır 0..4): bez sol kenarı (x 268) duvarın sağ kenarına (~124),
                                              # direk dibi (y 77) evin tabanına (~157) -> tam 9 sütun sola, 5 satır aşağı
EXT_CRATES = ((336, 8, 384, 56), (124, 104))  # fıçı + sandıklar (sayfa x 338..378): tentenin altında, direğin solunda, taban ~152
EXT_W, EXT_H = 11, 10                   # hücre (tente sütun 10'a kadar)
EXT_LAYERS = ["Ev ayrıntı", "Ev", "ev kapı", "Ev Çatı 1"]


def ext_layer_images(src=None):
    """Katman adı -> EXT_W x EXT_H hücrelik RGBA görüntü (yalnız ham sayfadan, yan etkisiz - gen_col_ada da çağırır)."""
    src = src or raw("Exterior_house.png")
    W, H = EXT_W * T, EXT_H * T
    house = src.crop(EXT_HOUSE)
    a = np.asarray(house).copy()
    body = np.zeros(a.shape[:2], bool)
    bx0, by0, bx1, by1 = EXT_BODY
    body[by0:by1, bx0:bx1] = True
    door = np.zeros(a.shape[:2], bool)
    dx0, dy0, dx1, dy1 = EXT_DOOR
    door[dy0:dy1, dx0:dx1] = True

    def part(mask):
        b = a.copy()
        b[~mask] = 0
        im = Image.new("RGBA", (W, H))
        im.alpha_composite(Image.fromarray(b, "RGBA"), (0, 0))
        return im
    ev = part(body & ~door)
    kapi = part(door)
    roof = Image.new("RGBA", (W, H))
    (r, (tx, ty)) = EXT_TENT
    roof.alpha_composite(src.crop(r), (tx, ty))          # tente ÖNCE: çatı saçağı onun üstüne
    roof.alpha_composite(part(~body), (0, 0))
    (r, (cx, cy)) = EXT_CRATES
    ev.alpha_composite(src.crop(r), (cx, cy))
    return {"Ev ayrıntı": Image.new("RGBA", (W, H)), "Ev": ev, "ev kapı": kapi, "Ev Çatı 1": roof}


def ext_tiles(src=None):
    """(karo listesi, katman -> {(dx, dy): yerel karo no}); aynı karolar tek kez."""
    imgs = ext_layer_images(src)
    tiles, index, cells = [], {}, {n: {} for n in EXT_LAYERS}
    for name in EXT_LAYERS:
        im = imgs[name]
        for cy in range(EXT_H):
            for cx in range(EXT_W):
                t = im.crop((cx * T, cy * T, cx * T + T, cy * T + T))
                if t.getbbox() is None:
                    continue
                key = t.tobytes()
                if key not in index:
                    index[key] = len(tiles)
                    tiles.append(t)
                cells[name][(cx, cy)] = index[key]
    return tiles, cells


EXT_COLS = 16
EXT_TSX = "Çöl ev/Col_ev_dis.tsx"   # harita/'ya göre


def make_ext_sheet():
    tiles, cells = ext_tiles()
    rows = (len(tiles) + EXT_COLS - 1) // EXT_COLS
    sheet = Image.new("RGBA", (EXT_COLS * T, rows * T))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, ((i % EXT_COLS) * T, (i // EXT_COLS) * T))
    sheet.save(os.path.join(CEV, "Col_ev_dis.png"))
    tsx(os.path.join(CEV, "Col_ev_dis.tsx"), "Çöl ev dış", "Col_ev_dis.png", sheet.width, sheet.height, EXT_COLS)
    return tiles, cells


def load_house_col(firstgid):
    """gen_col_ada için: katman -> {(dx, dy): gid} (D.load_house() biçimi). Sayfa dosyası bu üretimle aynı olmalı."""
    tiles, cells = ext_tiles()
    sheet = Image.open(os.path.join(CEV, "Col_ev_dis.png")).convert("RGBA")
    for i, t in enumerate(tiles):
        x, y = (i % EXT_COLS) * T, (i // EXT_COLS) * T
        assert sheet.crop((x, y, x + T, y + T)).tobytes() == t.tobytes(), "Col_ev_dis.png eski: python tools/col_ev/gen_col_ev.py"
    return {n: {xy: firstgid + i for xy, i in c.items()} for n, c in cells.items()}


# ---------------------------------------------------------------- İÇ DUVAR SAYFASI (paketin iç duvarları + paketin zeminleri)
# Kullanıcı (2026-12-05): "zemin hiç uyumlu değil ... duvarları daha iyi yap yanlış yapmışsın". Duvarlar artık paketin kendi Tiled
# örneğindeki (Interior.tmx) gibi: uzun duvar şeridinin (satır 8..10) sütunları rastgele değil, kenar pikselleri BİREBİR tutan dizilerle
# (wall_seq: paketin yazarının dizileri de böyle, ör. 9->3 / 5->9 / 12->5 geçişleri). Zemin: paketin ahşap döşemesi (hücre başına karışık
# satır, örnekteki gibi) + mavi-gri taşı (serin kiler).
# DİKEY DUVAR (kullanıcı 2026-12-05: "çok simetrik ve sıkıcı ... odalandırma zayıf, 3 oda yapabilirsin"): paketin tek dikey duvar parçası
# 1 karelik SÜTUN (sayfa 1,1 koyu üst + 1,2..1,4 yüz; krem kenarı / dış çizgisi komşu sütunlarda: 0,* ve 2,*). Uzun dikey duvar = koyu
# üst ("void") aşağı uzatılır, iki yanına yan duvarın krem şeridi (s_r / s_l), kapı boşluğunun üstünde sütun yüzü (pf*) + dış çizgileri
# (pl* / pr*), boşluğun altında sütunun tepe kapağı (line + cap_l / cap_r köşeleri). Hepsi paketin pikselleri, yeni çizim yok.
_gw = _gwa = None
NAMES, TILES = [], {}


def gw(c, r):
    return _gw.crop((c * T, r * T, c * T + T, r * T + T))


def add(name, img):
    assert name not in TILES, name
    TILES[name] = img
    NAMES.append(name)


# Pencere camı: hamam paketiyle AYNI üç cam rengi (aynı craftpix serisi) -> gen_hamam_ev'in gece / gündüz karşılıkları
GLASS = {(103, 102, 165): 0, (123, 133, 195): 1, (136, 169, 215): 2}
GLASS_NIGHT = [(101, 88, 128), (112, 103, 155), (113, 123, 192)]
GLASS_DAY = [(156, 196, 222), (196, 224, 238), (240, 249, 253)]
# 3 karo yüksek duvar parçaları: bölge -> sayfadaki ilk satır. "S" uzun şerit (sütun 1..12 orta, 6..8 pencereli), "B" kutu uçları
# (sütun 3 sol ucu / 4 sağ ucu, kenarı krem: yan duvarın krem çizgisini sürdürür).
REG = {"S": 8, "B": 0}
MID = [("S", c) for c in range(1, 13)]
WIN = {("S", 6), ("S", 7), ("S", 8)}
WOOD_ROWS = 6          # ahşap döşeme: sütun 9, satır 0..5
TAS = (15, 8)          # mavi-gri taş döşeme
SEAM_OK = 260          # paketin örneğinde de 172..188'lik (tek piksel ton farkı) geçişler var; bunun üstü "dikiş" sayılır


def _piece(p):
    reg, c = p
    r = REG[reg]
    return _gwa[r * T:(r + 3) * T, c * T:(c + 1) * T]


_seam = {}


def seam_cost(a, b):
    """a'nın sağına b gelince kenar farkı: b'nin sayfadaki SOL komşusunun sağ kenarı ile a'nın sağ kenarı (0 = kusursuz)."""
    if (a, b) not in _seam:
        if a[0] == b[0] and b[1] == a[1] + 1:
            v = 0
        elif b[1] == 0:
            v = 10 ** 6
        else:
            v = int(np.abs(_piece(a)[:, -1:] - _piece((b[0], b[1] - 1))[:, -1:]).sum())
        _seam[(a, b)] = v
    return _seam[(a, b)]


def wall_seq(left, right, n, win_at=()):
    """n parçalık duvar: 0 = left, n-1 = right, aradakiler şeritten. win_at konumlarında pencereli sütun (6..8), başka yerde asla.
    En küçük toplam kenar farkı; kısa tekrar (son 4 parçada aynısı) cezalı -> desen tek düze değil. Durum = son iki parça."""
    best = {(None, left): (0, [left])}
    for pos in range(1, n - 1):
        nb = {}
        for p in MID:
            if (pos in win_at) != (p in WIN):
                continue
            for (_, q), (c, path) in best.items():
                s = seam_cost(q, p)
                cc = c + s + (150 if p in path[-4:] else 0) + (10 ** 5 if s > SEAM_OK else 0)
                if cc < nb.get((q, p), (10 ** 9,))[0]:
                    nb[(q, p)] = (cc, path + [p])
        best = nb
    c, path = min(((c + seam_cost(q, right), path + [right]) for (_, q), (c, path) in best.items()), key=lambda t: t[0])
    seams = [seam_cost(path[i], path[i + 1]) for i in range(len(path) - 1)]
    assert max(seams) <= SEAM_OK, ("duvar dikişi", left, right, n, max(seams))
    return path


def make_wall_sheet():
    global _gw, _gwa
    _gw = raw("Walls_interior.png")
    _gwa = np.asarray(_gw).astype(int)
    add("void", gw(1, 1))
    add("o_tl", gw(0, 5))
    add("o_t", gw(1, 5))
    add("o_tr", gw(2, 5))
    add("o_l", gw(0, 6))
    add("o_r", gw(2, 6))
    add("s_l", gw(2, 1))       # sol duvar: hücrenin sol 2 px'i krem
    add("s_r", gw(0, 1))       # sağ duvar: sağ 2 px krem
    add("line", gw(1, 0))      # alt / bölme duvarı üst çizgisi: alt 2 px krem
    add("c_bl", gw(3, 3))
    add("c_br", gw(4, 3))
    add("e_l", gw(9, 6))
    add("e", gw(10, 6))
    add("e_r", gw(11, 6))
    add("cap_l", gw(0, 0))     # dikey duvar sütununun tepe kapağı: krem köşe (sol komşu) / (sağ komşu); ortası "line"
    add("cap_r", gw(2, 0))
    for k in range(3):
        add("pf%d" % k, gw(1, 2 + k))   # sütun yüzü (dikey duvarın kapı boşluğuna bakan ucu)
        add("pl%d" % k, gw(0, 2 + k))   # yüzün sol komşudaki dış çizgisi + gölgesi
        add("pr%d" % k, gw(2, 2 + k))
    for k in range(3):
        for reg, cols in (("B", (3, 4)), ("S", range(1, 13))):
            for c in cols:
                add("%s%d_%d" % (reg, c, k), gw(c, REG[reg] + k))
    for r in range(WOOD_ROWS):
        add("w%d" % r, gw(9, r))
    add("tas", gw(*TAS))
    cols = 16
    rows = (len(NAMES) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * T, rows * T))
    for i, n in enumerate(NAMES):
        sheet.alpha_composite(TILES[n], ((i % cols) * T, (i // cols) * T))
    sheet.save(os.path.join(EVC, "Col_duvar.png"))
    tsx(os.path.join(EVC, "Col_duvar.tsx"), "Col_duvar", "Col_duvar.png", sheet.width, sheet.height, cols)
    # pencere (paketin pencereli duvar hücresi 6,9: pencere tek hücrenin içinde) -> kare 0 gece, kare 1 gündüz
    win = gw(6, 9)
    night, day = win.copy(), win.copy()
    pn, pd = night.load(), day.load()
    mask = np.zeros((T, T), bool)
    for y in range(T):
        for x in range(T):
            c = pn[x, y]
            k = GLASS.get(c[:3])
            if k is not None and c[3]:
                pn[x, y] = GLASS_NIGHT[k] + (c[3],)
                pd[x, y] = GLASS_DAY[k] + (c[3],)
                mask[y, x] = True
    assert mask.sum() > 40, "pencere camı bulunamadı"
    pw = Image.new("RGBA", (2 * T, T))
    pw.alpha_composite(night, (0, 0))
    pw.alpha_composite(day, (T, 0))
    pw.save(os.path.join(EVC, "Pencere.png"))
    tsx(os.path.join(EVC, "Pencere.tsx"), "Pencere col", "Pencere.png", 2 * T, T, 2)
    G._cam_maske = mask


# ---------------------------------------------------------------- EŞYA SAYFASI (başka paketlerden kesilir)
# ad -> (kaynak, sayfa px dikdörtgeni x0, y0, x1, y1). Dikdörtgene komşu sprite taşarsa: dikdörtgende pikselinin yarısından azı kalan
# bağlı bileşenler atılır (yalnız --kaynak ile yeniden kesilir; yoksa harita/Ev içi/col/Col_esya.png olduğu gibi kullanılır).
SRC = {
    "PZ": os.path.join("Pazar Meydani Assetleri", "Tiled_files", "Objects.png"),
    "KP": os.path.join("kamp alanı", "PNG", "Tents_n_objects.png"),
    "TC": os.path.join("tüccar", "Tiled_files", "House_interior_objects.png"),
}
OBJ = [
    ("tabure", "PZ", (161, 356, 170, 369)),       # tabure: İLK sırada kalmalı -> atlas (0,0) = babaanne_npc.gd STOOL_ATLAS
    ("sofra", "PZ", (171, 345, 198, 372)),        # beyaz örtülü yuvarlak sofra
    ("raf_kavanoz", "TC", (182, 14, 202, 58)),    # kavanoz / şişe rafı (kiler)
    ("karpuz", "PZ", (247, 177, 272, 212)),       # karpuz kasası (sol üstündeki mısır çuvalı SIL ile)
    ("kavun", "PZ", (272, 184, 296, 216)),        # kavun kasası
    ("bal_kabagi", "PZ", (297, 180, 318, 212)),   # bal kabağı kasası
    ("hali_kirmizi", "PZ", (414, 394, 466, 454)),  # kırmızı oval halı
    ("testi", "PZ", (365, 198, 371, 217)),        # beyaz testi
    ("testi2", "PZ", (450, 190, 462, 210)),
    ("cuval", "PZ", (386, 152, 400, 171)),
    ("yer_yatagi", "KP", (268, 722, 305, 752)),   # yer yatağı (turuncu döşek)
    ("baharat", "KP", (178, 694, 197, 714)),      # baharat çuvalı
    ("cuval_mor", "KP", (248, 694, 270, 720)),
    ("bavul", "KP", (83, 724, 129, 764)),         # kayışlı yolcu sandığı
    ("kilim", "KP", (264, 496, 342, 550)),        # kırmızı kilim
    ("legen", "TC", (389, 97, 427, 124)),         # su leğeni
    ("deri_germe", "TC", (554, 7, 608, 60)),      # deri germe çerçevesi
    ("fici_cift", "TC", (480, 94, 515, 120)),     # iki fıçı (su)
]
ESYA_COLS = 16
# komşu sprite artığı: ad -> [(kaynak px x0, y0, x1, y1)] içindeki YEŞİL OLMAYAN pikseller silinir (karpuzun yaprakları kalır)
SIL = {"karpuz": [(245, 176, 254, 184)]}


def _sil(name, rect, crop):
    a = np.asarray(crop).copy()
    for x0, y0, x1, y1 in SIL.get(name, []):
        for y in range(max(y0, rect[1]), min(y1, rect[3])):
            for x in range(max(x0, rect[0]), min(x1, rect[2])):
                p = a[y - rect[1], x - rect[0]]
                if p[3] and not int(p[1]) > int(p[0]):
                    a[y - rect[1], x - rect[0]] = 0
    return Image.fromarray(a, "RGBA")


def _isolate(crop):
    """Dikdörtgen kesitinde, pikselinin yarısından azı kesitte kalan (yani komşu sprite'tan taşan) bileşenleri sil - kaba: kesit kenarına
    değen ve kesit içindeki opak alanı küçük (< %15) bileşenler atılır."""
    a = np.asarray(crop).copy()
    op = a[..., 3] > 0
    h, w = op.shape
    lab = np.zeros((h, w), int)
    n = 0
    for y in range(h):
        for x in range(w):
            if op[y, x] and not lab[y, x]:
                n += 1
                st = [(y, x)]
                lab[y, x] = n
                while st:
                    cy, cx = st.pop()
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            yy, xx = cy + dy, cx + dx
                            if 0 <= yy < h and 0 <= xx < w and op[yy, xx] and not lab[yy, xx]:
                                lab[yy, xx] = n
                                st.append((yy, xx))
    if n <= 1:
        return crop
    sizes = [(lab == i).sum() for i in range(n + 1)]
    big = max(sizes[1:])
    for i in range(1, n + 1):
        m = lab == i
        edge = m[0].any() or m[-1].any() or m[:, 0].any() or m[:, -1].any()
        if edge and sizes[i] < 0.15 * big:
            a[m] = 0
    return Image.fromarray(a, "RGBA")


def esya_layout():
    """ad -> (sütun, satır, en, boy) - yalnız dikdörtgen boyutlarından (deterministik); kutular arası 1 karo boşluk."""
    out, x, y, rowh = {}, 0, 0, 0
    for name, _, (x0, y0, x1, y1) in OBJ:
        w, h = -(-(x1 - x0) // T), -(-(y1 - y0) // T)
        if x + w > ESYA_COLS:
            x, y, rowh = 0, y + rowh + 1, 0
        out[name] = (x, y, w, h)
        x += w + 1
        rowh = max(rowh, h)
    return out, y + rowh


def make_esya_sheet():
    lay, rows = esya_layout()
    path = os.path.join(EVC, "Col_esya.png")
    ic = arg("--kaynak") or (ICERIK_VARSAYILAN if not os.path.exists(path) else None)
    if ic:
        srcs = {k: Image.open(os.path.join(ic, p)).convert("RGBA") for k, p in SRC.items()}
        sheet = Image.new("RGBA", (ESYA_COLS * T, rows * T))
        for name, sk, r in OBJ:
            c, rr, w, h = lay[name]
            crop = _isolate(_sil(name, r, srcs[sk].crop(r)))
            # kutunun altına (taban hizası) ve yatay ortasına
            ox = c * T + (w * T - crop.width) // 2
            oy = rr * T + h * T - crop.height
            sheet.alpha_composite(crop, (ox, oy))
        sheet.save(path)
    sheet = Image.open(path)
    tsx(os.path.join(EVC, "Col_esya.tsx"), "Col_esya", "Col_esya.png", sheet.width, sheet.height, ESYA_COLS)
    return lay


# ---------------------------------------------------------------- İÇ MEKAN "E"
FIRST = 2237   # gen_cozy_ev TS'nin son ilk-gid'i (KM 2233 + 4); hamam (D) ile aynı başlangıç, ayrı TMX


def extend_ts(lay):
    n_cw = ((len(NAMES) + 15) // 16) * 16
    G.TS["CW"] = (FIRST, "Ev içi/col/Col_duvar.tsx", 16)
    G.TS["CP"] = (FIRST + n_cw, "Ev içi/col/Pencere.tsx", 2)
    G.TS["CE"] = (FIRST + n_cw + 2, "Ev içi/col/Col_esya.tsx", ESYA_COLS)
    for name, (c, r, w, h) in lay.items():
        G.B["c_" + name] = ("CE", c, r, w, h)
    G.B["t_saksi"] = ("TV", 4, 12, 2, 3)     # taverna saksıları (gen_hamam_ev HB ile aynı)
    G.B["t_saksi2"] = ("TV", 6, 12, 2, 3)
    G.WIN_KEY = "CP"
    G._sheets.clear()


def cw(name):
    return G.TS["CW"][0] + NAMES.index(name)


# E YERLEŞİMİ (23x19, ÜÇ ODA, asimetrik; kullanıcı 2026-12-05: "çok simetrik ve sıkıcı ... 3 oda ... çok büyük olması şart değil"):
#   sol üst  YATAK ODASI (ahşap, 8x4): çift yatak, başucu testisi, yolcu sandığı + fener, kilim
#   sol alt  KİLER (mavi-gri taş, 8x4): bölmeye yaslı kavanoz rafı + karpuz / kavun kasaları, asılı fener, altta su fıçıları + çuvallar
#   sağ      ANA ODA (ahşap, 12x12, giriş burada, merkezden kaymış): üçlü küçük pencerenin altında saksı + testi, kazan ocağı, asılı et,
#            tezgah, tabak rafı; ortada halı + örtülü sofra + iki tabure (babaanne oturur); sağda su leğeni, köşede deri germe çerçevesi
# Odaları x = VX'teki DİKEY duvar ayırır (arka duvardan 2 karo çıkan sütun + iki kapı boşluğu: yatak odasına satır 8..9, kilere 14..15);
# yatak odası / kiler arasında yatay bölme (çizgi satır 10, yüz 11..13; ana odaya bakan ucu x = VX). Dikey duvarın koyu üstü + sütun yüzü
# + bölmenin ucu "Duvar yüzü"nde (karo karo TAM engel: kısa parçalar da delinmez), krem şeritler / dış çizgiler "Duvarlar"da (ince).
W_E, H_E = 23, 19
VX = 9                             # dikey duvar sütunu
E_LINE = 10                        # yatak odası alt çizgisi (bölmenin üstü)
E_PART = (11, 12, 13)              # bölme yüzü
E_BOTTOM = 18
STUB = ((3, 4), (5, 6, 7))         # arka duvardan çıkan sütun: koyu üst satırları, yüz satırları
GAP1, GAP2 = (8, 9), (14, 15)      # kapı boşlukları (yatak odası, kiler)
E_ENTRY = (12, 15)                 # e_l .. e_r (ortadaki ikisi "Kapı")
E_WIN = (11, 12, 13)               # ana odanın arka duvarında üçlü pencere (sol köşeye yakın)
E_ALT_PENCERE = (72, 224, 312)     # cozy_ev_light.gd BOTTOM_WINDOW_X_E ile aynı (kiler, giriş, ana odanın sağı)


def wood(x, y):
    """ahşap döşeme satırı: paketin örneğindeki gibi hücre başına karışık (deterministik), yan komşuyla aynı olmasın"""
    r = (x * 7 + y * 11 + (x * y) % 5) % WOOD_ROWS
    if x > 1 and r == (((x - 1) * 7 + y * 11 + ((x - 1) * y) % 5) % WOOD_ROWS):
        r = (r + 3) % WOOD_ROWS
    return "w%d" % r


def _face(m, layer, x0, seq, rows, solid_x=()):
    for i, (reg, c) in enumerate(seq):
        for k, y in enumerate(rows):
            m.set("Duvar yüzü" if x0 + i in solid_x else layer, x0 + i, y, cw("%s%d_%d" % (reg, c, k)))


def build_e():
    W, H = W_E, H_E
    G.W, G.H = W, H
    m = G.House()
    TOP, FACE = G.TOP, G.FACE
    R = W - 2
    for y in range(FACE[0], E_BOTTOM + 1):
        for x in range(1, R + 1):
            m.set("zemin", x, y, cw("tas" if x <= VX and y >= E_PART[-1] else wood(x, y)))
    # dış çerçeve
    m.set("Dış çerçeve", 0, TOP, cw("o_tl"))
    m.set("Dış çerçeve", W - 1, TOP, cw("o_tr"))
    for x in range(1, W - 1):
        m.set("Dış çerçeve", x, TOP, cw("o_t"))
    for y in range(TOP + 1, H):
        m.set("Dış çerçeve", 0, y, cw("o_l"))
        m.set("Dış çerçeve", W - 1, y, cw("o_r"))
    # arka duvarlar: yatak odası (penceresiz, serin) + ana oda (üçlü pencere)
    seq_y = wall_seq(("B", 3), ("B", 4), VX - 1)
    seq_m = wall_seq(("B", 3), ("B", 4), R - VX, win_at={x - VX - 1 for x in E_WIN})
    _face(m, "Duvar yüzü", 1, seq_y, FACE)
    _face(m, "Duvar yüzü", VX + 1, seq_m, FACE)
    for x in E_WIN:
        m.window(x, FACE[1])
    # DİKEY DUVAR: arka duvardan çıkan sütun (koyu üst + yüz, iki yanında dış çizgi)
    for y in STUB[0]:
        m.set("Duvar yüzü", VX, y, cw("void"))
    for k, y in enumerate(STUB[1]):
        m.set("Duvar yüzü", VX, y, cw("pf%d" % k))
        m.set("Duvarlar", VX - 1, y, cw("pl%d" % k))
        m.set("Duvarlar", VX + 1, y, cw("pr%d" % k))
    # kapı boşluklarının altındaki parçaların tepe kapağı
    for gy in (GAP1[-1], GAP2[-1]):
        m.set("Duvarlar", VX - 1, gy, cw("cap_l"))
        m.set("Duvarlar", VX, gy, cw("line"))
        m.set("Duvarlar", VX + 1, gy, cw("cap_r"))
    # orta parça: koyu üst (bölme çizgisi hizası) + bölmenin ana odaya bakan ucu (B4, krem sağ kenar)
    m.set("Duvar yüzü", VX, E_LINE, cw("void"))
    m.set("Duvarlar", VX + 1, E_LINE, cw("s_l"))
    m.set("Duvarlar", 1, E_LINE, cw("c_bl"))
    for x in range(2, VX - 1):
        m.set("Duvarlar", x, E_LINE, cw("line"))
    m.set("Duvarlar", VX - 1, E_LINE, cw("c_br"))
    part = wall_seq(("B", 3), ("B", 4), VX)
    _face(m, "Duvarlar", 1, part, E_PART, solid_x=(VX,))
    # alt parça: kilerin kapısından alt duvara
    for y in range(GAP2[-1] + 1, E_BOTTOM + 1):
        m.set("Duvar yüzü", VX, y, cw("void"))
    # yan duvarlar
    for y in list(range(FACE[-1] + 1, E_LINE)) + list(range(E_PART[-1] + 1, E_BOTTOM)):
        m.set("Duvarlar", 1, y, cw("s_l"))
    for y in range(FACE[-1] + 1, E_BOTTOM):
        m.set("Duvarlar", R, y, cw("s_r"))
    for y in range(GAP2[-1] + 1, E_BOTTOM):
        m.set("Duvarlar", VX - 1, y, cw("s_r"))
        m.set("Duvarlar", VX + 1, y, cw("s_l"))
    # alt çizgi + giriş eşiği
    a, b = E_ENTRY
    for x in range(1, R + 1):
        if x == VX:
            continue
        if x in (1, VX + 1):
            t = "c_bl"
        elif x in (VX - 1, R):
            t = "c_br"
        elif x == a:
            t = "e_l"
        elif x == b:
            t = "e_r"
        elif a < x < b:
            m.set("Kapı", x, E_BOTTOM, cw("e"))
            continue
        else:
            t = "line"
        m.set("Duvarlar", x, E_BOTTOM, cw(t))

    # ================= YATAK ODASI (sol üst): çift yatak, başucu testisi, yolcu sandığı + fener, kilim
    m.obj("yatak_cift", 1, 4)
    m.obj("c_testi2", 4, 5)
    m.obj("c_bavul", 5, 4)
    m.obj("fener", 6, 4, kind="top")
    m.obj("c_kilim", 3, 7, kind="rug")
    m.obj("c_yer_yatagi", 4, 8)
    # ================= KİLER (sol alt): bölmeye yaslı raf + kasalar, bölmede asılı fener; altta su fıçıları, baharat, çuvallar
    m.obj("c_raf_kavanoz", 1, 12)
    m.obj("c_karpuz", 3, 12)
    m.obj("c_kavun", 5, 13)
    m.obj("fener", 6, 11, kind="wall")
    m.obj("c_fici_cift", 1, 16)
    m.obj("c_baharat", 4, 16)
    m.obj("c_bal_kabagi", 6, 16)
    m.obj("c_cuval", 8, 16)
    # ================= ANA ODA (sağ): pencere altında saksı + testi, kazan, asılı et, tezgah (önü boş: babaanne doğrar), tabak rafı
    m.obj("t_saksi", 11, 4)
    m.obj("c_testi", 13, 5)
    m.obj("kazan_ocak", 14, 4)
    m.obj("et_ikili", 17, 3, kind="wall")
    m.obj("tezgah_lahana", 17, 5)
    m.obj("fener", 17, 5, kind="top")
    m.obj("tabak_rafi", 20, 3)
    # halı + örtülü sofra (mum + testi) + iki tabure
    m.obj("c_hali_kirmizi", 13, 9, kind="rug")
    m.obj("c_sofra", 14, 10)
    m.obj("mum", 14, 10, kind="top")
    m.obj("testi", 15, 10, kind="top")
    m.obj("c_tabure", 13, 11)                # sağa bakar (babaanne_npc.gd STOOL: çevrilmemiş = sağa)
    m.obj("c_tabure", 16, 11, flip=True)     # sola bakar
    # sağ duvar boyunca su leğeni + testi, köşede deri germe; bölmenin ucunda saksı, girişin solunda erzak çuvalları
    m.obj("c_legen", 19, 9)
    m.obj("c_testi2", 21, 11)
    m.obj("c_deri_germe", 18, 13)
    m.obj("t_saksi2", 10, 11)
    m.obj("cuval_ikili", 11, 16)

    for ax in E_ALT_PENCERE:
        m.lights.append((ax, E_BOTTOM * 16 + 8, 0, (0, 0, 0), 0, 1.0, None, "alt_pencere"))
    m.allocate()
    G.check_cuts(m.used)
    return m, seq_m, part


def main():
    copy_raw()
    os.makedirs(OUT, exist_ok=True)
    tiles, cells = make_ext_sheet()
    # dış önizleme: katmanlar sırayla, kum zemin üstünde (x3)
    imgs = ext_layer_images()
    prev = Image.new("RGBA", (EXT_W * T + 32, EXT_H * T + 32), (214, 178, 120, 255))
    for n in EXT_LAYERS:
        prev.alpha_composite(imgs[n], (16, 16))
    prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(os.path.join(OUT, "col_ev_dis.png"))
    make_wall_sheet()
    lay = make_esya_sheet()
    extend_ts(lay)
    m, seq, part = build_e()
    G.write_tmx(m, TMX_OUT)
    for lit, fn in ((False, ".png"), ("gece", "_aksam.png"), ("gunduz", "_gunduz.png")):
        im = G.render(m, 0, lit=lit)
        im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(OUT, "col_ev_ici" + fn))
    print("dış karo:", len(tiles), {n: len(c) for n, c in cells.items()})
    print("katmanlar:", G.used_layers(m))
    print("arka duvar:", " ".join("%s%d" % p for p in seq))
    print("bölme:", " ".join("%s%d" % p for p in part))
    print("yazildi:", TMX_OUT, "duvar karosu:", len(NAMES))


if __name__ == "__main__":
    main()
