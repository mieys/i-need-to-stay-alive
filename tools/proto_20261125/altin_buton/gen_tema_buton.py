# ALTIN BUTON 2. tur (2026-11-25): kullanıcı ilk 4 yönü (A-D, hepsi altın dikdörtgen) "birbirine çok benziyor, oyunun temasına uygun yeni
# prototipler" diye reddetti. 2. tur = 4 ayrı MALZEME, oyunun kendi dünyasından (gece orman kampı):
#   e "Kütük"        : yatay kütük; solda halkalı kesik yüz, sağ uç yuvarlak kabuk, kabukta seyrek oyma çizgiler. Altın yazı.
#   f "Tahta Tabela" : açık bal rengi geniş tahta + altta dar ikinci tahta, uçlarda çiviler, budak. Koyu (yakılmış) yazı.
#   g "Kor"          : kömür karası gövde, altta oyunun ateş dilinde (yanma alevi: kızıl / turuncu / sarı + bordo kontur) alev dilleri;
#                      üstüne gelince alev büyür, basınca söner. Altın yazı.
#   h "Yosunlu Taş"  : haritadaki bej kayaların paleti, düzensiz yontulmuş köşeler, çatlak, köşede yosun. Koyu yazı.
# Renkler: hud_theme ahşap rolleri + harita kayası (Objects.png) + yanma alevi (assets/fx/burn/fire_min_sheet.png) paletleri.
# 9 dilim DEĞİL: her buton boyu için ayrı çizilir (üretimde PixelBox gibi boya önbellekli bir StyleBox olur).
# Kullanım: python gen_tema_buton.py   (out/tema/sizes.json'daki boylar; yoksa varsayılanlar) -> out/tema/<v>_<durum>_<W>x<H>.png + meta.json
import json
import math
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "tema")


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3)) + (255,)


## hud_theme
OUTLINE = hx("20150d"); DEEP = hx("140e09"); INSET = hx("1a110a"); STRIPE = hx("342316")
RIM_LO = hx("4b3320"); RIM = hx("6a4a30"); RIM_HI = hx("86623f"); PICK_HOVER = hx("ad8550")
ACC_SOFT = hx("e2c08a"); DIM = hx("c4b090"); FHI = hx("f6d9a9"); PRICE = hx("f6d27e")
## yanma alevi (fire_min_sheet)
F_BORDO = hx("661a0f"); F_RED = hx("d64c1f"); F_ORANGE = hx("fa9433"); F_YEL = hx("ffdb75")
## harita kayası + yosun (Objects.png)
S_HI = hx("f6ebc9"); S_LT = hx("e2d5b9"); S_MID = hx("c1ab93"); S_SH = hx("917d72"); S_DK = hx("665653"); S_OUT = hx("403330")
M_HI = hx("6a9e4f"); M_MID = hx("53884d"); M_SH = hx("3a6b42"); M_OUT = hx("21452c")
CLEAR = (0, 0, 0, 0)


