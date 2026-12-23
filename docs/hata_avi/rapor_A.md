# KOL A raporu: çok oyunculu, lobi, kayıt, menü

Durum: BİTTİ (2026-12-23).

## Özet
6 hata düzeltildi: 4 S1 (aşağıdaki 1, 2, 3, 6), 1 S2 (4), 1 S3 (5). Her birinin testi ya da süreç düzeyi tekrar üretimi var. Dört KOL A maddesi yapıldı; bakılmayanlar en altta.

## Düzeltilenler

### 1. S1 KESİN: bozuk kayıt dosyası ilerlemeyi sıfırlıyordu
- Yer: `scripts/security/secure_cfg.gd:86` (`_load_one`).
- Neden: boş, sıfır dolu ya da çöp dosya `ConfigFile.load` için "geçerli ama bölümsüz" sayılıyordu; `.bak`'a hiç bakılmıyordu. `meta_progress.gd` "LEGACY" görünce hemen mühürleyip yazdığı için bir sonraki kayıt `.bak`'ı da sıfırla eziyordu (kalıcı kayıp).
- Düzeltme: bölümsüz düz dosya TAMPERED sayılıyor, böylece `.bozuk` adıyla kenara alınıp `.bak` okunuyor.
- Test: `tests/test_kayit_bozulma.gd` (boş / sıfır dolu / çöp): önce düştü, sonra geçti.

### 2. S1 KESİN: kayıt yazımı yarıda kesilirse ilerleme sıfırlanıyordu
- Yer: `scripts/security/secure_cfg.gd:100` ve `:116` (`_recover_unrenamed`).
- Neden: yazım sırası `.tmp` yaz, asılı `.bak`'a kopyala, asılı sil, `.tmp`'yi yeniden adlandır. Silme ile adlandırma arasında kesilirse asıl dosya yok, `.tmp` okunmuyordu.
- Düzeltme: asıl dosya yoksa mühürlü ve imzası tutan `.tmp` yerine konuyor. `.bak`'a bilerek dönülmüyor (ilerleme sıfırlama akışı asılı yeniden adlandırıp `.bak`'ı bırakıyor; dönülseydi silinen ilerleme geri gelirdi).
- Test: `tests/test_kayit_bozulma.gd::test_interrupted_replace_reads_the_finished_tmp` (önce düştü, sonra geçti), `test_missing_file_without_tmp_stays_missing` (koruma).

### 3. S1 KODDAN (testle üretildi): önceki odadaki ölüler yeni koşuyu erken bitiriyordu
- Yer: `scripts/network_manager.gd:5690` (`_clear_life_states`).
- Neden: `_confirmed_dead_peers` yalnız yeniden başlat lobisinde ve host devrinde temizleniyordu. Oyun bitti, ana menü, yeni oda akışında host'un kimliği (1) "ölü" kalıyor, başka bir oyuncu kalıcı ölünce host hayattayken oyun bitiyordu (PvP "kazanan" hesabı da etkilenirdi).
- Düzeltme: liste `_clear_life_states()` içinde de temizleniyor (oturum kapanışı ve oyun başlangıcı buradan geçiyor).
- Test: `tests/test_oturum_sizintisi.gd::test_dead_list_does_not_leak_into_the_next_room` (önce düştü, sonra geçti), `test_everyone_dead_in_the_new_room_still_ends_the_run` (koruma).

### 4. S2 KODDAN (testle üretildi): yeniden başlatma oylaması ve mini dükkan beklemesi sonraki odaya taşınıyordu
- Yer: `scripts/network_manager.gd:789` (`_clear_peer_state`, sondaki ek satırlar).
- Neden: `restart_vote_pending` / sayaç ve `mini_shop_*` oturum kapanırken sıfırlanmıyordu; süre dolunca yeni odada oylama sonucu uygulanabiliyordu.
- Düzeltme: altı alan oturum kapanışında sıfırlanıyor.
- Test: `tests/test_oturum_sizintisi.gd::test_pending_votes_and_shop_wait_close_with_the_room` (önce düştü, sonra geçti).

### 5. S3 KODDAN (testle üretildi): ayrılan oyuncunun Oakley sarmaşık kopyaları haritada kalıyordu
- Yer: `scripts/remote_player.gd:1712` (`_exit_tree`, `_clear_vine_copies`).
- Test: `tests/test_uzak_sarmasik.gd` (önce düştü, sonra geçti).

