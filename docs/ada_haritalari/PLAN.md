# ADA HARİTALARI PLANI (2026-12-03, kullanıcı kararı; çok oturumlu iş)

Kullanıcı: "3 tane daha ada benzeri ama birazcık daha büyük harita yapmak istiyorum. ada 1. harita olacak, 2. 3. 4. haritalar ayaz dağı
çöl ve bataklık temalarında olacak". Boyut: adaya göre en fazla ±%30. Cila dönemi bilerek aşıldı (kullanıcı istedi).
İlerleme: `docs/ada_haritalari/ILERLEME.md` (her oturum sonunda güncelle). Bir oturumda TEK aşama.

## Kararlar (kullanıcı onaylı)

| Sıra | Harita | Kimlik (öneri) | K5 bossu | K10 (final) bossu |
|---|---|---|---|---|
| 1 | Ada (mevcut "Dört Köşe") | `dort_kose` | Minotaur `minotaur1` | **Balkabağı Kafa** `balkabagi1` |
| 2 | Çöl adası | `col_ada` | Yeraltı Canavarı `underground1` | Medusa `medusa1` |
| 3 | Bataklık adası | `bataklik_ada` | Zehirli Gonca `gonca1` | Banshee `banshee1` |
| 4 | Ayaz Dağı adası | `kis_ada` | **Wendigo** `wendigo1` | **Üç Kardeş** `kardes_kilic1/ok1/buyu1` |

- Sıra gerekçesi: renk yeşil -> sarı -> koyu yeşil -> beyaz (art arda iki harita benzemez); kural kolaydan zora: kum fırtınası
  (arada bir %20 yavaş) -> sudan pusu + batma + zehir -> üşüme/donma (ateşe dönmek zorunda).
- Kullanıcı: "wendigo final boss olmak için yeterince karizmatik değil" -> Wendigo K5, final Üç Kardeş.
- Eski büyük Çöl / Bataklık / Ayaz Dağı haritalarına DOKUNMA (`col`, `bataklik`, `kis` profilleri + dosyaları aynen kalır). Yeni haritalar YENİ kimlik.
- Ortadaki ev + açılış + kuşatma (`ev_acilisi`) ve "yaratıklar denizden yürüyerek gelir" (`denizden_gelir`) dört haritada da ortak.

## AÇIK KARARLAR (ilgili aşamadan önce kullanıcıya sor, kısa sor)

1. **Uçan Şeytan** (`ucansetan1`, eski "FİNAL" bossu) 8 yuvaya sığmadı. Seçenekler: (a) yalnız sonsuz modun boss havuzunda kalsın,
   (b) Üç Kardeş yerine Ayaz Dağı finali (Üç Kardeş o zaman nereye?), (c) bir haritanın K5'iyle yer değiştirsin. Aşama 1'den önce sor.
2. **"1. 2. 3. 4. harita" ne demek**: (a) kilit sırası (bir haritanın K10 zaferi sonrakini açar, seçim ekranında sırayla),
   (b) tek koşuda art arda (zaferden sonra sonraki adaya geçiş). Öneri (a) - mevcut seçim ekranı + `secilebilir` yapısına oturur, (b) yeni sistem.
   Aşama 6'dan önce sor. O zamana kadar `FORCED_MAP` (map_profiles.gd) değişmez; yeni haritayı denemek için geçici olarak ona yazılır, geri alınır.

## Mevcut altyapı (keşif özeti - kodla doğrula)

- Ada üreteci `tools/dort_kose/gen_dort_kose.py` (1357 satır): şekil (`island_shape`, `plan_island`, adacıklar, `tidy`), ev (`load_house` /
  `place_house`, Harita.tmx hücreleri `HOUSE_SRC`), siper duvarları (`place_walls`), kıyı/plato boyama, süs, su derinlik maskesi
  (`assets/map/dort_kose_su_derinlik.png`, wade_fx), meta (`scripts/dort_kose_meta.gd`), minimap. Karo kimlikleri Harita.tmx'e özgü.