def hsh(*a):
    v = 2166136261
    for n in a:
        v = ((v ^ (int(n) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    v ^= v >> 13
    v = (v * 1274126177) & 0xFFFFFFFF
    v ^= v >> 16
    return v / 4294967296.0


def shadow_under(img, mask, w, bh, alpha=120):
    px = img.load()
    for x in range(w):
        for y in range(bh - 1, -1, -1):
            if mask(x, y):
                if y + 1 < img.height and px[x, y + 1][3] == 0:
                    px[x, y + 1] = DEEP[:3] + (alpha,)
                break


def outline_of(mask, x, y):
    return not (mask(x - 1, y) and mask(x + 1, y) and mask(x, y - 1) and mask(x, y + 1))


# ======================================================================= E: KÜTÜK
def log_geom(w, bh):
    ry = bh / 2.0
    capw = max(8, int(round(bh * 0.62)))
    rx = capw / 2.0
    rr = max(3, int(round(bh * 0.24)))
    return ry, rx, rr


def paint_log(w, h, st):
    pressed, hover = st == "pressed", st == "hover"
    bh = h - 1
    ry, rx, rr = log_geom(w, bh)
    cx, cy = rx, ry

    def in_face(x, y):
        if y < 0 or y >= bh or x < 0:
            return False
        nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
        return nx * nx + ny * ny <= 1.0

    def in_bark(x, y):
        if y < 0 or y >= bh or x < 0 or x >= w:
            return False
        fx = x + 0.5
        if fx < cx:
            return False
        if fx <= w - rr:
            return True
        nx, ny = (fx - (w - rr)) / rr, (y + 0.5 - cy) / ry
        return nx * nx + ny * ny <= 1.0

    def mask(x, y):
        return in_face(x, y) or in_bark(x, y)

    if pressed:
        bands = [RIM, RIM, RIM_LO, STRIPE]
    elif hover:
        bands = [PICK_HOVER, RIM_HI, RIM, RIM_LO]
    else:
        bands = [RIM_HI, RIM, RIM_LO, STRIPE]
    darker = {PICK_HOVER: RIM_HI, RIM_HI: RIM, RIM: RIM_LO, RIM_LO: STRIPE, STRIPE: INSET}
    lighter = {RIM: RIM_HI, RIM_LO: RIM, RIM_HI: PICK_HOVER, STRIPE: RIM_LO}

    def band(y):
        t = (y + 0.5) / bh
        return 0 if t < 0.2 else 1 if t < 0.58 else 2 if t < 0.86 else 3

    def base_streak(x, y):
        if y < 2 or y > bh - 3:
            return False
        off = int(hsh(y, 7) * 13)
        k = (x - off) // 13
        local = (x - off) % 13
        ln = 3 + int(hsh(k, y, 1) * 8)
        t = (y + 0.5) / bh
        p = 0.04 if 0.25 < t < 0.75 else 0.3
        return local < ln and hsh(k, y, 2) < p

    def streak(x, y):
        return base_streak(x, y) and not base_streak(x, y - 1)

    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y in range(bh):
        for x in range(w):
            if not mask(x, y):
                continue
            if outline_of(mask, x, y):
                c = OUTLINE
            elif in_face(x, y):
                if outline_of(in_face, x, y):
                    c = OUTLINE  # kesik yüzün kenarı
                else:
                    nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                    r = math.sqrt(nx * nx + ny * ny)
                    face = ACC_SOFT if hover else PICK_HOVER
                    if r >= 0.8:
                        c = RIM_HI if ny < 0 else RIM  # kabuk halkası
                    elif 0.6 <= r < 0.7 or 0.3 <= r < 0.4:
                        c = RIM_HI  # yıllık halka
                    elif r < 0.13:
                        c = RIM
                    elif 0.7 <= r < 0.8 and ny < -0.35:
                        c = FHI if hover else ACC_SOFT  # yüzün üst ışığı
                    else:
                        c = face
            else:
                b = bands[band(y)]
                if pressed and y == 1:
                    c = RIM_LO
                elif streak(x, y) and x > cx + 2:
                    c = darker[b]
                elif streak(x, y + 1) and band(y) == 1 and x > cx + 2:
                    c = lighter.get(b, b)  # oyma çizginin üst ışığı
                else:
                    c = b
            px[x, y] = c
    if pressed:
        out = Image.new("RGBA", (w, h), CLEAR)
        out.paste(img.crop((0, 0, w, bh)), (0, 1))
        return out
    shadow_under(img, mask, w, bh)
    return img


def content_log(w, h):
    ry, rx, rr = log_geom(w, h - 1)
    return [int(round(rx * 2)) + 2, 2, rr + 2, 3]


# ================================================================== F: TAHTA TABELA
def paint_sign(w, h, st):
    pressed, hover = st == "pressed", st == "hover"
    bh = h - 1
    low_h = max(4, int(round(bh * 0.27)))  # alttaki dar tahta
    split = bh - low_h  # dikiş satırı (iki tahtanın ortak konturu)
    boards = [(1, w - 1, 0, split), (0, w - 2, split, bh - 1)]  # (x0, x1, y0, y1)

    def in_board(i, x, y):
        x0, x1, y0, y1 = boards[i]
        if not (x0 <= x <= x1 and y0 <= y <= y1):
            return False
        if (y == y0 or y == y1) and (x == x0 or x == x1):
            return False  # 1 px köşe kesiği
        return True

    def mask(x, y):
        return in_board(0, x, y) or in_board(1, x, y)

    body = mix(PICK_HOVER, ACC_SOFT, 0.3) if hover else PICK_HOVER
    hi = FHI if hover else ACC_SOFT

    def grain(i, x, y):
        x0, x1, y0, y1 = boards[i]
        if y - y0 < 2 or y1 - y < 2:
            return False
        off = int(hsh(i, y, 3) * 17)
        k = (x - off) // 17
        local = (x - off) % 17
        p = 0.3 if (y - y0 <= 3 or y1 - y <= 2 or i == 1) else 0.03  # yazı bandında seyrek
        return local < 4 + int(hsh(i, k, y) * 12) and hsh(i, k, y, 9) < p

    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y in range(bh):
        for x in range(w):
            if not mask(x, y):
                continue
            i = 0 if in_board(0, x, y) else 1
            if in_board(0, x, y) and in_board(1, x, y):
                px[x, y] = OUTLINE
                continue
            inb = lambda xx, yy, i=i: in_board(i, xx, yy)
            if outline_of(inb, x, y):
                px[x, y] = OUTLINE
                continue
            x0, x1, y0, y1 = boards[i]
            dt, db, dl, dr = y - y0, y1 - y, x - x0, x1 - x
            if dt == 1 and not pressed:
                c = hi
            elif db == 1:
                c = RIM_HI
            elif dl == 1 or dr == 1:
                c = RIM_HI  # kesik uç
            elif grain(i, x, y):
                c = RIM_HI
            else:
                c = body
            px[x, y] = c
    # budak (üst tahta, sağ uçtan sabit uzaklık) + çiviler
    x0, x1, y0, y1 = boards[0]
    kx, ky = x1 - 9, y0 + 3
    for dy in (-1, 0, 1):
        for dx in range(-2, 3):
            if abs(dx) == 2 and dy != 0:
                continue
            if mask(kx + dx, ky + dy):
                px[kx + dx, ky + dy] = RIM if (dx, dy) in ((0, 0), (-1, 0)) else RIM_HI
    for i in (0, 1):
        x0, x1, y0, y1 = boards[i]
        ny = y0 + (y1 - y0) // 2
        for nx in (x0 + 3, x1 - 4):
            px[nx, ny] = DIM
            px[nx + 1, ny] = RIM_LO
            px[nx, ny + 1] = RIM_LO
            px[nx + 1, ny + 1] = OUTLINE
    if pressed:
        out = Image.new("RGBA", (w, h), CLEAR)
        out.paste(img.crop((0, 0, w, bh)), (0, 1))
        return out
    shadow_under(img, mask, w, bh)
    return img


def content_sign(w, h):
    bh = h - 1
    low_h = max(4, int(round(bh * 0.27)))
    return [7, 2, 7, low_h + 2]


# ========================================================================== G: KOR
def ember_geom(bh, st):
    base_h = max(1, int(round(bh * 0.12)))
    if st == "hover":
        base_h += 1
    elif st == "pressed":
        base_h = max(1, base_h - 1)
    return base_h


def paint_ember(w, h, st):
    pressed, hover = st == "pressed", st == "hover"
    bh = h - 1
    prof = [2, 1]

    def mask(x, y):
        if x < 0 or y < 0 or x >= w or y >= bh:
            return False
        d = min(y, bh - 1 - y)
        ins = prof[d] if d < len(prof) else 0
        return ins <= x <= w - 1 - ins

    th = ember_geom(bh, st)
    P = 11
    tongues = []
    for k in range(-1, w // P + 2):
        c = k * P + 4 + int(hsh(k, 3) * 4)
        hw = 2 + int(hsh(k, 4) * 3)
        hk = max(1, th - 1 + int(hsh(k, 5) * 4))
        tongues.append((c, hw, hk))

    def flame_h(x):
        best = 0
        for c, hw, hk in tongues:
            f = 1.0 - abs(x - c) / (hw + 1.0)
            if f > 0:
                best = max(best, int(hk * f + 0.5))
        return best

    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y in range(bh):
        for x in range(w):
            if not mask(x, y):
                continue
            if outline_of(mask, x, y):
                c = OUTLINE
            else:
                db = bh - 1 - y
                dt = y
                fh = flame_h(x)
                rel = db - 2
                if db == 1:
                    c = F_RED
                elif db == 2:
                    c = F_ORANGE
                elif rel <= fh:
                    c = F_YEL if (rel <= fh // 2 and fh >= 3) else F_ORANGE
                elif rel == fh + 1 or flame_h(x - 1) >= rel or flame_h(x + 1) >= rel:
                    c = F_BORDO  # alev dilinin bordo konturu
                elif dt == 1:
                    c = RIM_LO if not pressed else INSET  # üst kenarda kor yansıması
                else:
                    c = INSET
            px[x, y] = c
    if pressed:
        out = Image.new("RGBA", (w, h), CLEAR)
        out.paste(img.crop((0, 0, w, bh)), (0, 1))
        return out
    shadow_under(img, mask, w, bh)
    return img


def content_ember(w, h):
    th = ember_geom(h - 1, "normal")
    return [6, 1, 6, th + 5]


# ================================================================== H: YOSUNLU TAŞ
def paint_stone(w, h, st):
    pressed, hover = st == "pressed", st == "hover"
    top = 1  # yosun tepesi için 1 satır
    bh = h - 1
    tl, tr, bl, br = [3, 1, 1], [2, 1], [2, 1], [4, 2, 1]

    def mask(x, y):
        if x < 0 or x >= w or y < top or y >= bh:
            return False
        yt, yb = y - top, bh - 1 - y
        if yt < len(tl) and x < tl[yt]:
            return False
        if yt < len(tr) and x > w - 1 - tr[yt]:
            return False
        if yb < len(bl) and x < bl[yb]:
            return False
        if yb < len(br) and x > w - 1 - br[yb]:
            return False
        return True

    lt = S_LT if hover else mix(S_LT, S_MID, 0.4)
    hi = S_HI
    crack = set()
    # çatlak: sağ uçtan sabit uzaklıkta üst kenardan inen kırık çizgi + dal
    cx0 = w - 13
    pts = [(cx0, top + 1), (cx0, top + 2), (cx0 - 1, top + 3), (cx0 - 1, top + 4), (cx0 - 2, top + 5), (cx0 - 2, top + 6),
           (cx0 - 3, top + 7), (cx0, top + 4), (cx0 + 1, top + 5), (cx0 + 2, top + 5)]
    for p in pts:
        crack.add(p)
    # sol altta küçük çukurlar
    pits = [(9, bh - 5), (10, bh - 5), (15, bh - 4)]

    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y in range(h):
        for x in range(w):
            if not mask(x, y):
                continue
            if outline_of(mask, x, y):
                px[x, y] = S_OUT
                continue
            dt, db = y - top, bh - 1 - y
            if db <= 2:
                c = S_DK if db == 1 else S_SH  # taşın alt kalınlığı
            elif dt == 1 and not pressed:
                c = hi
            elif dt == 1 and pressed:
                c = S_MID
            elif (x, y) in crack:
                c = S_SH
            elif (x, y - 1) in crack or (x + 1, y) in crack:
                c = hi if not pressed else lt
            elif (x, y) in pits:
                c = S_MID
            elif (x, y - 1) in pits:
                c = hi
            elif not mask(x - 1, y - 1) or x == 1:
                c = hi  # sol kenar ışığı
            elif not mask(x + 1, y) or x == w - 2:
                c = S_MID
            else:
                c = lt
            px[x, y] = c
    # yosun: sol üst köşeye yığın + sola akan damla, sağ altta küçük tutam
    moss = {}
    rows = [(4, 10), (2, 15), (1, 17), (1, 12), (1, 6), (1, 4), (1, 3), (1, 3), (2, 3)]  # (x0, x1) satır satır
    lump = [(x, y) for y, (a0, a1) in enumerate(rows) for x in range(a0, a1)]
    lump += [(18, 1), (19, 1), (20, 2)]
    for (x, y) in lump:
        moss[(x, y + top - 1)] = M_MID
    tuft = [(w - x, bh - 2) for x in range(6, 14)] + [(w - x, bh - 3) for x in range(8, 12)] + [(w - 10, bh - 4)]
    for p in tuft:
        moss[p] = M_MID
    for (x, y), c in list(moss.items()):
        if (x, y - 1) not in moss:
            moss[(x, y)] = M_HI
        elif (x, y + 1) not in moss:
            moss[(x, y)] = M_SH
    for (x, y), c in moss.items():
        if 0 <= x < w and 0 <= y < h:
            px[x, y] = c
    for (x, y) in moss:
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if (nx, ny) not in moss and 0 <= nx < w and 0 <= ny < h:
                cur = px[nx, ny]
                if cur[3] == 0 or cur == S_OUT:
                    px[nx, ny] = M_OUT

    def full_mask(x, y):
        return 0 <= x < w and 0 <= y < h and px[x, y][3] == 255
    if pressed:
        out = Image.new("RGBA", (w, h), CLEAR)
        out.paste(img.crop((0, 0, w, bh)), (0, 1))
        return out
    shadow_under(img, full_mask, w, bh)
    return img


def content_stone(w, h):
    return [6, 2, 6, 4]


PAINT = {"e": paint_log, "f": paint_sign, "g": paint_ember, "h": paint_stone}
CONTENT = {"e": content_log, "f": content_sign, "g": content_ember, "h": content_stone}
## yazı rengi [normal, hover]
TEXT = {"e": ["f6d27e", "f6d9a9"], "f": ["24160a", "24160a"], "g": ["f6d27e", "ffdb75"], "h": ["24160a", "24160a"]}
STATES = ["normal", "hover", "pressed"]
DEFAULT_SIZES = [[408, 72], [624, 80], [380, 72], [170, 56]]


def main():
    os.makedirs(OUT, exist_ok=True)
    sp = os.path.join(OUT, "sizes.json")
    sizes = json.load(open(sp, encoding="utf-8")) if os.path.exists(sp) else DEFAULT_SIZES
    meta = {"text": TEXT, "content": {}}
    for v, paint in PAINT.items():
        for W, H in sizes:
            w, h = W // 3, H // 3
            for st in STATES:
                paint(w, h, st).resize((w * 3, h * 3), Image.NEAREST).save(os.path.join(OUT, "%s_%s_%dx%d.png" % (v, st, W, H)))
            meta["content"]["%s|%dx%d" % (v, W, H)] = CONTENT[v](w, h)
    with open(os.path.join(OUT, "meta.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1)
    # hızlı bakış: 136x24 ve 56x18, üç durum, x3
    g = 9
    rows = []
    for v, paint in PAINT.items():
        rows.append([paint(136, 24, st) for st in STATES] + [paint(56, 18, "normal")])
    cw = sum(im.width for im in rows[0]) * 3 + g * 5
    sheet = Image.new("RGBA", (cw, len(rows) * (24 * 3 + g) + g), (39, 26, 17, 255))
    for r, ims in enumerate(rows):
        x = g
        for im in ims:
            big = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
            sheet.alpha_composite(big, (x, g + r * (24 * 3 + g)))
            x += big.width + g
    sheet.save(os.path.join(HERE, "out", "tema_bakis.png"))
    print("tamam", len(sizes), "boy")


if __name__ == "__main__":
    main()
