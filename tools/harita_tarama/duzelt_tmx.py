# HARİTA TARAMASI DÜZELTMELERİ (2026-11-19, kullanıcı: "kesik shader, su kenarında tuhaflık, eksik / alakasız parçalar"). Harita.tmx'e
# yalnız şu hücre değişikliklerini yazar (geri kalan bayt bayt aynı kalır):
#  1) Zemin Çimen DELİKLERİ: altındaki çatlak toprak kare olarak görünüyordu -> düz çimen (Ground_grass 134).
#  2) Pişmiş sette OLUŞMAYAN kıyı karoları (Water_coasts 9-12. satırlar; YATI yaratamıyor, hiç çizilmiyordu): taş geçidin ortasında mavi dikdörtgen,
#     güney kıyısında uçurum çentikleri -> aynı görünüşteki üst satır eşleri (384/385 -> 144/145, 273 -> 33, 331 -> 91, 332 -> 92).
#  3) Üst katmanlara (Su, Su ayrıntılar 3) boyanmış DÜZ ÇİMEN karoları: su shader'ıyla / desensiz çizilip çayırda açık renkli kare ve şerit
#     oluyordu (map_color_grade.gd _hide_stray_grass oyunda gizlemeye çalışıyordu, her yerde tutmuyordu). Karo silinir; altındaki zemin düz
#     çimen değilse düz çimen yapılır (görünüş: desenli çimen). Su'da yalnız karaya bağlı olanlar (adacık / çapraz zincir su engelini açmasın).
# Kullanım: python duzelt_tmx.py <beklenen_md5>   (md5 tutmazsa yazmaz: kullanıcı Tiled'da değiştirmiş olabilir)
import sys, re, hashlib, shutil, os
sys.path.insert(0, os.path.dirname(__file__))
import tmx_oku

TMX = os.path.join(os.path.dirname(__file__), '..', '..', 'harita', 'Harita.tmx')
YEDEK = os.path.join(os.path.dirname(__file__), '..', '..', 'harita', 'yedek', 'Harita_2026-11-19_oncesi_harita-taramasi.tmx.bak')
GG, WC = 1, 1407  # firstgid: Ground_grass, Water_coasts
DUZ_CIM = GG + 134
HOLES = [(221, 59), (221, 61), (219, 62), (186, 88)]
COAST_FIX = {384: 144, 385: 145, 273: 33, 331: 91, 332: 92}

data = open(TMX, 'rb').read()
md5 = hashlib.md5(data).hexdigest()
if len(sys.argv) < 2 or sys.argv[1] != md5:
    print('MD5 TUTMUYOR, yazilmadi:', md5)
    sys.exit(1)

os.chdir(os.path.dirname(os.path.abspath(__file__)))
# duz_cim.py: TMX'i okur (r, ts, L) + is_flat (karo pikselleri >= %95 cim_taban)
exec(open('duz_cim.py', encoding='utf-8').read().split("if __name__")[0])
cim = L['Yer/Zemin Çimen']
su = L['Su/Su']
changes = {}  # katman adı -> {hücre: yeni gid}

def put(layer, c, gid):
    changes.setdefault(layer, {})[c] = gid

for c in HOLES:
    assert c not in cim, c
    put('Zemin Çimen', c, DUZ_CIM)
coast = L['Su/Su ayrıntılar 2']
for c, g in coast.items():
    src, lid = tmx_oku.tsname(ts, g)
    if src == 'Water_coasts.tsx' and lid in COAST_FIX:
        put('Su ayrıntılar 2', c, (g & ~0x1FFFFFFF) | (WC + COAST_FIX[lid]))

def stray(layer_key):
    return [c for c, g in L[layer_key].items() if is_flat(g) and c in cim]

su_stray = set(stray('Su/Su'))
water = set(su) - su_stray
land = lambda c: c not in su
ok, frontier = set(), [c for c in su_stray if any(land((c[0]+dx, c[1]+dy)) for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)))]
while frontier:
    c = frontier.pop()
    if c in ok: continue
    ok.add(c)
    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
        n = (c[0]+dx, c[1]+dy)
        if n in su_stray and n not in ok: frontier.append(n)
for key, name, cells in (('Su/Su', 'Su', ok), ('Su/Su ayrıntılar 3', 'Su ayrıntılar 3', set(stray('Su/Su ayrıntılar 3')))):
    for c in cells:
        put(name, c, 0)
        if not is_flat(cim[c]):
            put('Zemin Çimen', c, DUZ_CIM)
print('su: silinen %d / %d (karaya bagli olmayan %d kaldi)' % (len(ok), len(su_stray), len(su_stray - ok)))

text = data.decode('utf-8').replace('\r\n', '\n')  # Harita.tmx CRLF: içeride LF, yazarken geri CRLF
out, pos, total = [], 0, 0
layer_re = re.compile(r'<layer id="\d+" name="([^"]+)"[^>]*>(.*?)</layer>', re.S)
chunk_re = re.compile(r'(<chunk x="(-?\d+)" y="(-?\d+)" width="(\d+)" height="(\d+)">)(.*?)(</chunk>)', re.S)
for m in layer_re.finditer(text):
    name = m.group(1)
    if name not in changes: continue
    want = dict(changes[name])
    body = m.group(2)
    def fix_chunk(cm):
        x0, y0, w, h = int(cm.group(2)), int(cm.group(3)), int(cm.group(4)), int(cm.group(5))
        rows = cm.group(6).split('\n')
        grid = [[v for v in row.split(',') if v != ''] for row in rows if row.strip()]
        hit = False
        for (cx, cy), gid in list(want.items()):
            if x0 <= cx < x0 + w and y0 <= cy < y0 + h:
                grid[cy - y0][cx - x0] = str(gid)
                del want[(cx, cy)]
                hit = True
        if not hit: return cm.group(0)
        lines = [','.join(rw) + (',' if i < len(grid) - 1 else '') for i, rw in enumerate(grid)]
        return cm.group(1) + '\n' + '\n'.join(lines) + '\n' + cm.group(7)
    new_body = chunk_re.sub(fix_chunk, body)
    assert not want, (name, list(want)[:5])
    total += len(changes[name])
    out.append(text[pos:m.start(2)]); out.append(new_body); pos = m.end(2)
out.append(text[pos:])
new = ''.join(out)
if not os.path.exists(YEDEK):
    shutil.copyfile(TMX, YEDEK)
new = new.replace("\n", "\r\n")  # Harita.tmx CRLF (iceride LF islendi)
open(TMX, "wb").write(new.encode("utf-8"))
print('yazildi: %d hucre' % total, {k: len(v) for k, v in changes.items()})
print('yeni md5', hashlib.md5(new.encode('utf-8')).hexdigest())
