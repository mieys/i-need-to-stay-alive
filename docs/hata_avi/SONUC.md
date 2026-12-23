# HATA AVI SONUCU (2026-12-23)

Üç Sonnet kolu (yüksek efor) taradı, ana oturum farkları satır satır denetledi. Ayrıntı: `rapor_A.md`, `rapor_B.md`, `rapor_C.md`.
Denge, tasarım, efekt görünüşü ve oyun metinleri değişmedi. Commit, push ve export yapılmadı: **düzeltmeler ancak yeni export ile oyuna girer.**

## Test sonucu

| | Önce | Sonra |
|---|---|---|
| Test sayısı | 3409 | 3463 |
| Kalıcı düşen | 6 | 3 (üçü de önceden düşüyordu, karar bekliyor) |
| Çöken dosya | 0 | 0 |

- Kuyruk düzeltmesinden (aşağıda 1) sonra yaratık ve doğuş kodunu kullanan testler ayrıca koşuldu: `son_yaratik.txt`.
- Çok oyunculu denetimler: 47 kipin 41'i doğru ve betik hatasız. Son kodla 8 kip (sync, rejoin, migration, oakley, lobby, security, bram, tekyol) yeniden koşuldu, betik hatası 0.
- Gerçek oyun (gizli pencere): duraklatma, dükkan, menüye dönüş, 15 kademenin kalabalığı + bosslar, hızlandırılmış uzun koşu, 16 karakter x Q/E/R, silah x kademe. Hata yok.

## Düzeltilen önemli hatalar

1. Düşen eşya kuyruğu koşudan koşuya taşınıyordu; silinmiş yaratığa ait çağrı bellekte rastgele çökme riski taşıyordu (`enemy.gd`, `enemy_spawner.gd`, `test_dusen_kuyrugu.gd`). Son denetimde bulundu.
2. Boş / bozuk kayıt dosyası ya da yarıda kesilen kayıt ilerlemeyi sıfırlıyordu (`secure_cfg.gd`).
3. Yükleme ekranında bağlantı kopunca ya da pencere kapatılınca oyun sonsuza dek kilitleniyordu (`loading_screen.gd`, `network_manager.gd`).
4. Önceki odanın ölü listesi yeni koşuyu erken bitirebiliyordu (`network_manager.gd`).
5. Kaya atan yaratık silinince betik hatası, exe'de çökme riski (`creature_boulder.gd`); aynı kalıp asit, ev kubbesi, Balkabağı, Kardeşler ve başka efektlerde.
6. Kale haritasında zaferden sonra "Devam" çalışmıyordu (`enemy_spawner.gd`).
7. Çanta, silah değişince eski silahı / kademeyi gösteriyordu (`inventory_panel.gd`).
8. Kalıcı ölümde Bram E, Hadime Q, Lyra büyü hazırlığı kapanmıyordu; Talon hamlesinde silinen hedef diğerlerinin hasarını düşürüyordu (`player.gd`).
9. Başka oyuncunun görüntüsü altın / mıknatıs toplayabiliyordu (`gold_drop.gd`, `magnet_drop.gd`).
10. Çevrimiçi "Ana menü" beklerken Esc ayrılmayı bozuyordu (`pause_menu.gd`); sözleşme ilerlemesi yedekten dönünce kayboluyordu (`contracts.gd`); sandıkta kapanırken ikinci tık iki kez ödüyordu (`chest_menu.gd`).

## KULLANICI KARARI

1. Çantada SAT tek tıkla satıyor, hızlı çift tık iki eşya satabilir (koddan, denenmedi). Onay ya da kısa kilit konsun mu?
2. Uzun yetenek metinleri sığmıyor: 8 dilde kısa açıklamalar, Ruh Mağazası'nda Matthew R. Kısaltılsın mı? (2 düşen test)
3. Bram'ın odak (`odak_`) ve süpürge (`ride_`) animasyonu yok. Çizilecek mi? (1 düşen test)
4. Çeviri eksik: Almanca 426, İspanyolca / Fransızca / İtalyanca / Lehçe / Portekizce / Rusça 459, Çince 465 metin Türkçe görünüyor. İngilizce tam.
5. Satıcının güvenli bölgesinde süren yetenekler hasar vermeye devam ediyor. Kapansın mı?
6. Eski şifresiz kayıtlar 2027-01-01'den sonra reddedilecek. Eski sürümü olan arkadaş varsa o tarihten önce yeni sürümü bir kez açmalı.
7. Birkaç yetenek olmayan ses dosyasını gösteriyor (sessiz kalıyor). Ses eklensin mi?

## Denenmeyenler (yayından önce elle bakılmalı)

- Export exe'de hiçbir şey denenmedi. En az bir tam koşu, bir kayıt ve yükleme ekranında kapatma denenmeli.
- İnternet üzerinden oyun (EOS): denetimler yalnız yerel ağdaydı.
- İki gerçek pencerede efektlerin diğer oyuncuda görünmesi, kumanda ile baştan sona oynama, mobil arayüz, zindan ve PvP, sonsuz modun ileri katları, FPS.
- Açık şüpheliler: gerçek bir koşuda 70 kez görülen "Lambda capture was freed" yeniden üretilemedi, benzer kaynaklar düzeltildi; yeniden canlanma satın alma 3 sn'den uzun gecikmede bedava olabilir; bir kez 0 hasar ölçülen hançer 4. kademe 4 tekrarda düzgün.

## Araç

`tools/enemy_rewrite/run_tests_parallel.ps1`: yalıtılmış paralel test koşucusu; düşeni tek başına yeniden dener (`FAIL` / `FLAKY`). Tam paket yaklaşık 20 dk.