- Tema üreteçleri `tools/col/gen_col.py`, `tools/bataklik/gen_bataklik.py`, `tools/kis/gen_kis.py` (~1700 satır): aynı mimari ->
  `build_terrain(m)` (maske) -> `paint_terrain(m)` (otomatik karo) -> `place_landmarks / place_scatter / place_plants...` (nesne).
  Kendi tileset'leri (`tools/<tema>/atlas.json`, `<tema>_atlas.py`), boyut modül sabiti (`PLAY`, `W, H`), md5 kapısı (`son_yazim.md5`).
- Bake: `tools/<harita>/bake_<harita>.gd` (YATI TMX -> `scenes/<id>_baked.tscn`, ana haritanın katman materyallerini taşır; tema bake'leri
  kendi tema materyallerini). Su dokusu `tools/gen_su_dokusu.gd -- <id>`. Seçim ekranı görseli `tools/dunya_haritasi/uret.py` (`KITA_DISI`).
  Gizli masaüstü görüntü: `tools/<harita>/<harita>_tur.ps1`. Doğuş denetimi `tools/dort_kose/dogus_denetim.gd`.
- Profil `scripts/map_profiles.gd`: ada `dort_kose` ("denizden_gelir", "su_maskesi", "ev_acilisi", "su_yasami", "cimen_stil"...);
  tema bayrakları: çöl `kum_firtinasi` + `hava_donusum {2:1}` + `cukur_zemin "kum"` + ozellik `col_fx`; bataklık `su_yurunur` +
  `bataklik_tehlike` + `su_maskesi` + su_doku `bulanik` + ozellik `bataklik_fx`; kış `kar_yagisi` + `hava_donusum {3:2}` + `soguk` +
  `cukur_zemin "kar"` + ozellik `kis_fx`. Boss tablosu profilde `"bosslar": {5: [...], 10: [...]}`; yoksa `enemy_spawner.gd NEW_BOSS_TIERS`
  (ana harita + şu an ada). Zafer: LAST_TIER (10) grubunun hepsi ölünce (`_final_bosses`), tablo kaynağı fark etmez.
- **TUZAK 1 - tema FX'leri sabit meta okur**: `kis_fx.gd` `preload("res://scripts/kis_meta.gd")` (ışıklar + `HEAT_SOURCES` ->
  "isi_kaynagi" grubu; `kis_soguk.gd` bunu okur), `col_fx.gd` -> `col_meta.gd`, `bataklik_fx.gd` -> `bataklik_meta.gd`.
  Yeni haritada bu FX'ler eski BÜYÜK haritanın konumlarını kurar. Çözüm: profile `"meta": "res://scripts/<id>_meta.gd"` anahtarı,
  FX betikleri metayı geçerli profilden alır (yoksa eski sabit). Yeni meta aynı sabit adlarını (LIGHTS, HEAT_SOURCES...) üretmeli.
- **TUZAK 2 - ev karoları**: ev Harita.tmx tileset'lerinden kopyalanır; tema TMX'ine ilgili tileset'ler (ör. `exterior.tsx`) AYNI
  firstgid düzeniyle eklenmeli, bake ev katmanlarının (`Ev ayrıntı`, `Ev`, `ev kapı`, `Ev Çatı 1`) materyalini ana haritadan almalı.
- **TUZAK 3 - Banshee gece bossu** (`NIGHT_BOSS_IDS`): K10'da derin geceyi bekler; madde 934 "boss kademesi yalnız boss" (yaratıklar
  kaçar, boss hemen doğar) ile çakışıp boş bekleme yaratıyor mu Aşama 4'te kontrol et.
- **TUZAK 4 - `feature()` tanımsız bayrağı ana haritada AÇIK sayar** (yorumlarda yazıyor): tehlike bayraklarını `"ozellik"`e değil profilin
  kök anahtarına koy (`soguk`, `bataklik_tehlike`, `kum_firtinasi` gibi).

## Boyut ve silüetler (her harita kendi silüeti; "ortada göl" tekrarı yok)

Ada: yürünür kara ~68x39 = ~2650 hücre (`TARGET_LAND`). "Yürünür alan" = oyuncunun basabildiği alan (bataklıkta sığ su dahil).

