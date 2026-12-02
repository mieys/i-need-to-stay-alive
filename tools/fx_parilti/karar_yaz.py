# Parıltı seçimlerini oyuna yazar: seçim sayfasının verisi (out/sayfa/index.html içindeki parça listesi + öneriler) + kullanıcının kararları
# (ArtifactData list secim -> out/secimler/secim/*.json) -> scripts/fx_glow_secim.gd (ONAY sözlüğü: parça anahtarı -> true).
# Kayıtlı karar yoksa sayfanın önerisi (varsayilan) geçerli - kullanıcı "bitti" dediğinde sayfada gördüğü durum buydu.
# Kullanım: python tools/fx_parilti/karar_yaz.py
import glob, json, os, urllib.parse
from datetime import date

HERE = os.path.dirname(os.path.abspath(__file__))
html = open(os.path.join(HERE, 'out', 'sayfa', 'index.html'), encoding='utf-8').read()
P = json.loads(html.split('const D = ')[1].split(';            //')[0])['parts']
db = {}
for f in glob.glob(os.path.join(HERE, 'out', 'secimler', 'secim', '*.json')):
    db[urllib.parse.unquote(os.path.basename(f)[:-5])] = json.load(open(f, encoding='utf-8'))['karar']
onay, red = [], []
for pid, p in sorted(P.items(), key=lambda kv: kv[1]['key']):
    if not p['uygun']:
        continue
    (onay if (db.get(pid) or p['varsayilan']) == 'onay' else red).append(p['key'])
lines = [
    'extends RefCounted',
    '',
    '## ÜRETİLİR - elle düzenleme: tools/fx_parilti/karar_yaz.py (madde 800). Kullanıcının efekt parıltısı seçimi',
    '## (https://claude.ai/artifact/4YZeQXsVJcQKTyzaPDfXuL, %s): bu parçalar parlar (scripts/fx_glow_auto.gd), gerisi olduğu gibi.' % date.today().isoformat(),
    '## Onay %d, red %d parça. Anahtar = efektin kök sahnesi / sahnesiz kökün betiği (+ ":" doku adı), bkz. fx_glow_auto.gd key_of.' % (len(onay), len(red)),
    '',
    'const ONAY := {',
] + ['\t"%s": true,' % k for k in onay] + ['}', '', '## Reddedilenler (bilgi; kullanılmaz - listede olmayan her parça zaten parlamaz).', 'const RED: Array[String] = ['] + \
    ['\t"%s",' % k for k in red] + [']', '']
open(os.path.join(HERE, '..', '..', 'scripts', 'fx_glow_secim.gd'), 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
print('onay %d red %d (kayitli karar %d)' % (len(onay), len(red), len(db)))