### 6. S1 KESİN: yükleme ekranındayken bağlantı kopunca ya da pencere kapatılınca oyun kilitleniyordu
- Yer: `scripts/loading_screen.gd` (`leave_to`, `_quit_when_loader_stops`, `_notification`, `_exit_tree`); `scripts/network_manager.gd` (`_change_scene`, `is_closing_for_quit`; 4 sahne geçişi).
- Neden: yükleyici iş parçacığı `main.gd`'yi okurken ana iş parçacığının akmasını bekliyor. O sırada ana iş parçacığı başka sahne okursa (ana menüye dönüş) ya da `_exit_tree` içinde `wait_to_finish` ile beklerse ikisi birbirini sonsuza dek bekliyor.
- Tekrar üretim (başsız, yalıtılmış APPDATA): kopma 4000 ms'de 3/3 kilit; düzeltmenin ilk hali (bloklayarak beklemek) 3000-4500 ms'de 5/5 kilit; pencere kapatma / `quit` 4500 ve 5000 ms'de 2/2 kilit (bu yol bu oturumdan önceki koddu). `RenderingServer.force_sync` ile beklemek çözmedi.
- Düzeltme: yükleme ekranından çıkan her yol (kopma, pencere kapatma, yeniden başlatma lobisi, yeniden katılma, host devri) yükleyiciyi durdurup kare akarken bitmesini bekliyor, sahne ondan sonra değişiyor.
- Sonuç: aynı betikle kopma (3000, 4000, 4500), sahne geçişi (3000, 4000, 4500), kapatma (100, 3000, 4500, 5000, 6000, 9000) hepsi temiz çıktı.
- Aynı kilit sunucu / balans kaydı kapanışında da vardı (`network_manager.gd` `_quit_app`: gecikmeli `quit()` artık yükleyici bitene kadar bekliyor; süreç denemesi 4000-6000 ms temiz).
- Test: `tests/test_yukleme_ayrilma.gd` (bloklamadan bekleme, kapatma isteğinin karşılanması). Testin ilk biçimi (sahne değişmeden yükleyici durmalı) düzeltmeden önceki kodda düştü, bugünkü biçimi yeni `leave_to` işlevini denetliyor; uçtan uca kanıt yukarıdaki süreç denemeleri.
- Doğrulanmayan: gerçek pencerede ve export exe'de denenmedi (ölçümler başsız). `_exit_tree`'deki bloklayan bekleme yalnız güvenlik ağı olarak duruyor.

### Denetim betiği düzeltmeleri (`tools/mp_audit`, oyun kodu değil)
- `sync_audit.gd`: silinmiş `assasin_guaranteed_crit_active` çağrısı host eşyordamını öldürüp denetimi zaman aşımına sokuyordu.
- `dog_audit.gd`: evcil hayvan `kopek` olarak sabitlendi (kayıtlı seçim başka olunca köpek hiç doğmuyordu).
- `bond_audit.gd`: sabit (3000, 2000) noktası artık karada değil; istemci sürekli doğuş noktasına alınıp bariyer menzilinden çıkıyordu. Host'un gerçek doğuş noktası kullanılıyor.
- `sarjor_audit.gd`, `gokkusagi_audit.gd`: oyuncular ev kalkanının içinde doğduğu için silahlar kılıfta kalıyordu; denetimde ev kalkanı kapatılıyor.
- `ev_audit.gd`: ev artık kalkanlı olduğu için can kısmak evi yıkmıyordu; kalkan da indiriliyor, `game.over` da ölçülüyor.

## Test koşusu (düzeltmeler sonrası)
- Kayıt / oturum düzeltmelerinden sonra: 22 dosya, 229 test, 0 başarısız, 0 çöken.
- Yükleme ekranı düzeltmesinden sonra: 20 dosya, 158 test, 0 başarısız, 0 çöken (`-Workers 3`; `test_boot_screen`, `test_loading_*`, `test_localization`, `test_host_migration`, `test_rejoin_*`, `test_multiplayer_restart_returns_to_lobby`, kayıt testleri dahil).
- Tam paket koşulmadı (plan gereği).

Bozulma tekrar-üretimi (yalıtılmış APPDATA, gerçek `meta_progress.gd` yolu) düzeltme sonrası 8/8: sağlam, boş, sıfır dolu, çöp, yarım, yalnız `.tmp`, salt okunur, salt okunurken yazma: hepsinde 500 kıymık / 900 toplam korunuyor.

