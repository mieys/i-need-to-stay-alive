# KOL C raporu (yaratıklar, haritalar, kale, görevler, dükkanlar, dil)

Durum: TAMAMLANDI (2026-12-23).

## Özet
Düzeltilen: 1 S1, 5 S2, 14 S3; her biri testli (app_icon ve araçlar hariç). En önemlileri: yaratık silinince kaya / asit / ev kubbesi betik hatası, Kale haritasında zaferden sonra devam edilememesi, sözleşme ilerlemesinin bozuk kayıttan sonra sıfırlanması, online "Ana menü" beklerken Esc ile ayrılmanın kaybolması. Son ilgili paket: 75 test dosyası, 763 test, 0 düşen.

## Düzeltilenler
| # | Önem / kanıt | Dosya:satır | Neden | Düzeltme | Test |
|---|---|---|---|---|---|
| 1 | S1 KESİN | `scripts/creature_boulder.gd:24,76,128` | Atan yaratık kaya havadayken silinince `spawn_world_fx`'e silinmiş düğüm gidiyor: `SCRIPT ERROR ... previously freed` (kalabalık koşusunda görüldü; madde 879 türü, exe'de çökme riski) | Atıcısı silinmişse çarpma doğmaz (ölü ama silinmemiş atıcıyla aynı davranış); istemci görseli değişmez | `tests/test_fx_source_freed.gd` |
| 2 | S2 KESİN | `scripts/creature_shot.gd:217` | Asit tükürüğünde aynı hata; `_break()` çalışmadığından mermi havada asılı kalıp her karede hata basıyor | Silinmiş kaynak yerine `null`; göl yine düşer | aynı dosya |
| 2b | S2 KESİN | `scripts/house_siege.gd:607` (`guards`), `scripts/enemy_abilities.gd:1440` | Atanı silinmiş mermi/asit ev kubbesindeki oyuncuya değince `is` silinmiş düğümde hata veriyor (`Left operand of 'is' is a previously freed instance`, bataklık ve kış haritalarında başsız taramada her tikte): kubbe korumuyor, hasar geçiyor | Önce `is_instance_valid`, sonra `is` | `tests/test_fx_source_freed.gd::test_dome_still_protects_after_the_attacker_is_freed` |
| 2c | S3 KESİN | `scripts/oakley_tree.gd` (`_on_root_arrive`, `_targetable`) | Kök düşmana varmadan düşman silinirse betik hatası | Parametre `Variant`, önce geçerlilik denetimi | `test_fx_source_freed.gd::test_vine_tree_root_arriving_on_a_freed_enemy_is_quiet` |
| 2d | S3 KESİN | `scripts/pumpkin_boss.gd` (`_fire_one`, `_valid_target`) | Salvo sürerken hedef oyuncu silinirse (oyundan çıkan) kalan ateş topları atılmıyor + betik hatası | `Variant` parametre | `...::test_pumpkin_salvo_keeps_firing_after_its_target_is_freed` |
| 2e | S3 KESİN | `scripts/melee_swing_sound.gd` (`_play_one`) | Gecikmeli savuruş sesi, ses düğümü silinince betik hatası | `Variant` parametre | `...::test_weapon_swing_sound_delay_survives_a_freed_player` |
| 2f | S2 KESİN | `scripts/enemy_spawner.gd` (`_check_victory`, `_check_final_minotaur`) | Kale haritasında zaferden sonra "Devam" denince ölü final boss yüzünden zafer hemen yeniden açılıyor, dalgalar duruyor: sonsuza devam edilemiyor (tam akış koşusunda da düşman 0'da kaldı). Host devrinde final boss da yeniden doğuyordu | `GameManager.victory_reached` iken ikisi de çalışmaz | `test_kale_dalgalari.gd` (`test_castle_fall_then_waves_resume`, `test_new_host_after_continue_does_not_raise_victory_again`) + başsız iki_ada |
| 2g | S2 KESİN (KOL A devri) | `scripts/contracts.gd load_all` | Bozuk kayıt `.bak`'tan okunuyor ama geri yazılmıyor: sonraki açılışta sözleşme ilerlemesi 0 | `restored` ise `_save` | `test_contracts.gd::test_progress_restored_from_backup_is_written_back` |
| 2h | S2 KESİN (KOL A devri) | `scripts/pause_menu.gd _on_menu` | Online'da "Ana menü" kayıt gönderimini beklerken Esc / Devam menüyü siliyor: ayrılma yarıda kalıyor ve `main._leaving_to_menu` takılı kaldığı için ölüm ekranındaki Ana Menü de çalışmıyor | Ayrılmayı sahne yürütür (`main._on_death_overlay_menu_pressed`) | `test_pause_exit_confirm.gd::test_leaving_is_run_by_the_scene_so_closing_the_menu_cannot_lose_it` |
| 2i | S3 KESİN (KOL A devri) | `scripts/progress_reset.gd` | Sıfırlamadan sonra artan `.tmp` eski ilerlemeyi geri getiriyor (`.bak` de eski kalıyor) | `.tmp` ve `.bak` de kaldırılır; yalnız `.tmp` varsa `.sifirlama_oncesi` olur | `tests/test_progress_reset.gd` (yeni) |
| 2j | S3 KESİN (KOL A devri) | `scripts/mission_player_copy.gd _spawn_beam_fx` | Kendini silen ışın FX'i için zamanlayıcı lambdası her atışta "Lambda capture at index 0 was freed" basıyor (kopyanı öldür görevi) | `weakref` | `test_deferred_freed_nodes.gd::test_beam_cleanup_timer_is_quiet_when_the_beam_freed_itself` |
| 2k | S3 KESİN | `scripts/kardes_boss.gd` (`_begin_fireballs`, `_begin_bolts`) | Gecikmeli atışlar ayrılan oyuncuyu yakalıyor: aynı hata (davranış doğruydu) | `weakref` | `...::test_delayed_boss_shots_are_quiet_when_the_target_left` |
| 2l | S3 KESİN (KOL A devri) | `scripts/remote_player.gd` (yay germe zamanlayıcısı) | Ateşten 0,1 sn içinde uzak oyuncunun silahları yeniden kurulursa iki "Lambda capture ... was freed" | `weakref` | `test_deferred_freed_nodes.gd` (`..._rebuilt`, `..._without_a_held_arrow...`) |
| 2m | S3 KESİN (KOL B devri) | `scripts/character_showcase.gd` `_clear_stage`, `_bind_late` | Ekrandan çıkarken "Parent node is busy" hatası; geç bağlanacak katman silinince ertelenen çağrı hatası | ağaçtan çıkarken `remove_child` atlanır (yalnız `queue_free`); parametre `Variant` | `test_deferred_freed_nodes.gd` (`test_showcase_*`, 2 test) |
| 3 | S3 KESİN | `scripts/vision_fog.gd:540` | `_manage_fx.call_deferred(item)` tipli parametre; FX aynı karede silinince motor hatası (koşu başına 150-210 satır) | Parametre `Variant` | `tests/test_deferred_freed_nodes.gd` |
| 4 | S3 KESİN | `scripts/atmosphere.gd:432`, `scripts/ui_anim.gd:268` | Aynı ertelenen tipli parametre kalıbı | `Variant` | aynı dosya |
| 5 | S3 KESİN | `scripts/damla_islatma.gd:136-145` | Uçan damlanın lambdaları yaratığı yakalıyor; yaratık silinince her karede "Lambda capture ... was freed" | `weakref` | aynı dosya |
| 6 | S3 KESİN | `scripts/menu_character_preview.gd:103` | Dışa aktarılmış oyunda kaynak png yok, her ölçümde "Error opening file" | `FileAccess.file_exists` koruması | `tests/test_preview_image_export.gd` |
| 6b | S3 KESİN | `scripts/chest_menu.gd` `_on_al_pressed` / `_on_sat_pressed` | Sandık kapanırken (aynı karede ikinci tık) düğme yeniden işliyor: altın iki kez ödeniyor / eşya iki kez veriliyor (yalnız takılan karede olur) | `is_queued_for_deletion()` koruması | `tests/test_chest_single_choice.gd` |
| 7 | S3 KESİN | `assets/app_icon.png` | Silinmişti, `project.godot` hâlâ gösteriyordu | `.ico`'nun 256 karesinden geri üretildi (`.import`'u editör üretecek) | yok (dosya) |
| 8 | Araç | `tools/buyuk_test/run.ps1` | Eski Godot yolu: hiç koşmuyordu | `.ziva` yolu yedek | koşularla doğrulandı |

