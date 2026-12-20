# AVCI KULÜBESİ (2026-12-06, kullanıcı: "karlı mini harita için diğerlerinden farklı bir ev ve diğerlerinden farklı bir ev içi tasarlamanı
# istiyorum" -> paket önizlemesinden "A - Avcı Kulübesi" seçildi):
#  - DIŞ: craftpix "yeni başlangıç evi" (avcı) paketinin saman çatılı kütük kulübesi (Exterior_objects.png hücre 0..9 x 7..16: sarmaşıksız
#    taban) + paketin kendi Tiled örneğindeki (Exterior.tmx) yan eşyalar: solda çuval / kömür / havuç kasası / saman, sağda örtülü sandık +
#    deri germe çerçevesi, önde halatlı fıçı. Katmanlar PİKSEL olarak birleştirilip 16 px karolara kesilir -> harita/Avcı ev/Avci_ev_dis.png.
#    Ayaz Zirvesi (tools/kis_ada/gen_kis_ada.py) eski kütük evin yerine bunu basar (kapı sütunu doğuşun x'i, taban satırı aynı).
#  - İÇ ("F"): paketin kendi KÜTÜK duvarları + ARNAVUT TAŞI zemini (Interior_tiles.png, paketin Interior.tmx'indeki dizilişle) - oyundaki
#    öbür evlerin hiçbirinde yok. ÜÇ ODA, öbür evlerden farklı plan: üstte arka duvara yaslı İKİ ODA (solda yatak odası, sağda av / erzak
#    odası; aralarında dikey kütük duvar), altta boydan boya SALON; odalar salona yatay kütük bölmedeki paketin KAPI ÇERÇEVESİYLE (iki direk
#    + üstte kısa kütük lento) açılır. Şömine bölmenin ortasında, dikey duvarın dibinde (bacası duvar boyunca çıkar). Eşyalar ağırlıkla
#    avcı paketinden: post kaplı yatak, kurt postları, geyik / ayı başı, silah rafları, mavi kuşaklı sandıklar, asılı et, ot demetleri,
#    yuvarlak masa + tabureler (babaanne oturur), kütük bank. İşlevsel olanlar öbür evlerle ortak (babaanne: çift yatak, kazan, tezgah,
#    tabak rafı; ışık: mum, fener).
#
# Çıktılar:
#   harita/Avcı ev/Avci_ev_dis.png + .tsx              dış ev karoları (gen_kis_ada.py load_house_avci())
#   harita/Ev içi/avci/Avci_duvar.png + .tsx           paketin Interior_tiles.png'si olduğu gibi (23 sütun)
#   harita/Ev içi/avci/Pencere.png + .tsx              pencere: kare 0 gece, kare 1 gündüz (ad "Pencere.png" şart: oyun camı tanır)
#   harita/avci_ev_ici.tmx                             iç mekan "F" -> bake: Godot --headless --path . -s res://tools/bake_ev_ici.gd -- f
#   tools/avci_ev/out/avci_ev_ici{,_aksam,_gunduz}.png + avci_ev_dis.png önizleme
#
#   python -I tools/avci_ev/gen_avci_ev.py [--paket <"yeni başlangıç evi/PNG" klasörü>]
import os
import shutil
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
HARITA = os.path.join(ROOT, "harita")
AEV = os.path.join(HARITA, "Avcı ev")
EVA = os.path.join(HARITA, "Ev içi", "avci")
OUT = os.path.join(HERE, "out")
TMX_OUT = os.path.join(HARITA, "avci_ev_ici.tmx")
PAKET_VARSAYILAN = os.path.abspath(os.path.join(ROOT, "..", "Harita içerikleri", "yeni başlangıç evi", "PNG"))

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
# Dış sayfa repoda zaten var (harita/Exterior_objects.png = paketin Exterior_objects.png'si, md5 aynı; Harita.tmx'in Exterior_objects.tsx'i).
EXT_SRC = os.path.join(HARITA, "Exterior_objects.png")
RAW_DUVAR = os.path.join(EVA, "Avci_duvar.png")


