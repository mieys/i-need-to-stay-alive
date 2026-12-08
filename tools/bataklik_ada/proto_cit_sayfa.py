# BATAKLIK ÇİTİ PROTOTİP SAYFASI (kullanıcı 2026-12-04): tools/bataklik_ada/proto_cit.gd'nin oyun görüntülerinden (out/tur/cit_stil1..4.png)
# kuzey dere geçidi kesiti 2x2 sayfa -> out/proto/cit_bataklik.png. Oyuna yazmaz.
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'out', 'tur')
OUT = os.path.join(HERE, 'out', 'proto')
KUTU = (490, 316, 1210, 724)  ## 1920x1080 görüntüde dere geçidi + iki yandaki çit
YAKIN = (1000, 425, 1088, 462)  ## sağdaki çitten birkaç kazık (alt şeritte x4)
ADLAR = {1: 'A: ıslak koyu ahşap', 2: 'B: yosun tonu (yalnız ton)', 3: 'C: çürümüş gri ahşap', 4: 'D: ıslak koyu + kazık dibinde yosun'}
## --yosun (kullanıcı D'yi seçti, "kazık dibinde yosun texture'ı daha iyi olmalı"): D varyantları -> cit_bataklik_yosun.png, yakın şerit x6
YOSUN = '--yosun' in sys.argv
if YOSUN:
    ADLAR = {4: 'D (şimdiki): düz geçiş', 5: 'D1: tutam yosun', 6: 'D2: tutam + yanlara taşan', 7: 'D3: küçük tutam + raydan sarkan'}
## --leke (kullanıcı: "çitlerin rasgele yerlerinde rasgele yosunlaşmalar ... dipleri normal de görünebilir") -> cit_bataklik_leke.png
LEKE = '--leke' in sys.argv
if LEKE:
    YOSUN = True
    ADLAR = {8: 'E1: seyrek lekeler', 9: 'E2: bölgesel (temiz / az / çok)', 10: 'E3: bölgesel + raydan sarkan'}


def leke_sayfasi():
    """her varyant bir satır: oyun ölçeği kesit | sağ çit x3 (uzun şerit) + sol merdiven çit x2"""
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)
    rows = []
    for k, ad in ADLAR.items():
        im = Image.open(os.path.join(SRC, 'cit_stil%d.png' % k)).convert('RGB')
        pan = im.crop(KUTU)
        sag = im.crop((920, 420, 1210, 465))
        sag = sag.resize((sag.width * 3, sag.height * 3), Image.NEAREST)
        sol = im.crop((490, 475, 815, 607))
        sol = sol.resize((sol.width * 2, sol.height * 2), Image.NEAREST)
        row = Image.new('RGB', (pan.width + 8 + sag.width, pan.height), (255, 255, 255))
        row.paste(pan, (0, 0))
        row.paste(sag, (pan.width + 8, 0))
        row.paste(sol, (pan.width + 8, sag.height + 8))
        d = ImageDraw.Draw(row)
        w = int(d.textlength(ad, font=font))
        d.rectangle((0, 0, w + 16, 32), fill=(0, 0, 0))
        d.text((8, 4), ad, font=font, fill=(255, 255, 255))
        rows.append(row)
    sheet = Image.new('RGB', (rows[0].width, sum(r.height for r in rows) + 8 * (len(rows) - 1)), (255, 255, 255))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height + 8
    path = os.path.join(OUT, 'cit_bataklik_leke.png')
    sheet.save(path)
    print('yazıldı', path)


def main():
    if LEKE:
        return leke_sayfasi()
    os.makedirs(OUT, exist_ok=True)
    font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 22)
    shots = []
    for k, ad in ADLAR.items():
        c = Image.open(os.path.join(SRC, 'cit_stil%d.png' % k)).convert('RGB').crop(KUTU)
        d = ImageDraw.Draw(c)
        w = int(d.textlength(ad, font=font))
        d.rectangle((0, 0, w + 16, 32), fill=(0, 0, 0))
        d.text((8, 4), ad, font=font, fill=(255, 255, 255))
        shots.append(c)
    w, h = shots[0].size
    ## alt şerit: her stilden birkaç kazık x4 (yakın)
    yakin = []
    for k, ad in ADLAR.items():
        c = Image.open(os.path.join(SRC, 'cit_stil%d.png' % k)).convert('RGB').crop((YAKIN[0], YAKIN[1], YAKIN[0] + 70, YAKIN[3]) if YOSUN else YAKIN)
        z = 5 if YOSUN else 4
        c = c.resize((c.width * z, c.height * z), Image.NEAREST)
        d = ImageDraw.Draw(c)
        d.rectangle((0, 0, 44, 30), fill=(0, 0, 0))
        d.text((8, 3), ad.split(':')[0][:2].strip() if YOSUN else 'ABCD'[k - 1], font=font, fill=(255, 255, 255))
        yakin.append(c)
    yw, yh = yakin[0].size
    sheet = Image.new('RGB', (w * 2 + 8, h * 2 + 16 + yh), (255, 255, 255))
    for i, s in enumerate(shots):
        sheet.paste(s, ((i % 2) * (w + 8), (i // 2) * (h + 8)))
    for i, s in enumerate(yakin):
        sheet.paste(s, (i * (yw + 8), h * 2 + 16))
    path = os.path.join(OUT, 'cit_bataklik_leke.png' if LEKE else ('cit_bataklik_yosun.png' if YOSUN else 'cit_bataklik.png'))
    sheet.save(path)
    print('yazıldı', path)


if __name__ == '__main__':
    main()