## Tabanda düşen testler (`taban.txt`: 437 dosya, 6 düşen, 6 kararsız)
| Test | Karar | Yapılan |
|---|---|---|
| `test_boot_screen::test_boot_order_list_is_current` | GERÇEK eksik (başka oturumun eklediği 5 `sekme` sesi açılış listesinde yoktu; liste eskirse açılış kilitlenebilir, madde 1312) | `tools/gen_boot_order_list.gd` koşuldu (yalnız bu 5 satır eklendi) |
| `test_cast_root::test_oakley_hold_...` | ESKİ beklenti (madde 1444: E tutulurken Q/R/ruhani açık) | `tests/test_cast_root.gd:258` güncellendi |
| `test_tip_key_labels::test_tips_show_gamepad_buttons` | ORTAM: kullanıcının kendi kumanda ataması test klasörüne kopyalanıyor | test varsayılan düğmeleri bellekte kurup geri alıyor (beklenti aynı) |
| `test_house_siege::test_focus_pose_clips_...` | GERÇEK ama sanat eksiği: Demirci'de `odak_` klibi yok (oyunda duruş değişmiyor, hata basmıyor; `player.gd` `has_animation` korumalı) | KULLANICI KARARI (madde 1442) |
| `test_skill_short_desc::test_skill_rows_fit_in_every_language` | GERÇEK: 8 dilde kısa metin taşıyor (metin kısaltma = üslup) | KULLANICI KARARI (madde 1442) |
| `test_soul_shop_passive::test_character_detail_full_text_fits` | GERÇEK: Matthew R açıklaması 14 px kayıyor (metin kısaltma) | KULLANICI KARARI (madde 1442) |
| kararsız: kis_ada, pompali, run_records, world_map, character_size | `sekme` wav henüz içe aktarılmamışken yüklenmişti (geçici) | yok |
| kararsız: `test_lobby_rooms` | KOL A alanı | yok |

