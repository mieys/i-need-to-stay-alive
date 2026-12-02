# Dört Köşe adası çimen prototipleri karşılaştırma sayfaları: out/ozet_<nokta>.png (ŞU AN + A-D, oyun görüntüsü) ve
# out/ozet_yakin_<nokta>.png (piksel ayrıntısı). Kullanım: python -I tools/proto_20261129/ada_cimen/ozet.py [olcek]
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
VAR1 = [('su_an', 'ŞU AN'), ('A', 'A - Yumuşak Çayır'), ('B', 'B - Ot Tutamları'), ('C', 'C - Çiçekli Tarla'), ('D', 'D - Güneş Benekleri')]
# ikinci tur (madde 820): taban = oyundaki düz + ince sap; her varyant tek bir şey ekler
VAR = [('su_an', 'ŞU AN (düz + sap)'), ('tutam', '1 - Ot tutamları'), ('cicek', '2 - Minik çiçekler'), ('esinti', '3 - Esinti'),
       ('kenar', '4 - Kenar yoğunluğu')]
# süs serpiştirme (madde 820, kullanıcı: "çim assetlerini çalıları v.s de kullan"): haritanın kendi karoları, tools/proto_20261129/ada_sus
VAR3 = [('su_an', 'ŞU AN (düz + sap)'), ('sus_hafif', 'S1 - Süs hafif (filiz + çiçek)'), ('sus_dolu', 'S2 - Süs dolu (+ çalı, taş)'),
        ('sus_dolu_tutam', 'S3 - Süs dolu + tutam shader')]
if '--ilk' in sys.argv:
    VAR = VAR1
if '--sus' in sys.argv:
    VAR = VAR3
POINTS = ['orta', 'plato_bati', 'plato_kuzey', 'guney']


def font(sz):
    for f in ['C:/Windows/Fonts/segoeuib.ttf', 'C:/Windows/Fonts/arialbd.ttf']:
        if os.path.exists(f):
            return ImageFont.truetype(f, sz)
    return ImageFont.load_default()


def sheet(names, out, scale, cols=3):
    names = [(n, t) for n, t in names if os.path.exists(os.path.join(OUT, n))]
    ims = [Image.open(os.path.join(OUT, n)).convert('RGB') for n, _ in names]
    w, h = int(ims[0].width * scale), int(ims[0].height * scale)
    rows = (len(ims) + cols - 1) // cols
    pad, lab = 8, 34
    can = Image.new('RGB', (cols * (w + pad) + pad, rows * (h + lab + pad) + pad), (24, 22, 20))
    d = ImageDraw.Draw(can)
    f = font(22)
    for i, (im, (_, title)) in enumerate(zip(ims, names)):
        x = pad + (i % cols) * (w + pad)
        y = pad + (i // cols) * (h + lab + pad)
        d.text((x + 4, y + 4), title, fill=(236, 214, 160), font=f)
        can.paste(im.resize((w, h), Image.NEAREST), (x, y + lab))
    can.save(out)
    print(out, can.size)


## Tek sayfa: satır = varyant, sütun = yol yakın / çimen yakın / kıyıya inen patika / koru zemini (oyun ölçeği)
COLS = [('orta_%s_yakin.png', 'Yakın'), ('orta_%s.png', 'Orta çayır'), ('plato_bati_%s.png', 'Batı platosu'),
        ('guney_%s.png', 'Güney')]


def genel(out, scale=0.4):
    w, h = int(960 * scale), int(540 * scale)
    pad, lab, side = 8, 30, 210
    can = Image.new('RGB', (side + len(COLS) * (w + pad) + pad, lab + len(VAR) * (h + pad) + pad), (24, 22, 20))
    d = ImageDraw.Draw(can)
    f, fs = font(22), font(18)
    for j, (_, t) in enumerate(COLS):
        d.text((side + pad + j * (w + pad) + 4, 4), t, fill=(200, 190, 160), font=fs)
    for i, (v, title) in enumerate(VAR):
        y = lab + pad + i * (h + pad)
        d.text((10, y + h // 2 - 12), title, fill=(236, 214, 160), font=f)
        for j, (pat, _) in enumerate(COLS):
            pth = os.path.join(OUT, pat % v)
            if os.path.exists(pth):
                can.paste(Image.open(pth).convert('RGB').resize((w, h), Image.NEAREST), (side + pad + j * (w + pad), y))
    can.save(out)
    print(out, can.size)


def esinti_gif():
    for p in POINTS:
        kare = [os.path.join(OUT, '%s_esinti_kare%02d.png' % (p, k)) for k in range(16)]
        kare = [k for k in kare if os.path.exists(k)]
        if kare:
            ims = [Image.open(k).convert('RGB').resize((640, 360), Image.NEAREST) for k in kare]
            out = os.path.join(OUT, 'esinti_%s.gif' % p)
            ims[0].save(out, save_all=True, append_images=ims[1:], duration=250, loop=0)
            print(out)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    scale = float(args[0]) if args else 0.7
    esinti_gif()
    ek = '_sus' if '--sus' in sys.argv else ''
    genel(os.path.join(OUT, 'ozet%s.png' % ek))
    for p in POINTS:
        sheet([('%s_%s.png' % (p, v), t) for v, t in VAR], os.path.join(OUT, 'ozet%s_%s.png' % (ek, p)), scale)
        sheet([('%s_%s_yakin.png' % (p, v), t) for v, t in VAR], os.path.join(OUT, 'ozet%s_yakin_%s.png' % (ek, p)), 0.6)


if __name__ == '__main__':
    main()
