# Parıltı seçim sayfası v2 (2026-11-20): canlı tarama (out/canli/tarama.json - gerçek oyunda kullanımlar + o anda çıkan parçalar) + sahne
# taraması (out/liste.json + out/sayfa/goruntu.json - tek başına önizleme) -> out/sayfa/index.html + out/sayfa/kul/<kullanım>.png kopyaları.
# Parça kimliği (veri deposu belge adı): sahne kökünde "fx_" atılır (v1 seçimleriyle aynı kimlik), diğerlerinde anahtar olduğu gibi (izinli karakterler).
# Kullanım: python sayfa_v2.py
import json, os, re, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
O = os.path.join(HERE, 'out')
T = json.load(open(os.path.join(O, 'canli', 'tarama.json'), encoding='utf-8'))
L = json.load(open(os.path.join(O, 'liste.json'), encoding='utf-8'))
G = json.load(open(os.path.join(O, 'sayfa', 'goruntu.json'), encoding='utf-8'))
src = open(os.path.join(HERE, '..', '..', 'scripts', 'fx_glow_auto.gd'), encoding='utf-8').read()
NO_GLOW = set(re.findall(r'"(fx_[a-z0-9_]+)\.tscn"', src.split('const STRENGTH_SMALL')[0]))
SMALL = re.findall(r'"(fx_[a-z_]+)"', src.split('const SMALL_PREFIXES')[1].split(']')[0])
STATIC = {o['dosya'][:-5]: o for o in L}  # fx_x -> statik kayıt


def pid_of(key):
    k = key[3:] if key.startswith('fx_') and ':' not in key else key
    return re.sub(r'[^A-Za-z0-9_\-.~:@+]', '_', k)[:200]


def pretty(key):
    if ':' in key:
        a, b = key.split(':', 1)
        tail = {'doku': 'doku', 'oyuncu_ek': 'karaktere ekli'}.get(a, a.replace('fx_', '').replace('_', ' '))
        return '%s (%s)' % (b.replace('_', ' '), tail)
    return key.replace('fx_', '', 1).replace('_', ' ')


parts = {}
uses = []
GROUP_ORDER = []
for u in T['kullanimlar']:
    if u['id'].startswith('_') or (u['grup'] == 'Ruhani eşyalar' and not u['parcalar']):
        continue  # olaya bağlı eşyalar kısa denemede efekt çıkarmadı: boş kart yerine parçaları 'Taramada çıkmayanlar'da
    g = u['grup']
    if g not in GROUP_ORDER:
        GROUP_ORDER.append(g)
    pids = []
    for key in u['parcalar']:
        pd = T['parcalar'].get(key)
        if pd is None:
            continue
        pid = pid_of(key)
        if pid not in parts:
            tur = set(pd['tur'])
            uygun = pd['uygun'] > 0
            neden = ''
            if not uygun:
                neden = "kendi shader'ı var, dokunulmuyor" if pd['malzemeli'] > 0 else 'parçacık / çizgi: parıltı alamaz'
            st = STATIC.get(key)
            notlar = []
            base = key.split(':')[0]
            if base.startswith('weapon_'):
                notlar.append('silahın kendi görseli')
            if st and st.get('karisik'):
                notlar.append('yalnız sprite kısmı parlar')
            if uygun and tur - {'sprite'}:
                notlar.append('parçacık/çizgi kısmı parlamaz')
            if uygun and pd['malzemeli'] > 0:
                notlar.append("bir kısmı kendi shader'lı (o kısma dokunulmaz)")
            varsayilan = 'red' if (base in NO_GLOW or base.startswith('weapon_')) else 'onay'
            img = 'img/%s.png' % pid if (st and G.get(st['id'], {}).get('gorsel')) else ''
            parts[pid] = {'key': key, 'ad': pretty(key), 'grup': (st['grup'] if st else g), 'uygun': uygun, 'neden': neden,
                          'varsayilan': varsayilan, 'kucuk': any(base.startswith(s) for s in SMALL), 'notlar': notlar, 'img': img, 'yer': []}
        parts[pid]['yer'].append(u['ad'])
        if pid not in pids:
            pids.append(pid)
    img = ''
    sp = os.path.join(O, 'canli', 'img', u['id'] + '.png')
    if os.path.exists(sp):
        os.makedirs(os.path.join(O, 'sayfa', 'kul'), exist_ok=True)
        shutil.copyfile(sp, os.path.join(O, 'sayfa', 'kul', u['id'] + '.png'))
        img = 'kul/%s.png' % u['id']
    uses.append({'id': u['id'], 'grup': g, 'ad': u['ad'], 'img': img, 'parts': pids})

# Sahne taramasında olup canlı taramada hiç çıkmayanlar: kendi bölümleri (tek başına görüntüleriyle)
unseen = []
for key, st in STATIC.items():
    pid = pid_of(key)
    if pid in parts:
        continue
    parts[pid] = {'key': key, 'ad': pretty(key), 'grup': st['grup'], 'uygun': True, 'neden': '',
                  'varsayilan': st['varsayilan'], 'kucuk': st['kucuk'],
                  'notlar': (['yalnız sprite kısmı parlar'] if st['karisik'] else []) + ['canlı taramada çıkmadı (olaya / koşula bağlı)'],
                  'img': ('img/%s.png' % pid) if G.get(st['id'], {}).get('gorsel') else '', 'yer': [k for k in st['kullanim']]}
    unseen.append(pid)
if unseen:
    GROUP_ORDER.append('Taramada çıkmayanlar')
    for pid in unseen:
        uses.append({'id': 'statik_' + pid, 'grup': 'Taramada çıkmayanlar', 'ad': parts[pid]['ad'], 'img': parts[pid]['img'], 'parts': [pid]})
for p in parts.values():
    p['yer'] = list(dict.fromkeys(p['yer']))[:6]
data = {'uses': uses, 'parts': parts, 'groups': GROUP_ORDER}
t = open(os.path.join(HERE, 'sayfa_sablon.html'), encoding='utf-8').read().replace('__DATA__', json.dumps(data, ensure_ascii=False))
open(os.path.join(O, 'sayfa', 'index.html'), 'w', encoding='utf-8').write(t)
files = sorted({u['img'] for u in uses if u['img']} | {p['img'] for p in parts.values() if p['img']})
json.dump([{'path': f} for f in files], open(os.path.join(O, 'sayfa', 'files.json'), 'w'), indent=0)
tog = sum(1 for p in parts.values() if p['uygun'])
print('kullanim %d, parca %d (secilebilir %d, canli %d, taramada cikmayan %d), dosya %d, html %d' % (
    len(uses), len(parts), tog, len(parts) - len(unseen), len(unseen), len(files), len(t)))