## KULLANICI KARARI
- Demirci (Bram) için `odak_` animasyonu (sanat).
- Uzun yetenek metinleri: 8 dilde kısa metinler; Matthew R / Morgana Q / Freya E uzun açıklaması Ruh Mağazası kuyusuna sığmıyor.
- Çeviri eksikleri: de 426, es/fr/it/pl/pt/ru 459, zh 465 msgid Türkçe görünüyor (en tam).

## DEVİR
Açık devir yok. KOL B'ye yazdığım `inventory_panel.gd:1335` KOL B tarafından düzeltilmiş; `character_showcase.gd` 2m'de düzeltildi. Aşağıdaki ikisi "Düzeltilmeyenler" altında:
- ŞÜPHELİ S3 `scripts/gold_reward_fx.gd _ensure`: `add_child` başarısız olursa ağaçta olmayan düğüm `_inst`'e yazılıp yetim kalıyor. Yalnız sandık açılış animasyonu bitmeden kapanırsa (denetim sürücüsünde oldu; oyunda böyle bir yol bulamadım).
- ŞÜPHELİ S3 `scripts/network_manager.gd try_buy_revive`: host 3 sn'den geç yanıtlarsa istemci altın ödemeden diriltme kalbi alabilir. Gecikme yeniden üretilmedi.

