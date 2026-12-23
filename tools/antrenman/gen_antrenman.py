# ANTRENMAN ALANI (karakter seçimi önizlemesi, 2026-12-16) üreteci.
# Kullanıcı: "adanın daha minik hali gibi boş bir antreman alanı yaratsak", "azıcık daha büyük olsun ilerde lazım olabilir",
# "ufak süsler eklemeyi ihmal etme bomboş hissettirmesin", "oyundaki ada nasıl görünüyorsa orası da öyle gözüksün (shaderlar falan da çalışmalı)".
#
# Kullanıcı 2026-12-23: "odak silahlarda ve karakterlerde olmalı arkaplanda değil" -> SADE: düz çimen + tek temiz toprak meydan + meydanın
# arkasında tek sıra SOLUK çit. Ağaç / çalı / kaya / çiçek / raf / flama YOK (eşyalı A-B-C taslakları reddedildi,
# tools/proto_20261223/antrenman). Çit karoları exterior.png'den kesilip toprağa doğru soldurulur -> harita/Antrenman çit.png + .tsx.
# Karolar ve kenar kuralı (çimen -> toprak) ADANIN üretecinden (tools/dort_kose/gen_dort_kose.py)
# IMPORT edilir; o dosyaya ve adanın çıktısına dokunulmaz. Bake adanın bake betiğiyle: ana haritanın aynı yoldaki katman materyalleri
# (çimen / toprak / sallanan ot / ağaç shader'ları) taşınır, oyunda scripts/map_visuals.gd adanın profiliyle aynı görsel kurulumu yapar.
#
# Kullanım (proje kökünden):
#   python -I tools/antrenman/gen_antrenman.py           -> tools/antrenman/out/onizleme.png (shader'sız karo çizimi), TMX'e yazmaz
#   python -I tools/antrenman/gen_antrenman.py --write   -> harita/antrenman.tmx (md5 kapısı; --force ezer)
#   Sonra: Godot --headless --path . --import ; Godot --headless --path . -s tools/dort_kose/bake_dort_kose.gd -- antrenman
import hashlib
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dort_kose'))
import gen_dort_kose as D  # noqa: E402

OUT_DIR = os.path.join(HERE, 'out')
TMX_PATH = os.path.join(ROOT, 'harita', 'antrenman.tmx')
MD5_PATH = os.path.join(HERE, 'son_yazim.md5')

SEED = 20261216
## Alan: karakter seçimi penceresi ~18.5x8.6 hücre, Ruh Mağazası ~21.5x13 hücre (kamera zoom 2) + her yanda geniş pay.
W, H = 40, 24
## Görünen pencere, dünya px (scripts/character_showcase.gd CENTER = 320,200): karakter seçimi / Ruh Mağazası.
VIEWS = [(172, 131, 469, 269), (147, 94, 493, 306)]
MEYDAN = (11, 10, 28, 15)      ## toprak hücreleri x0, y0, x1, y1 (dahil), köşeler kırık
CIT_SATIR = 9                  ## meydanın hemen arkası
CIT_GID = 46000
CIT_TSX = 'Antrenman çit.tsx'
CIT_PNG = 'Antrenman çit.png'
CIT_KARO = [(15, 1), (12, 2), (14, 1)]  ## exterior.png: sol uç, orta, sağ uç
CIT_SOLUK = 0.45
CIT_RENK = (108, 88, 62)


def setup_module():
    D.W, D.H = W, H
    D.PX0, D.PY0, D.PW, D.PH = 0, 0, W, H
    D.SPAWN = (W + 50, H + 50)       ## adanın doğuş dışlamaları (süs / toprak) burada boşa düşsün
    D.HOUSE_BOX = None
    D.FORCE_DIRT = None
    D.rng = random.Random(SEED)
    D.SEED = SEED
    D.DIRT_PATCHES = 0


def new_map():
    m = D.Map()
    m.land = np.ones((H, W), bool)
    m.coast = np.zeros((H, W), bool)
    m.P = np.zeros((H, W), bool)
    m.R = np.zeros((H, W), bool)
    m.g['Zemin Çimen'][:, :] = D.GRASS  ## adada build_island yapar: karanın tamamı düz çimen, toprak sonra oyulur
    return m


