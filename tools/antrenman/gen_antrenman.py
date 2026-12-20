# ANTRENMAN ALANI (karakter seçimi önizlemesi, 2026-12-16) üreteci.
# Kullanıcı: "adanın daha minik hali gibi boş bir antreman alanı yaratsak", "azıcık daha büyük olsun ilerde lazım olabilir",
# "ufak süsler eklemeyi ihmal etme bomboş hissettirmesin", "oyundaki ada nasıl görünüyorsa orası da öyle gözüksün (shaderlar falan da çalışmalı)".
#
# Ev ve deniz YOK: her yer adanın çayırı. Ortada toprak meydan (karakter solda, kukla sağda durur), görünen pencerenin üst bandında ağaç
# sırası (arka plan), köşelerde çalı / kaya, kalan çayıra adanın kendi süs serpiştirmesi (filiz / çiçek kümesi / taş).
# Karolar, kenar kuralı (çimen -> toprak), ağaç / çalı / kaya şablonları ve süs damgaları ADANIN üretecinden (tools/dort_kose/gen_dort_kose.py)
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
## Alan: önizleme penceresi (seçim ekranının üst satırı ~607x280 arayüz px = oyun kamerası zoom 2'de ~19x9 hücre) + her yanda geniş pay
## ("azıcık daha büyük olsun ilerde lazım olabilir").
W, H = 40, 24
## Görünen pencere (kompozisyon için; oyunda kamera ortadan bakar, scripts/character_showcase.gd CENTER_CELL ile aynı).
VIEW = (10, 8, 20, 9)   ## x0, y0, w, h
CENTER = (20, 12.5)
## Toprak meydan: elips birleşimi (merkez x, y, rx, ry). Karakter ~ (16, 12.8), kukla ~ (24, 12.8).
ARENA = [(20.0, 13.0, 4.6, 1.7), (16.6, 12.7, 2.3, 1.6), (23.4, 13.3, 2.4, 1.5), (20.6, 12.1, 1.8, 1.1)]
EXTRA_PATCHES = 2       ## meydanın dışında küçük toprak öbekleri (adadaki gibi)
## Bilinçli yerleştirme (hücre: ağaç gövde tabanı / çalı-kaya taban): yanlarda tam görünen ağaç, üst kenara taşan arka ağaçlar (tepeleri
## kesik görünür), alt köşelerde ön plan çalı / kaya, pencere dışında dolgu ağaçları (kamera kayarsa boş görünmesin).
TREE_SPOTS = [(11, 11), (29, 11), (15, 9), (25, 9), (7, 13), (33, 13), (19, 6), (4, 9), (36, 9), (9, 20), (31, 20), (20, 21), (2, 16), (38, 17)]
SHRUB_SPOTS = [(20, 10), (13, 16), (27, 16), (17, 17), (31, 15), (9, 15), (23, 18), (13, 10), (27, 10)]
ROCK_SPOTS = [(11, 17), (29, 17), (22, 9), (31, 13), (9, 12)]
SUS_KAT = 1.6           ## süs serpiştirme yoğunluğu adanınkinin bu katı (küçük alan bomboş görünmesin)
## Hareket şeridi: karakter + kukla + efektlerin kapladığı alan, ağaç / çalı / kaya konmaz (süs serpiştirmesi yine yalnız düz çimene).
ACTION = (13, 11, 15, 5)  ## x0, y0, w, h


def setup_module():
    D.W, D.H = W, H
    D.PX0, D.PY0, D.PW, D.PH = 0, 0, W, H
    D.SPAWN = (W + 50, H + 50)       ## adanın doğuş dışlamaları (süs / toprak) burada boşa düşsün
    D.HOUSE_BOX = None
    D.FORCE_DIRT = None
    D.rng = random.Random(SEED)
    D.SEED = SEED
    D.DIRT_PATCHES = EXTRA_PATCHES
    D.SUS_YOGUNLUK = tuple(v * SUS_KAT for v in D.SUS_YOGUNLUK)


def new_map():
    m = D.Map()
    m.land = np.ones((H, W), bool)
    m.coast = np.zeros((H, W), bool)
    m.P = np.zeros((H, W), bool)
    m.R = np.zeros((H, W), bool)
    m.g['Zemin Çimen'][:, :] = D.GRASS  ## adada build_island yapar: karanın tamamı düz çimen, toprak sonra oyulur
    return m


def arena_mask():
    yy, xx = np.mgrid[0:H, 0:W]
    blob = np.zeros((H, W), bool)
    for cx, cy, rx, ry in ARENA:
        blob |= ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    return blob


def place_objects(m):
    trees, shrubs, rocks = D.load_stamps()
    r = random.Random(SEED + 5)
    ax0, ay0, aw, ah = ACTION
    act = np.zeros((H, W), bool)
    act[ay0:ay0 + ah, ax0:ax0 + aw] = True
    free = ~getattr(m, 'dirt_zone', np.zeros((H, W), bool)) & ~act
    n = {'agac': 0, 'cali': 0, 'kaya': 0}

    def put(pool, cx, by, layer, key):
        for _ in range(12):  ## sığan bir şablon bul
            st = r.choice(pool)
            cells = D.stamp_cells(st, cx, by)
            if any(not (0 <= x < W and 0 <= y < H) or m.occ[y, x] or not free[y, x] for x, y, _ in cells):
                continue
            for x, y, gid in cells:
                m.g[layer][y, x] = gid
                m.occ[y, x] = True
            n[key] += 1
            return True
        n.setdefault('sigmadi', []).append((key, cx, by))
        return False

    for cx, by in TREE_SPOTS:
        put(trees, cx, by, 'Ağaç 0', 'agac')
    for cx, by in SHRUB_SPOTS:
        put(shrubs, cx, by, 'Animasyonsuz çalılar', 'cali')
    for cx, by in ROCK_SPOTS:
        put(rocks, cx, by, 'Animasyonsuz çalılar', 'kaya')
    return n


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
    D.FORCE_DIRT = arena_mask()
    toprak = D.carve_dirt(m)
    nesne = place_objects(m)
    D.build_ground(m)
    sus = D.place_sus(m)
    ## yalnız dolu katmanlar + zemin (oyundaki görsel kurulum Yer/* yollarını arar)
    keep = [(grp, name) for grp, name in D.LAYERS if grp == 'Yer' or m.g[name].any()]
    D.LAYERS[:] = keep
    D.TILESETS[:] = used_tilesets(m)
    print('antrenman %dx%d, toprak %s, nesne %s, süs %s, katman %s, karo seti %s' % (
        W, H, toprak, nesne, sus, [n for _, n in keep], [s for _, s in D.TILESETS]))
    full = D.render(m)
    d = ImageDraw.Draw(full)
    vx, vy, vw, vh = VIEW
    d.rectangle([vx * 16, vy * 16, (vx + vw) * 16 - 1, (vy + vh) * 16 - 1], outline=(255, 60, 60, 255), width=2)
    full.save(os.path.join(OUT_DIR, 'onizleme.png'))
    full.crop((vx * 16, vy * 16, (vx + vw) * 16, (vy + vh) * 16)).resize((vw * 32, vh * 32), Image.NEAREST).save(
        os.path.join(OUT_DIR, 'pencere_x2.png'))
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