## secure_cfg.gd güvenlik doğrulaması
- Eski sağlam kayıtlar: bu bilgisayardaki gerçek `meta.cfg`, `records.cfg`, `contracts.cfg` (ve `.bak`, `.sifirlama_oncesi`) kopyaları hem eski (HEAD) hem yeni kodla yüklendi: 8/8 aynı durum ve aynı içerik (6 mühürlü, 2 eski düz).
- Kurcalama: HMAC tutmayan mühürlü dosya, başka dosya türünün anahtarı, sahte `.tmp` hâlâ reddediliyor (`test_kayit_bozulma` 9/9, `test_security` ve `test_meta_progress` ile 52/52).
- `.bak` ve `.tmp` hile kapısı: YENİ kapı yok. Bozuk mühürlü dosyada `.bak`'a dönüş zaten vardı. Eski bir mühürlü kopyayı (`.bak` dahil) elle `meta.cfg` adıyla kopyalamak da eskiden beri mümkün (imza yeniden oynatmayı engellemez). `meta.cfg` içinde harcanan kıymık ve açılan kilit aynı dosyada olduğundan geri dönmek ikisini birlikte geri alır (kazanç yok). Dosyalar arası oynatma (yalnız `contracts.cfg`'yi eskiye döndürüp ödülü yeniden almak) da eskiden beri elle mümkün; bu düzeltme onu kolaylaştırmıyor.
- Dar köşe (düzeltilmedi): kayıt yazımı tam silme anından önce çökerse artakalan `.tmp` durur; bir sonraki kayıttan önce ilerleme sıfırlama (`progress_reset` EPOCH artışı) çalışırsa `.tmp` geri gelebilir. Kapatmak için `progress_reset.gd` `.tmp`'yi de silmeli (DEVİR).
- Not: eski düz metin kayıtların kabulü 2027-01-01'de bitiyor (`LEGACY_PLAIN_UNTIL_UNIX`); bu değişmedi.

## Koşulan MP denetimleri
"Hata" = betik hatası / motor ERROR (başsız `custom_samplers` gölgelendirici uyarısı hariç). "Beklenen" = denetimin ölçtüğü sonucun doğruluğu.

