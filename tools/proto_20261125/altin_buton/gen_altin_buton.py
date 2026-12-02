# ALTIN BUTON prototipleri (2026-11-25). menu_dark_kit "primary" (düz altın kutu) yerine 4 yön, 9 dilimli doku:
#   a "Kalın Blok"       : siyah kontur + 3 sanat px altın yan yüz (kalınlık); basınca yüz 2 px iner.
#   b "Çerçeveli Levha"  : ahşap çerçeve (RIM tonları, köşe çivisi) + içe gömülü altın levha.
#   c "Pah Kesik"        : 5 px 45° pah kesik köşe (uzun sekizgen), kendi renginde kontur, iki ton (alt bant koyu), pahda ışık.
#   d "Kurdele"          : kırlangıç kuyruğu çentikli uçlar, arkaya katlanmış koyu kuyruk + katlama çizgisi.
# Yalnız hud_theme.gd'deki altın / ahşap rolleri (yeni hex yok). 1 sanat px = 3 ekran px.
# Çıktı: out/tex/<v>_<durum>.png (x3) + out/tex/marj.json (Godot yakalaması okur).
# Doğrulama: 9 dilim yeniden ölçeklemesi, doğrudan büyük boyda çizimle piksel piksel aynı olmalı (yoksa oyunda bozulur).
import json
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "tex")


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


## hud_theme.gd rolleri
OUTLINE = hx("20150d")
DEEP = hx("140e09")
ACC = hx("f0c070")      # ACCENT
PRICE = hx("f6d27e")    # PRICE
FHI = hx("f6d9a9")      # PICK_FRAME_HI
FLO = hx("b07a32")      # PICK_FRAME_LO
SPOT = hx("c0803a")     # SPOT
ADK = hx("6a4416")      # ACCENT_DK
RIM = hx("6a4a30")
RIM_HI = hx("86623f")
RIM_LO = hx("4b3320")
TEXT = hx("f3e6cc")
CLEAR = (0, 0, 0, 0)

PROF = {
    "a": [2, 1],
    "b": [1],
    "c": [5, 4, 3, 2, 1],
}

W0, H0 = 24, 17  # doku boyu (sanat px); en küçük buton 56 ekran px = 18,7 sanat px


def corner_inside(prof, w, h):
    def inside(x, y):
        if x < 0 or y < 0 or x >= w or y >= h:
            return False
        d = min(y, h - 1 - y)
        ins = prof[d] if d < len(prof) else 0
        return ins <= x <= w - 1 - ins
    return inside


def body(inside, w, h, color_at, edge):
    """Şekil maskesi + 4-komşu kontur; iç pikselin rengi color_at(x, y, dt, db, dl, dr)."""
    img = Image.new("RGBA", (w, h), CLEAR)
    px = img.load()
    for y in range(h):
        for x in range(w):
            if not inside(x, y):
                continue
            if not (inside(x - 1, y) and inside(x + 1, y) and inside(x, y - 1) and inside(x, y + 1)):
                px[x, y] = edge
            else:
                px[x, y] = color_at(x, y, y, h - 1 - y, x, w - 1 - x)
    return img


def drop_shadow(img, inside, w, h_body, rows):
    """Gövdenin altına düz bantlı gölge (alfa basamaklı, dither yok)."""
    px = img.load()
    for i, a in enumerate(rows, start=1):
        for y in range(h_body):
            for x in range(w):
                if inside(x, y):
                    ty = y + i
                    if ty < img.height and px[x, ty][3] == 0:
                        px[x, ty] = DEEP[:3] + (a,)


# ---------------------------------------------------------------- A: Kalın Blok
def paint_a(w, h, st):
    pressed = st == "pressed"
    face = PRICE if st == "hover" else ACC
    hi = TEXT if st == "hover" else FHI
    side = 1 if pressed else 3
    bh = h - 2 if pressed else h

    def col(x, y, dt, db, dl, dr):
        if db <= side:
            return SPOT
        if dt == 1:
            if pressed:
                return SPOT  # içe basılmış: üstte gölge
            return hi if (dl >= 3 and dr >= 3) else face
        return face

    b = body(corner_inside(PROF["a"], w, bh), w, bh, col, OUTLINE)
    img = Image.new("RGBA", (w, h), CLEAR)
    img.paste(b, (0, h - bh))
    return img


# ------------------------------------------------------------ B: Çerçeveli Levha
def paint_b(w, h, st):
    pressed = st == "pressed"
    face = PRICE if st == "hover" else ACC

    def col(x, y, dt, db, dl, dr):
        r = min(dt, db, dl, dr)
        if r == 1:
            top_left = (dt == 1 or dl == 1)
            bot_right = (db == 1 or dr == 1)
            if top_left and bot_right:
                return RIM
            return RIM_HI if top_left else RIM_LO
        if r == 2:
            if (dt == 2 or db == 2) and (dl == 2 or dr == 2):
                return PRICE  # köşe çivisi
            return RIM
        if r == 3:
            return ADK  # yuva kenarı
        # gömülü levha: üst + sol kenarına çerçeve gölgesi düşer
        if dt == 4 or (pressed and dt == 5) or dl == 4:
            return SPOT
        return face

    return body(corner_inside(PROF["b"], w, h), w, h, col, OUTLINE)