def copy_raw():
    os.makedirs(AEV, exist_ok=True)
    os.makedirs(EVA, exist_ok=True)
    pk = arg("--paket") or (PAKET_VARSAYILAN if not os.path.exists(RAW_DUVAR) else None)
    if pk:
        shutil.copyfile(os.path.join(pk, "Interior_tiles.png"), RAW_DUVAR)
    assert os.path.exists(RAW_DUVAR), "ham sayfa yok: Avci_duvar.png (--paket)"
    assert os.path.exists(EXT_SRC), EXT_SRC


# ---------------------------------------------------------------- DIŞ EV
# Tuval 16 x 10 hücre; ev (sayfa 0..9 x 7..16) tuvalin (2, 0)'ında. Yan eşyalar paketin Exterior.tmx'indeki yerlerinde (sahne x+5, y+8).
# "Ev" = gövde dikdörtgeni (ev sütun 1..9, satır 1..9: çatının ortası + kütük gövde; oyunda çarpışma + derinlik) + yan eşyalar (çarpışır);
# "ev kapı" = kapı (tuval sütun 6..7, satır 7..8); "Ev Çatı 1" = gövde dikdörtgeni dışındaki çatı (sol saçak, mahya tepesi; çarpışmasız,
# oyuncunun üstünde). Hiçbir yan eşya taban satırının (9) altına inmez: oyun evi "Ev"in en büyük kümesinden bulur, kapı satırı = kümenin
# alt satırı (paketteki kütük + balta ve önde duran fıçı bu yüzden 1 satır yukarıda / yok).
EXT_W, EXT_H = 16, 10
EXT_HOUSE = ((0, 112, 160, 272), (32, 0))            # (sayfa px dikdörtgeni, tuvaldeki yeri)
EXT_BODY = (48, 16, 192, 160)                        # tuval px: bu dikdörtgendeki ev pikselleri "Ev"
EXT_DOOR = (96, 112, 128, 144)                       # "ev kapı"
EXT_DOOR_COL, EXT_BOTTOM_ROW = 6, 9
# yan eşyalar: (sayfa px dikdörtgeni, tuval px konumu, evden önce mi) - paketin sahnesindeki karo yerleri
EXT_OBJ = [
    ((256, 336, 320, 416), (0, 64), True),           # çuval + kömür sandığı + havuç kasası (sahne Ex16..19,21..25 x=-5 y=-4)
    ((128, 368, 176, 432), (160, 80), True),         # örtülü sandık (Ex8..10,23..26 x=5 y=-3)
    ((0, 368, 64, 432), (192, 96), False),           # deri germe çerçevesi (Ex0..3,23..26 x=7 y=-2)
    ((144, 432, 192, 464), (16, 128), False),        # saman + çuval (Ex9..11,27..28 x=-4 y=0)
    ((160, 416, 176, 432), (32, 112), False),        # küçük çuval (Ex10,26 x=-3 y=-1)
    ((176, 384, 224, 432), (144, 96), False),        # halatlı fıçı (Ex11..13,24..26 x=4 y=0 -> 1 satır yukarı)
]
EXT_LAYERS = ["Ev ayrıntı", "Ev", "ev kapı", "Ev Çatı 1"]


def ext_layer_images(src=None):
    """Katman adı -> EXT_W x EXT_H hücrelik RGBA görüntü (yalnız ham sayfadan, yan etkisiz - gen_kis_ada da çağırır)."""
    src = src or Image.open(EXT_SRC).convert("RGBA")
    W, H = EXT_W * T, EXT_H * T

    def at(img, pos):
        im = Image.new("RGBA", (W, H))
        im.alpha_composite(img, pos)
        return im
    (hr, hp) = EXT_HOUSE
    house = np.asarray(at(src.crop(hr), hp)).copy()
    house[:hp[1] + 4] = 0            # sayfada evin üstündeki nesnenin taşan 4 px'i (mahya ucu 7. px'ten başlar)
    body = np.zeros(house.shape[:2], bool)
    bx0, by0, bx1, by1 = EXT_BODY
    body[by0:by1, bx0:bx1] = True
    door = np.zeros(house.shape[:2], bool)
    dx0, dy0, dx1, dy1 = EXT_DOOR
    door[dy0:dy1, dx0:dx1] = True

    def part(mask):
        b = house.copy()
        b[~mask] = 0
        return Image.fromarray(b, "RGBA")
    ev = Image.new("RGBA", (W, H))
    for r, pos, before in EXT_OBJ:
        if before:
            ev.alpha_composite(at(src.crop(r), pos))
    ev.alpha_composite(part(body & ~door))
    for r, pos, before in EXT_OBJ:
        if not before:
            ev.alpha_composite(at(src.crop(r), pos))
    a = np.asarray(ev)
    assert not a[EXT_BOTTOM_ROW * T + T:, :, 3].any(), "yan eşya taban satırının altına iniyor"
    return {"Ev ayrıntı": Image.new("RGBA", (W, H)), "Ev": ev, "ev kapı": part(door), "Ev Çatı 1": part(~body)}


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
EXT_TSX = "Avcı ev/Avci_ev_dis.tsx"   # harita/'ya göre


