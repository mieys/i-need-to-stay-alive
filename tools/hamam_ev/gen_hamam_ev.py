# HAMAM EVİ (2026-12-05, kullanıcı: "masaüstünde yeni bir ev asset paketi var. bu paketle hem dış ev hem iç ev yapabilir misin, ev malzemeleri
# konusunda diğer şeylerden de kullanabilirsin ama evin temelleri v.s bunlardan alınacak. bu ev adadaki ev olacak"):
# craftpix "Fantasy Bathhouse" paketi (top-down, 16 px). Evin TEMELİ (dış duvar + kiremit çatı + baca, iç kütük duvarlar, döşeme, kapılar,
# pencereler, eşik) paketten; EŞYALAR mevcut cozy evden (babaanne / ışık / açılış noktaları eşyaların karolarından bulunur, aynı kalsın).
#
# Çıktılar:
#   harita/Hamam ev/{Exterrior_objects,Interior_walls,Doors_windows}.png  paketin ham sayfaları (--paket ile yeniden kopyalanır)
#   harita/Hamam ev/Exterrior_objects.tsx                                 dış ev karoları (Dört Köşe adası, tools/dort_kose/gen_dort_kose.py)
#   harita/Ev içi/hamam/Hamam_duvar.png + .tsx                             iç duvar / döşeme / çerçeve karoları (paket piksellerinden derlenir)
#   harita/Ev içi/hamam/Hamam_kapi.png + .tsx                              oda kapısı: 4 açılma karesi x (2x3), Kutuk_kapi.png düzeninde
#   harita/Ev içi/hamam/Pencere.png + .tsx                                 pencere camı hücresi: kare 0 gece, kare 1 gündüz (house_interior.gd
#                                                                          + cozy_ev_light.gd doku ADINDAN bulur: "Pencere.png")
#   harita/hamam_ev_ici.tmx                                                iç mekan ("D"): C yerleşiminin AYNI geometrisi (36x18, giriş x 360,
#                                                                          odalar / kapılar / pencereler aynı hücrelerde) -> babaanne, açılış
#                                                                          noktaları, ışıklar, testlerin C sabitleri geçerli kalır
#   tools/hamam_ev/out/hamam_ev_ici{,_aksam,_gunduz}.png                   önizleme (x3)
# Pişirme: Godot --headless --path . -s res://tools/bake_ev_ici.gd -- d   (-> scenes/ev_ici_baked_d.tscn)
#   python tools/hamam_ev/gen_hamam_ev.py [--paket <paketin PNG klasörü>]
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
HARITA = os.path.join(ROOT, "harita")
HAM = os.path.join(HARITA, "Hamam ev")
EVH = os.path.join(HARITA, "Ev içi", "hamam")
OUT = os.path.join(HERE, "out")
TMX_OUT = os.path.join(HARITA, "hamam_ev_ici.tmx")
RAW = ["Exterrior_objects.png", "Interior_walls.png", "Doors_windows.png"]
OBJ_RAW = [("Interior_objects.png", "Hamam_esya.png"), ("Fireplace.png", "Hamam_soba.png")]   # paket adı -> Ev içi/hamam/ adı

sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261019", "cozy_ev"))
import gen_cozy_ev as G  # noqa: E402

T = 16


def tsx(path, name, img_name, w, h, cols):
    n = (w // T) * (h // T)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                f'<tileset version="1.10" tiledversion="1.12.2" name="{name}" tilewidth="16" tileheight="16" tilecount="{n}" columns="{cols}">\n'
                f' <image source="{img_name}" width="{w}" height="{h}"/>\n'
                '</tileset>\n')


