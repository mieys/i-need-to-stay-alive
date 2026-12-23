# Yaratık parçalanması - PLAN (2026-12-21)

Kullanıcı isteği: oyuncu gibi yaratıklar da ölünce vücutlarına göre parçalansın / kan saçsın.
Kullanıcının KESİN şartı: **FPS düşmeyecek.** Bu yüzden canlı simülasyon YOK; parçalanma
önceden "pişirilmiş" (bake) spritesheet animasyonu olarak oynatılır.
Not: cila dönemi (CLAUDE.md) - kullanıcı bilerek istedi.

## Kapsam (bu oturum = FAZ 1)
- YALNIZ insansı yaratıklar. Önce **goblin1** ile uçtan uca çalıştır + ölç, sonra diğer
  insansılara (goblin, ork, gnoll, zombie, vampire, demon, iblis, minotaur, wendigo,
  kertenkele, kardes_*; medusa / rat şüpheli - sprite'a bakıp karar ver, emin değilsen dışarıda bırak).
- İskelet/lich (kemik), slime/pelte (jöle), golem (taş), bitki ailesi, hayalet/banshee,
  yarasa, solucanlar = FAZ 2, kullanıcı onayından sonra. DOKUNMA.

## Önce oku (yalnız ilgili aralıklar)
- `scripts/player_gibs.gd` (1161 satır; grep + aralık) - kesme/etiketleme `_label`, `_build_parts`,
  `_spawn_organs`, `_spawn_drops`, `_step`, `_draw`, `advance`, `is_done`, `auto_run`.
- `docs/notlar/madde_161-170.md` -> `## Madde 901.` (oyuncu parçalanması), 925, 926.
- `scripts/enemy.gd` `die()` (~4765), `_on_death_anim_done`, `_broadcast_death_state` ve
  istemcide ölümün nasıl oynatıldığı (istemci de görsel yolu çalıştırıyor mu? doğrula).
- `scripts/creature_blood.gd` (yaratık başına kan rengi), `scripts/fx_hit_blood.gd spawn_death`.
- `tools/fps_micro/` (README / betik başı yorumları), madde 272 (proc_ab hakemi), madde 267 (ısınma listesi).
- `tests/test_player_gibs.gd` (test kalıbı için).

## Tasarım
### 1. Bake aracı (çevrimdışı) - `tools/bake_creature_gibs.gd` (`godot --headless -s ...`)
- Her yaratık için sahneden (`res://scenes/creatures/enemy_<id>.tscn`) AnimatedSprite2D'nin
  uygun bir karesini al (hurt/idle; `PlayerGibs.pick_frame` mantığı).
- `PlayerGibs`'i el ile sür (`auto_run = false`, `start(...)`, sonra `advance(dt)` döngüsü)
  ve her çıktı karesinde durumu **CPU'da Image'a raster et** (headless'ta viewport yakalama yok).
  Parçalar çeyrek tur döndüğü için blit basit; damlalar 1 px, gölcük/gölge elips.
  Bunun için gerekirse PlayerGibs'e veri okumaya yarayan küçük yardımcı ekle (ör. parça
  Image'larını body sözlüğünde sakla) ama **oyuncu davranışını değiştirme** - `test_player_gibs.gd` geçmeli.
  Rasterleyiciyi ayrı dosyaya koy (ör. `scripts/gib_raster.gd`).
- Kan/kesik renkleri: PlayerGibs kırmızı sabitleri yerine `CreatureBlood` rengine göre
  yeniden boya (zombi yeşil vb.; kırmızı insansılarda mevcut kırmızı kalsın).
- Çıktı: 12 fps, en çok ~16 kare (son kare = yerde yatan ceset).
  Yönler: sağ, yukarı, aşağı (sol = sağın aynası, çalışma zamanında flip_h). 2 çeşit (farklı tohum/variant).
  Kareyi parçaların gerçek yayılımına göre kırp (sabit boyut, ama gereksiz büyük olmasın).
  Dosyalar: `assets/fx/creature_gibs/<id>/<yon>_<cesit>.png` (yatay şerit) + gerekli meta
  (kare boyutu, kare sayısı, pivot) - tek bir `.tres`/JSON tablo ya da sabit isimlendirme.
- Bake bitince toplam PNG boyutu ve **açılmış VRAM tahmini** (Σ w*h*4) yazdır.

### 2. Çalışma zamanı - `scripts/creature_gib_fx.gd` (Sprite2D + hframes ya da AnimatedSprite2D)
- `enemy.gd die()` içinde, mevcut kan sıçraması/ses kalsın; parçalanma seçilirse:
  gib FX'i yaratığın sprite konumunda doğur, yaratığın sprite'ını ve gölgesini gizle,
  animasyonu bir kez oynat, son kareyi ~6 sn tut, 0.5 sn'de soldur, `queue_free`.
  `_on_death_anim_done` gizli sprite ile çakışmasın (ölüm animasyonu yerine geçer).
- **Hiçbir `_process`/`_draw` yok** (yalnız soldurma için tween ya da tek zamanlayıcı).
- Seçim kuralı (sabitler tek yerde, `creature_gib_fx.gd`): boss/elit -> her zaman;
  öldürücü darbe ağırsa (azami canın >= %8'i, PlayerGibs ile aynı) -> her zaman; değilse %30 şans.
- **Üst sınır**: aynı anda en çok 8 aktif gib FX (grup sayımı); doluysa bugünkü ölüm aynen oynar.
- Doku yükleme: ilk ölümde `load()` takılması olmasın - yaratık doğduğunda / bölge yüklenince
  önceden yükle ya da ısınma listesine ekle (`tools/gen_fx_warmup_list.ps1`, madde 267). Hangisi
  mevcut yapıya uyuyorsa.
- Pişmiş dosyası olmayan yaratık -> bugünkü davranış (sessizce atla).
- `gosteri` meta'lı yol, `dismiss_without_reward`, geri çekilme (retreat): DOKUNMA.
- Ödül/düşürme mantığına DOKUNMA.

### 3. Çok oyunculu
- Ek ağ paketi EKLEME. Karar (parçalanacak mı, yön, çeşit) her istemcide aynı çıkmalı:
  tohum = yaratığın ağ kimliği / sabit kimliğinden türet; yön = ölüm durumunda zaten gelen
  bilgi varsa onu kullan, yoksa tohumdan. Ağır darbe bilgisi istemcide yoksa, kararı host'un
  zaten gönderdiği ölüm durumuna tek bir bool/bayt eklemek kabul edilebilir - ama önce mevcut
  `_broadcast_death_state` yükünü incele, gereksizse ekleme.
- Görsel yol hem host'ta hem istemcide çalışmalı (CLAUDE.md "MP iki-yer hatası").

### 4. Ölçüm (zorunlu, kullanıcı FPS konusunda çok hassas)
- Ortam bayrağı ekle: `CREATURE_GIBS=0` -> özellik tamamen kapalı (varsayılan açık).
- `tools/fps_micro/proc_ab.ps1 -EnvA CREATURE_GIBS=0 -EnvB CREATURE_GIBS=1` ile kalabalık/ölüm
  yoğun bir senaryoda ölç (mevcut senaryolardan en çok yaratık ölen hangisiyse; yoksa en yakını).
  Gizli masaüstünde koşar - görünür pencere AÇMA.
- Kabul: ortalama kare süresi farkı <= 0.3 ms ve p95'te belirgin kötüleşme yok. Aşarsa: önce
  üst sınırı düşür / kare boyutunu küçült, bir kez daha ölç; yine aşarsa DUR ve raporla.
- Bellek: toplam VRAM tahminini raporla. Tüm FAZ 1 insansıları için > 40 MB ise DUR, raporla
  (çözüm önerisiyle: kare sayısı / yön sayısı / ortak sayfa).

### 5. Test + görsel kanıt
- `tests/test_creature_gibs.gd`: seçim kuralı (boss/ağır/şans), üst sınır, dosyası olmayan
  yaratıkta sessiz geri dönüş, deterministik tohum (aynı kimlik -> aynı yön/çeşit).
- Koş: `powershell -ExecutionPolicy Bypass -File tools/enemy_rewrite/run_tests.ps1 -Filter "test_creature_gibs.gd"`
  ve `-Filter "test_player_gibs.gd"`. TAM paketi KOŞMA. İki test koşusunu aynı anda başlatma.
- Kullanıcıya göstermek için tek bir küçük önizleme PNG'si: her pişmiş yaratıktan 1 yön,
  birkaç kare yan yana -> `docs/yaratik_parcalanma/onizleme.png`.

## Yapma
- Commit / push / export YOK.
- Harita, .tscn sahnelerini editörden bağımsız elle düzenleme gerekiyorsa en az değişiklik
  (kullanıcı Godot editörünü açık tutabilir); mümkünse sahneye dokunmadan koddan doğur.
- FAZ 2 türlerine dokunma, yeni özellik ekleme.

## Bitince
- `docs/notlar/madde_161-170.md` sonuna yeni madde (sonraki numara), `docs/notlar/INDEX.md` sonuna TEK satır.
- Rapor: değişen/eklenen dosyalar, pişirilen yaratıklar, VRAM, FPS A/B sayıları, test sonuçları,
  önizleme PNG yolu, bilinen eksikler.
