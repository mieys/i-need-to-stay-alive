# Kamp planı için eldeki paketlerden aday görseller (yalnız önizleme).
import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(HERE, '..', '..', '..')); D = os.path.dirname(R)
H = os.path.join(D, 'Harita içerikleri'); f = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 20)
pz = os.path.join(H, 'Pazar Meydani Assetleri/Tiled_files/Objects.png'); ka = os.path.join(H, 'kamp alanı/Tiled_files/Tents_n_objects.png')
bs = os.path.join(H, 'blacksmith/PNG/House_exterior.png'); gu = os.path.join(H, 'Hapishane Assetleri/Tiled_files/Guards_bowmans.png')
ch = os.path.join(R, 'assets/characters/sovalye/sheets/chop.png'); ct = os.path.join(R, 'harita/Ev/Tiled_files/exterior.png')
ic = os.path.join(D, 'Ekstralar icon/craftpix-679811-materials-for-crafting-pixel-art-icons/PNG/Background/Icon44.png')
ic2 = ic.replace('Icon44', 'Icon37')
LIST = [('Asker üretici', pz, (12, 0, 142, 142), 2), ('İşçi çadırı A', ka, (8, 558, 92, 650), 3), ('İşçi çadırı B', ka, (126, 8, 212, 106), 3), ('İşçi çadırı C', ka, (2, 134, 64, 222), 3),
        ('Kaynak deposu', pz, (376, 250, 462, 332), 3), ('Odun yığını', bs, (298, 280, 336, 320), 5), ('Satış arabası', pz, (0, 518, 78, 576), 3), ('Kaynak ikonu A / B', None, None, 5),
        ('Oyuncunun odun kesmesi', ch, (0, 96, 192, 144), 2), ('Asker (yalnız duruyor)', gu, (0, 0, 64, 32), 4), ('Çit (kapı bundan)', ct, (190, 28, 220, 82), 4)]
o = Image.new('RGB', (4 * 320, 3 * 350), (30, 30, 30)); d = ImageDraw.Draw(o)
for i, (ad, p, b, k) in enumerate(LIST):
    x, y = i % 4 * 320, i // 4 * 350
    d.rectangle((x + 4, y + 4, x + 315, y + 345), fill=(124, 172, 86)); d.rectangle((x + 4, y + 4, x + 315, y + 34), fill=(30, 30, 30)); d.text((x + 12, y + 5), ad, font=f, fill='white')
    ims = [Image.open(p).convert('RGBA').crop(b)] if p else [Image.open(q).convert('RGBA') for q in (ic, ic2)]
    if ad.startswith('Oyuncunun'):
        im = ims[0]; n = Image.new('RGBA', (96, 96)); [n.paste(im.crop((j * 48, 0, j * 48 + 48, 48)), (j % 2 * 48, j // 2 * 48)) for j in range(4)]; ims = [n]; k = 3
    if not p: k = 4
    w = sum(q.width * k for q in ims); cx = x + 160 - w // 2
    for q in ims:
        q = q.resize((q.width * k, q.height * k), 0); o.paste(q, (cx, y + 190 - q.height // 2), q); cx += q.width
o.save(os.path.join(HERE, 'out', '6_kamp_adaylari.png'))
