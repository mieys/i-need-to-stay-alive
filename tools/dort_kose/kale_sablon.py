# YARATIK KALESİ şablonu (2026-12-15, kullanıcı: "düşmanların üssü kale benzeri bir üs olsun onun için gereken assetimiz vardı"):
# Hapishane Assetleri paketinin kendi dış cephe haritasından (Exterior.tmx) kale kulesi + kapılı giriş salonu + iki yan sur kırpılır
# (zemin / çim / muhafız / demir çit katmanları alınmaz), kesilen sur uçlarına aynı kitin kule parçası konur. Çıktı:
#   harita/Kale/*.png + *.tsx (paketin karo sayfaları, kopya)  +  tools/dort_kose/kale_sablon.json (katman -> [dx, dy, tsx, karo])
# gen_dort_kose.py kaleyi bu JSON'dan çizer (paket depo dışında; üreteç ona bağlı değil).
# Kullanım (proje kökünden): python -I tools/dort_kose/kale_sablon.py [--onizleme <png>]
import json
import os
import shutil
import sys
import xml.etree.ElementTree as ET

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PAKET = os.path.join(os.path.dirname(ROOT), 'Harita içerikleri', 'Hapishane Assetleri', 'Tiled_files')
HEDEF = os.path.join(ROOT, 'harita', 'Kale')
JSON_PATH = os.path.join(HERE, 'kale_sablon.json')
T = 16

KIRP = (5, 0, 19, 11)  ## paket haritasında (sol üst -7, -5 köken) x0, y0, x1, y1 dahil
KATMANLAR = [('platform2', 'Kale zemin'), ('Walls3', 'Kale sur'), ('Prison', 'Kale'), ('platform1', 'Kale'), ('Prison_tower', 'Kale kule'),
             ('windows', 'Kale pencere')]
SAYFALAR = {'Walls_street.png': 'Kale sur.tsx', 'Objects_outside.png': 'Kale nesne.tsx', 'Door_main.png': 'Kale kapı.tsx'}
SUR_SATIR = (3, 7)          ## kırpılmış şablonda sur satırları (arka mazgal .. taban)
KULE_SUTUN = (0, 1, 2)       ## Walls_street dar kule: sütun 0 sağ 4 px, 1 tam, 2 sol 4-5 px (24 px), satır 0..4


def oku():
    root = ET.parse(os.path.join(PAKET, 'Exterior.tmx')).getroot()
    sets = sorted((int(t.get('firstgid')), t.find('image').get('source'), int(t.get('columns'))) for t in root.findall('tileset'))
    x0, y0 = -7 + KIRP[0], -5 + KIRP[1]
    out = {}
    for lay in root.iter('layer'):
        hedef = dict(KATMANLAR).get(lay.get('name'))
        if hedef is None:
            continue
        for ch in lay.find('data').findall('chunk'):
            cx, cy, cw = int(ch.get('x')), int(ch.get('y')), int(ch.get('width'))
            vals = [int(v) for v in ch.text.replace('\n', '').split(',') if v.strip()]
            for i, v in enumerate(vals):
                if not v:
                    continue
                assert v <= 0x0FFFFFFF, 'çevrilmiş karo beklenmiyordu'
                dx, dy = cx + i % cw - x0, cy + i // cw - y0
                if not (0 <= dx <= KIRP[2] - KIRP[0] and 0 <= dy <= KIRP[3] - KIRP[1]):
                    continue
                fg, src, _ = [s for s in sets if v >= s[0]][-1]
                out.setdefault(hedef, {})[(dx, dy)] = (SAYFALAR[src], v - fg)
    return out


def kule_uclari(k):
    """kesilen sur uçlarına dar kule: kulenin tam sütunu surun son sütununun yerine geçer, yarım sütunları komşu hücrelerin üstüne biner"""
    gen = KIRP[2] - KIRP[0]
    uc = k.setdefault('Kale kule', {})
    for orta in (0, gen):
        for c in KULE_SUTUN:
            dx = orta + c - 1
            for r in range(5):
                dy = SUR_SATIR[0] + r
                if c == 1:
                    for name in ('Kale sur', 'Kale zemin'):
                        k.get(name, {}).pop((dx, dy), None)
                uc[(dx, dy)] = ('Kale sur.tsx', r * 21 + c)
    return k


def tsx_yaz():
    os.makedirs(HEDEF, exist_ok=True)
    for png, tsx in SAYFALAR.items():
        shutil.copyfile(os.path.join(PAKET, png), os.path.join(HEDEF, png))
        im = Image.open(os.path.join(HEDEF, png))
        cols, rows = im.width // T, im.height // T
        with open(os.path.join(HEDEF, tsx), 'w', encoding='utf-8', newline='\n') as f:
            f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                    '<tileset version="1.10" tiledversion="1.12.2" name="%s" tilewidth="16" tileheight="16" tilecount="%d" columns="%d">\n'
                    ' <image source="%s" width="%d" height="%d"/>\n</tileset>\n' % (tsx[:-4], cols * rows, cols, png, im.width, im.height))


def onizleme(k, path):
    sheets = {tsx: (Image.open(os.path.join(HEDEF, png)).convert('RGBA'), Image.open(os.path.join(HEDEF, png)).width // T)
              for png, tsx in SAYFALAR.items()}
    xs = [x for c in k.values() for x, _ in c]
    ys = [y for c in k.values() for _, y in c]
    ox, oy = min(xs), min(ys)
    can = Image.new('RGBA', ((max(xs) - ox + 1) * T, (max(ys) - oy + 3) * T), (88, 140, 60, 255))
    for _, name in KATMANLAR + [('', 'Kale kule')]:
        for (x, y), (tsx, i) in sorted(k.get(name, {}).items()):
            im, cols = sheets[tsx]
            can.alpha_composite(im.crop(((i % cols) * T, (i // cols) * T, (i % cols) * T + T, (i // cols) * T + T)), ((x - ox) * T, (y - oy) * T))
    can.resize((can.width * 2, can.height * 2), Image.NEAREST).save(path)


def main():
    tsx_yaz()
    k = kule_uclari(oku())
    sira = []
    for _, name in KATMANLAR:
        if name not in sira:
            sira.append(name)
    data = {'katmanlar': sira, 'hucreler': {name: sorted([x, y, t, i] for (x, y), (t, i) in k.get(name, {}).items()) for name in sira}}
    with open(JSON_PATH, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=0)
    print('kale şablonu:', {n: len(v) for n, v in data['hucreler'].items()})
    if '--onizleme' in sys.argv:
        onizleme(k, sys.argv[sys.argv.index('--onizleme') + 1])


if __name__ == '__main__':
    main()
