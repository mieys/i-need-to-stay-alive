# KOL B raporu: oyuncu, karakterler, silahlar, evciller, efsunlar

Durum: BİTTİ (2026-12-23).

## Özet
9 hata düzeltildi (S2: 4, S3: 5), her birine test yazıldı. Denge, tasarım, FX görünüşü, metin değişmedi; commit / export yok; docs/notlar'a not yazılmadı.

## Değiştirilen dosyalar (yalnız KOL B'nin yaptığı satırlar; dosyalarda başka oturumların commit edilmemiş değişiklikleri de var)
- `scripts/`: `inventory_panel.gd`, `player.gd` (`_finalize_death`, `_talon_dash_apply_hits`), `pembe_math.gd`, `necro_unit.gd`, `gold_drop.gd`, `magnet_drop.gd`, `fx_item_eclipse.gd`, `oakley_vine.gd` (KOL A devri), `weapon_crit_anim.gd`
- `tests/`: `test_mmorpg_inventory.gd` (1 test eklendi); yeni: `yetenek_kesinti_ortak.gd`, `test_yetenek_kesinti.gd`, `test_yetenek_kesinti_sahne.gd`, `test_drop_puppet_pickup.gd`, `test_eclipse_freed_freeze_fx.gd`, `test_talon_dash_freed_target.gd`, `test_sarmasik_despawn_karesi.gd`, `test_silah_animasyonu_silinen_ikon.gd`