# ---------------------------------------------------------------- C: Pah Kesik
def paint_c(w, h, st):
    pressed = st == "pressed"
    upper = PRICE if st == "hover" else ACC
    bh = h - 1
    inside = corner_inside(PROF["c"], w, bh)

    def col(x, y, dt, db, dl, dr):
        if pressed:
            if dt <= 2:
                return SPOT
            return upper
        if db <= 3:
            return SPOT
        if dt + dl <= 6:
            return FHI  # sol üst pahın içinde 1 px ışık
        return upper

    b = body(inside, w, bh, col, ADK)
    img = Image.new("RGBA", (w, h), CLEAR)
    if pressed:
        img.paste(b, (0, 1))  # gölgenin üstüne oturur
    else:
        img.paste(b, (0, 0))
        drop_shadow(img, inside, w, bh, [150])
    return img


# ---------------------------------------------------------------- D: Kurdele
D_NOTCH = 4   # çentik derinliği (sanat px)
D_RAMP = 8    # çentik bu kadar satırda tam derinliğe ulaşır (dikeyde ortası esner)
D_FOLD = 6    # katlama çizgisinin kenardan uzaklığı


def d_inside(w, h):
    def notch(y):
        m = min(y, h - 1 - y, D_RAMP)
        return int(D_NOTCH * m / D_RAMP + 0.5)

    def inside(x, y):
        if y < 0 or y >= h:
            return False
        n = notch(y)
        return n <= x <= w - 1 - n
    return inside


def paint_d(w, h, st):
    pressed = st == "pressed"
    face = PRICE if st == "hover" else ACC
    hi = TEXT if st == "hover" else FHI
    bh = h - 1
    inside = d_inside(w, bh)

    def col(x, y, dt, db, dl, dr):
        if dl == D_FOLD or dr == D_FOLD:
            return ADK  # katlama çizgisi
        if dl < D_FOLD or dr < D_FOLD:
            return FLO if db <= 1 else SPOT  # arkaya katlanmış kuyruk
        if pressed:
            return SPOT if dt <= 2 else face
        if db == 1:
            return SPOT
        if dt == 1:
            return hi
        return face

    b = body(inside, w, bh, col, OUTLINE)
    img = Image.new("RGBA", (w, h), CLEAR)
    if pressed:
        img.paste(b, (0, 1))
    else:
        img.paste(b, (0, 0))
        drop_shadow(img, inside, w, bh, [130])
    return img


PAINT = {"a": paint_a, "b": paint_b, "c": paint_c, "d": paint_d}

## 9 dilim payları (sanat px: sol, üst, sağ, alt) ve içerik payı (sanat px; yazı yüzün ortasına otursun, basınca iner)
MARJ = {
    "a": {"tex": [3, 5, 3, 5], "content": {"normal": [8, 2, 8, 4], "pressed": [8, 4, 8, 2]}},
    "b": {"tex": [6, 6, 6, 6], "content": {"normal": [9, 4, 9, 4], "pressed": [9, 5, 9, 3]}},
    "c": {"tex": [6, 7, 6, 7], "content": {"normal": [9, 2, 9, 4], "pressed": [9, 3, 9, 3]}},
    "d": {"tex": [8, 8, 8, 8], "content": {"normal": [10, 2, 10, 3], "pressed": [10, 3, 10, 2]}},
}
STATES = ["normal", "hover", "pressed"]


def nine_slice(tex, m, w, h):
    """Godot StyleBoxTexture (STRETCH) eşleniği: köşeler 1:1, kenar/orta tek satır/sütun tekrarı."""
    l, t, r, b = m
    tw, th = tex.size
    out = Image.new("RGBA", (w, h))
    sp = tex.load()
    op = out.load()

    def src(c, n_out, lo, hi, n_tex):
        if c < lo:
            return c
        if c >= n_out - hi:
            return n_tex - (n_out - c)
        return lo  # orta: tek tip olmalı, ilk orta satır/sütun yeter
    for y in range(h):
        sy = src(y, h, t, b, th)
        for x in range(w):
            op[x, y] = sp[src(x, w, l, r, tw), sy]
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    bad = 0
    for v, paint in PAINT.items():
        for st in STATES:
            tex = paint(W0, H0, st)
            m = MARJ[v]["tex"]
            # orta bölgenin tek tip olduğunu doğrula: farklı boylarda doğrudan çizim == 9 dilim
            for (w2, h2) in [(60, 24), (100, 19), (41, 27), (W0, H0)]:
                direct = paint(w2, h2, st)
                sliced = nine_slice(tex, m, w2, h2)
                if direct.tobytes() != sliced.tobytes():
                    print("UYUMSUZ", v, st, w2, h2)
                    bad += 1
            tex.resize((W0 * 3, H0 * 3), Image.NEAREST).save(os.path.join(OUT, "%s_%s.png" % (v, st)))
            tex.resize((W0 * 12, H0 * 12), Image.NEAREST).save(os.path.join(OUT, "zoom_%s_%s.png" % (v, st)))
    with open(os.path.join(OUT, "marj.json"), "w", encoding="utf-8") as f:
        json.dump(MARJ, f, indent=1)
    print("tamam, uyumsuz:", bad)


if __name__ == "__main__":
    main()