| Kip | Hata | Beklenen sonuç |
|---|---|---|
| bond | yok (betik düzeltmesinden sonra) | doğru (A, B, C) |
| sarjor, gokkusagi | yok (betik düzeltmesinden sonra) | doğru |
| lobby | yok | doğru: yanlış şifre, dolu oda, atma, atılanın dönememesi |
| cakram, kanama, talonr, buz | yok | doğru |
| dugum, kaya, gemi, morgana, felix, freya, damianr, hucum | yok | kaster / kukla değerleri uyumlu |
| newfx, cadi, mana, melek, paladin, damian, lyra, lyra_el, hadime | yok | kaster/kukla karşılaştırmasında eksik yok |
| security | yok | doğru: sahte RPC'ler reddedildi, yabancı 2 sn'de atıldı, yaratık canı aynı. Not: yabancı lobideyken istemcide oyuncu sayısı 2 sn 3 görünüyor (host'ta 2); görünen etkisi yok |
| revive | yok | doğru: 1,8x / 1,0x iki tarafta |
| ev | yok (betik düzeltmesinden sonra) | doğru: yıkılış, istemcinin dışarı atılması, babaanne ölümü ve oyun bitişi iki tarafta aynı |
| evcil (slime ve hayalet) | yok | doğru |
| vampir, teslim, shamanaura, pvp, haritaoy, bram | yok | doğru |
| tekyol, kamp | yok | iki uç aynı (fark yalnız örnekleme anı) |
| underground | yok | doğru: uzuv %99,1, klip/doku/yön aynı |
| gorev | yok | istemci 0 hata; host'taki 2 "FAIL" eskimiş beklenti (yuva en az 2 olabilir, altın yığını artık 16) |
| limbo | yok | eskimiş: masaüstünde seviye ekranı artık oyuncuyu dondurmuyor (yan panel); mobil yol denenmedi |
| rejoin, migration | yok | doğru: silah, parça, altın korunuyor; host devri sonrası iki istemci bağlı (yükleme ekranı düzeltmesinden sonra yeniden koşuldu) |
| bosscatchup | yok | doğru: boss can/kalkan/uzuv fark 0 |
| dog | yok | doğru: konum ort 5 px, ısırma klibi 24/24 |
| sync | 15 kez "Lambda capture at index 0 was freed" (host) | konum farkı 0; öldürme / altın oyuncu başına olduğu için farklı (beklenen) |
| minotaur | yok; ikinci koşu takılmadan bitti | poz dizisi aynı; host'taki "duvara girdi" denetimin ışınlamasından |
| oakley | 10-11 kez `oakley_vine.gd:153` (host) | DEVİR |
| zindan, anahtar, kale | eskimiş denetim: ölçtüğü özellik kaldırılmış (zindanlar, patron anahtarları, eski kuşatma) | uygulanamaz |
| bramperf | koşulmadı (başarım ölçümü bu işin dışında) | - |

## 4. madde: ayrılma, host devri, yeniden katılma, menüye dönüş
İki süreçli ayrı bir betikle (scratchpad, depoya eklenmedi): 1. tur, zorla oyun bitişi, yeniden başlatma oylaması, lobi, 2. tur, istemci menüye döner, host menüye döner, host yeni oda açar, istemci katılır, 3. tur. Betik hatası yok; her turda süre, altın, öldürme, eşya, "oyun bitti", duraklama, zaman ölçeği, ölü listesi, oylama sıfırdan başlıyor; panel sayısı ve kök düğümler turdan tura birikmiyor. Host devri ve oyun ortasında yeniden katılma `migration` / `rejoin` kipleriyle doğrulandı.

## Düzeltilmeyenler
- S3 ŞÜPHELİ: `sync` denetiminde host'ta 15 "Lambda capture ... was freed". Kaynağı bulunamadı (motor satır vermiyor); betik hatası doğurmuyor. Proje notlarında eskiden beri açık (madde 349/422).
- S3 KODDAN: `remote_player.gd` ~2680-2780 silah zamanlayıcı lambdaları sahne / ikonu yakalıyor; en çok günlük satırı üretir, korumalı.
- S3 ŞÜPHELİ: `network_manager.gd` `host_online` iki kez art arda başlatılırsa eski denemenin tamamlanması yeni lobiyi kapatabilir; çevrimiçi olmadan yeniden üretilemedi.

## KULLANICI KARARI
- Eski düz metin kayıtların kabulü `secure_cfg.gd` `LEGACY_PLAIN_UNTIL_UNIX` ile 2027-01-01'de bitiyor (9 gün sonra). Bu bilgisayarda oyunun okuduğu dosyalar mühürlü (düz olanlar yalnız `.sifirlama_oncesi` yedekleri). Arkadaşında ya da eski bir test makinesinde hâlâ düz `meta.cfg` varsa o tarihten sonra reddedilir. Yayın öncesi olduğu için böyle kalabilir ya da tarih uzatılır.

## DEVİR
- KOL B (S3): `scripts/oakley_vine.gd:153` `despawn()` sonrası aynı karede `_process` çalışıp `_visual` null iken `size()` çağırıyor; `_process` başına `if is_queued_for_deletion(): return`.
- KOL C (S2, KODDAN): `scripts/contracts.gd` `load_all` yedekten dönünce yeniden yazmıyor; bir sonraki açılışta dosya yok sayılıp sözleşme ilerlemesi sıfırlanır. `if bool(res.get("restored", false)): _save(data)` gerekli.
- KOL C (S3): `scripts/menu_character_preview.gd` `_cpu_image` export'ta olmayan ham PNG'yi okumayı deniyor (yedek yol çalışıyor, günlükte hata üretir).
- KOL C (S3): duraklatma menüsünden "Ana menü" beklerken Esc menüyü kapatırsa ayrılma işlemi kaybolur.
- KOL C (S3, ŞÜPHELİ köşe): `scripts/progress_reset.gd` asıl dosyayı yeniden adlandırırken `<dosya>.tmp`'yi de silmeli.

## Bakılmayan alanlar
- Çevrimiçi (EOS / Steam) akışı: koda katılma, davet, internet üzerinden lobi ve host devri. Bütün denemeler yerel LAN.
- Gerçek pencere ve export exe: hepsi başsız, editör dışı süreçle koşuldu. Kilitlenme düzeltmesi export'ta denenmedi.
- Ayarlar, kayıtlar, ruh dükkanı ekranlarında arayüz etkileşimi (tıklama gezintisi) yapılmadı; bu dosyalarda yalnız hata kalıbı taraması (biçim belirteci, sıfıra bölme, koşular arası durum) yapıldı.
- 247 `@rpc` gönderen denetimi taramayla incelendi; tek tek sahte paketle denenmedi (yalnız `security` kipindekiler).
- Mobil arayüz.
- `bramperf`.