## Düzeltilenler
1. S2 KESİN `scripts/inventory_panel.gd` `_ch_build_weapons` (imza satırı ~1340). Neden: biçim dizesinde 7 yer tutucu, 6 değer; dize biçimlenemeyince imza yalnız silah SAYISINA bağlı kalıyordu, kademe / özellik / final / "sat + aynı sayıda yeni silah" sonrasında çanta eskisini gösteriyordu (gerçek günlükte 16 hata). Düzeltme: 7. değer `spent`. Test `tests/test_mmorpg_inventory.gd::test_hero_chest_weapon_list_rebuilds_on_every_weapon_change` (önce düştü, sonra geçti).
2. S2 KESİN `scripts/player.gd` `_finalize_death` (~5807). Neden: canlanma hakkı yokken doğrudan kalıcı ölümde `_go_down`'daki kesiciler çalışmıyordu; süren yetenek ölü oyuncuda açık kalıyordu (Bram E buldozer yığını sürmeye / yaratık sürüklemeye devam, Hadime Q ve kabus, Lyra büyü hazırlığı). Düzeltme: `if not is_downed:` altında `_hadime_on_go_down`, `_buyucu_cancel_cast`, `_shaman_golem_on_go_down`, `_dmc_end_e`. Test `tests/test_yetenek_kesinti.gd::test_yetenek_ortasinda_kalici_olum` (düzeltme olmadan 6 kusurla düştü).
3. S2 KESİN `scripts/pembe_math.gd:258` `is_priority_target`. Neden: tipli `Object` parametreye silinmiş hedef gelince betik hatası (Freya Q evrimi `pembe_q1`, hedef ölünce; exe'de `player.gd _process_pembe_focus` karesi yarıda kalır). Düzeltme: parametre `Variant`. Test `tests/test_yetenek_kesinti_sahne.gd::test_yetenek_ortasinda_hedef_silinmesi`.
4. S3 KESİN `scripts/necro_unit.gd` `_physics_process` (~411). Neden: sahibi silinmiş Morgana birimi her fizik karesinde betik hatası basıyordu (`_update_focus_target` taramada 8162 satır, ardından `_shoot_arrow` içinde `spawn_arrow`); exe'de birimin karesi yarıda kalır. Düzeltme: karenin başında silinmiş `owner_player` null yapılır. Test `tests/test_yetenek_kesinti_sahne.gd::test_yetenek_ortasinda_oyuncu_silinmesi` (önce düştü, sonra geçti). Gerçek oyunda sahip yalnız sahne değişiminde / oyuncu ayrılınca silinir, o yüzden S3.
5. S3 KODDAN `scripts/gold_drop.gd` / `scripts/magnet_drop.gd` `_on_body_entered`. Neden: istemcideki görsel nesne BAŞKA oyuncunun kuklasıyla da tetikleniyordu; istek bu istemci adına gidip altın / mıknatıs ona yazılabiliyordu (yemek, XP, kalkan küresi, parçacık, sandıkta bu süzgeç var). Düzeltme: görsel dalda yalnız yerel "player". Test `tests/test_drop_puppet_pickup.gd` (önce 2 test düştü, sonra geçti). Gerçek iki pencerede denenmedi.
6. S3 KESİN `scripts/fx_item_eclipse.gd:36,45`. Neden: `fx is CanvasItem and is_instance_valid(fx)` sırası; donma görseli silinmiş yaratıkta `is` betik hatası verip döngüyü her karede yarıda kesiyordu (eşya taramasında yakalandı). Düzeltme: önce `is_instance_valid`. Test `tests/test_eclipse_freed_freeze_fx.gd` (önce düştü, sonra geçti).
7. S2 KESİN `scripts/player.gd` `_talon_dash_apply_hits` (~9798). Neden: hamle sürerken (0,3 sn) ölüp silinen hedef `var e: Node = pending[i][0]` satırında betik hatası veriyor, listede kalan hedeflerin hasarı o karede düşüyordu. Düzeltme: `Variant`. Test `tests/test_talon_dash_freed_target.gd` (önce düştü, sonra geçti).
8. S3 KESİN (KOL A devri) `scripts/oakley_vine.gd` `_process` (~146). Neden: ağdan `despawn()` görseli bırakıp `_visual`u null yapıyor, aynı karede çalışan `_process` `_visual.size()` ile betik hatası veriyordu (KOL A: host'ta 10-11). Düzeltme: `_process` başında `is_queued_for_deletion()`. Test `tests/test_sarmasik_despawn_karesi.gd` (önce düştü, sonra geçti); `mp_audit -Mode oakley -Port 7871` (yalıtılmış APPDATA) 0 SCRIPT ERROR.
9. S3 KESİN (KOL A devri: "Lambda capture" satırları) `scripts/weapon_crit_anim.gd` `play_ranged`, `_add_rotation_kick`, `_add_rotation_wobble`, iki `create_timer` lambdası. Neden: tween `host`a (uzak oyuncu) bağlıyken ikonu lambda ile yakalıyor; uzak oyuncunun silah ikonları kritik animasyonu sürerken yeniden kurulunca HER adımda motor hatası (testte 819 satır). Düzeltme: tween ikona bağlandı (`bind_node`), gecikmeli dönüşler ikonun kendi tween'iyle. Test `tests/test_silah_animasyonu_silinen_ikon.gd` (önce düştü, sonra geçti; `test_weapon_crit_anim.gd` geçiyor). Gerçek günlükteki 70 satırın bu olduğu kanıtlanmadı (günlük artık yok); `mp_audit -Mode sync` koşumda zaten 0 satırdı.

## Koşulan denetimler ve sonuçları
- Kesinti taraması (16 karakter, Lyra iki set, Q/E/R; düşme, kalıcı ölüm, ev, hedef silinmesi, oyuncu silinmesi; bütün evrimler alınmış): `test_yetenek_kesinti.gd` + `test_yetenek_kesinti_sahne.gd` (ortak gövde `tests/yetenek_kesinti_ortak.gd`), yukarıdaki düzeltmelerden sonra hepsi geçti. Ev girişi `is_indoors` + ışınlama ile taklit edildi (kapı animasyonu yolu değil).
- Silah x özellik birleşimleri: 21 silah x (16 geliştirme alt kümesi + final + final artı 5) = 378 düzen, başsız motor, atış + yaratık silinmesi + silah satışı: betik hatası 0 (tek motor satırı `custom_samplers`, `enchant_weapon_glow.gd` gölgelendiricisi; gerçek çizicide de `tools/buyuk_test/out/ags_*` günlüklerinde var, oyun günlüklerinde yok).
- Bütün eşyalar (68, altışarlı; hasar, ölüm, canlanma, satış) başsız: yakalanan tek hata düzeltme 6.
- `buyuk_test data` (16 karakter): kod 0, betik hatası yok. Bilgi satırları: Bram'da `ride_` klipleri yok.
- `buyuk_test ch` (16 karakter x Q/E/R), `cw` (16 karakter x 21 silah = 336 düzen), `wt` (21 silah x 6 kademe = 126 düzen), gizli masaüstü, oyuncu ev kubbesinin dışına alınmış scratchpad kopyasıyla: hepsi kod 0, `SCRIPT ERROR` / `ERROR` / `BT FAIL` yok. Ölçülen 462 silah düzeninin 461'inde hasar var; `wt dagger t4` bir kez 0 hasar ölçtü, 4 tekrarda 38 (ŞÜPHELİ, düzeltilmedi). `ch` ekran görüntülerinde bariz bozuk görsel görülmedi (yalnız küçük kırpımlara bakıldı).
- `mp_audit -Mode oakley` ve `-Mode sync` (port 7871, yalıtılmış APPDATA): 0 `SCRIPT ERROR`, 0 "Lambda capture".
- Son toplu koşu (18 ilgili test dosyası, 128 test): 0 başarısız, 0 çökme. Tam paket koşulmadı.
- Biçim dizesi taraması (1070 `%`): tek gerçek uyuşmazlık düzeltme 1.

## Karakter x kesinti tablosu (Q / E / R, yetenek basıldıktan ~0,5 sn sonra kesildi; bütün evrimler açık)
Sütunlar: düşme+kalkma / kalıcı ölüm / eve giriş / hedef silinmesi / oyuncu silinmesi. "ok" = betik hatası yok, durum eski haline döndü; sayı = bulunup düzeltilen madde.

| Karakter | Düşme | Kalıcı | Ev | Hedef | Oyuncu |
|---|---|---|---|---|---|
| Talon (1) | ok | ok | ok | ok (7, ayrı testte) | ok |
| Oakley (2) | ok | ok | ok | ok | ok |
| Matthew (3) | ok | ok | ok | ok | ok |
| Lyra (4, iki set) | ok | 2 | ok | ok | ok |
| Felix (5) | ok | ok | ok | ok | ok |
| Aldric (7) | ok | ok | ok | ok | ok |
| Elara (8) | ok | ok | ok | ok | ok |
| Flint (9) | ok | ok | ok | ok | ok |
| Seraphine (10) | ok | ok | ok | ok | ok |
| Morgana (11) | ok | ok | ok | ok | 4 |
| Ulric (12) | ok | ok | ok | ok | ok |
| Damian (13) | ok | ok | ok | ok | ok |
| Hadime (14) | ok | 2 | ok | ok (Q aç/kapa açık kalır, beklenen) | ok |
| Hazel (15) | ok | ok | ok | ok (Q aç/kapa açık kalır, beklenen) | ok |
| Freya (16) | ok | ok | ok | 3 | ok |
| Bram (17) | ok | 2 | ok | ok | ok |

Sersemletme ayrıca ilk yoklamada denendi (betik hatası yok). Yalnız tek bir an (basıştan ~0,5 sn sonra) sınandı.

## Düzeltilmeyenler
- S3 ŞÜPHELİ `scripts/tier_card_fx.gd` `start_idle_shine`: döngülü tween çerçeveyi lambda ile yakalıyor; çerçeve tween öldürülmeden silinirse sürekli satır basar. Bugünkü çağıranlar tween'i öldürüyor ya da çerçeveyi silmiyor; yeniden üretilmedi, dokunulmadı. `gold_reward_fx.gd` ses zamanlayıcıları sahne değişiminde tek satır basabilir.
- S3 KESİN `scripts/enchant_weapon_glow.gd` gölgelendiricisi ilk derlemede motor satırı basıyor (`custom_samplers`); görünüş bozulmadığı için dokunulmadı (gölgelendirici değişikliği görsel onay ister).
- S3 ŞÜPHELİ Lyra meteor kanalı ölümde kapanmıyor, duraklıyor ve kalkınca sürüyor (öbür yetenekler gibi); kanal görseli süresi boyunca cesedin üstünde oynayabilir.

## KULLANICI KARARI
- Satıcı güvenli bölgesindeyken süren yetenekler (örn. Freya ışını) ve yerleştirilmiş nesneler (ağaç, totem, mermi) yaratıklara hasar vermeye devam ediyor; yaratıklar ise bölgedeki oyuncuyu hedefleyemiyor. Bölgeye girince süren yetenek kapansın mı?
- Çanta (masaüstü) "SAT" tek tıkla satıyor ve ayrıntı paneli aynı yerde sıradaki eşyayla yeniden kuruluyor: hızlı çift tık iki şey satabilir. Onay adımı ya da kısa kilit istenir mi?
- Bram'ın `ride_` (Hazel süpürgesine binme) klipleri yok, `idle_` oynuyor.
- `spiritual_skills.gd` ve birkaç yetenek var olmayan ses dosyalarını gösteriyor (`assets/audio/spiritual/` boş, `matthew_haste.wav`, `matthew_fox_impact.wav`, `storm/charge.wav`, `gun/shell_tink.wav`); kod korumalı olduğu için sessiz. Bilerek mi?

## DEVİR
- KOL C `tools/buyuk_test/buyuk_test.gd`: oyuncu artık ev kubbesinin içinde doğuyor (ev savunması), `ch` / `cw` / `wt` kipleri 0 hasar ölçüyor ve yetenek basılmıyor; kip "temiz" görünüyor ama hiçbir şey sınamıyor. Öneri: `_boot` sonunda oyuncuyu kubbe dışına ışınla (`HouseSiege.sheltered`). KOL B denetimleri scratchpad kopyasıyla koşuldu.
- KOL C `tools/buyuk_test/buyuk_test.gd:14` `CHARS_ALL` 16 ve 17'yi içermiyor.
- KOL C `scripts/oakley_tree.gd:485` `_root_wave`: `HouseSiege.muted(caster, self)` silinmiş `caster` ile betik hatası verir (KODDAN; gerçek oyunda yalnız sahne değişiminde mümkün, S3). Öneri: `is_instance_valid(caster)` yoksa dön.
- KOL A `scripts/remote_player.gd` (~2682-2702, ~2766): `create_timer(...).timeout` lambdaları sahne / ikon yakalıyor (ŞÜPHELİ, zararsız günlük gürültüsü olabilir).

## Bakılmayan alanlar
- Çok oyunculu görünürlük (yetenek FX / animasyonunun öbür istemcide çıkması) iki pencereyle denenmedi; kalıp 7 yalnız KOL B dosyalarındaki RPC (hiç yok) ve görsel yer nesneleri için tarandı.
- Exe'ye özgü davranış (kalıp 9) yalnız durağan tarandı (kayıtlı yollar, dışa aktarma süzgeçleri, assert yok); dışa aktarılmış exe koşulmadı.
- Mobil arayüz yolları (`_refresh_weapons` eski imzası efsun verisi içermiyor, S3, yalnız mobil) sınanmadı.
