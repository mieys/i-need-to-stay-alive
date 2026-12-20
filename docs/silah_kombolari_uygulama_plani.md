# Silah kombinasyonları: uygulama planı ve devir notu (2026-12-11)

Bu dosya Faz 2 ve Faz 3'ü başka bir oturum ya da hesap sürdürebilsin diye yazıldı. Tasarımın kendisi:
- `docs/silah_kombolari.md`: 210 çift (Kalıcı 140 / Etkileşim 46 / Aralıklı 24) ve "Genel kurallar" bölümü. KAYNAK BUDUR.
- `docs/silah_stat_havuzu.md`: stat kartları (Faz 1'de koda geçti).
- Notlar: `docs/notlar/madde_161-170.md` madde 1147 (tasarım) ve madde 1154 (Faz 1 kodu).
- Claude Sheet "Silah kombinasyonları" ilk hesapta duruyor; md dosyalarıyla aynı içerik. Başka hesaptan açılamaz, md yeterli.

## Kullanıcı kararları (değiştirme)
1. Kombo yalnız oyuncunun KENDİ silahlarıyla kurulur. Co-op arkadaşının silahı çifti tamamlamaz.
2. Ekranda kombo adı ya da küçük yazı ASLA çıkmaz (ilk etkinleşmede bile). Kombo kendini efektiyle belli eder.
3. Talon Ayna Formu: kombolar yalnız asıl 3 silahtan sayılır, ayna kopyaları çift kurmaz.
4. Gökkuşağı'nın "saçılma" mekaniği yok (tek ışın + kamaşma). #15 Prizma ve #101 Renk Zehri ışın davranışına çevrilir (ör. ışının vurduğu hatta / ışın tikinde), saçılma yazılmaz.
5. Efektler piksel sanatına uygun olacak (1 sanat px = 3 ekran px, dither YOK, `docs/stil_rehberi.md`, hafızadaki FX kuralları). Faz 1'de kaldırılan geliştirmelerin efekt/davranış kodları kombolarda yeniden kullanılabilir (aşağıdaki liste).
6. Cila dönemi: kullanıcı bu işi bilerek istedi; başka yeni özellik önerme.

## Denge kuralları (`docs/silah_kombolari.md` genel kurallar, özet)
- Kombo seviyesi Sv1-Sv3: her kombo geliştirme kartı taban değerin +%50'si, Sv3 = 2 kat. İhtimal, adet, bekleme sabit kalır; yalnız adet ya da ihtimal veren kombolarda Sv3'te +1 adet ya da x1,5 ihtimal.
- Ortak tavan: aynı stata kart statı + kombo statı birlikte en çok kart tavanının 2 katı.
- Kalabalık sınırı: düşman başına beklemeli Etkileşim alan etkileri toplamda saniyede en çok 4 kez tetiklenir.
- Saldırı / atış hızı bonusları (kombo, kart, kademe) silahın TOPLAM hızını ayrı çarpan olarak çarpar (`weapon._effective_fire_wait` sonunda, `enchant_haste_value` gibi); taban yüzdeye eklenmez. Doldurma hariç.
- Stat tipi kombolar iki silaha da verir; özellik aktaranlar tek taraflı kalabilir.
- Denge sabiti değişince: tüm depoda kopyasını ara, açıklama metinlerini güncelle, `scripts/balance_log.gd BALANCE_REV`'i artır (şu an 299).

## Faz 1 (BİTTİ, madde 1154)
- `scripts/weapon_traits/weapon_traits.gd`: `STAT_POOL`, `STAT_DEFAULTS`, `stat_pool()`, `stat_def()`. DEFS'te `upgrades`/`final` yok.
- `scripts/enchant_defs.gd`: kayıt `{id, ups, final, plus, picks}`; `resolve` base + picks; `roll_stat_options`, `stat_units`, `stat_left`, `pool_open`, `stat_line`, `card_count`, `STEP_CARDS`.
- `scripts/weapon_shop_logic.gd`: `buy_wupgrade` / `buy_wplus` -> `queue_stat_pick` -> `player.open_weapon_stat_pick` -> `main.show_weapon_stat_picker` (`EnchantScreen.preset_choices`, kart türü "wstat"). `player.apply_enchant_choice` "wstat" dalı.
- Oyun penceresinde ve iki pencerede (host olmayan oyuncu) HENÜZ izlenmedi: Faz 2'ye başlamadan bir kez bak.

## Faz 2: kombo altyapısı + ilk ~30 kombo + MP (BİTTİ, madde 1155, 2026-12-11)
Durum: altyapı ve 33 kombo kodlu (`weapon_combos.gd FX`), testler `tests/test_weapon_combos.gd`. Ayrıntı ve sapmalar (Erime'de "donma biter" yok) madde 1155'te. Oyun penceresinde / iki pencerede henüz izlenmedi.
Yeni kombo eklemek: `FX`'e `n: {...}` satırı yaz (yapı taşları madde 1155); yeni yapı taşı gerekiyorsa `weapon_combo_runtime.gd`. Kombo seviyesi `rows_for(wk, keys, levels)` ile gelir (Faz 3: `GameManager`'da kombo seviyesi kaydı + `player.weapon_combo_keys` yanına seviye).
Aşağısı ilk plan:
1. Veri tablosu: `scripts/weapon_combos.gd` (öneri). Anahtar = sıralı silah çifti ("dagger|fire_staff"), değer = tür (kalici/etkilesim/aralikli), Sv1 değerleri, hangi silaha ne verdiği, FX anahtarı. Satırlar `docs/silah_kombolari.md`'den; numaralar (#N) dokümanla aynı kalsın.
2. Etkin kombo hesabı: oyuncunun yerel `GameManager.owned_weapons` listesinden (yalnız asıl 3 yuva; Ayna Formu kopyalarını say-MA, `player.gd MAX_OWNED_WEAPONS` ve ayna formu kodunu kontrol et). Silah alındığında/satıldığında yeniden hesapla ve ilgili silahlara `set_enchant` ile yeniden uygula. Arkadaşın silahları bu listede olmadığı için karar 1 kendiliğinden sağlanır; RemotePlayer kuklasında hesaplama YAPMA.
3. Uygulama yolu (önerilen yapı taşları, dokümandaki satırlara göre gözden geçir):
   - Stat ekleme: kombo statlarını `EnchantDefs.resolve` sonrasında stats sözlüğüne ekle (ortak tavanı burada uygula).
   - Özellik aktarma: bir silahın vuruşuna diğerinin durumunu ekleme (yanma, zehir, yavaşlatma, kanama... `enchant_behavior.apply_*_to`).
   - Koşullu hasar: hedefte diğer silahın durumu varsa çarpan (`enchant_behavior.modify_damage` zinciri).
   - Etkileşim tetiği: isabette koşul + düşman başına bekleme + kalabalık sınırı (saniyede 4).
   - Aralıklı: N saniyede / N isabette bir tetik (`enchant_behavior._process` / `every()`).
   - Ölümde tetik: öldürme anında etki.
   - Mermi / ışın değiştirici: delme, sekme, ışın tiki (Prizma ve Renk Zehri burada, ışın davranışıyla).
4. MP: efekt kasterde üretilir, diğer istemcilere ayrıca gider (`NetworkManager.broadcast_player_vfx` match dalı ya da `player._play_and_broadcast_skill_fx`). Host'tan gelmesi gereken RPC'de `if not _from_host(): return`. Hasar host yetkisinde mevcut silah yolundan geçsin. Yeni animasyon adı karakterin `SpriteFrames`'ine de eklenir.
5. Çalışma zamanında `load()` edilen yeni FX varsa `tools/gen_fx_warmup_list.ps1` ile ısınma listesini yenile.
6. Her etkin kombo bir "BU OYUNDA" sayacına beslensin (hafıza: ability benefit counters), yazı açılır pencere yok.
7. Testler: yeni `tests/test_weapon_combos.gd` (tablo şekli 210 satır, çift simetrisi, yalnız kendi silahları, ayna formu, ortak tavan, kalabalık sınırı, örnek kombolar gerçek silahla). Yalnız ilgili dosyaları `-Filter` ile koş, iki test koşusunu aynı anda başlatma.

## Faz 3: kalan kombolar + kombo geliştirme kartları + arayüz
- Kalan ~180 kombo.
- Kombo geliştirme kartı (Sv1 -> Sv3): level pazarında ayrı kart türü; seçim ekranı Faz 1'deki `EnchantScreen.preset_choices` ile aynı yoldan olabilir.
- Arayüz: envanter ayrıntısında etkin kombolar (yazı açılır penceresi değil, panel satırı). Yeni panel `GameManager.register_blocking_panel`.
- Çeviri: `python -I tools/dil/dil_cikar.py` sonra en.po (test_localization DONE_FILES).

## Yeniden kullanılabilir eski geliştirme kodları (Faz 1'de karttan çıktı, kod duruyor)
Davranışlar stats anahtarıyla canlı okunur; kombo o anahtarı stats'a koyunca çalışır. Testleri `tests/legacy_trait_ups.gd` (`Legacy.apply/resolve`) üzerinden sürüyor.
- Buz Asası: `blast_freeze_dur`, `frozen_vuln`, `freeze_lockout` (donma, `buz_donma_*` sayfaları).
- Çakram: `rico_slow`, `mill_dur/mill_tick/mill_ap/mill_radius` (çelik değirmen).
- Sihirli Küre: `tc_every` (mühür), `km_pct` (zayıflatma).
- Ateş Asası: `heat` (ısınma).
- Mızrak: `cirit_vuln`, `cirit_skewer` (şiş).
- Makineli: `hot_dmg`, `hot_pierce`, `ramp_floor_mult`.
- Gökkuşağı: `beam_pierce` (ışın deler), `dz_burst`, `dz_vuln`.
- Kalkan: `siper_heavy`, `siper_slow`, `siper_wall`.
- Arcane: `echo_repeat`, `echo_stun`.
- Pompalı: `full_every`, `push`. Arbalet: `bal_stun`, `bal_second`. Zehir: `leap_count`.
Eski sayıların tamamı `tests/legacy_trait_ups.gd` içinde.

## Tuzaklar
- `EnchantDefs.get_def(id)` önce özellik tablosuna bakar; `delici_mermi` hem eski efsun hem özellik adı.
- Alev boyu piksel çizimle sabit (`flamethrower_shape.gd`): boy uzatan kombo yazma.
- `yinyang` oyundaki adı "Sihirli Küre".
- Kod içine yorum yazılmaz; notlar `docs/notlar`'a.
- Kullanıcı Godot editörünü açık tutabilir; açık .tscn'i dışarıdan düzenleme.
- Bilinen, bu işten gelmeyen test hataları (2026-12-11): test_level_market (DEVAM ET tabela stili, karıştır ipucu), test_localization (başka işlerin çevrilmemiş metinleri), test_destiny_spray_follow (asa nişanı 22,5°).

## Faz 3 durumu (2026-12-12) - aşağıdaki "Kalan" listesi BİTTİ, bkz. "Faz 3 bitti" ve madde 1179

Bitti (test_weapon_combos.gd 15/15 geçiyor):
- `weapon_combo_runtime.gd` yeniden yazıldı: genel `_run` = `_gate` (hits any/prim/sec, need, near, min_victims, armed, every_n, chance, cd/per, max/win) + `_act` (~60 eylem: burn/poison/bleed/slow/stun/zap/blast/chain/shards/behind/bolt/slow_area/push/knock_group/fling/pull/outward/root/cross/thunder/embers/dazzle/rune/light/fragile/vuln/shatter/stun_area/doom/mark/tag/pop/amp/extend/spread/spread_from/execute/ammo/reload_bank/haste/next/counter/shield/heal/invuln/shot/ghost/crescent/flame_wave/rain/repeat/line_end/ghost_end/cone_blast/thaw/wave_sure).
- Spec anahtarları: `hit`, `dmg` (near/still/flat/need), `pair` (+need, by), `every` (sec + shield/heal/invuln/fireball/boom/prism/rail/double/split3, diğer k = "arm"), `death` (liste olabilir), `ev` [{w,e,k,...}], `tm` [{w,kind,need,pct}], `add` [{w,key,need|while+of, v (ölçekli) | chance}], `hurt` [{w,k:guard|touch|reflect}], `pierce` [{w,chance,count,pct}], `jump` [{need,from:src|t,pct}] (yıldırım zincir sıçraması), `look` (iz adı ya da Color).
- Olaylar: swing, thrust, bash, reload(on), apex, return, rico, explode, balista, cirit, cirit_hit, pulse, wave, wave_hit, dazzle, fan, burst, volley, yin_shield, fire. Kancalar weapon.gd + trait dosyaları + enchant_area blade + yinyang_book.
- Yeni stat: `aoe_share` (yakın dövüş AoE payı), `tight_cone`/`spark_rate`/`seis_chance`/`speed` (add ile). SCALED genişledi.
- enemy.gd: combo_pop/amp/extend/spread/thaw/execute elementleri. weapon_combo_state.gd: Variant işaret + win_ok/win_note.

Kalan:
1. `weapon_combos.gd` FX tablosuna eksik 177 satır (n listesi: FX'te olmayan her ROWS satırı) + #2'ye `"thaw": true`. Satır satır plan: oturum dökümü 7677c0ad (özet bölümü 5) ve docs/silah_kombolari.md.
   Tuzak: `counter` trait "attacks" doğrudan `attacks += 1` yapar; `every()` saldırı anında `attacks % n` baktığı için atlama yapabilir -> #145/#154/#201 için trait'e ayrı "bump" sayacı ekle.
   #122 = Çakram iki kez gidip döner (return'de armed boomerang shot), #160 = apex'te en yakına ışık %40, #199 = kamaşmışa `tight_cone` c 0.9 + need dazzled.
   #72 kalkan her tikte: biriktirip saniyede bir ver (shield "bank" henüz yok). #123 "ikinci hedef" (`second`) ve #113 "3. delişte" (`at_nth`) kapısı henüz yok.
2. Kombo geliştirme kartları Sv1-Sv3 (level pazarı, GameManager seviye deposu, rows_for levels), envanter satırı (ekran yazısı YOK).
3. MP denetimi, her FX satırı için biçim testi + silah başına gerçek test, madde + INDEX satırı, BALANCE_REV 300->301, gen_fx_warmup_list, dil_cikar + en.po.

## Faz 3 bitti (2026-12-12, madde 1179)
- FX tablosu 210/210 dolu; tüm kombolar `test_weapon_combos_all.gd` taramasıyla tetiklenip "BU OYUNDA" sayacına (`c:N`) yazıyor; silah başına gerçek yol testleri aynı dosyada.
- Kombo geliştirme kartı: level pazarı "combo" türü (Geliştirmeler bölümü, 3 parçacık, Sv1 -> Sv2 -> Sv3). Seviye `GameManager.combo_levels` (anahtar `str(n)`, kayıt/yükleme + koşu sıfırlama), `rows_for(..., GameManager.combo_levels)`; kart açıklaması `scripts/weapon_combo_text.gd`.
- Envanter silah ayrıntısında "KOMBO: ad (SvN)" + açıklama satırı (oyun içi ekran yazısı YOK).

## Faz 4: ince ayar (2026-12-12, madde 1181)
- 210 kombonun etkileri ve sayıları baştan yazıldı; bu belgedeki ve `docs/silah_kombolari.md`deki eski etki metinleri geçersiz. Tek kaynak: `scripts/weapon_combos.gd` (FX) + `scripts/weapon_combo_text.gd` (DESC).
