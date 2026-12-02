# MANA KALKANI AC/KAPA GOSTERGESI prototipleri (2026-11-30, madde 842 devami; oyuna bagli DEGIL).
# Kullanici: "korumanin aktif olup olmadigini gosteren bir gosterge (yaninda tab da gorunmeli) ... 4 prototip".
# Taban: gercek oyun HUD'u (simdi.png = tools/proto_20261108/hud_yeni/run.ps1 -Only simdi, 2026-11-30, 1920x1080).
# Her varyant ACIK + KAPALI iki kare: out/<X>_acik.png, out/<X>_kapali.png (+ out/simdi.png referans kirpimi).
#   A Cubuk Ucu    : kalkan cubugunun sag ucunda gomulu anahtar (lamba + TAB), cubuk 60 px kisalir
#   B Kalkan Yuvasi: efsanevi paneldeki kalkan turu yuvasi = dugme; acikken cift mavi halka, panelin sagina yapisik TAB tusu
#   C Ust Sekme    : ana panelin ust kenarindan cikan ahsap sekme [TAB] + kalkan simgesi + ACIK/KAPALI
#   D Sol Kanat    : portrenin soluna yapisik kucuk panel: kalkan simgeli yuva + altinda TAB (efsanevi panelin aynasi)
# Renkler hud_theme.gd rolleri (+ anlamli kalkan mavisi SHIELD_BAR), yazi m5x7 32 / PixeloidSans Bold 9, NEAREST.
#   python -I tools/proto_20261130/mana_kalkan_gosterge/gen.py
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
CROP = (540, 856, 1345, 1062)  # ekran kirpimi (panel + ustu + sol bosluk)
ZOOM = {"A": (470, 148, 660, 194), "B": (650, 134, 805, 196), "C": (428, 8, 642, 80), "D": (8, 86, 150, 198)}  # yakin plan (kirpim koord.)


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


OUTLINE = hx("#20150d")
RIM_HI = hx("#86623f")
RIM = hx("#6a4a30")
RIM_LO = hx("#4b3320")
FACE = hx("#463526")  # panel yuzu (ekranda olculen)
DOCK_INSET = hx("#1c120b")
TEXT = hx("#f3e6cc")
DIM = hx("#c4b090")
KEY = hx("#fff2b2")  # Q/E/R/F harfi (ekranda olculen)
BLUE = hx("#3d96e8")  # SHIELD_BAR
BLUE_TOP = hx("#68aded")  # cubuk dolgusunun ust bandi
BLUE_LO = hx("#2e71ae")  # cubuk dolgusunun alt bandi
BLUE_HI = hx("#94bef8")  # INK shield
BLUE_WELL = hx("#183a5c")  # acik anahtarin ici (koyu kalkan mavisi)
SLOT_RING = hx("#5ca8f2")  # kalkan yuvasi halkasi
SLOT_RING_OFF = hx("#33475f")  # hud_legend_slots SHIELD_RING_EMPTY
SOCKET = hx("#2a1d12")  # sonuk lamba
SOCKET_RIM = RIM_LO

M32 = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "m5x7.ttf"), 32)
PX9 = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "PixeloidSans-Bold.ttf"), 9)


def R(d, x0, y0, x1, y1, c):
    """Dolu dikdortgen, x1/y1 DAHIL DEGIL."""
    if x1 > x0 and y1 > y0:
        d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=c)


def text_w(s, font):
    b = font.getbbox(s)
    return b[2] - b[0]


def T(d, x, y, s, font, col, shadow=OUTLINE, sh=2):
    """Kenar yumusatmasiz yazi; (x, y) = gorunen glifin sol ustu."""
    b = font.getbbox(s)
    ox, oy = x - b[0], y - b[1]
    if shadow is not None:
        d.text((ox + sh, oy + sh), s, font=font, fill=shadow)
    d.text((ox, oy), s, font=font, fill=col)