| Harita | Yürünür alan | Silüet | Çevresi / denizden gelme |
|---|---|---|---|
| Çöl | ~1,1x (~2900) | YARIMADA (kullanıcı 2026-12-03: "çöl bir yarımada olsun ancak ada büyüklüğünde sınırları olsun diğer kısımları kapalı olsun"): anakaraya bağlı burun, oynanır alan ada boyutu, anakara tarafı geçilmez kaya yamacı (görünür ama kapalı, kum perdesi - madde 938); KOY YOK (kullanıcı: "körfez ... kitelemesi zor"); az sayıda rüzgâr oyması kaya sütunu (siper); VAHA YOK, engel az (kullanıcı "yarımadada çok engel var ... ortadaki su olmasın", madde 939) | Üç yan kumsallı deniz; yaratıklar sudan |
| Bataklık | ~1,3x (3417, madde 959) | YAPILDI - TAKIMADA YERİNE ORMANLA ÇEVRİLİ AÇIKLIK (kullanıcı 2026-12-04: "dışı tamamen ... geçilemeyen ağaçlarla kaplı ... ağaçlarda sis ... sınır çitlerle kapatılacak"): yuvarlakça açıklık, ormandan girip çıkan yürünür kıvrılan dere (silüet B), ortada su yok, çevre ahşap çit + sisli orman | Deniz YOK; yaratıklar sisli ormandan doğup çiti geçer ("Sis ormanı" katmanı yalnız oyuncuya engel) |
| Ayaz Dağı | ~1,3x (~3450) | DAĞ HALKASI: ortada geçilmez dağ kütlesi (kış platosu), çevresinde halka patika, kütleyi kesen 2-3 dar geçit; ev bir kıyı düzlüğünde | Buzlu deniz; kıyıda yürünür buz (`Yer/Buz`) |

- Ayaz Dağı: halka patikaya 3-4 ateş noktası (`HEAT_SOURCES`) - iki ısı noktası arası yürüme 2 dk'dan (`kis_soguk.gd FREEZE_AT` 120 sn) epey kısa olsun ama
  ateşten ayrılmak düşünülmüş bir karar olsun. Kuşatma evi de ısı kaynağı sayılsın mı -> ilk önizlemede kullanıcıya sor.
- Boyut sınırı: yaratık tavanı ve kalabalık yoğunluğu adaya göre ayarlı (madde 934, 868). %30'u geçme.

## Üretim yöntemi

Her tema için `tools/<id>/gen_<id>.py` (ör. `tools/col_ada/gen_col_ada.py`):
1. Ada şekli kodunu (`cheb_dist`, `edge_mask`, `tidy`, `components`, `island_shape`, `plan_island`, `_dilate`, ev yerleşimi, su derinlik maskesi
   yazımı) `tools/dort_kose/`dan ORTAK bir modüle çıkar (`tools/ada_ortak/ada_sekil.py`) - `gen_dort_kose.py` da onu import etsin;
   ÇIKTISI BİREBİR AYNI kalmalı (önce/sonra TMX md5 ya da `--tmx-out` ile karşılaştır, fark varsa çıkarmayı geri al ve kopyala).
2. Tema boyamasını tema üretecinden al: `gen_col.py` vb. modül olarak import edip `PLAY/W/H/SPAWN` ve `build_terrain`'i ada maskesiyle
   ez, `paint_terrain` + yerleştirme fonksiyonlarını yeniden kullan. Büyük haritanın landmark'larına sıkı bağlı fonksiyonlar (ör.
   `place_landmarks`) çalışmazsa yalnız onları yeni dosyaya kopyalayıp kırp. Eski üreteçlerin ÇIKTISINI DEĞİŞTİRME.