def meydan_mask():
    x0, y0, x1, y1 = MEYDAN
    d = np.zeros((H, W), bool)
    d[y0:y1 + 1, x0:x1 + 1] = True
    for x, y in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        d[y, x] = False
    return d


def write_cit_tileset():
    src = Image.open(os.path.join(ROOT, 'harita', 'Ev', 'Tiled_files', 'exterior.png')).convert('RGBA')
    im = Image.new('RGBA', (len(CIT_KARO) * 16, 16), (0, 0, 0, 0))
    for i, (c, r) in enumerate(CIT_KARO):
        im.paste(src.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16)), (i * 16, 0))
    a = np.array(im).astype(float)
    a[..., :3] = a[..., :3] * (1 - CIT_SOLUK) + np.array(CIT_RENK) * CIT_SOLUK
    a = a.astype(np.uint8)
    a[a[..., 3] == 0] = 0
    Image.fromarray(a, 'RGBA').save(os.path.join(ROOT, 'harita', CIT_PNG))
    with open(os.path.join(ROOT, 'harita', CIT_TSX), 'w', encoding='utf-8', newline='\n') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n<tileset version="1.10" tiledversion="1.12.2" name="Antrenman çit" tilewidth="16" '
                'tileheight="16" tilecount="%d" columns="%d">\n <image source="%s" width="%d" height="16"/>\n</tileset>\n' % (
                    len(CIT_KARO), len(CIT_KARO), CIT_PNG, im.width))


def place_cit(m):
    x0, _, x1, _ = MEYDAN
    lay = m.g['Animasyonsuz çalılar']
    lay[CIT_SATIR, x0:x1 + 1] = CIT_GID + 1
    lay[CIT_SATIR, x0] = CIT_GID
    lay[CIT_SATIR, x1] = CIT_GID + 2


def used_tilesets(m):
    gids = set()
    for _, name in D.LAYERS:
        g = m.g[name] & 0x0FFFFFFF
        gids |= set(int(v) for v in np.unique(g) if v)
    sets = sorted(D.TILESETS)
    used = []
    for i, (fg, src) in enumerate(sets):
        end = sets[i + 1][0] if i + 1 < len(sets) else 1 << 30
        if any(fg <= v < end for v in gids):
            used.append((fg, src))
    return used


def main():
    write = '--write' in sys.argv
    os.makedirs(OUT_DIR, exist_ok=True)
    setup_module()
    m = new_map()
    D.FORCE_DIRT = meydan_mask()
    toprak = D.carve_dirt(m)
    m.occ[:, :] = True             ## build_ground çiçek / filiz serpmesin
    D.build_ground(m)
    write_cit_tileset()
    D.TILESETS.append((CIT_GID, CIT_TSX))
    place_cit(m)
    ## yalnız dolu katmanlar + zemin (oyundaki görsel kurulum Yer/* yollarını arar)
    keep = [(grp, name) for grp, name in D.LAYERS if grp == 'Yer' or m.g[name].any()]
    D.LAYERS[:] = keep
    D.TILESETS[:] = used_tilesets(m)
    print('antrenman %dx%d, toprak %s, katman %s, karo seti %s' % (
        W, H, toprak, [n for _, n in keep], [s for _, s in D.TILESETS]))
    full = D.render(m)
    d = ImageDraw.Draw(full)
    for v in VIEWS:
        d.rectangle(v, outline=(255, 60, 60, 255), width=1)
    full.save(os.path.join(OUT_DIR, 'onizleme.png'))
    if write:
        if os.path.exists(TMX_PATH) and os.path.exists(MD5_PATH) and '--force' not in sys.argv:
            now = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
            if now != open(MD5_PATH).read().strip():
                print('DURDU: harita/antrenman.tmx son yazımdan sonra değişmiş (Tiled?) - yazılmadı. Bilerek ezmek için --write --force.')
                sys.exit(2)
        D.W, D.H = W, H
        D.write_tmx(m, TMX_PATH)
        md5 = hashlib.md5(open(TMX_PATH, 'rb').read()).hexdigest()
        open(MD5_PATH, 'w').write(md5)
        print('yazıldı:', TMX_PATH, md5)


if __name__ == '__main__':
    main()
