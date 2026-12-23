# Yaratık parçalanması - FAZ 2 + düzeltmeler (2026-12-21)

FAZ 1 (madde 1410, `PLAN.md`) oyunda. Kullanıcı beğendi; iki şikayet + kalan türler.
Önce madde 1410'u ve `PLAN.md`'yi oku. Kurallar (FPS, MP, test kilidi `docs/.test_kilidi`, commit/export yok,
kullanıcının commit edilmemiş değişikliklerine dokunmama, görünür pencere yok) aynen geçerli.

## Adım 1 - Animasyon kesik kesik (kullanıcı: "FPS olarak düşük gibi hissettirdi, diğer şeylere göre")
Neden: `creature_gib_fx.gd TIMES` 12 örnek, uçuş boyunca 0,06-0,25 sn aralık = ~8-10 fps. Oyun 60 fps.
- Uçuş/sıçrama süresince **en az 30 fps** örnekle (1/30 sn eşit aralık, parçalar durana kadar), sonra
  son "yerleşmiş ceset" karesi. Yerleşme sonrası kare gerekmez.
- VRAM'i korumak için şeridi sabit hücre yerine **sıkı paketli atlas** yap: her kareyi kendi kullanılan
  alanına kırp, atlasa yerleştir, karenin ofsetini meta'ya yaz; çalışma zamanında `AtlasTexture`
  dizisi + kare başına offset (yine `_process` YOK; Tween ile kare değiştir ya da AnimatedSprite2D +
  SpriteFrames - hangisi ofseti doğru taşıyorsa). Erken kareler küçük olduğundan büyük kazanç beklenir.
- Gerekirse çeşit sayısını 2 -> 1'e indir. Hedef: tam set VRAM'i FAZ 1'den (51,9 MB) fazla olmasın,
  yerleşik sınırla (MAX_RESIDENT_IDS) pratikte <= ~25 MB.
- Ayrıca kontrol et: `_texture()` ana iş parçacığında `ResourceLoader.load` yapıyor ve
  `load_threaded_request` sonuçları hiç `load_threaded_get` ile alınmıyor; `_evict` sonrası tekrar doğan
  yaratıkta senkron yükleme takılması olabilir. Isıtılmış dokuyu `load_threaded_get_status == LOADED`
  ise `load_threaded_get` ile al; yüklenmemişse o ölümde parçalanmayı atla (takılma yerine).
- Oynatmayı kullanıcının gözüyle doğrula: tek bir yaratığın yeni ve eski animasyonunu 60 fps'te
  yan yana gösteren küçük bir GIF ya da kare şeridi -> `docs/yaratik_parcalanma/akicilik.png` (ya da .gif).

## Adım 2 - Gore karakterlerin üstünde görünüyor
Neden: `CreatureGibFx.CORPSE_Z = 3` (ve `PlayerGibs.CORPSE_Z = 3`), oyuncu/yaratık z_index = 0.
- Yere düşmüş ceset/parça/kan karakterlerin ALTINDA olmalı (zemin kanı `ground_blood.gd` katmanının
  üstünde, karakterlerin altında). Sahnedeki y-sort / z düzenini incele (`ground_blood.gd`, ana sahne)
  ve doğru katmanı seç.
- Havada uçan parça kısa süre karakterin önünden geçebilir ama yere inmiş hâl kesinlikle altta kalmalı.
  Basit çözüm yeterliyse (tek z değeri, karakterlerin altında) onu tercih et.
- Oyuncu parçalanması (`player_gibs.gd`) aynı sorunu taşıyor: aynı düzeltmeyi oraya da uygula,
  `test_player_gibs.gd` geçmeli.

## Adım 3 - FAZ 2: kalan türler
Malzeme profili tablosu ekle (tek yer, pişirme aracı okur): kan rengi / kan var mı, organ listesi,
damla rengi, gölcük var mı, parçalama modu (insansı etiketleme mi, `_chunk` parçalama mı, hiç parça yok mu).
- **Kemik** iskelet1-3, lich1-3: insansı etiketleme, kan YOK, organ yerine kemik/kafatası, toz.
- **Jöle** slime1-7, pelte1-3: parçalara (chunk) böl, kendi renginde jöle damlaları + renkli gölcük, organ yok.
- **Taş** golem1-3: chunk, taş kırıntısı, toz, kan yok.
- **Bitki** agac1-3, bitki1-3, mantar1-3, gonca1, filiz1, kabak1, balkabagi1: chunk, talaş/yaprak/spor,
  öz suyu rengi (`creature_blood.gd`), organ yok (kabakta kabuk + çekirdek olabilir).
- **Ruh** hayalet1-3, banshee1, ucansetan1 (bak, uygunsa): beden parçası yok; sprite'ın piksellerini
  yukarı süzülüp dağılan ektoplazma noktalarına çevir.
- **Küçük** rat1-3, yarasa1: 2-4 chunk, az damla.
- **Solucan** sandworm1, underground1: boğum/chunk.
- **medusa1, rontgen1-3, ucansetan1** ve listede olmayan diğerleri (`ls scenes/creatures`): sprite'a bakıp
  en uygun profile koy; emin değilsen dışarıda bırak ve raporla.
- Kemik/taş/ruh renkleri ve kan renkleri `creature_blood.gd`'deki renkleri kullansın.
  Not: FAZ 1 önizlemesinde zombilerin kanı hâlâ çoğunlukla kırmızı görünüyor (yeşil olmalıydı) - düzelt.
- Her profil için önce 1 yaratıkla pişir + önizlemeye bak, sonra ailenin geri kalanı.

## Ölçüm ve kabul (FAZ 1 ile aynı)
- `proc_ab.ps1 -EnvA CREATURE_GIBS=0 -EnvB CREATURE_GIBS=1` + `PG_KILLS` ölüm yoğun senaryo; ortalama fark
  <= 0,3 ms ve p95'te belirgin kötüleşme yok. Ayrıca FAZ 1 sonuçlarıyla (7,89 / 7,55 ms) kıyasla.
- Tam set VRAM ve yerleşik sınırla pratik VRAM'i raporla.
- Testler: `test_creature_gibs.gd` (yeni profiller + atlas meta + z katmanı için ekle), `test_player_gibs.gd`. Tam paket YOK.
- Önizleme: `docs/yaratik_parcalanma/onizleme_faz2.png` (her yaratıktan ilk/orta/son kare).

## Bitince
Madde notu (`madde_161-170.md` yeni madde, INDEX'e tek satır). Türkçe rapor: düzeltmeler, pişen türler,
dışarıda kalanlar, VRAM, FPS A/B, testler, önizleme/akıcılık görsel yolları, plandan sapmalar.