def make_ext_sheet():
    tiles, cells = ext_tiles()
    rows = (len(tiles) + EXT_COLS - 1) // EXT_COLS
    sheet = Image.new("RGBA", (EXT_COLS * T, rows * T))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, ((i % EXT_COLS) * T, (i // EXT_COLS) * T))
    sheet.save(os.path.join(AEV, "Avci_ev_dis.png"))
    tsx(os.path.join(AEV, "Avci_ev_dis.tsx"), "Avcı ev dış", "Avci_ev_dis.png", sheet.width, sheet.height, EXT_COLS)
    return tiles, cells


def load_house_avci(firstgid):
    """gen_kis_ada için: katman -> {(dx, dy): gid} (D.load_house() biçimi). Sayfa dosyası bu üretimle aynı olmalı."""
    tiles, cells = ext_tiles()
    sheet = Image.open(os.path.join(AEV, "Avci_ev_dis.png")).convert("RGBA")
    for i, t in enumerate(tiles):
        x, y = (i % EXT_COLS) * T, (i // EXT_COLS) * T
        assert sheet.crop((x, y, x + T, y + T)).tobytes() == t.tobytes(), "Avci_ev_dis.png eski: python -I tools/avci_ev/gen_avci_ev.py"
    return {n: {xy: firstgid + i for xy, i in c.items()} for n, c in cells.items()}


# ---------------------------------------------------------------- İÇ: duvar sayfası (paketin Interior_tiles.png'si, 23 sütun) + pencere
# Paketin dizilişi (Interior.tmx'ten okundu): (1,1) koyu boşluk; arka duvar 3 satır yatay kütük (satır 0: 1,2 / 17..19,0; satır 1: 1,3 /
# 17..19,1, pencere 16,3 / 17,3; satır 2: 1,4 / 17..19,2 / 16,4 / 17,4); dikey kalın direk sütun 3 (3,0..3: üst üste dikişsiz); sol duvar
# sütun 10 (kütük karonun solunda), sağ duvar sütun 9 (sağında); direk başı kapakları boşluk satırında (19,3 / 18,3); kapı çerçevesi
# 13,0..2 + 14,0..2, lento 13,3; alt duvar tek sıra yatay kütük (1,0 / 6,4 / 7,4 orta; 8,4 boşluktan önce biten uç, 10,4 boşluktan sonra
# başlayan uç; 9,4 eşik); sol alt köşe 3,3, sağ alt köşe 4,3; zemin arnavut taşı 20..22 x 0..4 (3x5 desen).
AW_COLS = 23
GLASS = {(95, 86, 138): 0, (103, 103, 166): 1}
GLASS_NIGHT = [(78, 66, 110), (98, 92, 150)]
GLASS_DAY = [(170, 204, 226), (214, 234, 244)]


def make_window_sheet():
    src = Image.open(RAW_DUVAR).convert("RGBA")
    tsx(os.path.join(EVA, "Avci_duvar.tsx"), "Avci_duvar", "Avci_duvar.png", src.width, src.height, AW_COLS)
    win = src.crop((16 * T, 3 * T, 17 * T, 4 * T))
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
    assert mask.sum() > 30, "pencere camı bulunamadı"
    pw = Image.new("RGBA", (2 * T, T))
    pw.alpha_composite(night, (0, 0))
    pw.alpha_composite(day, (T, 0))
    pw.save(os.path.join(EVA, "Pencere.png"))
    tsx(os.path.join(EVA, "Pencere.tsx"), "Pencere avci", "Pencere.png", 2 * T, T, 2)
    G._cam_maske = mask
    make_post_cap_sheet(src)


# DİREK BAŞLARI (kullanıcı 2026-12-09: dış koyu çerçeve fazlalık, kenar alttaki gibi doğrudan siyaha): paketin direk kapağı karoları (19,3) sol /
# (18,3) sağ, koyu boşluk zeminiyle birlikte çizili -> zemin rengi (karonun sol üst pikseli) saydam yapılır, yalnız yuvarlak kütük başı kalır.
POST_CAPS = ((19, 3), (18, 3))


def make_post_cap_sheet(src):
    sheet = Image.new("RGBA", (len(POST_CAPS) * T, T))
    for i, (c, r) in enumerate(POST_CAPS):
        tile = src.crop((c * T, r * T, (c + 1) * T, (r + 1) * T))
        a = np.asarray(tile).copy()
        bg = a[0, 0, :3].copy()
        a[(a[:, :, :3] == bg).all(axis=2)] = 0
        assert 0 < (a[:, :, 3] > 0).sum() < T * T // 2, "direk başı bulunamadı"
        sheet.alpha_composite(Image.fromarray(a), (i * T, 0))
    sheet.save(os.path.join(EVA, "Direk_basi.png"))
    tsx(os.path.join(EVA, "Direk_basi.tsx"), "Direk basi avci", "Direk_basi.png", len(POST_CAPS) * T, T, len(POST_CAPS))


FIRST = 2237   # gen_cozy_ev TS'nin son ilk-gid'i (KM 2233 + 4); D / E ile aynı başlangıç, ayrı TMX


def extend_ts():
    G.TS["AW"] = (FIRST, "Ev içi/avci/Avci_duvar.tsx", AW_COLS)
    G.TS["AP"] = (FIRST + AW_COLS * 5, "Ev içi/avci/Pencere.tsx", 2)
    G.TS["AD"] = (FIRST + AW_COLS * 5 + 2, "Ev içi/avci/Direk_basi.tsx", len(POST_CAPS))
    G.WIN_KEY = "AP"
    # avcı eşyaları (Avci_esyalari.png = paketin Interior_objects.png'si, oyunda zaten "AV"; 21 sütun). Karo dikdörtgenleri sayfadaki opak
    # piksel kümelerinden ölçüldü (paket eşyaları karo ızgarasına oturmuyor; komşu eşyadan parça girmesin)
    G.B.update({
        "a_post_yatak": ("AV", 4, 6, 3, 3),          # gri post örtülü tek kişilik yatak
        "a_ayi_postu": ("AV", 0, 0, 5, 5),           # büyük kızıl ayı postu (halı)
        "a_post_kahve": ("AV", 17, 15, 4, 3),        # kahverengi post (halı)
        "a_post_kahve2": ("AV", 11, 17, 4, 2),
        "a_geyik": ("AV", 5, 12, 3, 3),              # geyik başı
        "a_ayi_basi": ("AV", 5, 17, 3, 2),           # ayı başı (kalkan)
        "a_ayi_basi2": ("AV", 8, 17, 2, 2),
        "a_silah_rafi": ("AV", 17, 9, 4, 3),         # mızraklı silah rafı
        "a_sandik": ("AV", 0, 15, 3, 2),             # mavi kuşaklı sandık
        "a_sandik2": ("AV", 3, 15, 2, 2),
        "a_bank": ("AV", 5, 15, 3, 2),               # sırtlıklı bank
        "a_masa": ("AV", 8, 15, 3, 2),               # yuvarlak masa
        "a_tabure": ("AV", 19, 12, 1, 1),            # tabure: babaanne_npc.gd STOOL (Avci_esyalari.png 19,12)
        "a_kasa": ("AV", 13, 15, 1, 2),              # küçük kasa
        "a_kasa2": ("AV", 14, 15, 1, 2),
        "a_kasa_cuval": ("AV", 15, 15, 2, 2),        # kasa + çuvallar
        "a_sandik_tomar": ("AV", 11, 9, 2, 3),       # deri tomarlı sandık
        "a_sandik_yigin": ("AV", 13, 9, 4, 3),       # çuvallı, post örtülü sandık yığını
        "a_kasa_yigin": ("AV", 8, 9, 3, 3),          # çuvallı kasa yığını
        "a_cuval_kasa": ("AV", 0, 12, 3, 3),         # kasa + çuvallar
        "a_cuvallar": ("AV", 3, 12, 2, 3),
        "a_et": ("AV", 17, 12, 1, 3),                # asılı but
        "a_et_sirasi": ("AV", 13, 12, 4, 3),         # asılı etler (dört)
        "a_ot": ("AV", 18, 13, 2, 2),                # asılı ot demeti
        "a_ot2": ("AV", 20, 13, 1, 2),
        "a_yay": ("AV", 10, 17, 1, 2),               # yay
        "a_dolap": ("AV", 19, 0, 2, 4),              # boş raf dolabı
        "a_odun_kasa": ("AV", 18, 5, 3, 4),          # odunlu kasa + çuval
    })
    G._sheets.clear()


def aw(c, r):
    return G.TS["AW"][0] + r * AW_COLS + c


# F YERLEŞİMİ (26x20): satır 2 boşluk + direk başları, 3..5 arka duvar, 6..9 üst odalar, 10..12 yatay bölme (yüzü), 13..18 salon, 19 alt
# duvar. Sütun 0 / 25 boşluk, 1 / 24 yan duvar.
W_F, H_F = 26, 20
LW, RW = 1, 24
VX = 10                          # üst odaları ayıran dikey duvar
PART = (10, 11, 12)              # yatay bölme yüzü ("Duvarlar": alt bant engel + arkasına geçen örtülür, E'deki bölme gibi)
UP = range(6, 10)                # üst odaların zemini (oyuncu bölme yüzünün üst yarısının arkasına da girer)
HALL = range(13, 19)
F_BOTTOM = 19
GAP_Y = (5, 6)                   # yatak odası kapı boşluğu (bölmede; paketin kapı aralığı karoları 13,0..2 + 14,0..2)
GAP_A = (19, 20)                 # av odası kapı boşluğu
WIN_Y = (5,)                     # yatak odası penceresi (iki yatağın arası)
WIN_A = (14, 19)                 # av odası pencereleri
F_ENTRY = (16, 17)               # giriş (alt duvarda eşik)
F_ALT_PENCERE = (72, 200, 344)   # cozy_ev_light.gd BOTTOM_WINDOW_X_F ile aynı


def floor(x, y):
    return aw(20 + x % 3, y % 5)


# yatay kütük yüz sütunları: atlasta dikey komşu üçlüler (oyunda nesne = atlas komşusu karolar; sütun tek nesne olsun, bant karo karo bölünmesin)
FACE_COLS = [((1, 2), (1, 3), (1, 4)), ((17, 0), (17, 1), (17, 2)), ((18, 0), (18, 1), (18, 2)), ((19, 0), (19, 1), (19, 2))]


def log_face(m, layer, x, rows, win=False):
    """3 satırlık yatay kütük duvar sütunu; ardışık sütunlar farklı (x*5 mod 4 hep 1 kayar)."""
    seq = FACE_COLS[(x * 5 + rows[0] * 3) % 4]
    for k, y in enumerate(rows):
        c, r = seq[k]
        if win and k == 1:
            c, r = (16, 3)
        if win and k == 2:
            c, r = (16, 4)
        m.set(layer, x, y, aw(c, r))


def post(m, x, rows):
    """kalın köşe direği (sağında yatay kütük uçları: arkasındaki kütük yüze kaynaşır)"""
    for k, y in enumerate(rows):
        m.set("Duvar yüzü", x, y, aw(3, k % 3))


def build_f():
    W, H = W_F, H_F
    G.W, G.H = W, H
    G.TOP = 2
    m = G.House()
    TOP, FACE = 2, (3, 4, 5)
    # zemin (yan duvarların altında da: kütük karoların saydam yanı)
    for y in range(FACE[0], F_BOTTOM + 1):
        for x in range(LW, RW + 1):
            m.set("zemin", x, y, floor(x, y))
    # dış koyu çerçeve YOK (2026-12-09); yalnız direk başlarının saydam zeminli kapakları (Direk_basi.png: 0 sol, 1 sağ)
    for x in (LW, VX):
        m.set("Dış çerçeve", x, TOP, G.TS["AD"][0])
    m.set("Dış çerçeve", RW, TOP, G.TS["AD"][0] + 1)
    # ARKA DUVAR (iki üst odanın) + pencereler
    for x in range(LW + 1, RW):
        if x == VX:
            continue
        log_face(m, "Duvar yüzü", x, FACE, win=x in WIN_Y + WIN_A)
    for x in WIN_Y + WIN_A:
        m.window(x, FACE[1])
    # köşe / bağlantı direkleri (arka duvar hizası)
    post(m, LW, FACE)
    post(m, VX, FACE)
    for k, y in enumerate(FACE):
        m.set("Duvar yüzü", RW, y, aw(4, k))
    # DİKEY DUVAR (üst odalar arası): tek kütük direk (11,1..3: sağı temiz; kalın direğin 3,k karolarında yatay kütük uçları var)
    for y in UP:
        m.set("Duvar yüzü", VX, y, aw(11, 1 + y % 3))
    # direk bölmenin üst satırına da iner (bölme kütüğünün + şömine bacasının altında görünmez): bölme "Duvarlar"da, üst satırı yürünür
    # (oyuncu duvarın arkasına girer) - yoksa üst iki oda bu satırdan, salona inmeden birbirine geçerdi (test_ev_ici_f)
    m.set("Duvar yüzü", VX, PART[0], aw(11, 1 + PART[0] % 3))
    # YATAY BÖLME (salonun arka duvarı): kütük yüz "Duvarlar"da; kapı boşluklarında paketin kapı aralığı (üstte kesintisiz lento kütüğü,
    # iki yanda kütük uçları, arası saydam = zemin) çarpışmasız "Duvar süsü"nde (oyuncu altından geçer, lento başını örter)
    gaps = GAP_Y + GAP_A
    for x in range(LW + 1, RW):
        if x in gaps:
            col = 13 if x in (GAP_Y[0], GAP_A[0]) else 14
            for k, y in enumerate(PART):
                m.set("Duvar süsü", x, y, aw(col, k))
            continue
        log_face(m, "Duvarlar", x, PART)
    post(m, LW, PART)
    for k, y in enumerate(PART):
        m.set("Duvar yüzü", RW, y, aw(4, k))
    # YAN DUVARLAR (sol: kütük karonun solunda, sağ: sağında)
    for y in list(UP) + list(HALL):
        m.set("Duvar yüzü", LW, y, aw(10, 1 + y % 3))
        m.set("Duvar yüzü", RW, y, aw(9, 1 + y % 3))
    # ALT DUVAR: tek sıra yatay kütük, girişte eşik
    a, b = F_ENTRY
    m.set("Duvarlar", LW, F_BOTTOM, aw(3, 3))
    m.set("Duvarlar", RW, F_BOTTOM, aw(4, 3))
    mids = [(1, 0), (6, 4), (7, 4), (1, 0), (6, 4)]
    for x in range(LW + 1, RW):
        if a <= x <= b:
            m.set("Kapı", x, F_BOTTOM, aw(9, 4))
            continue
        if x == a - 1:
            t = (8, 4)
        elif x == b + 1:
            t = (10, 4)
        else:
            t = mids[x % len(mids)]
        m.set("Duvarlar", x, F_BOTTOM, aw(*t))

    # ================= YATAK ODASI (sol üst, sütun 2..9): çift yatak (babaanne) + post örtülü yatak, aralarında pencere altında kasa + mum,
    # yerde kahverengi post, köşede mavi kuşaklı sandık, duvarda yay
    m.obj("yatak_cift", 2, 4)
    m.obj("a_kasa", 5, 5)
    m.obj("mum", 5, 5, kind="top")
    m.obj("a_post_yatak", 6, 5)
    m.obj("a_yay", 9, 3, kind="wall")
    m.obj("a_post_kahve2", 2, 8, kind="rug")
    m.obj("a_sandik2", 8, 8)
    # ================= AV ODASI (sağ üst, sütun 11..23): ayı başları + geyik başı arka duvarda, sandık yığını, silah rafı, mavi sandık,
    # ortada kahverengi post
    m.obj("a_ayi_basi", 11, 3, kind="wall")
    m.obj("a_geyik", 15, 3, kind="wall")
    m.obj("a_ayi_basi2", 20, 3, kind="wall")
    m.obj("a_et", 18, 3, kind="wall")
    m.obj("a_sandik_yigin", 11, 5)
    m.obj("fener", 12, 5, kind="top")
    m.obj("a_silah_rafi", 19, 5)
    m.obj("a_sandik", 21, 8)
    m.obj("a_post_kahve", 14, 7, kind="rug")
    # ================= SALON (alt, boydan boya)
    # şömine (paketin; oyundaki Fireplace.tsx ile piksel piksel aynı): bölmenin ortasında, dikey duvarın hizasında, ocağı salonun ilk satırında
    m.big("FP", 0, VX - 1, PART[-1] + 1, 3, 4, bottom_px=(PART[-1] + 2) * 16)
    m.lights.append(((VX - 1) * 16 + 24, PART[0] * 16 + 48, 178, (1.0, 0.64, 0.34), 1.3, 0.72, 0.0, "kaynak"))
    m.obj("a_ayi_postu", 8, 13, kind="rug")
    m.obj("a_ot", 7, 10, kind="wall")
    m.obj("a_ot2", 12, 10, kind="wall")
    # sol: raf dolabı bölmeye yaslı; yuvarlak masa + iki tabure (babaanne oturur)
    m.obj("a_dolap", 2, 10)
    m.obj("a_masa", 3, 15)
    m.obj("mum", 4, 15, kind="top")
    m.obj("a_tabure", 2, 16)                      # sağa bakar (çevrilmemiş)
    m.obj("a_tabure", 6, 16, flip=True)           # sola bakar
    # sağ: kazan + tezgah (önü boş: babaanne doğrar), asılı but, av odası kapısının sağında tabak rafı
    m.obj("kazan_ocak", 13, 11)
    m.obj("tezgah_lahana", 15, 12)
    m.obj("a_et", 18, 10, kind="wall")
    m.obj("tabak_rafi", 21, 10)
    # sağ alt köşe: erzak (girişin sağı)
    m.obj("a_cuval_kasa", 19, 16)
    m.obj("fener", 20, 16, kind="top")
    m.obj("a_cuvallar", 22, 16)
    m.obj("a_bank", 13, 16)

    for ax in F_ALT_PENCERE:
        m.lights.append((ax, F_BOTTOM * 16 + 8, 0, (0, 0, 0), 0, 1.0, None, "alt_pencere"))
    m.allocate()
    G.check_cuts(m.used)
    return m


def main():
    copy_raw()
    os.makedirs(OUT, exist_ok=True)
    tiles, cells = make_ext_sheet()
    imgs = ext_layer_images()
    prev = Image.new("RGBA", (EXT_W * T + 32, EXT_H * T + 48), (197, 218, 221, 255))   # kar tabanı (#c5dadd, madde 630)
    for n in EXT_LAYERS:
        prev.alpha_composite(imgs[n], (16, 16))
    prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(os.path.join(OUT, "avci_ev_dis.png"))
    make_window_sheet()
    extend_ts()
    m = build_f()
    G.write_tmx(m, TMX_OUT)
    for lit, fn in ((False, ".png"), ("gece", "_aksam.png"), ("gunduz", "_gunduz.png")):
        im = G.render(m, 0, lit=lit)
        im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(OUT, "avci_ev_ici" + fn))
    print("dış karo:", len(tiles), {n: len(c) for n, c in cells.items()})
    print("katmanlar:", G.used_layers(m))
    print("yazildi:", TMX_OUT)


if __name__ == "__main__":
    main()
