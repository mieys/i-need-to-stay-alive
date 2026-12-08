"""Yeni karakter E "süper kahraman uçuşu" pozu - sayfada uçuş karesi YOK, mevcut karelerden kurulur (2026-12-05).

Sağa bakış: idle-sağ (kare 12) gövdesi (boyun altı, satır 22..40) 90 derece saat yönünde yatırılır (sırt üstte, ayaklar
geride/solda), baş (satır 8..21) DİK kalır -> yüz ileri bakar; öne uzanan yumruk kolu yumruk karesinden (152, satır 25..28)
başın altına konur. Sola bakış = ayna.
Yukarı bakış: el sallama yukarı (kare 229 - sırttan, bir kol havada = ileri); aşağı bakış: yumruk aşağı (kare 140).
Yukarı/aşağıda gövde yatırılmaz (eğik izdüşümde yatay gövde yalnız yandan okunur).
Dönüş: pose(dirn) -> (RGBA 48x48 resim, ayak/itki noktaları [(x, y)], itki yönü (dx, dy)). Ayak satırı FEET=40 korunur
(yerden yükseklik çizen kod ekler).
"""
import os

import numpy as np
from PIL import Image

SHEET_PATH = os.path.join(os.path.expanduser('~'), 'Desktop', 'yeni karakter', 'yeni karakter.png')
_big = Image.open(SHEET_PATH).convert('RGBA')
SHEET = _big.resize((_big.width // 6, _big.height // 6), Image.NEAREST)
DOWN, UP, LEFT, RIGHT = 0, 1, 2, 3


def frame(i):
    return SHEET.crop(((i % 8) * 48, (i // 8) * 48, (i % 8) * 48 + 48, (i // 8) * 48 + 48))


OUT_C = (103, 27, 56)
SLEEVE = [OUT_C, (177, 93, 93), (135, 54, 61), OUT_C]
SKIN_O = (131, 69, 69)
SKIN = [SKIN_O, (252, 199, 199), (246, 221, 214), SKIN_O]


def _arm(length):
    """Öne uzanan kol (yandan): 4 satır kol yeni çizilir (kıyafetin kendi renkleri), ucunda 2 sütun yumruk."""
    w = length + 3
    a = np.zeros((4, w, 4), np.uint8)
    for x in range(length):
        for y in range(4):
            a[y, x] = SLEEVE[y] + (255,)
    for x in range(length, length + 2):
        for y in range(4):
            a[y, x] = SKIN[y] + (255,)
    for y in (1, 2):
        a[y, length + 2] = SKIN_O + (255,)
    return a


ARM_FORWARD = False  ## kullanıcı 2026-12-05: "E aktifken kolu ileri doğru olmasın, elleri sabit dursun normal pozisyonda"


def _side_right(hx=3, hy=0, arm_len=9, arm_x=22, arm_y=21, hair_cut=18):
    s = np.array(frame(12))
    cv = Image.new('RGBA', (64, 64))
    bp = s.copy()
    bp[:22] = 0
    body = Image.new('RGBA', (64, 64))
    body.alpha_composite(Image.fromarray(bp), (8, 8))
    cv.alpha_composite(body.rotate(-90, center=(31.5, 30.5), resample=Image.NEAREST))  ## boyun etrafında: ayaklar geriye
    hp = s.copy()
    hp[22:] = 0
    hang = s.copy()
    hang[:hair_cut] = 0
    hang[22:] = 0
    hang[:, 20:] = 0
    hp[hair_cut:22, :20] = 0
    hi = Image.new('RGBA', (64, 64))
    hi.alpha_composite(Image.fromarray(hang), (8, 8))
    cv.alpha_composite(hi.rotate(-90, center=(27.5, hair_cut + 8.5), resample=Image.NEAREST), (hx, hy))  ## sarkan saç geriye savrulur
    head = Image.new('RGBA', (64, 64))
    head.alpha_composite(Image.fromarray(hp), (8, 8))
    cv.alpha_composite(head, (hx, hy))  ## baş DİK -> yüz ileri bakar
    if ARM_FORWARD:
        cv.alpha_composite(Image.fromarray(_arm(arm_len)), (arm_x + 8, arm_y + 8))
    im = cv.crop((8, 8, 56, 56))
    a = np.array(im)
    ys, xs = np.nonzero(a[:, :, 3] > 0)
    xmin = xs.min()
    fy = ys[xs <= xmin + 1]
    jets = [(int(xmin), int(fy.min()) + 2), (int(xmin), int(fy.max()) - 2)]
    return im, jets, (-1.0, 0.0)


def _arm_up(length):
    """Başın önüne (ekranda yukarı) uzanan kol: 3 sütun kol + üstte 2 satır yumruk (sırttan görünüş)."""
    a = np.zeros((length + 3, 3, 4), np.uint8)
    for y in range(3, length + 3):
        for x, c in enumerate((OUT_C, (177, 93, 93), OUT_C)):
            a[y, x] = c + (255,)
    for y in (1, 2):
        for x, c in enumerate((SKIN_O, (252, 199, 199), SKIN_O)):
            a[y, x] = c + (255,)
    a[0, 1] = SKIN_O + (255,)
    return a


def _fist_front():
    """Kameraya doğru uzanan yumruk (önden, kısalmış kol): üstte manşet, altta 3x3 yumruk."""
    a = np.zeros((6, 5, 4), np.uint8)
    for x in range(5):
        a[0, x] = OUT_C + (255,)
        a[1, x] = ((177, 93, 93) if 0 < x < 4 else OUT_C) + (255,)
    for y in range(2, 6):
        for x in range(5):
            edge = x in (0, 4) or y == 5
            a[y, x] = (SKIN_O if edge else ((252, 199, 199) if y < 4 else (246, 221, 214))) + (255,)
    a[5, 0, 3] = 0
    a[5, 4, 3] = 0
    return a


def _diag_arm(out, x0, y0, x1, y1):
    """Omuzdan (x0, y0) yumruğa (x1, y1) eğik kol: her satırda [kontur, açık, kontur], uçta 3x2 yumruk."""
    n = y0 - y1
    for i in range(n + 1):
        y = y0 - i
        x = int(round(x0 + (x1 - x0) * i / max(1, n)))
        for dx, c in ((-1, OUT_C), (0, (177, 93, 93)), (1, OUT_C)):
            out[y, x + dx] = c + (255,)
    for y in (y1 - 1, y1 - 2):
        for dx, c in ((-1, SKIN_O), (0, (252, 199, 199)), (1, SKIN_O)):
            out[y, x1 + dx] = c + (255,)
    out[y1 - 3, x1] = SKIN_O + (255,)


def _flat_up_two():
    """YUKARI uçuş, iki kol başın önünde birleşir (dalış)."""
    out = np.array(frame(4)).copy()
    _diag_arm(out, 17, 21, 21, 6)
    _diag_arm(out, 30, 21, 26, 6)
    a = out
    ys, xs = np.nonzero(a[:, :, 3] > 0)
    bot = int(ys.max())
    return Image.fromarray(out, 'RGBA'), [(21, bot), (26, bot)], (0.0, 1.0)


def _flat_up(arm_x=29, arm_top=4, shoulder=21):
    """YUKARI uçuş (yatay gövde, tepeden-arkadan): sırt karesi (4) + başın önüne uzanan kol; ayaklar altta, saç sırttan
    ayaklara doğru savrulur (zaten öyle). Gövde ortası satır ~23."""
    s = np.array(frame(4))
    cv = Image.fromarray(s, 'RGBA')
    cv.alpha_composite(Image.fromarray(_arm_up(shoulder - arm_top - 3)), (arm_x, arm_top))
    a = np.array(cv)
    ys, xs = np.nonzero(a[:, :, 3] > 0)
    bot = int(ys.max())
    return cv, [(21, bot), (26, bot)], (0.0, 1.0)


def _flat_down():
    """AŞAĞI uçuş (yatay gövde kameraya doğru): yüz (kare 0, satır 8..20) EN ALTTA dik, arkasında sırt + bacaklar (kare 4,
    satır 21..40) TERS çevrilip yukarı uzanır (ayaklar üstte), yumruk çenenin önünde. Gövde ortası satır ~23."""
    front = np.array(frame(0))
    back = np.array(frame(4))
    out = np.zeros((48, 48, 4), np.uint8)
    body = back[21:41][::-1]          ## 20 satır: ayak üstte
    ## uzaklaşan gövde kısalır (x0,65 satır, en yakın komşu) - tam boyda "ters duran insan" gibi okunuyordu
    nb = 16
    rows = sorted(set([0, 1, 2] + [int(round(i * 19 / (nb - 1))) for i in range(nb)]))[:nb]
    body = body[rows]
    reg = out[26 - nb:26]
    m = body[:, :, 3] > 0
    reg[m] = body[m]
    head = front[8:21]                ## 13 satır
    reg = out[26:39]
    m = head[:, :, 3] > 0
    reg[m] = head[m]
    cv = Image.fromarray(out, 'RGBA')
    cv.alpha_composite(Image.fromarray(_fist_front()), (27, 35))
    return cv, [(21, 26 - nb), (26, 26 - nb)], (0.0, -1.0)


TILT = 15.0  ## yukarı/aşağı uçarken burun eğimi (derece)


def _tilted(deg):
    """Yan pozu pivot (23, 23) etrafında RotSprite ile eğ; itki noktaları + yönü de dönsün."""
    import math
    import rotsprite as RS
    im, jets, d = _side_right()
    r = RS.rotate(im, deg, pivot=(23, 23))
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    cx = cy = 23.5
    rj = [(int(round(cx + (x - cx) * ca + (y - cy) * sa)), int(round(cy - (x - cx) * sa + (y - cy) * ca))) for x, y in jets]
    rd = (d[0] * ca + d[1] * sa, -d[0] * sa + d[1] * ca)
    return r, rj, rd


LEG = [(95, 77, 81), (170, 157, 153), (143, 122, 119), (95, 77, 81)]  ## kare 0 satır 35: gri çorap (dış kontur, açık, orta, kontur)


def _body_back(legs=3):
    """Sırt karesi (4) boyun altı (satır 22..40) + etek ile ayakkabı arasına `legs` satır uzanmış bacak (uçarken bacaklar
    gergin). Dönüş: (22 + legs - 3) x 48 RGBA dizi, üst = saç ucu, alt = ayakkabı."""
    b = np.array(frame(4))[22:41].copy()
    for i in range(6, 16):  ## etek (satır 28..37) rüzgârla bacaklara doğru daralır: 16 -> 10 px (kutu gibi durmasın)
        xs = np.nonzero(b[i, :, 3])[0]
        x0, x1 = int(xs.min()), int(xs.max())
        W = x1 - x0 + 1
        w = int(round(W - (W - 10) * (i - 6) / 9))
        src = b[i].copy()
        b[i] = 0
        s = int(round(23.5 - w / 2 + 0.5))
        for j in range(w):
            b[i, s + j] = src[x0 + int(round(j * (W - 1) / (w - 1)))]
    row = np.zeros((48, 4), np.uint8)
    for x, c in zip(range(20, 28), LEG + LEG[::-1]):
        row[x] = c + (255,)
    return np.concatenate([b[:16], np.repeat(row[None], legs, 0), b[16:]], 0)


def _paste(out, piece, top):
    m = piece[:, :, 3] > 0
    reg = out[top:top + piece.shape[0]]
    reg[m] = piece[m]


DRESS = ((113, 24, 72), (193, 56, 86), (149, 36, 82))  ## kare 0 elbise: kontur, açık, orta


def _narrow(piece, w):
    """Her satırı ortada w px'e sıkıştır (konturlar kenarda kalır)."""
    out = np.zeros_like(piece)
    for i in range(piece.shape[0]):
        xs = np.nonzero(piece[i, :, 3])[0]
        if len(xs) == 0:
            continue
        x0, x1 = int(xs.min()), int(xs.max())
        W = x1 - x0 + 1
        s = int(round(23.5 - w / 2 + 0.5))
        for j in range(w):
            out[i, s + j] = piece[i, x0 + int(round(j * (W - 1) / (w - 1)))]
    return out


def _torso(h, x0=15, x1=32):
    """Saçın altında kalan sırt (elbise rengi düz dolgu, iki yanda kontur) - etekten omuzlara kesintisiz."""
    a = np.zeros((h, 48, 4), np.uint8)
    for y in range(h):
        for x in range(x0, x1 + 1):
            c = DRESS[0] if x in (x0, x1) else (DRESS[1] if x <= x0 + 2 else DRESS[2])
            a[y, x] = c + (255,)
    return a


def _shoulders(w=22, h=6, pal=None):
    """Kaldırılmış başın iki yanından görünen omuzlar. Ortası başın arkasında kalır. pal: (kontur, açık, koyu)."""
    a = np.zeros((h, w, 4), np.uint8)
    lo, sh = (177, 93, 93), (135, 54, 61)
    if pal is not None:
        lo, sh = pal[1], pal[2]
    inset = [3, 1, 0, 0, 0, 1]  ## yuvarlak köşe
    for y in range(h):
        i = inset[y]
        for x in range(i, w - i):
            edge = y in (0, h - 1) or x in (i, w - 1 - i) or (y == 1 and x in (i + 1, w - 2 - i))
            a[y, x] = ((OUT_C if pal is None else pal[0]) if edge else (lo if y < 3 else sh)) + (255,)
    return a


def _dive_down(head_top=27, arm_x=30):
    """AŞAĞI dalış (kullanıcı 2026-12-05: "aşağı uçarken yüzü aşağı bakacak, diğer vücudu yukarı olacak"): ön yüz (kare 0
    baş, dik) EN ALTTA, arkasında sırt + gergin bacaklar ters (ayakkabı en üstte, itki oradan yukarı).
    "Kafası kopuk duruyor" düzeltmesi: (1) sırttaki saç başın tepesinin ÜSTÜNE akar (tepe konturu = "şapka" çizgisi
    kalkar, saç baştan sırta kesintisiz savrulur); (2) başın alt yarısının iki yanında omuzlar görünür (havuzdan bakan
    yüzücü gibi baş omuzların arasına oturur); (3) kol sağ omuzdan çıkıp çenenin yanından öne (aşağı) uzanır."""
    out = np.zeros((48, 48, 4), np.uint8)
    if not ARM_FORWARD:
        ## Kollar idle'daki gibi (çizilmiş kol/omuz reddedildi). Ön idle gövdesini ters çevirmek denendi: "gövde ters
        ## duruyor" (önden detaylar - yaka, birleşik eller - baş aşağı) -> yüz yere dönük uçarken kameraya SIRT görünür:
        ## sırt idle gövdesi (kare 4; kollar saçın altında, idle'daki gibi görünmez) ters + bacaklara doğru daralan etek,
        ## sırt saçı başın tepesini örter (baş saçla gövdeye bağlanır, kopuk durmaz).
        ## v5 (kullanıcı: "kafası kopuk gibi duruyor şimdi de"): figür üç ayrı blok gibi okunuyordu - pembe etek / TAM
        ## GENİŞLİKTE kahverengi saç bandı / baş. Saç bandı eteği baştan ayırıyordu. Çözüm: gövde (elbise rengi) etekten
        ## omuzlara KESİNTİSİZ iner, saç onun ÜSTÜNDE daha dar (12 px) akar -> saçın iki yanında 2 px pembe gövde görünür,
        ## omuzlar başın alt yarısının yanında aynı elbise renginde; kol yok (idle'daki gibi omuzların arkasında).
        body = _body_back()[::-1]
        top = head_top + 2 - body.shape[0] + 1
        hair = body[-6:].copy()
        _paste(out, body[:-6], top)
        _paste(out, _torso(head_top + 9 - (top + body.shape[0] - 7) + 1), top + body.shape[0] - 7)
        _paste(out[:, 14:34], _shoulders(w=20, pal=DRESS), head_top + 7)  ## kullanıcı: "omuzu biraz daralt" (22 -> 20)
        hair = _narrow(hair, 12)
        _paste(out, hair, top + body.shape[0] - 6)
        _paste(out, np.array(frame(0))[8:21], head_top)
        _paste(out, hair[-3:], head_top)
        return Image.fromarray(out, 'RGBA'), [(21, top), (26, top)], (0.0, -1.0)
    body = _body_back()[::-1]
    top = head_top + 2 - body.shape[0] + 1
    _paste(out, body, top)
    _paste(out[:, 13:35], _shoulders(), head_top + 7)
    if ARM_FORWARD:
        arm = np.rot90(_arm(7), -1)  ## aşağı bakan kol (yumruk altta)
        _paste(out[:, arm_x:arm_x + arm.shape[1]], arm, head_top + 8)
    else:  ## kollar normal: omuzdan gövde boyunca ayaklara doğru (ekranda yukarı)
        arm = np.rot90(_arm(6), 1)
        for ax in (14, 30):  ## başa yaslı (13/31'de başı iki çubuk gibi çerçeveliyordu)
            _paste(out[:, ax:ax + 4], arm, head_top + 10 - arm.shape[0] + 1)
    _paste(out, np.array(frame(0))[8:21], head_top)
    _paste(out, body[-3:], head_top)  ## saç tepeyi örter
    return Image.fromarray(out, 'RGBA'), [(21, top), (26, top)], (0.0, -1.0)


def _dive_up(head_top=5, arm_x=29):
    """YUKARI dalış: arka baş (kare 4) EN ÜSTTE, sırt + gergin bacaklar altında (ayakkabı en altta, itki oradan aşağı);
    öne uzanan kol başın sağ yanından başın üstüne çıkar.
    "Kolu kesik duruyor" düzeltmesi: kol saçın yanında boşlukta bitiyordu -> başın hemen altında, saçın iki yanından
    taşan omuzlar (_shoulders) ve kol sağ omuzun İÇİNDEN başlar (açık ucu omuz dolgusuna karışır)."""
    out = np.zeros((48, 48, 4), np.uint8)
    if not ARM_FORWARD:  ## idle sırt karesindeki gibi: kollar saçın altında görünmez; omuz/kol ÇİZİLMEZ
        _paste(out, np.array(frame(4))[8:22], head_top)
        body = _body_back()
        _paste(out, body, head_top + 14)
        bot = head_top + 14 + body.shape[0] - 1
        return Image.fromarray(out, 'RGBA'), [(21, bot), (26, bot)], (0.0, 1.0)
    sh_top = head_top + 13
    _paste(out[:, 13:35], _shoulders(), sh_top)
    if ARM_FORWARD:
        arm_top = head_top - 4
        arm = np.rot90(_arm(sh_top + 2 - arm_top + 1 - 3), 1)  ## yukarı bakan kol (yumruk üstte), alt ucu omuzun içinde
        _paste(out[:, arm_x:arm_x + arm.shape[1]], arm, arm_top)
    else:  ## kollar normal: omuzdan gövde boyunca ayaklara doğru (ekranda aşağı)
        arm = np.rot90(_arm(6), -1)
        for ax in (13, 31):
            _paste(out[:, ax:ax + 4], arm, sh_top + 1)
    _paste(out, np.array(frame(4))[8:22], head_top)
    body = _body_back()
    _paste(out, body, head_top + 14)
    bot = head_top + 14 + body.shape[0] - 1
    return Image.fromarray(out, 'RGBA'), [(21, bot), (26, bot)], (0.0, 1.0)


def pose(dirn, side=RIGHT):
    """(resim, itki noktaları, itki yönü). Yukarı/aşağı: dikey dalış (_dive_up / _dive_down) - baş gidiş yönünde, gövde
    arkada. Denenip reddedilenler: 15 derece eğik yan poz (_tilted; "yana dönükken aşağı uçuyor"), ilk dik pozlar."""
    if dirn == DOWN:
        return _dive_down()
    if dirn == UP:
        return _dive_up()
    if dirn == RIGHT:
        return _side_right()
    im, jets, d = _side_right()
    return im.transpose(Image.FLIP_LEFT_RIGHT), [(47 - x, y) for x, y in jets], (1.0, 0.0)


## Gövde ortası (gölgenin tam üstü) - çizen kod bu noktayı yerden HOVER + GOVDE_Z yukarı koyar.
BODY_CENTER = {RIGHT: (21.0, 23.0), LEFT: (26.0, 23.0), UP: (24.0, 24.0), DOWN: (24.0, 28.0)}
## Yatay gövde gölgesi yarıçapları (yanda yatay uzun, yukarı/aşağıda dikey uzun).
SHADOW_R = {RIGHT: (14.0, 3.5), LEFT: (14.0, 3.5), UP: (6.5, 12.0), DOWN: (6.5, 9.0)}


if __name__ == '__main__':
    tiles = []
    for dn in (RIGHT, LEFT, UP, DOWN):
        im, jets, d = pose(dn)
        t = Image.new('RGBA', (48, 48), (90, 120, 80, 255))
        t.alpha_composite(im)
        for x, y in jets:
            t.putpixel((x, y), (255, 255, 0, 255))
        tiles.append(t)
    o = Image.new('RGBA', (4 * 50, 48), (40, 40, 40, 255))
    for k, t in enumerate(tiles):
        o.paste(t, (k * 50, 0))
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
    os.makedirs(out, exist_ok=True)
    o.resize((o.width * 6, o.height * 6), Image.NEAREST).save(os.path.join(out, 'poz_onizleme.png'))
    print('tamam')