def copy_raw():
    os.makedirs(HAM, exist_ok=True)
    if "--paket" in sys.argv:
        src = sys.argv[sys.argv.index("--paket") + 1]
        for n in RAW:
            shutil.copyfile(os.path.join(src, n), os.path.join(HAM, n))
        # madde 973: paketin kızıl çatısı -> "C Arduvaz" (yalnız taze kopyaya; ikinci kez koşarsa ahşap doygunluğu iki kez düşer)
        ext = os.path.join(HAM, "Exterrior_objects.png")
        subprocess.run([sys.executable, "-I", os.path.join(os.path.dirname(os.path.abspath(__file__)), "cati_arduvaz.py"), ext, ext], check=True)
        # madde 977: sarmaşık / yosun + kapalı pencereler (arduvazdan SONRA)
        subprocess.run([sys.executable, "-I", os.path.join(os.path.dirname(os.path.abspath(__file__)), "ev_suslemesi.py"), ext, ext], check=True)
    for n in RAW:
        assert os.path.exists(os.path.join(HAM, n)), "paket sayfası yok: %s (--paket <klasör>)" % n
    im = Image.open(os.path.join(HAM, "Exterrior_objects.png"))
    tsx(os.path.join(HAM, "Exterrior_objects.tsx"), "Hamam ev dış", "Exterrior_objects.png", im.width, im.height, im.width // T)
    # iç eşya sayfası + demir soba (kullanıcı 2026-12-05: "iç malzemeler tıpatıp diğeriyle aynı, bazılarını farklı şeylerden kullan")
    os.makedirs(EVH, exist_ok=True)
    for src_n, dst_n in OBJ_RAW:
        if "--paket" in sys.argv:
            shutil.copyfile(os.path.join(sys.argv[sys.argv.index("--paket") + 1], src_n), os.path.join(EVH, dst_n))
        assert os.path.exists(os.path.join(EVH, dst_n)), "paket sayfası yok: %s (--paket <klasör>)" % src_n
    im = Image.open(os.path.join(EVH, "Hamam_esya.png"))
    tsx(os.path.join(EVH, "Hamam_esya.tsx"), "Hamam_esya", "Hamam_esya.png", im.width, im.height, im.width // T)
    frames = "".join('   <frame tileid="%d" duration="120"/>\n' % i for i in range(6))
    with open(os.path.join(EVH, "Hamam_soba.tsx"), "w", encoding="utf-8", newline="\n") as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                '<tileset version="1.10" tiledversion="1.11.0" name="Hamam_soba" tilewidth="48" tileheight="64" tilecount="6" columns="6">\n'
                ' <image source="Hamam_soba.png" width="288" height="64"/>\n'
                ' <tile id="0">\n  <animation>\n' + frames + '  </animation>\n </tile>\n</tileset>\n')


# ---------------------------------------------------------------- iç duvar sayfası (paket piksellerinden)
_iw = _dw = None


def iw(c, r):
    return _iw.crop((c * T, r * T, c * T + T, r * T + T))


def dw(c, r):
    return _dw.crop((c * T, r * T, c * T + T, r * T + T))


def halves(left_src, right_src):
    """Bölme duvarı: sol odanın sağ direği (left_src'nin SAĞ yarısı) + sağ odanın sol direği (right_src'nin SOL yarısı) tek hücrede."""
    out = Image.new("RGBA", (T, T))
    out.alpha_composite(left_src.crop((8, 0, 16, 16)), (0, 0))
    out.alpha_composite(right_src.crop((0, 0, 8, 16)), (8, 0))
    return out


def mix(left_src, right_src):
    """Hücrenin sol yarısı left_src'nin SOL yarısı, sağ yarısı right_src'nin SAĞ yarısı (yerinde)."""
    out = Image.new("RGBA", (T, T))
    out.alpha_composite(left_src.crop((0, 0, 8, 16)), (0, 0))
    out.alpha_composite(right_src.crop((8, 0, 16, 16)), (8, 0))
    return out


# pencere: Doors_windows sütun 12 şeridindeki pencere (çerçeve x 193..206, y 12..31; cam y 14..28) 2 px AŞAĞI kaydırılıp düz kütük yüzün
# üstüne çizilir -> camın tamamı orta satırda (oyunun 1 hücrelik Pencere.png'si), çerçevenin üstü / altı komşu yüz karolarında.
WIN_BOX = (193, 12, 207, 32)
WIN_SHIFT = 2
GLASS = {(103, 102, 165): 0, (123, 133, 195): 1, (136, 169, 215): 2}
GLASS_NIGHT = [(101, 88, 128), (112, 103, 155), (113, 123, 192)]     # eski kütük pencerenin gece camı (gen_cozy_ev CAM_GUNDUZ anahtarları)
GLASS_DAY = [(156, 196, 222), (196, 224, 238), (240, 249, 253)]       # gündüz camı (CAM_GUNDUZ değerleri)
NAMES = []
TILES = {}


def add(name, img):
    assert name not in TILES, name
    TILES[name] = img
    NAMES.append(name)


def window_column():
    """Düz yüz sütunu (iw 2,3..5) + kaydırılmış pencere: 16x48."""
    col = Image.new("RGBA", (T, 3 * T))
    for k in range(3):
        col.alpha_composite(iw(2, 3 + k), (0, k * T))
    win = _dw.crop(WIN_BOX)
    col.alpha_composite(win, (WIN_BOX[0] - 192, WIN_BOX[1] + WIN_SHIFT))
    return col


def make_wall_sheet():
    global _iw, _dw
    _iw = Image.open(os.path.join(HAM, "Interior_walls.png")).convert("RGBA")
    _dw = Image.open(os.path.join(HAM, "Doors_windows.png")).convert("RGBA")
    add("void", iw(2, 1))
    add("b_top", iw(9, 8))
    add("b_l", iw(8, 9))
    add("b_r", iw(10, 9))
    add("b_bot", iw(9, 10))
    for r in range(2):
        for c in range(3):
            add("floor_%d_%d" % (c, r), iw(c, 9 + r))
    for r in range(3):
        add("face_l%d" % r, iw(7, r))
        add("face_r%d" % r, iw(8, r))
        add("part_face%d" % r, halves(iw(8, r), iw(7, r)))
        for c in range(1, 6):
            add("face_%d_%d" % (c, r), iw(c, 3 + r))
    add("strip_l", iw(6, 2))
    add("strip_r", iw(0, 2))
    add("part_strip", halves(iw(0, 2), iw(6, 2)))
    # ön duvarın altında duvar sürmeyen ucu (salona bakan): direk kütüğün altında sarkmasın, paketin direk dibiyle (gölgeli) biter
    add("face_l2_end", mix(iw(6, 5), iw(7, 2)))
    add("face_r2_end", mix(iw(8, 2), iw(0, 5)))
    add("corner_bl", iw(7, 3))
    add("corner_br", iw(8, 3))
    add("part_end_l", halves(iw(8, 3), iw(6, 5)))    # sol yatak odasının sağ alt köşesi | mutfağın sol direğinin dibi
    add("part_end_r", halves(iw(0, 5), iw(7, 3)))    # salonun sağ direğinin dibi | sağ yatak odasının sol alt köşesi
    for c in (1, 2, 3, 4):
        add("line_%d" % c, iw(c, 0))
    add("entry_l", iw(3, 9))
    add("entry", iw(4, 9))
    add("entry_r", iw(5, 9))
    wc = window_column()
    add("win_top", wc.crop((0, 0, T, T)))
    add("win_bot", wc.crop((0, 2 * T, T, 3 * T)))
    cols = 16
    rows = (len(NAMES) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * T, rows * T))
    for i, n in enumerate(NAMES):
        sheet.alpha_composite(TILES[n], ((i % cols) * T, (i // cols) * T))
    os.makedirs(EVH, exist_ok=True)
    sheet.save(os.path.join(EVH, "Hamam_duvar.png"))
    tsx(os.path.join(EVH, "Hamam_duvar.tsx"), "Hamam_duvar", "Hamam_duvar.png", sheet.width, sheet.height, cols)
    # pencere camı hücresi (orta satır): kare 0 gece, kare 1 gündüz
    mid = wc.crop((0, T, T, 2 * T))
    night, day = mid.copy(), mid.copy()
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
    # camın üst / alt komşu karolarında cam pikseli kalmasın (gece-gündüz değişmeyen cam olurdu)
    for n in ("win_top", "win_bot"):
        px = TILES[n].load()
        assert not any(px[x, y][:3] in GLASS and px[x, y][3] for x in range(T) for y in range(T)), n + " camı taşıyor"
    win = Image.new("RGBA", (2 * T, T))
    win.alpha_composite(night, (0, 0))
    win.alpha_composite(day, (T, 0))
    win.save(os.path.join(EVH, "Pencere.png"))
    tsx(os.path.join(EVH, "Pencere.tsx"), "Pencere hamam", "Pencere.png", 2 * T, T, 2)
    G._cam_maske = mask
    # oda kapısı: Doors_windows sütun 10-11 kapı şeridinin 6 karesinden kapalı + açılan 3 kare (her kare 3 satır aşağıda); aralık saydam
    # -> altındaki döşeme görünür (eski kapıda "içerisi koyu" şikayeti, gen_cozy_ev make_door_sheet)
    door = Image.new("RGBA", (4 * 2 * T, 3 * T))
    for k, band in enumerate((0, 1, 2, 3)):
        door.alpha_composite(_dw.crop((10 * T, band * 3 * T, 12 * T, band * 3 * T + 3 * T)), (k * 2 * T, 0))
    door.save(os.path.join(EVH, "Hamam_kapi.png"))
    tsx(os.path.join(EVH, "Hamam_kapi.tsx"), "Hamam_kapi", "Hamam_kapi.png", door.width, door.height, 8)


# ---------------------------------------------------------------- iç mekan (D): 1+1, paket duvarları, kendi eşyaları
FIRST = 2237   # gen_cozy_ev TS'nin son ilk-gid'i (KM 2233 + 4)


def extend_ts():
    n_hw = len(NAMES)
    n_hw = ((n_hw + 15) // 16) * 16
    G.TS["HW"] = (FIRST, "Ev içi/hamam/Hamam_duvar.tsx", 16)
    G.TS["HK"] = (FIRST + n_hw, "Ev içi/hamam/Hamam_kapi.tsx", 8)
    G.TS["HP"] = (FIRST + n_hw + 24, "Ev içi/hamam/Pencere.tsx", 2)
    G.TS["HO"] = (FIRST + n_hw + 26, "Ev içi/hamam/Hamam_esya.tsx", 26)     # paketin iç eşyaları 26x7
    G.TS["HS"] = (FIRST + n_hw + 26 + 182, "Ev içi/hamam/Hamam_soba.tsx", 6)  # 48x64 animasyonlu demir soba (6 kare)
    G.B.update(HB)
    G.DOOR_KEY, G.WIN_KEY = "HK", "HP"
    G._sheets.clear()


# D'nin kendi eşyaları (C'de olmayanlar): paket (HO), taverna (TV), avcı (AV). (sayfa, sütun, satır, en, boy)
HB = {
    "h_dolap": ("HO", 7, 4, 3, 3),          # gardırop
    "h_komodin": ("HO", 17, 5, 2, 2),       # alçak dolap
    "h_komodin_kucuk": ("HO", 19, 5, 1, 2),
    "h_fici": ("HO", 23, 0, 3, 3),          # iki yuvarlak fıçı
    "h_sandik": ("HO", 23, 3, 3, 3),        # üst üste sandıklar
    "h_askilik": ("HO", 16, 0, 4, 3),       # duvar askılığı: havlu + ot demeti
    "h_hasir": ("HO", 0, 4, 7, 3),          # mavi hasır (yatay)
    "h_hasir_dik": ("HO", 20, 0, 3, 4),     # mavi hasır (dikey) - giriş paspası
    "t_uzun_masa": ("TV", 0, 3, 4, 3),      # uzun masa, iki yanda tabureler
    "t_saksi": ("TV", 4, 12, 2, 3),
    "t_saksi2": ("TV", 6, 12, 2, 3),
}


def hw(name):
    return G.TS["HW"][0] + NAMES.index(name)


# D YERLEŞİMİ (kullanıcı 2026-12-05: "evin iç tasarımı tamamen aynı, daha farklı bir tasarım istemiştim; odaların içi de aynı olmak zorunda
# değil, daha fazla yatağı olan veya 1+1 olan bir ev de olabilir"): 1+1, dikdörtgen 34x18.
#  - SOL ÜST: tek büyük YATAK ODASI (sütun 1..15, satır 3..10): çift yatak (babaannenin) + 3 tek kişilik yatak, komodinler;
#    ön duvarı (satır 11..13) mutfağa bakar, kapı sütun 12-13.
#  - SOL ALT: MUTFAK ön duvara yaslı (erzak rafı, kazan ocağı, tezgah, kapının sağında tabak rafı), köşede şarap fıçısı.
#  - SAĞ: SALON (sütun 17..32): arka duvarda şömine (eksen x 392 = giriş ortası), karşılıklı iki koltuk + sehpa + kırmızı halı, kitaplık;
#    sol altta mavi halıda yemek masası; sağ altta OKUMA KÖŞESİ (3. koltuk = en alttaki, babaanne okur) + ayaklı lamba; giriş sütun 23..25.
W_D, H_D = 34, 18
D_PART = 16          # yatak odası / salon bölme direği
D_WALL_FRONT = 10    # yatak odasının alt çizgisi (ön duvarın üst kenarı)
D_FRONT = (11, 12, 13)
D_DOOR = 12
D_BOTTOM = 17
D_ENTRY = (23, 24, 25)
D_WINDOWS = [(4, 4), (13, 4), (20, 4), (27, 4)]
D_ALT_PENCERE = (120, 312, 456)   # alt duvardan ışık giren yerlerin x'i (cozy_ev_light.gd BOTTOM_WINDOW_X_D ile aynı)


def build_d():
    W, H = W_D, H_D
    G.W, G.H = W, H
    m = G.House()
    TOP, FACE = G.TOP, G.FACE
    R = W - 2
    inside = lambda x, y: 1 <= x <= R and FACE[0] <= y <= D_BOTTOM
    for y in range(H):
        for x in range(W):
            if inside(x, y):
                m.set("zemin", x, y, hw("floor_%d_%d" % (x % 3, y % 2)))
    # dış çerçeve (paketin koyu duvar kalınlığı)
    for y in range(TOP, H):
        m.set("Dış çerçeve", 0, y, hw("b_l" if y > TOP else "void"))
        m.set("Dış çerçeve", W - 1, y, hw("b_r" if y > TOP else "void"))
    for x in range(1, W - 1):
        m.set("Dış çerçeve", x, TOP, hw("b_top"))
    # arka duvar yüzü + pencereler
    wx = {x for x, _ in D_WINDOWS}
    for k, y in enumerate(FACE):
        for x in range(1, R + 1):
            if x == 1:
                t = "face_l%d" % k
            elif x == R:
                t = "face_r%d" % k
            elif x == D_PART:
                t = "part_face%d" % k
            elif x in wx and k != 1:
                t = "win_top" if k == 0 else "win_bot"
            else:
                t = "face_%d_%d" % (1 + (x * 7 + 3) % 5, k)
            m.set("Duvar yüzü", x, y, hw(t))
    for x, y in D_WINDOWS:
        m.window(x, y)
    # yan duvarlar
    for y in range(FACE[-1] + 1, D_WALL_FRONT):
        m.set("Duvarlar", 1, y, hw("strip_l"))
        m.set("Duvarlar", D_PART, y, hw("part_strip"))
    m.set("Duvarlar", 1, D_WALL_FRONT, hw("corner_bl"))
    m.set("Duvarlar", D_PART, D_WALL_FRONT, hw("part_end_l"))
    for x in range(2, D_PART):
        m.set("Duvarlar", x, D_WALL_FRONT, hw("line_%d" % (1 + x % 4)))
    for y in range(FACE[-1] + 1, D_BOTTOM):
        m.set("Duvarlar", R, y, hw("strip_r"))
    for y in range(D_FRONT[-1] + 1, D_BOTTOM):
        m.set("Duvarlar", 1, y, hw("strip_l"))
    # yatak odası ön duvarı (mutfağa bakar) + kapı
    for k, y in enumerate(D_FRONT):
        for x in range(1, D_PART + 1):
            if x in (D_DOOR, D_DOOR + 1):
                continue
            if x == 1:
                t = "face_l%d" % k
            elif x == D_PART:
                t = "face_r2_end" if k == 2 else "face_r%d" % k
            else:
                t = "face_%d_%d" % (1 + (x * 7 + 1) % 5, k)
            m.set("Duvarlar", x, y, hw(t))
    m.door(D_DOOR, D_FRONT[0])
    # alt çizgi + giriş eşiği
    m.set("Duvarlar", 1, D_BOTTOM, hw("corner_bl"))
    m.set("Duvarlar", R, D_BOTTOM, hw("corner_br"))
    for x in range(2, R):
        if x in D_ENTRY:
            m.set("Kapı", x, D_BOTTOM, hw("entry"))
        elif x == D_ENTRY[0] - 1:
            m.set("Duvarlar", x, D_BOTTOM, hw("entry_l"))
        elif x == D_ENTRY[-1] + 1:
            m.set("Duvarlar", x, D_BOTTOM, hw("entry_r"))
        else:
            m.set("Duvarlar", x, D_BOTTOM, hw("line_%d" % (1 + x % 4)))

    # Eşyalar (kullanıcı 2026-12-05: "iç malzemeler tıpatıp diğeriyle aynı, bazılarını farklı şeylerden kullan, diğer evin kopyası gibi
    # olmamalı"): yalnız İŞLEVSEL eşyalar C ile ortak (yataklar = babaannenin uykusu, mavi koltuklar = oturma yerleri, kazan + tezgah =
    # yemek, mum/lamba = ışık); geri kalanı paketin kendi eşyaları (h_*: soba, gardırop, dolaplar, fıçı, askılık, hasır) + taverna/avcı.
    # ================= YATAK ODASI (sütun 1..15): gardırop, çift yatak (babaannenin) + 3 tek kişilik yatak, dolaplar, mavi hasır
    m.obj("h_dolap", 1, 4)
    m.obj("yatak_cift", 4, 4)
    m.obj("h_komodin_kucuk", 7, 5)
    m.obj("yatak_kirmizi", 8, 4)
    m.obj("yatak_mavi", 10, 4)
    m.obj("h_komodin", 12, 5)
    m.obj("mum", 12, 4, kind="top")
    m.obj("yatak_mavi", 14, 4)
    m.obj("h_hasir", 5, 7, kind="rug")

    # ================= MUTFAK (sütun 1..15, satır 14..16): ön duvarda ot/havlu askılığı + asılı et, kazan ocağı, tezgah, fıçılar
    m.obj("h_askilik", 1, 11, kind="wall")
    m.obj("kazan_ocak", 5, 12)
    m.obj("tezgah_lahana", 8, 13)          # solu (sütun 7) boş: babaanne burada doğrar
    m.obj("mum", 9, 12, kind="top")
    m.obj("tabak_rafi", 14, 11)                  # kapının sağında (babaannenin 2. silme yeri; kitaplık 1.)
    m.obj("h_fici", 1, 14)
    m.obj("cuval_ikili", 14, 14)
    m.obj("t_saksi2", 14, 7)

    # ================= SALON (sütun 17..32): demir soba (eksen x 392), ayı postu, karşılıklı koltuklar, kitaplık
    m.big("HS", 0, 23, 6, 3, 4, bottom_px=7 * 16)
    m.lights.append((23 * 16 + 24, 3 * 16 + 40, 160, (1.0, 0.64, 0.34), 1.3, 0.72, 0.0, "kaynak"))
    m.obj("ayi_postu", 22, 8, kind="rug")
    m.obj("kanepe", 21, 8, flip=True)
    m.obj("kanepe", 26, 8)
    m.obj("kitaplik", 29, 4)
    m.obj("t_saksi", 17, 4)
    m.obj("t_saksi", 31, 4)
    # yemek köşesi (sol alt): mavi hasır üstünde uzun masa + tabureler
    m.obj("h_hasir", 16, 13, kind="rug")
    m.obj("t_uzun_masa", 17, 12)
    m.obj("mum", 18, 12, kind="top")
    m.obj("ekmek_sepet", 20, 13, kind="top")
    # okuma köşesi (sağ alt): 3. koltuk en altta -> babaanne burada okur
    m.obj("lamba", 29, 10)
    m.obj("kanepe", 30, 13)
    m.obj("h_sandik", 26, 14)
    m.obj("h_hasir_dik", 23, 13, kind="rug")     # giriş paspası

    for ax in D_ALT_PENCERE:
        m.lights.append((ax, D_BOTTOM * 16 + 8, 0, (0, 0, 0), 0, 1.0, None, "alt_pencere"))
    m.allocate()
    G.check_cuts(m.used)
    return m


def main():
    copy_raw()
    make_wall_sheet()
    extend_ts()
    m = build_d()
    G.write_tmx(m, TMX_OUT)
    os.makedirs(OUT, exist_ok=True)
    for lit, fn in ((False, ".png"), ("gece", "_aksam.png"), ("gunduz", "_gunduz.png")):
        im = G.render(m, 0, lit=lit)
        im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(OUT, "hamam_ev_ici" + fn))
    print("katmanlar:", G.used_layers(m))
    print("yazildi:", TMX_OUT, "duvar karosu:", len(NAMES))


if __name__ == "__main__":
    main()
