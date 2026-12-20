# Evrim oku çerçeve prototipleri - 2026-12-10
# Kullanıcı: "mevcut ikon iyi, sadece dikkat çeksin; panele bağlı renkli çerçeve içinde olsun; üretken içerik yok".
# Yeni sanat ÇİZİLMEZ: mevcut ok (hud_evo_up.png) + mevcut kit parçaları (pet yuvası çerçevesi, seviye tablası,
# skill çerçevesi) + level-up panelindeki kulak stili (StyleBox: INSET dolgu + 3 px kenar, üst köşeler 8).
# Renkli çerçeve = oyunun kendi ahşap -> ruh çerçevesi eşlemesi (hud_skill_frame -> hud_skill_frame_spirit);
# temel = aynı eşleme, ton maviye. Mavi ok = mevcut mor okun ton döndürmesi (parlaklık aynı); mor ok = mevcut ok.
# Kullanım: python -I evo_cerceve.py <proje_kökü> <hud_ekran_görüntüsü.png>  (görüntü oyunla 1:1 olmalı)
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(sys.argv[1])
SHOT = Path(sys.argv[2])
OUT = Path(__file__).resolve().parent
KIT = ROOT / "assets/ui/kit"

OUTLINE = (32, 21, 13)
INSET = (0x27, 0x1A, 0x11, 255)  # HudTheme.INSET (kulak dolgusu)
EDGE = {"mavi": (0xA6, 0xC6, 0xF4, 255), "mor": (0xD8, 0xAE, 0xF4, 255)}  # HudTheme.LEVEL_TIER_EDGE[1] / [2]
BLUE_REF = (112, 172, 250)
ARROW_REF = (160, 94, 173)
SPIRIT_SRC = (106, 74, 48)  # hud_skill_frame ahşabı
SPIRIT_DST = (102, 84, 138)  # hud_skill_frame_spirit'teki karşılığı


def yiq(r, g, b):
    return (0.299 * r + 0.587 * g + 0.114 * b, 0.596 * r - 0.274 * g - 0.322 * b, 0.211 * r - 0.523 * g + 0.312 * b)


def rgb(Y, I, Q, a):
    f = lambda v: max(0, min(255, round(v)))
    return (f(Y + 0.956 * I + 0.621 * Q), f(Y - 0.272 * I - 0.647 * Q), f(Y - 1.106 * I + 1.703 * Q), a)


def hue_of(c) -> float:
    _, i, q = yiq(*c[:3])
    return math.atan2(q, i)


def remap(im: Image.Image, hue: float, gain: float = 1.0, keep_outline: bool = False) -> Image.Image:
    out = im.copy()
    p = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = p[x, y]
            if a == 0 or (keep_outline and (r, g, b) == OUTLINE):
                continue
            Y, I, Q = yiq(r, g, b)
            ch = math.hypot(I, Q) * gain
            p[x, y] = rgb(Y, ch * math.cos(hue), ch * math.sin(hue), a)
    return out


def spirit_swap(im: Image.Image, color: str) -> Image.Image:
    _, i0, q0 = yiq(*SPIRIT_SRC)
    _, i1, q1 = yiq(*SPIRIT_DST)
    gain = math.hypot(i1, q1) / math.hypot(i0, q0)
    hue = math.atan2(q1, i1) if color == "mor" else hue_of(BLUE_REF)
    return remap(im, hue, gain, keep_outline=True)


def arrow(color: str) -> Image.Image:
    a = Image.open(KIT / "hud_evo_up.png").convert("RGBA")
    # Ayak (rün çizgileri) çerçeve içinde kalabalık eder: ok = sanat satırı 1-11 (y < 36);
    # gövde (y >= 21) yalnız x 18-29 sütunları, dışında kalan tek ayak pikseli silinir.
    a = a.crop((0, 0, a.width, 36))
    for y in range(21, 36):
        for x in list(range(0, 18)) + list(range(30, a.width)):
            a.putpixel((x, y), (0, 0, 0, 0))
    a = a.crop(a.getbbox())
    if color == "mor":
        return a
    d = hue_of(BLUE_REF) - hue_of(ARROW_REF)
    out = a.copy()
    p = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, al = p[x, y]
            if al:
                Y, I, Q = yiq(r, g, b)
                p[x, y] = rgb(Y, I * math.cos(d) - Q * math.sin(d), I * math.sin(d) + Q * math.cos(d), al)
    return out


def ear(color: str, w: int, h: int) -> Image.Image:
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, w - 1, h + 10), radius=8, fill=EDGE[color])
    d.rounded_rectangle((3, 3, w - 4, h + 10), radius=5, fill=INSET)
    return im