def text_h(s, font):
    b = font.getbbox(s)
    return b[3] - b[1]


def plate(d, x0, y0, x1, y1, sides="tlbr"):
    """Panel cercevesi (ana panelle ayni 3 px bantlar): dis hat, isik, ahsap, ic hat; ici FACE."""
    R(d, x0, y0, x1, y1, FACE)
    if "t" in sides:
        for i, c in enumerate((OUTLINE, RIM_HI, RIM, OUTLINE)):
            R(d, x0, y0 + 3 * i, x1, y0 + 3 * i + 3, c)
    if "b" in sides:
        for i, c in enumerate((OUTLINE, RIM_LO, RIM, OUTLINE)):
            R(d, x0, y1 - 3 * i - 3, x1, y1 - 3 * i, c)
    if "l" in sides:
        for i, c in enumerate((OUTLINE, RIM_HI, RIM, OUTLINE)):
            R(d, x0 + 3 * i, y0 + (3 * i if "t" in sides else 0), x0 + 3 * i + 3, y1 - (3 * i if "b" in sides else 0), c)
    if "r" in sides:
        for i, c in enumerate((OUTLINE, RIM_LO, RIM, OUTLINE)):
            R(d, x1 - 3 * i - 3, y0 + (3 * i if "t" in sides else 0), x1 - 3 * i, y1 - (3 * i if "b" in sides else 0), c)
    # piksel basamak kose: en distaki 3x3 kose kareleri bos (sahne gorunur) -> cagiran yeniden boyar
    return