## Koşulan denetimler ve sonuçları
- Çeviri taraması: 9 `.po`'da `%s/%d/%%/{}` uyuşmazlığı yok.
- Kod biçim taraması (862 betik): tek gerçek bulgu `inventory_panel.gd:1335`.
- `buyuk_test`: esc (tüm durumlar beklenen), dukkan, menu_donus, crowd (kaya hatası bulundu), uzun (çöl; sis hatası bulundu, yarıda durduruldu).
- Hızlandırılmış tam akış sürücüsü (scratchpad, depo dışı; görev, dükkan, ev, sandık, seviye, ESC, ölüm, menüye dönüş): çöl adası 2 tur, `dort_kose` 1 tur, `iki_ada` (Kale) 1 tur; boss + oyuncu aynı karede ölüm dahil. Takılı duraklama yok, `SCRIPT ERROR` yok.

- Başsız yaratık taraması (scratchpad `fuzz.gd`): çöl adası kademe 1-10, her kademenin yaratıkları + elitleri + boss (underground1, medusa1) yetenek kullanırken öldürüldü: oyun hatası yok (tek satır `fx_warmup.gd` başsız gölgelendirici uyarısı).

- Başsız yaratık taraması beş haritada (`dort_kose`, `col_ada`, `bataklik_ada`, `kis_ada`, `iki_ada`), kademe 1-10: kubbe hatası (2b) bu taramada çıktı; düzeltmeden sonra bataklık ve Kale yeniden koşuldu, yalnız `fx_warmup.gd` gölgelendirici uyarısı kaldı.
- `buyuk_test crowd` düzeltmelerden sonra yeniden: 15 kademe + bosslar, kaya hatası yok.
- Tam akış: bataklık ve kış haritalarında kademe 10, `dort_kose`/kış zafer + sonsuz mod; dört ölüm biçimi (boss ile aynı karede, görev sürerken, evde, düz) -> ölüm ekranı ve menüye dönüş.
- MP: ağ katmanı dışındaki `any_peer` RPC'lerinin hepsinde gönderen / yetki denetimi var (betikle tarandı).
- Düzeltmelerin ardından ilgili 46 test dosyası: 519 test, 1 düşen (bilinen Demirci `odak_` sanat eksiği).

## Düzeltilmeyenler
- S3 KODDAN `scripts/weapon_shop_screen.gd:1126`: "yeşil / mavi / mor / kırmızı" `Loc.t` dışında (silah dükkanı ekranı; çevirisi 9 dile girmeli, dokunulmadı).
- ŞÜPHELİ: ağaç duraklamışken oyuncu ölürse ev baskını sahnesi (`PROCESS_MODE_PAUSABLE`) donuk kalır. Yalnız sürücü `die()`'yi duraklamışken çağırınca oldu; oyunda duraklamışken hasar veren bir yol bulamadım.

