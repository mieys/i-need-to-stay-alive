# Parıltı onay-red sayfası verisi: envanterdeki uygun + karışık efektler, kullanıldığı yer (preload sabiti -> kullanan fonksiyonlar),
# grup ve varsayılan karar -> out/liste.json
import os, re, json, glob
ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))
env = [l.split('|') for l in open(os.path.join(ROOT, 'tools/fx_parilti/out/envanter.txt'), encoding='utf-8').read().splitlines() if '|' in l]
src = {}
for p in glob.glob(os.path.join(ROOT, 'scripts', '**', '*.gd'), recursive=True):
    try:
        src[os.path.relpath(p, ROOT).replace(os.sep, '/')] = open(p, encoding='utf-8').read().splitlines()
    except Exception:
        pass
NO = re.findall(r'"(fx_[a-z0-9_]+\.tscn)"', open(os.path.join(ROOT, 'scripts/fx_glow_auto.gd'), encoding='utf-8').read().split('const STRENGTH_SMALL')[0])
GROUPS = [('Şovalye', ['sovalye_', 'kalkan_', 'paladin_']), ('Büyücü', ['buyucu_', 'arcane_', 'mage_', 'meteor_']), ('Matthew', ['matthew_', 'lightning_', 'storm_']),
          ('Hadime', ['hadime_']), ('Korsan', ['korsan_']), ('Melek', ['melek_']), ('Oakley', ['oakley_']), ('Şaman', ['shaman_', 'totem_']),
          ('Assasin', ['assasin_']), ('Talha', ['talha_']), ('Talon', ['talon_']), ('Öykü', ['oyku_']), ('Necro', ['necro_']),
          ('Evrimler', ['evo_']), ('Ruhani / eşya', ['item_', 'recovery_', 'revive_', 'spirit_']),
          ('Silahlar', ['hit_', 'namlu_', 'tufek_', 'tabanca_', 'pompali_', 'revolver_', 'makineli_', 'crossbow_', 'mizrak_', 'topuz_', 'tirpan_',
                        'uzunkilic_', 'pence_', 'dagger_', 'sword_', 'fisek_', 'fire_impact', 'ice_impact', 'poison_hit', 'yinyang_', 'rainbow_', 'zehir_']),
          ('Durum efektleri', ['_status', 'fear_', 'petrify', 'shield_active', 'void_slow'])]
def group(n):
    for g, keys in GROUPS:
        for k in keys:
            if k in n:
                return g
    return 'Genel'
out = []
for row in env:
    cls, f = row[0], row[1]
    if cls not in ('tam_uygun', 'karisik'):
        continue
    uses = []
    for path, lines in src.items():
        for i, l in enumerate(lines):
            if f in l:
                m = re.match(r'\s*(?:const|var)\s+(\w+)', l)
                names = [m.group(1)] if m else []
                funcs = set()
                ## genel sabit adı (SCENE, _mat ...) birçok dosyada geçer: o zaman yalnız tanımlandığı dosya
                if names and sum(1 for l2 in src.values() if any(re.search(r'\b%s\b' % names[0], x) for x in l2)) > 3:
                    names = []
                if names:
                    for p2, l2 in src.items():
                        for j, x in enumerate(l2):
                            if re.search(r'\b%s\b' % names[0], x) and not x.lstrip().startswith(('const', '##', '#')):
                                k = j
                                while k >= 0 and not l2[k].startswith(('func ', 'static func ')):
                                    k -= 1
                                if k >= 0:
                                    funcs.add('%s %s' % (os.path.basename(p2), re.match(r'(?:static )?func (\w+)', l2[k]).group(1)))
                else:
                    k = i
                    while k >= 0 and not lines[k].startswith(('func ', 'static func ')):
                        k -= 1
                    if k >= 0:
                        funcs.add('%s %s' % (os.path.basename(path), re.match(r'(?:static )?func (\w+)', lines[k]).group(1)))
                uses.extend(sorted(funcs))
    uses = [u for u in dict.fromkeys(uses) if 'night_glow_catalog' not in u and 'fx_warmup' not in u and 'fx_glow_auto' not in u][:4]
    name = f[3:-5]
    out.append({'id': name, 'dosya': f, 'grup': group(name), 'karisik': cls == 'karisik', 'kullanim': uses,
                'varsayilan': 'red' if f in NO else 'onay', 'kucuk': any(name.startswith(p[3:]) for p in ['fx_hit_', 'fx_namlu_', 'fx_tabanca_', 'fx_tufek_', 'fx_pompali_', 'fx_revolver_', 'fx_makineli_', 'fx_crossbow_', 'fx_sword_hit', 'fx_mizrak_hit', 'fx_poison_hit'])})
json.dump(out, open(os.path.join(ROOT, 'tools/fx_parilti/out/liste.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
from collections import Counter
print(len(out), Counter(o['grup'] for o in out), sum(1 for o in out if not o['kullanim']))