def keycap(d, x, y, label="TAB", lit=False, pal=None):
    """Kucuk tus kapagi: 3 px RIM_LO kenar, ici DOCK_INSET (acikken mavi ya da pal = (kenar, dolgu, ust bant)), yazi m5x7 32."""
    rim_c, fill_c, top_c = pal if pal else (BLUE_LO, BLUE, BLUE_TOP)
    tw, th = text_w(label, M32), text_h(label, M32)
    w, h = tw + 18, th + 12
    R(d, x, y, x + w, y + h, OUTLINE)
    R(d, x + 3, y + 3, x + w - 3, y + h - 3, RIM_LO if not lit else rim_c)
    R(d, x + 3, y + h - 6, x + w - 3, y + h - 3, OUTLINE)  # alt golge (basilabilir tus)
    R(d, x + 6, y + 6, x + w - 6, y + h - 6, DOCK_INSET if not lit else fill_c)
    if lit:
        R(d, x + 6, y + 6, x + w - 6, y + 9, top_c)  # ust isik bandi (cubuk dolgusu gibi)
    T(d, x + 9, y + 6 + (h - 12 - th) // 2 - 1, label, M32, KEY if not lit else TEXT)
    return w, h


SHIELD_MAP = [
    "................",
    "..############..",
    "..############..",
    "..############..",
    "..############..",
    "..############..",
    "..############..",
    "..############..",
    "...##########...",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    ".......##.......",
    "................",
    "................",
]


def shield_glyph(d, x, y, k, lit):
    """hud.gd SHIELD_ICON_MAP, k px/hucre, k px dis hat. Acik: cubuk dolgusu gibi 3 bant mavi; kapali: sonuk soket."""
    rows = len(SHIELD_MAP)
    filled = {(c, r) for r in range(rows) for c in range(16) if SHIELD_MAP[r][c] == "#"}
    for (c, r) in filled:
        for dc in (-1, 0, 1):
            for dr in (-1, 0, 1):
                if (c + dc, r + dr) not in filled:
                    R(d, x + (c + dc) * k, y + (r + dr) * k, x + (c + dc + 1) * k, y + (r + dr + 1) * k, OUTLINE)
    for (c, r) in filled:
        if lit:
            col = BLUE_TOP if r <= 3 else (BLUE if r <= 8 else BLUE_LO)
            if r == 1 and c in (3, 4):
                col = BLUE_HI
        else:
            col = SOCKET if r > 1 else SOCKET_RIM
        R(d, x + c * k, y + r * k, x + (c + 1) * k, y + (r + 1) * k, col)


def lamp(d, x, y, lit, s=3):
    """3x3 sanat pikseli yuvarlak lamba (s = sanat pikseli)."""
    # dis hat halkasi
    pts = [(1, 0), (2, 0), (3, 0), (0, 1), (4, 1), (0, 2), (4, 2), (0, 3), (4, 3), (1, 4), (2, 4), (3, 4)]
    for (a, b) in pts:
        R(d, x + a * s, y + b * s, x + (a + 1) * s, y + (b + 1) * s, OUTLINE)
    for a in range(1, 4):
        for b in range(1, 4):
            if lit:
                col = BLUE_HI if (a, b) == (1, 1) else (BLUE if b < 3 else BLUE_LO)
            else:
                col = SOCKET_RIM if (a, b) == (1, 1) else SOCKET
            R(d, x + a * s, y + b * s, x + (a + 1) * s, y + (b + 1) * s, col)


def ear(d, lit, pal=None):
    """B'deki TAB kulagi (efsanevi panelin sagina yapisik); acikken mavi (ya da pal renginde) tus, parilti YOK."""
    x0, y0, x1, y1 = 1285, 999, 1342, 1044
    plate(d, x0, y0, x1, y1, sides="tbr")
    R(d, 1285, y0 + 12, 1292, y1 - 12, FACE)
    w = text_w("TAB", M32) + 18
    keycap(d, x0 + 4 + (x1 - x0 - 16 - w) // 2 + 2, y0 + 12, lit=lit, pal=pal)


# Kalkan yuvasinin kendi 1 px tepsi cercevesi (1241..1276 x 1003..1039): dis hat / isik (sol-ust RIM_HI, sag-alt RIM_LO) / halka / ic hat.
SLOT_BOX = (1241, 1003, 1277, 1040)
K_PALE = hx("#74b9f6")  # isik bandi (sol/ust) - acik
K_CORE = hx("#bfe0ff")  # halka cizgisi - acik (en parlak cizgi)
K_BLUE = BLUE           # golge bandi (sag/alt) - acik
K_INNER = hx("#1d4e82") # ic hat - acik (koyu kalkan mavisi)


def var_K(im, lit):
    """Madde 846 devami (kullanici: "aktifken dis cerceve ikonun kutucuk cercevesi olsun, tab parildamasin sadece mavi olsun"):
    ACIK = yuvanin KENDI cercevesi mavi tonlara boyanir (ekstra dis cerceve yok), TAB tusu mavi. KAPALI = bugunku oyun gorunusu (madde 842:
    kapaliyken grilesme yok) + koyu TAB tusu."""
    d = ImageDraw.Draw(im)
    if lit:
        x0, y0, x1, y1 = SLOT_BOX
        for y in range(y0, y1):
            for x in range(x0, x1):
                if x0 + 4 <= x < x1 - 4 and y0 + 4 <= y < y1 - 4:
                    continue  # ic (kemer)
                c = im.getpixel((x, y))
                outer = x in (x0, x1 - 1) or y in (y0, y1 - 1)
                inner = x in (x0 + 3, x1 - 4) or y in (y0 + 3, y1 - 4)
                if c == RIM_HI:
                    im.putpixel((x, y), K_PALE)
                elif c == RIM_LO:
                    im.putpixel((x, y), K_BLUE)
                elif c == SLOT_RING:
                    im.putpixel((x, y), K_CORE)
                elif c == OUTLINE and inner and not outer:
                    im.putpixel((x, y), K_INNER)
    ear(d, lit)


# ---- 3. tur (madde 848): K4 her kalkan TURUNUN kendi efekt renginde. Renk turun anahtarindan degil oyunda gorunen efektten
# (shield_enchant_defs.gd EFFECT_OF): Standart -> Enerji efekti (sari muhur + limon yesili baloncuk) = sari-yesil rampa (ozel karisim),
# Enerji -> Kale efekti = mor, Kale -> Standart efekti = mavi, Savas -> kendisi = kirmizi; son ucu mana_shield_fx.gd PALETTES ile ayni.
# Kullanici 2026-11-30 (madde 849/850): oyun basindaki Standart kalkan AKTIFLESMEZ, adi artik yalniz "Mana"; yuvasi kemersiz BOS kalkan
# yuvasi (hud_legend_slots bos hali: SHIELD_MARK isareti + SHIELD_RING_EMPTY), TAB kulagi DURUR, TAB'a basinca "MANA KALKANIN YOK".
TYPE_RAMP = {
    "enerji": [(34, 12, 64), (86, 38, 148), (146, 84, 214), (204, 156, 250), (244, 228, 255)],
    "kale": [(14, 22, 70), (36, 70, 164), (74, 136, 232), (150, 204, 255), (228, 244, 255)],
    "savas": [(64, 8, 20), (146, 28, 40), (222, 68, 64), (255, 146, 124), (255, 230, 222)],
}
REG_BOX = (1125, 906, 1345, 1056)  # sayfanin gercek boyut bolgesi (kirpim 585,50,220,150; uyari yazisi sola tasar)
SHIELD_MARK_RGB = (36, 51, 74)  # hud_legend_slots SHIELD_MARK
SHIELD_RING_EMPTY_RGB = (51, 71, 97)  # hud_legend_slots SHIELD_RING_EMPTY
SHIELD_GLYPH = ["XXXXXXXXXXX", "XXXXXXXXXXX", "XXXXXXXXXXX", "XXXXXXXXXXX", "XXXXXXXXXXX", ".XXXXXXXXX.",
                ".XXXXXXXXX.", "..XXXXXXX..", "...XXXXX...", "....XXX...."]  # hud_pixel_icons.gd SHIELD
CHAR_BOX = (840, 420, 1080, 580)  # karakter cevresi (oyuncu kokeni ~ (960, 533), can cubugu 471..487)
MSG_COLOR = (102, 179, 255)  # player.gd "MANA K. YETERSIZ" yazisiyla ayni mavi


def var_mana(im):
    """Mana (eski Standart): bos kalkan yuvasi (ikon yok, silik kalkan isareti 2 px hucre, sonuk halka) + koyu TAB kulagi."""
    d = ImageDraw.Draw(im)
    R(d, SLOT_IN[0], SLOT_IN[1], SLOT_IN[2], SLOT_IN[3], SHIELD_UNDER)
    for r, row in enumerate(SHIELD_GLYPH):
        for c, ch in enumerate(row):
            if ch == "X":
                R(d, 1248 + 2 * c, 1011 + 2 * r, 1250 + 2 * c, 1013 + 2 * r, SHIELD_MARK_RGB)
    x0, y0, x1, y1 = SLOT_BOX
    for y in range(y0, y1):
        for x in range(x0, x1):
            if im.getpixel((x, y)) == SLOT_RING:
                im.putpixel((x, y), SHIELD_RING_EMPTY_RGB)
    ear(d, False)


def msg_sprite(text, outline=None, dirs8=True):
    """Uyari yazisi: m5x7 32, 2 px dis hat, seffaf zemin. Karakter ustu (madde 851) = floating_text.gd gibi SIYAH, 4 yon."""
    outline = outline or OUTLINE
    tw, th = text_w(text, M32), text_h(text, M32)
    img = Image.new("RGBA", (tw + 4, th + 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    b = M32.getbbox(text)
    for ox in (-2, 0, 2):
        for oy in (-2, 0, 2):
            if (ox or oy) and (dirs8 or not (ox and oy)):
                d.text((2 - b[0] + ox, 2 - b[1] + oy), text, font=M32, fill=outline + (255,))
    d.text((2 - b[0], 2 - b[1]), text, font=M32, fill=MSG_COLOR + (255,))
    return img
SLOT_IN = (1245, 1007, 1273, 1036)  # yuvanin ici (ikon kirpilir)
SHIELD_UNDER = (15, 25, 43)


def mixc(a, b, k):
    return tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3))


def keycap_pal(ramp):
    return (ramp[1], mixc(ramp[1], ramp[2], 0.55), mixc(ramp[2], ramp[3], 0.35))


def var_T(im, key, lit, tab_type_color, with_ear=True):
    """Yuvaya turun ikonu (32 px, oyundaki gibi ~30 px'e NEAREST, ic alana kirpik); acikken yuvanin kendi cercevesi tur rampasiyla."""
    d = ImageDraw.Draw(im)
    R(d, SLOT_IN[0], SLOT_IN[1], SLOT_IN[2], SLOT_IN[3], SHIELD_UNDER)
    ic = Image.open(os.path.join(ROOT, "assets", "ui", "shields", "type_%s.png" % key)).convert("RGBA").resize((30, 30), Image.NEAREST)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    layer.paste(ic, (1244, 1006))
    layer = layer.crop(SLOT_IN)
    sub = im.crop(SLOT_IN).convert("RGBA")
    sub.alpha_composite(layer)
    im.paste(sub.convert("RGB"), SLOT_IN[:2])
    if not with_ear:
        return  # Standart: yuva bugunku gibi, kulak yok
    ramp = TYPE_RAMP[key]
    if True:  # madde 851: cerceve KAPALIYKEN de tur renginde (turun renk temasi); acik/kapali farki = K4 enerjisi + TAB rengi
        x0, y0, x1, y1 = SLOT_BOX
        for y in range(y0, y1):
            for x in range(x0, x1):
                if x0 + 4 <= x < x1 - 4 and y0 + 4 <= y < y1 - 4:
                    continue
                c = im.getpixel((x, y))
                outer = x in (x0, x1 - 1) or y in (y0, y1 - 1)
                inner = x in (x0 + 3, x1 - 4) or y in (y0 + 3, y1 - 4)
                if c == RIM_HI:
                    im.putpixel((x, y), mixc(ramp[2], ramp[3], 0.6))
                elif c == RIM_LO:
                    im.putpixel((x, y), ramp[2])
                elif c == SLOT_RING:
                    im.putpixel((x, y), mixc(ramp[3], ramp[4], 0.5))
                elif c == OUTLINE and inner and not outer:
                    im.putpixel((x, y), ramp[1])
    ear(d, lit, pal=keycap_pal(ramp) if tab_type_color else None)


# ---------------------------------------------------------------- varyantlar
def var_A(im, lit):
    """Kalkan cubugunun sag ucuna takili TAB tusu: cubuk ici 766..1118'e kisalir, tus 1124..1178 x 1013..1041 (cubugun ust/altina tasar)."""
    d = ImageDraw.Draw(im)
    R(d, 1044, 1021, 1168, 1033, DOCK_INSET)  # eski "+13" silinir
    R(d, 1118, 1019, 1121, 1035, OUTLINE)  # cubugun yeni sag ucu
    R(d, 1121, 1019, 1185, 1035, FACE)  # eski uc kapagi + bosluk -> panel yuzu
    T(d, 1114 - text_w("+13", PX9), 1023, "+13", PX9, hx("#928168"), shadow=None)  # yenilenme yazisi tusun soluna
    keycap(d, 1126, 1013, lit=lit)


def var_B(im, lit):
    """Kalkan turu yuvasi (1241..1276 x 1003..1039, 1 px tepsi halkasi) + efsanevi panelin sagina yapisik TAB kulagi."""
    d = ImageDraw.Draw(im)
    ring = SLOT_RING if lit else SLOT_RING_OFF
    # yuvanin 1 px halkasi (ic tepsi cizgisi): x 1243 / 1274, y 1005 / 1038
    R(d, 1243, 1005, 1275, 1006, ring)
    R(d, 1243, 1038, 1275, 1039, ring)
    R(d, 1243, 1005, 1244, 1039, ring)
    R(d, 1274, 1005, 1275, 1039, ring)
    if lit:
        # acik: yuvanin disina 3 px mavi + 1 px acik mavi ikinci halka (LoL'deki acik yetenek cercevesi)
        for (x0, y0, x1, y1, c) in ((1236, 998, 1282, 1044, BLUE_HI), (1237, 999, 1281, 1043, BLUE)):
            R(d, x0, y0, x1, y0 + 3, c)
            R(d, x0, y1 - 3, x1, y1, c)
            R(d, x0, y0, x0 + 3, y1, c)
            R(d, x1 - 3, y0, x1, y1, c)
        R(d, 1236, 998, 1282, 999, OUTLINE)
        R(d, 1236, 1043, 1282, 1044, OUTLINE)
        R(d, 1236, 998, 1237, 1044, OUTLINE)
        R(d, 1281, 998, 1282, 1044, OUTLINE)
        R(d, 1244, 1006, 1274, 1007, BLUE_HI)  # ic ust parlama cizgisi
    # sag kulak: efsanevi panelin dis kenarina (1291) yapisik
    x0, y0, x1, y1 = 1285, 999, 1342, 1044
    plate(d, x0, y0, x1, y1, sides="tbr")
    R(d, 1285, y0 + 12, 1292, y1 - 12, FACE)  # panelle birlesme (dis hat kalkar)
    w = text_w("TAB", M32) + 18
    keycap(d, x0 + 4 + (x1 - x0 - 16 - w) // 2 + 2, y0 + 12, lit=lit)


def var_C(im, lit, base):
    """Ana panelin ust kenarindan cikan sekme. Panelin ust cercevesi (907..918) sekme araliginda acilir."""
    d = ImageDraw.Draw(im)
    word = "AÇIK" if lit else "KAPALI"
    kw = text_w("TAB", M32) + 18
    inner_w = kw + 9 + 18 + 9 + max(text_w("AÇIK", M32), text_w("KAPALI", M32))
    x1 = 1172
    x0 = x1 - inner_w - 24 - 6
    y0 = 872
    plate(d, x0, y0, x1, 920, sides="tlr")
    # panel ust cercevesi sekmenin icinde kalkar (birlesik yuz), sekmenin kenarlari panel cercevesine akar
    R(d, x0 + 12, 907, x1 - 12, 919, FACE)
    for i, c in enumerate((OUTLINE, RIM_HI, RIM, OUTLINE)):
        R(d, x0 + 3 * i, 907 + 3 * i, x0 + 3 * i + 3, 919, c)
    for i, c in enumerate((OUTLINE, RIM_LO, RIM, OUTLINE)):
        R(d, x1 - 3 * i - 3, 907 + 3 * i, x1 - 3 * i, 919, c)
    # ust koseler: piksel basamak (en dis 3x3 sahneye acik)
    for (cx, cy) in ((x0, y0), (x1 - 3, y0)):
        im.paste(base.crop((cx, cy, cx + 3, cy + 3)), (cx, cy))
    cx = x0 + 15
    kwid, kh = keycap(d, cx, y0 + 15, lit=lit)
    gx = cx + kwid + 9
    # kalkan simgesi: SHIELD_ICON_MAP, 1 hucre = 2 px (gorunen 24x26) - acikken mavi, kapaliyken sonuk soket
    shield_glyph(d, gx - 4, y0 + 14, 2, lit)
    tx = gx + 33
    T(d, tx, y0 + 15 + (kh - text_h("KAPALI", M32)) // 2 - 1, word, M32, BLUE_HI if lit else DIM)


def var_D(im, lit, base):
    """Portrenin soluna yapisik kucuk panel (efsanevi panelin aynasi): kalkan yuvasi + altinda TAB."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = 556, 950, 640, 1048
    plate(d, x0, y0, x1, y1, sides="tlb")
    # ana panelin sol cercevesi ustte kalir (efsanevi panel gibi altina girer)
    im.paste(base.crop((627, 907, 639, 1058)), (627, 907))
    d = ImageDraw.Draw(im)
    # yuva 48x48: x 569..617, y 962..1010
    sx, sy, s = 569, 962, 48
    if lit:
        R(d, sx - 3, sy - 3, sx + s + 3, sy + s + 3, OUTLINE)
        R(d, sx, sy, sx + s, sy + s, BLUE_HI)
        R(d, sx + 3, sy + 3, sx + s - 3, sy + s - 3, BLUE)
        R(d, sx + 6, sy + 6, sx + s - 6, sy + s - 6, OUTLINE)
        R(d, sx + 7, sy + 7, sx + s - 7, sy + s - 7, hx("#0f192b"))
    else:
        R(d, sx - 3, sy - 3, sx + s + 3, sy + s + 3, OUTLINE)
        R(d, sx, sy, sx + s, sy + s, RIM_LO)
        R(d, sx + 3, sy + 3, sx + s - 3, sy + s - 3, RIM)
        R(d, sx + 6, sy + 6, sx + s - 6, sy + s - 6, OUTLINE)
        R(d, sx + 7, sy + 7, sx + s - 7, sy + s - 7, DOCK_INSET)
    shield_glyph(d, sx + 8, sy + 10, 2, True)  # simge HER ZAMAN renkli (madde 842: kapaliyken grilesme yok); durum = cerceve
    tw = text_w("TAB", M32)
    T(d, sx + (s - tw) // 2, sy + s + 8, "TAB", M32, KEY if not lit else BLUE_HI)


def main():
    base = Image.open(os.path.join(HERE, "simdi.png")).convert("RGB")
    base.crop(CROP).save(os.path.join(OUT, "simdi.png"))
    for key, fn in (("A", var_A), ("B", var_B), ("C", var_C), ("D", var_D)):
        for lit, tag in ((True, "acik"), (False, "kapali")):
            im = base.copy()
            if key in ("C", "D"):
                fn(im, lit, base)
            else:
                fn(im, lit)
            im.crop(CROP).save(os.path.join(OUT, "%s_%s.png" % (key, tag)))
            # 2x yakin plan (degisen bolge, kirpim koordinatinda)
            c = im.crop(CROP).crop(ZOOM[key])
            c.resize((c.width * 2, c.height * 2), Image.NEAREST).save(os.path.join(OUT, "%s_yakin_%s.png" % (key, tag)))
    for lit, tag in ((True, "acik"), (False, "kapali")):  # K tabani (canli enerji sayfasi enerji_sablon.html)
        im = base.copy()
        var_K(im, lit)
        im.crop(CROP).save(os.path.join(OUT, "K_%s.png" % tag))
    for key in TYPE_RAMP:  # 3. tur tabanlari (enerji_sablon.html tur kartlari), gercek boyut bolgesi
        for lit, tab_col, tag in ((False, False, "kapali"), (True, True, "acik"), (True, False, "acik_mavi")):
            im = base.copy()
            var_T(im, key, lit, tab_col)
            im.crop(REG_BOX).save(os.path.join(OUT, "T_%s_%s.png" % (key, tag)))
    im = base.copy()
    var_mana(im)
    im.crop(REG_BOX).save(os.path.join(OUT, "T_mana_bos.png"))
    # madde 851: uyari karakterin USTUNDE (oyundaki "MANA YETERSIZ" yuzen yazisi gibi: m5x7 16 dunya = 32 ekran, siyah 4 yon dis hat)
    msg_sprite("MANA KALKANIN YOK", outline=(0, 0, 0), dirs8=False).save(os.path.join(OUT, "msg_ust.png"))
    base.crop(CHAR_BOX).save(os.path.join(OUT, "karakter.png"))
    print("ok")


if __name__ == "__main__":
    main()