- KOL A devirleri: `contracts.gd`, `pause_menu.gd` Esc, `progress_reset.gd` doğrulandı ve düzeltildi (2g-2i); `menu_character_preview.gd` zaten düzeltilmişti (#6, `test_preview_image_export.gd`).
- "Lambda capture ... was freed": yaratık / boss / görev dosyalarındaki zamanlı lambdalar tarandı; bulunan üç kaynak düzeltildi (#5, 2j, 2k). KOL A'nın `sync` koşusundaki host'ta 15 hata bu ağaçta 5 koşuda (yalıtılmış APPDATA, hata yakalayıcılı) yeniden üretilemedi (hepsi 0). Kalan, sahne değişiminde bir kez yazabilecek küçük adaylar: `weather_storm.gd:179`, `babaanne_npc.gd:1099`, `enemy.gd` ganimet kuyruğu (korumalı, yalnız günlük satırı).
- Kale zafer + devam düzeltmesi tam akışta doğrulandı (devamdan sonra ~200 düşman; öncesinde 0-12).

- KOL B devri `oakley_tree.gd:485`: hata YENİDEN ÜRETİLEMEDİ. `_root_wave` yalnız `not is_cosmetic()` iken çağrılıyor ve silinmiş `caster == null` doğru döndüğü için silinmiş kaster'lı ağaç kök atmıyor (`test_fx_source_freed.gd::test_vine_tree_with_a_freed_caster_stays_quiet`). Kod değiştirilmedi.
- KOL A devri `remote_player.gd ~2682-2702` (mızrak / kalkan zamanlayıcıları): lambdalar kukla oyuncuya bağlı; sahne düğümü ondan önce silinmiyor, değiştirilmedi.
- KOL B devri `tools/buyuk_test/buyuk_test.gd`: `_boot` sonunda oyuncu kubbe dışına taşınıyor, `CHARS_ALL`'a 16 ve 17 eklendi, `uzun` kipi Babaanne'yi ayakta tutuyor ve `bitti=` yazıyor. Daha önceki `crowd` / `uzun` / `dukkan` / `esc` koşularım kubbe içinde yapılmıştı; `crowd` (15 kademe + bosslar, betik hatası 0) ve `uzun` (bataklık, 1601 oyun sn, betik hatası 0) yeniden koşuldu. `esc` / `dukkan` / `menu_donus` kubbeden bağımsız menü denetimleri, yeniden koşulmadı. `uzun`'da tek sağ kalan eski kademe düşmanı yeni dalgayı 90 gerçek sn'ye kadar bekletiyor (`GATE_MAX_WAIT_MSEC`, tasarım; 6x hızda uzun görünür). Düzeltilmiş kiple `ch` 3 karakterde hasar ölçtü ve yetenek bastı (Freya'nın 3 yüklü camı `skill2_state`'i değiştirmediği için `ready` görünmesi normal).

- Ekonomi (kod okuması + test): pazar `block_reason` (altın dahil), yeniden çevirme altın denetimi, tüccar al / sat ve iki basışlı satış, dirilme kalbi (`heart_buy_pending`, altın, tavan), seviye kartında çift seçim (`_has_chosen`), dolu yuvada sandık "AL" kapalı. Bulunan tek açık 6b.
- Koşular arası sızıntı: `GameManager.reset()` + `static var` taraması, menüye dönüş sonrası düğüm sayısı sabit; sızıntı bulunmadı.
- Exe farkı: `res://` listeleme / `OS.is_debug_build` taraması; bulunanlar #6 ve #7.

## Değiştirilen dosyalar
- Kod: `scripts/` creature_boulder, creature_shot, house_siege, enemy_abilities, enemy_spawner, oakley_tree, pumpkin_boss, melee_swing_sound, contracts, pause_menu, character_showcase, progress_reset, mission_player_copy, kardes_boss, remote_player, vision_fog, atmosphere, ui_anim, damla_islatma, menu_character_preview, chest_menu, boot_order_list (üretilmiş).
- Test: test_fx_source_freed, test_deferred_freed_nodes, test_preview_image_export, test_chest_single_choice, test_progress_reset (yeni); test_cast_root, test_tip_key_labels, test_contracts, test_pause_exit_confirm, test_kale_dalgalari (güncellendi).
- Diğer: `assets/app_icon.png`, `tools/buyuk_test/run.ps1`, `tools/buyuk_test/buyuk_test.gd`, bu rapor.

## Bakılmayan alanlar
- İki gerçek oyuncuyla gerçek pencerede MP; `mp_audit` kipleri KOL A'da (yalnız `sync` yeniden koşuldu). Bu işteki MP düzeltmeleri (2h, 2l, 2d, 2k) tek süreçte testle doğrulandı.
- Export alınmış exe.
- C++ `enemy_world` okunmadı / derlenmedi; yalnız davranışı koşularla görüldü.
- HUD dosyaları ve HUD testleri (başka oturum); Android / mobil; kumandayla arayüz akışı.
- Zindan (`dungeon/`) ve PvP oynanışı koşulmadı (yalnız RPC ve biçim taraması).
- Kale dışı haritalarda sonsuz mod yalnız 1. kat; sonsuz boss dalgası (3. kat) koşulmadı.
- FPS ölçülmedi.