def on(base: Image.Image, top: Image.Image, cx: float, bottom: float) -> None:
    base.alpha_composite(top, (round(cx - top.width / 2), round(bottom - top.height)))


def centered(frame: Image.Image, inner: Image.Image, dy: int = 0) -> Image.Image:
    f = frame.copy()
    f.alpha_composite(inner, ((f.width - inner.width) // 2, (f.height - inner.height) // 2 + dy))
    return f


def hud_base():
    s = Image.open(SHOT).convert("RGBA")
    pix = s.load()
    # Eski okları sil: ok pikselleri (kırmızı > yeşil; zemin camgöbeği) maskelenir, komşu ortalamasıyla dolar.
    todo = set()
    for x0, x1 in ((104, 166), (186, 256)):
        for y in range(28, 99):
            for x in range(x0, x1):
                r, g, b, _ = pix[x, y]
                if r > g + 12 or r + g + b > 600:
                    todo |= {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
    while todo:
        done = []
        for (x, y) in todo:
            nb = [pix[x + dx, y + dy] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) not in todo]
            if nb:
                done.append(((x, y), tuple(sum(c[i] for c in nb) // len(nb) for i in range(4))))
        for p, col in done:
            pix[p] = col
            todo.discard(p)
    # Tepsinin üst kenarı: satırın çoğu ahşap kahvesi olduğu ilk satır.
    rim = next(y for y in range(60, s.height) if sum(1 for x in range(s.width) if pix[x, y][0] > pix[x, y][2] + 25) > s.width * 0.8)
    return s, rim


def main() -> None:
    font = ImageFont.truetype(str(ROOT / "assets/fonts/m5x7.ttf"), 32)
    base, rim = hud_base()
    cx = [134, 224]  # ölçülen skill çerçevesi dış konturları: x 96-172 ve 186-262, y 121-197
    frame_pos = [(96, 121), (186, 121)]
    big_frame = Image.open(KIT / "hud_skill_frame.png").convert("RGBA")
    small_frame = Image.open(KIT / "hud_skill_frame_small.png").convert("RGBA")
    tray = Image.open(KIT / "hud_level_tray.png").convert("RGBA")
    colors = ["mavi", "mor"]

    def opt_a(img, j, c):
        on(img, centered(ear(c, 60, 50), arrow(c), 2), cx[j], rim + 3)

    def opt_b(img, j, c):
        f = spirit_swap(small_frame, c)
        well = Image.new("RGBA", f.size, (0, 0, 0, 0))
        ImageDraw.Draw(well).rectangle((6, 6, f.width - 7, f.height - 7), fill=INSET)
        well.alpha_composite(f)
        on(img, centered(well, arrow(c)), cx[j], rim + 6)

    def opt_c(img, j, c):
        t = spirit_swap(tray, c)
        a = arrow(c)
        holder = Image.new("RGBA", (max(t.width, a.width), t.height + a.height // 2), (0, 0, 0, 0))
        holder.alpha_composite(t, ((holder.width - t.width) // 2, holder.height - t.height))
        holder.alpha_composite(a, ((holder.width - a.width) // 2, 0))
        on(img, holder, cx[j], rim + 6)

    def opt_d(img, j, c):
        img.alpha_composite(spirit_swap(big_frame, c), frame_pos[j])
        on(img, arrow(c), cx[j], rim - 10)

    designs = [
        ("A", "Panel kulağı", opt_a),
        ("B", "Pet yuvası çerçevesi", opt_b),
        ("C", "Seviye tablası kaidesi", opt_c),
        ("D", "Skill çerçevesi renklenir", opt_d),
    ]
    crop = (0, 20, 400, 266)
    cw, ch = crop[2] - crop[0], crop[3] - crop[1]
    row_h = ch + 44
    sheet = Image.new("RGBA", (2 * cw + 30, 2 * row_h + 6), (24, 18, 14, 255))
    dr = ImageDraw.Draw(sheet)
    for i, (key, title, fn) in enumerate(designs):
        x0 = 10 + (i % 2) * (cw + 10)
        y0 = (i // 2) * row_h + 6
        dr.text((x0, y0 - 4), f"{key}  {title}", font=font, fill=(240, 192, 112))
        img = base.copy()
        for j, c in enumerate(colors):
            fn(img, j, c)
        sheet.alpha_composite(img.crop(crop), (x0, y0 + 34))
    sheet.save(OUT / "evo_cerceve_sayfa.png")
    print("ok", sheet.size, "rim", rim)


if __name__ == "__main__":
    main()