3. Silüet önizlemesi önce: `out/` altına küçük PNG (2-3 seçenek), kullanıcı seçer, sonra `--write`. Görseller az ve küçük (CLAUDE.md kota).
4. Yazım: `harita/<id>.tmx` (md5 kapısı - kullanıcı Tiled'da düzenleyebilir), `scripts/<id>_meta.gd`, `assets/ui/minimap_<id>.png`,
   `assets/map/<id>_su_derinlik.png`. Sonra `--import`, `bake_<id>.gd`, `gen_su_dokusu.gd -- <id>`, dünya haritası görseli.

Yeni sanat YOK: tüm karolar mevcut tema tileset'lerinden (hafıza: existing-art-only). Su = ana haritanın su shader'ı (madde 714).

## Aşamalar

- **Aşama 0 - Altyapı (oyunda görünür değişiklik yok)**: ortak ada şekil modülü + `gen_dort_kose.py` çıktı birebir aynı; profile `"meta"`
  anahtarı + `kis_fx.gd` / `col_fx.gd` / `bataklik_fx.gd` metayı profilden alır (eski haritalarda davranış aynı). Testler: `test_map_content_phase1.gd`,
  tema FX/soğuk testleri (`Grep` ile `kis_fx|kis_soguk|col_fx|bataklik_fx` geçen test dosyaları).
- **Aşama 1 - Boss dağılımı (açık karar 1'i önce sor)**: `dort_kose` profiline `"bosslar": {5: ["minotaur1"], 10: ["balkabagi1"]}`
  (artık ana harita tablosunu kullanmaz; ana harita `NEW_BOSS_TIERS` AYNEN kalır). Yeni profiller Aşama 2-4'te kendi tablosuyla gelir.
  Balkabağı'nın final sayıları: madde 934 boss çarpanları (can/kalkan x1,2, hasar x1,35, %50 öfke) final için yeterli mi -> test haritasında
  debug menüsüyle bak; değişirse `BALANCE_REV` ++, sayının tüm kopyalarını grep'le. Boss müziği `boss_music.gd BOSS_TRACKS` (Balkabağı'nın parçası
  yoksa varsayılan çalar; yeni parça isteme, kullanıcı seçer). Testler: `test_minotaur_boss.gd`, `test_endless_mode.gd`, `test_map_content_phase1.gd`
  (ada boss tablosuna bakan assert'leri güncelle).
- **Aşama 2 - Çöl adası `col_ada`**: üreteç + önizleme + yazım + bake + profil (`dort_kose` ada bayrakları + çöl bayrakları + `"meta"` + bosslar)
  + `secilebilir: true` + doğuş denetimi + gizli masaüstü görüntü (tek, küçük).
- **Aşama 3 - Bataklık adası `bataklik_ada`**: aynı akış; `su_yurunur` + `bataklik_tehlike` + bulanık su; Banshee gece tuzağı (TUZAK 3).
- **Aşama 4 - Ayaz Dağı adası `kis_ada`**: aynı akış; `soguk` + `HEAT_SOURCES`; bosslar Wendigo K5 + Üç Kardeş K10. Üç Kardeş YENİDEN DENGE:
  bugünkü sayılar 1. harita (ada) için ayarlı (madde 868: 105k/135k can, soğurma %75, ek oyuncu +%35, hasar x0,75, öfke +%15). 4. haritada
  oyuncu daha güçlü gelir -> harita başına çarpan (profilde `"boss_carpan"` gibi) mi, doğrudan sayı mı: kullanıcıya iki satırla sor.
  `test_kardes_boss.gd`, `test_wendigo_boss.gd`. `BALANCE_REV` ++.
- **Aşama 5 - MP + akış denetimi**: iki pencerede host olmayan oyuncuyla her yeni haritada: harita yüklenir, ev açılışı, denizden gelen yaratıklar,
  tema tehlikesi (fırtına/batma-pusu/donma) iki tarafta aynı, boss + zafer. Pencere açmadan önce kullanıcıdan izin (hafıza: ask-before-window-tests).
- **Aşama 6 - Harita sırası (açık karar 2'yi önce sor)**: (a) seçilirse kilit sırası + seçim ekranı; `FORCED_MAP`'i kaldırma kararı kullanıcının
  (hafıza: TEMP island only + fog off - ada zorunluluğu ve görüş sisi kapatma geçici bayraklar).

## Her oturumda

- CLAUDE.md kuralları geçerli: `git fetch` + `git status` önce, otomatik commit/push yok, export alma (hatırlat), yalnız ilgili testler,
  İKİ test koşusunu aynı anda başlatma, Tiled TMX md5 kapısı, editörde açık .tscn uyarısı.
- Kullanıcı kısa ve sade öneri ister (hafıza: user-profile): seçenekleri 2-3 maddeyle sun.
- İş bitince: `ILERLEME.md`'yi güncelle, `docs/notlar/madde_161-170.md`'ye yeni madde + `INDEX.md`'ye tek satır (numarayı yazarken son
  numaraya bak - paralel oturumlar numara kapıyor).
