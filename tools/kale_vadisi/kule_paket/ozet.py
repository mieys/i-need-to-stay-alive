"""python ozet.py <paket.zip> <çekim klasörü> -> out/1_kuleler.png, out/2_oyunda.png"""
import io, os, sys, zipfile
from PIL import Image, ImageDraw, ImageFont
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
F = ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf', 24)
z = zipfile.ZipFile(sys.argv[1]); cek = sys.argv[2]
W = Image.new('RGB', (70 * 7 * 4, 3 * 500), (38, 92, 62)); d = ImageDraw.Draw(W)
for i in range(1, 8):
    for r, im in enumerate((Image.open(io.BytesIO(z.read(f'2 Idle/{i}.png'))).convert('RGBA'), Image.open(f'{O}/bizim_{i}.png'), Image.open(f'{O}/dusman_{i}.png'))):
        k = im.crop((0, 12, 70, 130)).resize((280, 472), 0); W.paste(k, (280 * (i - 1), 500 * r + 28), k)
    for r in range(3): d.text((280 * (i - 1) + 14, 500 * r + 40), str(i), font=F, fill='white')
for r, t in enumerate(('PAKETİN ASLI', 'UYARLANMIŞ - BİZİM', 'UYARLANMIŞ - DÜŞMAN')):
    d.rectangle((0, 500 * r, 1960, 500 * r + 32), fill=(24, 18, 14)); d.text((12, 500 * r - 1), t, font=F, fill='white')
W.save(O + '/1_kuleler.png')
P = [('b_0', 'ŞİMDİKİ (bizim)'), ('b_3', 'Sv1 = kule 3, yay'), ('b_5', 'Sv2 = kule 5, arbalet'), ('b_6b', 'Sv3 = kule 6, makineli'),
     ('b_6_bos', 'Sv3, silah konmamış'), ('d_0', 'ŞİMDİKİ (düşman)'), ('d_6', 'Düşman yol kulesi = 6'), ('k_7', 'Düşman kale kulesi = 7')]
W = Image.new('RGB', (4 * 450, 2 * 560)); d = ImageDraw.Draw(W)
for i, (a, t) in enumerate(P):
    im = Image.open(f'{cek}/{a}.png').convert('RGB'); w, h = im.size
    x, y = 450 * (i % 4), 560 * (i // 4)
    W.paste(im.crop((w // 2 - 70, h // 2 - 360, w // 2 + 375, h // 2 + 165)), (x, y + 32)); d.rectangle((x, y, x + 450, y + 32), fill=(24, 18, 14)); d.text((x + 10, y - 1), t, font=F, fill='white')
W.save(O + '/2_oyunda.png')
