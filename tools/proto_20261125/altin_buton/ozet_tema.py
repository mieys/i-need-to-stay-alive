# ALTIN BUTON 2. tur (tema) özeti: her varyant için oda listesi + karakter seçimi kırpması (gerçek oyun yakalaması, 1:1) -> out/ozet_ekran.png,
# durum tablosu -> out/ozet_durumlar.png. Önce run_tema.ps1.
import json
import os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
FONT = ImageFont.truetype(os.path.join(HERE, "..", "..", "..", "assets", "fonts", "m5x7.ttf"), 32)
VARS = [("simdi", "ŞİMDİ"), ("e", "E Kütük"), ("f", "F Tahta Tabela"), ("g", "G Kor"), ("h", "H Yosunlu Taş")]
BG = (20, 14, 9, 255)
TXT = (243, 230, 204, 255)


def crop_around(img, r, pad_l, pad_t, pad_r, pad_b):
    x, y, w, h = [int(v) for v in r]
    return img.crop((max(0, x - pad_l), max(0, y - pad_t), min(img.width, x + w + pad_r), min(img.height, y + h + pad_b)))


def main():
    rects = json.load(open(os.path.join(OUT, "t_rects.json"), encoding="utf-8"))
    rows = []
    for v, name in VARS:
        rb = Image.open(os.path.join(OUT, "t_%s_room_browser.png" % v)).convert("RGBA")
        cs = Image.open(os.path.join(OUT, "t_%s_character_select.png" % v)).convert("RGBA")
        a = crop_around(rb, rects["room_browser"], 24, 150, 24, 24)
        b = crop_around(cs, rects["character_select"], 24, 110, 24, 24)
        rows.append((name, a, b))
    lab_w, gap = 300, 16
    rh = max(max(a.height, b.height) for _, a, b in rows)
    W = lab_w + rows[0][1].width + gap + rows[0][2].width + gap
    H = len(rows) * (rh + gap) + gap
    sheet = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    for i, (name, a, b) in enumerate(rows):
        y = gap + i * (rh + gap)
        d.text((gap, y + rh // 2 - 16), name, font=FONT, fill=TXT)
        sheet.paste(a, (lab_w, y))
        sheet.paste(b, (lab_w + a.width + gap, y))
    sheet.convert("RGB").save(os.path.join(OUT, "ozet_tema_ekran.png"))
    board = Image.open(os.path.join(OUT, "t_durumlar.png")).convert("RGB")
    x, y, w, h = [int(v) for v in rects["board"]]
    board.crop((x, y, x + w, y + h)).save(os.path.join(OUT, "ozet_tema_durumlar.png"))
    print("ozet", sheet.size)


if __name__ == "__main__":
    main()
