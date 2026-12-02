extends Node

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const MobileUI := preload("res://scripts/mobile_ui.gd")
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd") ## spend_shop_gold: Para indirimi sayacı
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd") ## anahtar türü = harita kimliği (madde 605)
## Hile koruması (2026-11-12): debug modu yalnız editörde, altın/parçacık korumalı sayı (bellek taraması), bütünlük bayrağı.
const SecurityGuardScript: GDScript = preload("res://scripts/security/security_guard.gd")
const ProtectedIntScript: GDScript = preload("res://scripts/security/protected_int.gd")

## "Body block" sınırının (bkz. enemy.gd PLAYER_BODY_RADIUS/_body_radius ve
## player.gd'nin karşılık gelen engelleme kodu) her iki tarafta da AYNI
## mesafeyi kullanması gerektiği için burada tek bir yerden tanımlanıyor.
## Kullanıcı bildirimi: "daha dokunmadan dokunmuşum gibi itiliyor yaratıklar"
## - gövde yarıçapları toplamı görsel temastan daha erken tetikleniyordu, bu
## çarpanla (1.0'dan) küçültülüp gerçek temasa yaklaştırıldı. İkinci bir
## kullanıcı bildirimi ("hala biraz fazla büyük, kolayca çarpışıyorlar") ile
## 0.72'den biraz daha küçültüldü. ÜÇÜNCÜ tur (kullanıcı isteği: "body
## blockları ufalt yoksa karakterler yaratıkların arasında sıkışıp ölüyor...
## bu kadar büyük olmasın") ile 0.62'den 0.48'e düşürüldü - bkz. player.gd
## PLAYER_BODY_RADIUS (16->12) ile birlikte, ikisi toplamda kalabalık bir
## yaratık grubunda oyuncuyu daha az sıkıştırır.
## DÖRDÜNCÜ tur (kullanıcı bildirimi 2026-09-25: "yaratıkların veya oyuncuların body blockları çok kalın, yaratıkların
## aralarından geçmek zor oluyor") - 0.48 -> 0.36 (%25 ince). İki orta boy yaratık (yarıçap 20) arasındaki boşluk
## (enemy.gd ENEMY_SEPARATION_SCALE ile ~32 birim) eskiden oyuncunun ihtiyacına (2 x 0.48 x 31.4 = ~30) neredeyse
## eşitti - araya ancak kıl payı sığılıyordu; artık ~23 yetiyor. Oyuncu-oyuncu engeli de (player.gd
## _block_movement_into_players) aynı sabiti kullanır. Ayrıca bkz. player.gd PLAYER_PUSH_ENEMY_RATIO.
const BODY_BLOCK_SCALE := 0.36

## Kullanıcı isteği: "can çalma, alan hasarı veren eşyalarda %33 geçerli
## olsun" - GLOBAL kapsamda (eşyalar + karakter pasifleri/yetenekleri +
## silahlar, hepsi) uygulanıyor. player.gd VE weapon.gd'deki TÜM can
## çalma hesaplarının (on_damage_dealt, _apply_weapon_lifesteal, _buyucu_on_kill)
## çarptığı TEK ortak sabit - BODY_BLOCK_SCALE ile aynı sebepten burada:
## birden fazla dosyada aynı sayı elle kopyalanırsa biri güncellenirken
## diğeri unutulabilir. SADECE can emmeyi etkiler, hasarı DEĞİL.
## DÜZELTME (kullanıcı isteği 2026-09-24): eskiden yanında bir AOE_DAMAGE_EFFECTIVENESS (0.33) daha vardı ve
## yakın dövüş sıçrama HASARINI da %33'e indiriyordu - istenmemişti, kaldırıldı (bkz. weapon.gd melee AoE).
const LIFESTEAL_EFFECTIVENESS := 0.33
## Can çalma tetiklenince yenilenen can (isabet başına %X ihtimalle). 2026-10-11 (kullanıcı: "can çalma bundan sonra 1 can yerine 2 can
## versin"): 1 -> 2. player.gd on_damage_dealt (+ Kan Ağlayan'ın kalkana yazdığı) bunu okur.
const LIFESTEAL_HEAL := 1.0 ## 2026-10-11 (sonra): 2 çok güçlü bulundu, 1'e döndü (kullanıcı: "1 can vermeye devam etsin"). 2026-10-23: yanlış anlaşılma yüzünden 1,5 denendi, kullanıcı istemedi -> 1'e geri alındı.
## SALDIRI HIZI ÜST SINIRI + TAŞMA (kullanıcı isteği 2026-10-11): toplam saldırı hızı bonusu en çok %600 (aralık çarpanı >= 1/7). Tarihçe: 2026-10-20 BALANCE_REV 95: %600 -> %450 (kayıtlarda Elara %498, Matthew %413); 2026-11-07 BALANCE_REV 116 (kullanıcı): %450 -> %600, birlikte Çılgın Tetik / Adrenalin kartı %12 -> %9 (iki kart yığını ham hızı %779'a çıkarıyordu); sınırı aşan her 1
## puan canlı olarak 0.5 saldırı gücüne dönüşür (kalıcı değil - bkz. player.gd _sync_attack_speed_overflow_ap). player.gd + weapon.gd okur (TEK kaynak).
const ATTACK_SPEED_CAP_PERCENT := 600.0
const ATTACK_SPEED_OVERFLOW_AP_PER_PERCENT := 0.5
## TÜM SİLAHLARIN saldırı hızı çarpanı (kullanıcı isteği 2026-10-17: "tüm silahların saldırı hızını %30 azalt"): atış aralığı / 0.7 (= her silah %30 yavaş).
## weapon.gd _effective_fire_wait en SON adımda uygular (kart/eşya/pasif/üst sınır sonrası, yani gösterilen "Saldırı Hızı %" değişmez, silahlar o orana göre yavaş vurur).
## Işın/alev tiki ve yay çekilişi aynı fonksiyondan/oranlardan geldiği için kendiliğinden yavaşlar; kopya görevi silahları (mission_player_copy.gd) da okur.
const WEAPON_ATTACK_SPEED_MULT := 0.7

var game_time: float = 0.0
var is_game_over: bool = false

## KOŞU DURUMU (kullanıcı isteği 2026-10-05: zafer + sonsuz mod + koşu sonu istatistik/rekor). Hepsi koşu başında reset()'te sıfırlanır.
## victory_reached / endless_*: NetworkManager.broadcast_victory / broadcast_endless_* RPC'leri HER peer'de set eder (karar host'ta,
## bkz. enemy_spawner.gd). run_max_tier / run_kills: bu makinenin gördüğü en yüksek yaratık Kademesi (kademe bildirimi, bkz.
## main.gd _on_creature_tier_reached) ve KENDİ öldürmeleri (player.gd on_enemy_killed*). run_clock_origin: tek oyunculuda Main
## açıldığındaki game_time (karakter seçimi sırasında da aktığı için "Süre" oradan başlamasın; çok oyunculuda game_time zaten
## _rpc_start_game'de sıfırlanıyor, origin 0 kalır).
var victory_reached: bool = false
## Koşu teslimle bitti (madde 540; NetworkManager._apply_surrender): oyun bitti ekranı "TESLİM OLUNDU", balans kaydı end_reason "surrender",
## canlı karakter dokunulmaz + hareketsiz (player.gd take_damage / set_menu_input_locked).
var run_surrendered: bool = false
## BOSS SİSTEMİ ANAHTARI (kullanıcı 2026-10-08: "tüm bosslar elit yaratıkların yerine geçsin... yeni bossları sana sonradan atacağım"):
## false = Kademe bossları, Final (13'lü dalga), zafer penceresi ve sonsuzdaki boss dalgaları KAPALI; eski bosslar elit olarak çıkar
## (enemy_spawner.gd ELITE_BY_TIER). NOT (madde 597): bu bayrak artık enemy_spawner.gd tarafından OKUNMUYOR (eski 13 bosslu Final kalktı), yalnız endless_has_boss_waves() bakar. Yeni bosslar TEK TEK gelir: her biri
## enemy_spawner.gd NEW_BOSS_TIERS'a eklenir ve bu anahtar KAPALIYKEN de çalışır (2026-10-08: ilki Kademe 3 Minotaur'u, CLAUDE.md madde 40).
## Anahtar sadece TÜM yeni bosslar + Final hazır olunca true yapılıp BOSS_TIERS/FINAL_CREATURES onlarla doldurulur. Sabit ayar (ağdan
## gitmez, her peer'de aynı); testler eski boss akışını sınarken geçici true yapar.
var bosses_enabled: bool = false
## Sonsuz modda 3 katta bir boss dalgası (2026-10-18, madde 269): bosses_enabled kapalıyken de yeni 6 bossla (EndlessMath.WAVE_POOL). Kapatılırsa sonsuzda yine boss gelmez.
var endless_boss_waves: bool = true


## Sonsuzda boss dalgası var mı: eski 13'lü sistem (bosses_enabled) ya da yeni havuz (endless_boss_waves).
func endless_has_boss_waves() -> bool:
	return bosses_enabled or endless_boss_waves
var endless_active: bool = false
var endless_layer: int = 0 ## 0 = sonsuz mod değil; 1.. = şu anki kat
var run_max_tier: int = 1
var run_kills: int = 0
var run_clock_origin: float = 0.0
## HOST DEVRİ (bkz. NetworkManager "HOST DEVRİ" bloğu): koşu SÜRÜYOR ama sahne yeniden kuruluyor - eski Main bu koşuyu "bitti" diye
## kayda yazmasın (rekor/başarım çift sayılmasın). Yeni Main açılışında false'a döner (main.gd _ready).
var run_record_suppressed: bool = false
## Ruh Kıymığı bankası (bkz. meta_progress.gd bank_run): bu koşuda şimdiye kadar diske YAZILMIŞ süre/kademe/kat puanı + zafer ödülü verildi mi.
## Main'de değil burada: host devrinde Main yeniden kurulur, sayaç sıfırlanırsa aynı koşunun puanı ikinci kez verilirdi.
var run_shards_banked: int = 0
var run_victory_shards_given: bool = false
## HUD Ruh Kıymığı kulağı (hud_soul_tab.gd): bu koşuda diske yazılan TÜM kıymık (süre/kademe/kat + zafer + başarım) ve bankalanan puanın hangi
## kademe/kat/dakikaya kadar verildiği (kazancı "Kademe IV +8" / "Süre +2" diye parçalara ayırmak için). Host devrinde taşınır (NetworkManager).
signal run_shards_gained(amount: int, reason: String)
var run_shards_earned: int = 0
var run_shard_marks: Dictionary = {"tier": 0, "layer": 0, "min": 0}

## HARİTA ANAHTARLARI (madde 605, plan docs/harita_icerik/PLAN.md Aşama 4): K5 / K10 bossu ölünce o haritanın anahtarı (anahtar türü =
## MapProfiles.current_id()) HERKESE, anında KENDİ kaydına (meta_progress.gd keys) yazılır. Sonsuz mod boss dalgaları (kademe > LAST_TIER) ve
## debug modu açılmış koşu vermez. BAŞLANGIÇ DEĞERİ (tahmin): K5 = 1, K10 = 2 - kullanıcı oynayıp ayarlar.
const KEYS_PER_BOSS := {5: 1, 10: 2}
var run_keys: Dictionary = {} ## bu koşuda kazanılan: harita kimliği -> adet (zafer/oyun sonu satırı, balans kaydı; reset() sıfırlar)
var run_debug_used: bool = false ## koşuda debug modu BİR KEZ açıldı (kendi ya da başkasının, bkz. NetworkManager.broadcast_debug_action)
var _key_tiers_given: Dictionary = {} ## host: anahtarı verilmiş kademeler (aynı kademede çift ölüm / ikinci boss tekrar vermesin)
signal keys_granted(map_id: String, count: int) ## bu makinenin kaydına anahtar yazıldı (Main bildirim levhası gösterir)


## Bir boss öldü (enemy.gd die(), SADECE host / tek oyunculu): kademesi K5 / K10 ise o haritanın anahtarını herkese verir
## (çok oyunculuda güvenilir RPC, her eş kendi kaydına yazar; kademe başına BİR kez).
func award_boss_keys(boss_tier: int) -> void:
	var n: int = int(KEYS_PER_BOSS.get(boss_tier, 0))
	if n <= 0 or _key_tiers_given.has(boss_tier) or debug_mode_unlocked or run_debug_used:
		return
	_key_tiers_given[boss_tier] = true
	var map_id: String = MapProfilesScript.current_id()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.broadcast_boss_keys.rpc(map_id, n)
	else:
		grant_boss_keys(map_id, n)


## Her peer'de (tek oyunculuda doğrudan): kendi kaydına yaz + koşu sayacı + bildirim. Debug açıksa (bu makinede) vermez.
func grant_boss_keys(map_id: String, n: int) -> void:
	if n <= 0 or not MetaProgressScript.KEY_MAPS.has(map_id) or debug_mode_unlocked or run_debug_used:
		return
	MetaProgressScript.grant_keys(map_id, n)
	run_keys[map_id] = int(run_keys.get(map_id, 0)) + n
	keys_granted.emit(map_id, n)


## Koşunun oyun saati (saniye): seyyar satıcı bölgesindeyken akmayan game_time'a göre.
func run_elapsed() -> float:
	return maxf(0.0, game_time - run_clock_origin)


## ERKEN OYUN YUMUŞATMASI (madde 854, kullanıcı 2026-11-30: mana kalkanı aç/kapa olunca erken oyuncu çok hassas): oyuncunun aldığı PvE hasarı
## koşu başında x0,65, EARLY_DAMAGE_RAMP_SEC'te doğrusal olarak x1,0'a çıkar (player.gd take_damage; PvP ve Koruma Bariyeri aktarımı hariç).
## madde 868 (ada denge planı, 2026-12-01: K1-K4'te kademe başına alınan hasar 100-700, "sıkıcı"): x0,65 / 360 sn -> x0,85 / 180 sn.
const EARLY_DAMAGE_START_MULT := 0.85
const EARLY_DAMAGE_RAMP_SEC := 180.0
var early_damage_softening: bool = false ## main.gd _ready açar; çıplak oyuncu kuran testler etkilenmez
## HIZLI İLK KADEMELER (madde 868): açıkken K1-K4 kademe saati daha hızlı akar (enemy_spawner.gd tier_clock_from_raw). main.gd _ready açar;
## spawner'ı doğrudan kuran testler düz saatle (kademe = 150 sn) çalışmaya devam eder.
var fast_early_tiers: bool = false


static func early_damage_mult_at(elapsed: float) -> float:
	return lerpf(EARLY_DAMAGE_START_MULT, 1.0, clampf(elapsed / EARLY_DAMAGE_RAMP_SEC, 0.0, 1.0))


func early_damage_mult() -> float:
	return early_damage_mult_at(run_elapsed()) if early_damage_softening else 1.0


## Debug modu (kullanıcı isteği, 2026-09-24): chate "baykusseverim" yazılınca (bkz. hud.gd
## _on_chat_input_submitted) YA DA ana menüden "Debug Modu" ile başlayınca (bkz. main_menu.gd)
## açılıyor - bkz. scripts/debug_menu.gd. Diğer sistemler (player.gd take_damage, enemy_spawner.gd
## spawn tetikleyicisi) bu üç bayrağı doğrudan okuyor, ayrı bir sinyal/RPC gerekmiyor: hepsi SADECE
## bu istemcinin KENDİ yerel deneyimini etkiliyor (ölümsüzlük/spawn kapatma başka oyunculara
## YAYILMIYOR - bkz. debug_menu.gd dosya başı notu, çok oyunculuda bilerek böyle).
## Debug modunda HER ŞEY açık: Ruh Mağazası kilitleri (karakter/silah/evcil/ruhani) + Q/E/R yetenekleri 1. seviyeden
## (bkz. meta_progress.gd debug_open - kayda yazılmaz). Çok oyunculuda açan oyuncu herkese bildirilir (bkz. NetworkManager.announce_debug_action).
var debug_mode_unlocked: bool = false:
	set(v):
		if v and not SecurityGuardScript.dev_allowed() and not content_unlock_mode:
			return ## dışarı verilen exe'de debug modu YOK - TEK istisna: menüdeki "Debug Modu" düğmesiyle başlayan oyunda chat kodu (madde 741)
		_debug_via_content = v and not SecurityGuardScript.dev_allowed()
		debug_mode_unlocked = v
		MetaProgressScript.set_debug_open(v)
		if v:
			run_debug_used = true ## bu koşuda bir kez açıldıysa kapansa da anahtar yok (madde 605); reset() sıfırlar
var debug_immortal: bool = false

## "Debug Modu" ana menü düğmesi (madde 614, kullanıcı: "debug modu geri aç ama multiplayer olarak çalışsın, sadece karakterleri silahları
## petleri ruhani büyüleri açsın"): exportta DA çalışır (dev_allowed kapısı yok - hile koruması yalnız tam debug'ı kapatır). Açık olan YALNIZ menü
## kilitleridir (MetaProgress.content_open); Q/E/R baştan açılmaz, debug menüsü/ölümsüzlük/spawn yok. Düğme çok oyunculu oda listesini açar.
## Kalıcı ilerleme yazılmaz (kayıt/kıymık/balans kaydı/anahtar: debug modu ile aynı kapılar). Ana menü açılınca kapanır (main_menu.gd _ready).
var content_unlock_mode: bool = false:
	set(v):
		content_unlock_mode = v
		if not v and _debug_via_content: ## kilit açık moddan (exportta) chat koduyla açılan debug, mod bitince (ana menü) kapanır
			debug_mode_unlocked = false
			debug_immortal = false
		MetaProgressScript.set_content_open(v)
		if v:
			run_debug_used = true ## koşu ilerleme / anahtar vermesin (debug ile aynı); reset() bayrağa bakarak yeniden kurar


## Exportta debug, yalnız content_unlock_mode iken chat koduyla açıldıysa true (madde 741) - mod kapanınca debug da kapansın diye.
var _debug_via_content: bool = false


## Debug modu açılabilir mi? Editör ikilisi: hep true. Exe: yalnız ana menü "Debug Modu" düğmesiyle başlayan oyunda (content_unlock_mode)
## - orada da DEBUG düğmesi kendiliğinden çıkmaz, chate "baykusseverim" yazmak gerekir (kullanıcı isteği 2026-11-16, madde 741). hud.gd chat kodu bakar.
func debug_allowed() -> bool:
	return SecurityGuardScript.dev_allowed() or content_unlock_mode
var debug_enemy_spawns_enabled: bool = true

## TEST HARİTASI (madde 731, map_profiles.gd TEST_ID): Main._enter_tree çağırır. Koşu ilerleme / anahtar vermez (run_debug_used); debug açılabilen
## derlemede (editör) debug modu açılır - kendisi açtıysa `test_map_forced_debug` işaretlenir ki koşudan çıkınca (reset / ana menü) geri kapansın
## (yoksa test haritasından sonraki normal koşu da debug sayılır: DEBUG düğmesi, kayıt yok). Exportlu istemcide debug açılamaz, yalnız işaret kalır.
var test_map_forced_debug: bool = false


func enter_test_map() -> void:
	run_debug_used = true
	if SecurityGuardScript.dev_allowed() and not debug_mode_unlocked:
		debug_mode_unlocked = true
		test_map_forced_debug = debug_mode_unlocked


## Test haritasından çıkış (reset() + ana menü): haritanın açtığı debug kapanır; kullanıcının kendi açtığı (chat kodu) debug'a dokunulmaz.
func leave_test_map() -> void:
	if test_map_forced_debug:
		test_map_forced_debug = false
		debug_mode_unlocked = false
		debug_immortal = false

## DÜZELTME (kullanıcı isteği: "3 dakikada bir açılan dükkan sadece level
## atlama ekranından sonra çıkmalı, oyun daha başlamadan öyle açılmalı") -
## eskiden burada "her 3 dakikada bir" saf zamanlayıcı vardı (mini_shop_due
## sinyali + mini_shop_timer/MINI_SHOP_INTERVAL); artık dükkan SADECE level
## atlama akışının bitişinde (bkz. main.gd _resume_gameplay_after_level_flow)
## ve oyun başlangıcındaki ilk silah/kalkan seçiminden hemen sonra (bkz.
## main.gd _start_initial_loadout_selection) tetikleniyor - saf zaman
## tabanlı tetikleyici tamamen kaldırıldı.

## Seçili karakterin kimliği (Characters.DEFS anahtarı) ve o karaktere
## atanmış yetenek kimliği. Yetenek kodu player.gd'de eski 1-9 kimlik
## aralığıyla çalışmaya devam ediyor; karakter -> yetenek eşlemesi
## Characters.DEFS'te ("skill" alanı) yapılır ve seçim ekranı ikisini
## birden ayarlar. Varsayılanlar Talon'a denk gelir (editörden doğrudan
## main.tscn çalıştırılırsa da tutarlı olsun diye).
## BUG DÜZELTMESİ (kullanıcı bildirimi: "Q'su hala yanlış, hala can basma
## skilini kullanıyor dash yerine") - kök neden: bu varsayılan (8) Talon'un
## ÇOK ESKİ bir yetenek id'siydi (Devleşme/Yer Sarsıntısı takasından ÖNCE);
## "Talon yeni skilleri" isteğiyle Talon'un ulti id'si 38'e taşındı ama bu
## varsayılan hiç güncellenmemişti. main.tscn'i karakter seçim ekranından
## GEÇMEDEN (editörden doğrudan) çalıştırınca selected_character hiçbir
## zaman character_select.gd'nin _on_start_pressed()'i tarafından
## ayarlanmıyor - eski/eşleşmeyen bu varsayılan (8) kalıyor, hiçbir "skill"
## case'ine denk gelmediği için _activate_skill()'in en alttaki varsayılanına
## (_skill_heal, Oakley/Melek'in Can Basma'sı) düşüyordu.
var selected_char_id: int = 1
var selected_character: int = 36 ## Talon'un Q id'si: 2026-11-12'de dash'ler E'ye taşınınca 38 (Hamle Vuruşu) -> 36 (Silah Salvosu)

## Ruhani Yetenek (F tuşu, bkz. spiritual_skills.gd) - karakter seçim ekranında/lobide seçilir, oyun boyunca sabit.
## reset() bunu BİLEREK sıfırlamaz: seçim oyun başlamadan ÖNCE yapılır. Karakter seçim ekranı/lobi (spiritual_picker.gd)
## açılınca varsayılan (Para) otomatik seçili gelir, yani normal akışta kimse ruhani yeteneksiz başlamaz; boş "" değer
## seçim ekranından hiç geçilmediği (ör. editörden doğrudan main.tscn, testler) anlamına gelir -> ruhani yetenek yok.
var selected_spiritual: String = ""
## Başlangıç silahı (kullanıcı isteği 2026-10-03): karakter seçim ekranında / lobide seçilir (menu_weapon_picker.gd), oyun
## başlayınca main.gd _start_initial_loadout_selection verir. Boş/geçersizse WeaponCatalog.DEFAULT_KEY (bkz. weapon_catalog.gd).
## Ruhani yetenek gibi yerel tercih - ağdan gitmez (her oyuncu kendi silahını kendi istemcisinde alır).
var selected_start_weapon: String = ""
## HARİTA (madde 444, harita seçimi - bkz. map_profiles.gd): oyunun koşacağı haritanın profil kimliği ("ana" = Harita.tmx). Seçim oyundan ÖNCE
## yapılır, reset() BİLEREK sıfırlamaz. Çok oyunculuda host'unki geçerli olacak (3. adım: oda bilgisi); şimdilik yalnız HARITA ortam değişkeni.
var selected_map: String = "ana"
## Evcil hayvan (kullanıcı isteği 2026-10-12): karakter seçim ekranında / lobide seçilir (menu_pet_picker.gd, pet_catalog.gd), oyun başlayınca
## player.gd _setup_pet() kurar. Boş/geçersizse PetCatalog.DEFAULT_KEY (köpek). Silah gibi yerel tercih - ağdan gitmez.
var selected_pet: String = ""

## Altın / silah parçacığı KORUMALI sayı (protected_int.gd): bellekte gerçek değer yok, Cheat Engine taraması bulamaz; bozulursa değer 0 + oturum
## "tampered" (kayıt yazmaz). Dışarıdan kullanım aynı: `GameManager.gold += 5`.
var _gold_p = ProtectedIntScript.new("gold")
var gold: int:
	get:
		return _gold_p.get_value()
	set(v):
		_gold_p.set_value(v)

## SİLAH PARÇACIĞI (kullanıcı isteği 2026-10-08): demirci dükkanında silah almak için gereken nadir kaynak (bkz. weapon_shop_logic.gd
## SHARD_COST_*). Yaratıklardan %0.5, elitlerden 1, bosslardan 5 düşer ve biri aldığında HERKESE aynı miktar gider (bölünmez, bkz.
## NetworkManager.host_award_weapon_shards / weapon_shard_drop.gd). Altın gibi KİŞİSEL: her oyuncunun kendi sayacı, sadece yerel
## GameManager'da (dükkan harcaması ağa gitmez). Değişiklik sinyali HUD sayacını (bkz. hud.gd) ve dükkan ekranını günceller.
signal weapon_shards_changed(total: int)
var _wshards_p = ProtectedIntScript.new("weapon_shards")
var weapon_shards: int:
	get:
		return _wshards_p.get_value()
	set(v):
		_wshards_p.set_value(v)


func add_weapon_shards(amount: int) -> void:
	if amount == 0:
		return
	weapon_shards = maxi(0, weapon_shards + amount)
	weapon_shards_changed.emit(weapon_shards)


## ZİNDAN KAYNAKLARI (madde 373): Ruh Közü / Kan Kehribarı / Işık Kristali (dungeon_defs.gd RESOURCES). Altın gibi KİŞİSEL koşu sayacı:
## zindandaki düğümden toplayana host verir (DungeonManager), zindanın sunağında / simyacısında harcanır (yerel).
signal dungeon_resources_changed(res: String, total: int)
var dungeon_resources: Dictionary = {}


func get_dungeon_resource(res: String) -> int:
	return int(dungeon_resources.get(res, 0))


func add_dungeon_resource(res: String, amount: int) -> void:
	if amount == 0 or res == "":
		return
	dungeon_resources[res] = maxi(0, get_dungeon_resource(res) + amount)
	dungeon_resources_changed.emit(res, int(dungeon_resources[res]))
## Kullanıcı isteği: "altın toplayıcı ve madeni oyundan tamamen kaldır ve
## ekranın sağındaki arayüzlerini de sil" - eskiden burada mine_level/
## gold_collector_level ve ikisinin pasif altın üretimi duruyordu
## (MINE_GOLD_PER_TICK/GOLD_COLLECTOR_GOLD_PER_TICK, _mine_fill_duration/
## _gold_collector_fill_duration, _process'teki üretim bloğu,
## get_*_fill_progress, hud.gd'deki sağdaki üretim butonları ve
## shop_panel.gd'deki "mine"/"gold_collector" kayıtları) - HEPSİ kaldırıldı.
## Altın artık SADECE düşman düşürmesiyle (bkz. gold_drop.gd) ve seviye atlama
## ödülüyle (bkz. LEVEL_UP_GOLD_REWARD) kazanılıyor; pasif gelir YOK.
var spray_level: int = 0
## Kalkan (2026-09-29): herkes Standart Kalkanla başlar (main.gd _grant_starting_shield -> shield_standart_level = 1).
## Efsun ekranından bir kalkan efsunu seçilirse shield_enchant onun anahtarı olur ve Standart'ın yerine geçer;
## shield_enchant_ups o efsunun her geliştirmesinden kaç tane alındığı. Veri/kurallar: shield_enchant_defs.gd.
var shield_standart_level: int = 0
var shield_enchant: String = ""
var shield_enchant_ups: Array = []
## Kullanıcı isteği: "Dükkan her level atladığında açılıyor sadece 5 dakika
## bekleme süresi dolunca level atladıktan sonra çıkmalı. Her seferinde 5
## dakika bekleme süresine girmeli." - periyodik dükkan artık HER level
## atlamasında değil, SADECE bu bekleme süresi dolduğunda bir level
## atlamasının SONUNDA açılıyor (bkz. main.gd _show_level_up_screen/
## _mini_shop_cooldown_remaining ile AYNI _process bloğunda azalıyor, yani oyun
## duraklatılınca (dükkan/level-up/sandık ekranları açıkken) SAYMIYOR - sadece
## gerçek oynanış süresi sayılır. (Eskiden aynı blokta maden/toplayıcı
## sayaçları da vardı, kullanıcı isteğiyle kaldırıldılar.)
## Kullanıcı isteği (bu tur): "dükkan 3 dakika bekleme süresine sahip olacak" -
## 300.0 -> 180.0. Kural aynı: dükkan SADECE bu süre dolduğunda, bir level
## atlama akışının SONUNDA (oyun devam etmeden önce) açılır ve açıldığı an
## süre sıfırdan başlar. Çok oyunculuda bu karar HOST tarafından verilip tüm
## peer'lere yayınlanır (bkz. network_manager.gd "MİNİ DÜKKAN KARARI" bloğu).
const MINI_SHOP_COOLDOWN := 180.0 ## 3 dakika (eskiden 300.0 = 5 dakika)
var _mini_shop_cooldown_remaining: float = 0.0

## Kullanıcı isteği: "level atlama aralarında dükkanın çıkmasını kaldır.
## Dükkan asla açılmayacak sonraki bir değişikliğe kadar." - dükkanın HER
## açılma yolu (periyodik mola VE hud.gd'deki altın göstergesine manuel
## tıklama) tek bu bayrağa bağlı; geri açmak için sadece bunu true'ya
## çevirmek yeterli. bkz. is_mini_shop_cooldown_ready() (periyodik akışın TEK
## karar kaynağı - main.gd/network_manager.gd'deki HER çağrı buradan geçiyor)
## ve hud.gd open_shop_panel() (manuel altın göstergesi tıklaması).
const SHOP_ENABLED := false

func is_mini_shop_cooldown_ready() -> bool:
	if not SHOP_ENABLED:
		return false
	return _mini_shop_cooldown_remaining <= 0.0


func start_mini_shop_cooldown() -> void:
	_mini_shop_cooldown_remaining = MINI_SHOP_COOLDOWN

## Oyuncunun sahip olduğu TÜM silahlar burada tutulur - artık otomatik bir
## başlangıç silahı yok (bkz. main.gd weapon_select_screen.gd akışı), ilk
## kopya da oyuncunun seçtiği silah kartıyla buraya eklenir.
## Hiçbir karakterin ayrı, ücretsiz bir "ana silahı" YOK - seçilen silah da
## diğer tüm kopyalarla birebir aynı muamele görür:
## satılabilir, yükseltilebilir, "Geliştirmeler" sekmesinde normal bir satır
## olarak görünür (bkz. shop_panel.gd _on_upgrade_weapon/_on_sell_weapon,
## player.gd set_owned_weapon_level). En fazla MAX_OWNED_WEAPONS (bkz.
## player.gd) kadar, türü karışık olabilir. Her kopyanın KENDİNE ÖZEL bir
## seviyesi var (paylaşılmaz). Her eleman: {"key": String, "level": int,
## "spent": int (o kopyaya şu ana kadar harcanan toplam altın - satışta %70
## iade hesabı için), isteğe bağlı "shards_spent": int (harcanan silah parçacığı,
## satışta yine %70 - bkz. EnchantDefs.sell_refund_shards)}.
var owned_weapons: Array = []

## 2026-10-14 (kullanıcı: "her silahtan sadece 1 tane alınabilinsin"): aynı silah anahtarı ikinci kez alınamaz (dükkan/sandık/başlangıç). Talon Ayna Formu kopyaları bundan MUAF (player.gd buy_weapon_copy allow_duplicate).
func owns_weapon(key: String) -> bool:
	for w in owned_weapons:
		if str((w as Dictionary).get("key", "")) == key:
			return true
	return false


## Oyuncunun sahip olduğu TÜM eşyalar (bkz. scripts/items.gd Items.DEFS) -
## silahların aksine seviyelenmezler, sadece kopya sayısı önemli (bkz.
## player.gd _apply_item_stats - N kopya = statlar N ile çarpılır). Her
## eleman: {"key": String, "spent": int (satışta %70 iade için)}. En fazla
## player.gd get_max_item_slots() kadar (karakter başına seviye başı +1).
var owned_items: Array = []
## Level pazarı (madde 432, level_market.gd): KAYDET'lenen seçenekler (karıştırma ve sonraki seviyede kaybolmaz, alınınca
## düşer) + YASAKLA'nan seçeneklerin kimlikleri (koşu boyu bir daha çıkmaz, en çok Market.BAN_LIMIT). Yerel oyuncunun, ağa gitmez.
var market_saved: Array = []
var market_banned: Array = []

## #48 DÜZELTME (kullanıcı isteği: "Level kartı reroll'u altınla olsun,
## level başına +1 altın"): eskiden sabit sayıda (2 tane) ücretsiz reroll
## hakkı vardı, artık reroll SINIRSIZ ama her kullanımda altın harcıyor
## (bkz. level_up_screen.gd LEVEL_UP_REROLL_COST) - bu yüzden ücretsiz hak
## sayacına artık gerek yok.

## Kullanıcı isteği: sandıklar artık dokunulduğu anda açılmıyor - toplanan
## her sandığın kademesi burada BİRİKTİRİLİYOR (bkz. chest_drop.gd
## _open_chest_for / NetworkManager.open_chest_for_peer - ikisi de artık
## menü açmak yerine buraya ekliyor) ve HUD'da avatarın yanında bir
## simge+sayaç olarak gösteriliyor (bkz. hud.gd _update_chest_indicator).
## Takım seviyesi atlayınca main.gd bunları SIRAYLA otomatik açar (bkz.
## main.gd _try_open_next_pending_chest). Bu liste TAMAMEN yerel/kişiseldir
## (her oyuncunun kendi GameManager'ında) - ağ senkronu GEREKMEZ, çünkü bir
## sandığı hangi oyuncu topladıysa o sandık zaten SADECE o oyuncunun kendi
## GameManager'ına ekleniyor (bkz. yukarıdaki dosyalardaki ilgili yorumlar).
var pending_chest_tiers: Array = []


func add_pending_chest(tier: int) -> void:
	pending_chest_tiers.append(tier)


func pop_pending_chest() -> int:
	if pending_chest_tiers.is_empty():
		return -1
	return pending_chest_tiers.pop_front()


func has_pending_chests() -> bool:
	return not pending_chest_tiers.is_empty() or pending_elite_chests > 0


## Elit sandıklar (kullanıcı isteği 2026-09-25: "normal sandıklardan eşya elit sandıklardan efsun çıksın", "elit
## sandıklar ise paylaşılır"): normal sandıklarla AYNI kuyruk akışında açılır (main.gd _try_open_next_pending_chest -
## önce normaller, sonra elitler), açılınca epik eşya kartı gelir (2026-10-07; efsunlar kapalı). Yerel/kişisel sayaç: paylaşım, sandık toplanınca host'ta
## yapılır (NetworkManager.host_award_elite_chest HERKESİN sayacına ekler).
var pending_elite_chests: int = 0


func add_pending_elite_chest() -> void:
	pending_elite_chests += 1


func pop_pending_elite_chest() -> bool:
	if pending_elite_chests <= 0:
		return false
	pending_elite_chests -= 1
	return true


## Kullanıcı isteği (2026-10-02): "sandık açılırken kart çıkar çıkmaz ordan gitmesini istiyorum altın barına" - yer
## sandığının altın payı sandık toplanınca EKLENMEZ, sandıkla birlikte burada bekler; sandık/efsun ekranında kart inince
## kartın yerinden altın paneline uçarak eklenir (chest_menu.gd / enchant_screen.gd _release_chest_gold). Kişisel/yerel.
var pending_chest_gold: Dictionary = {"normal": [], "elite": []}


func add_pending_chest_gold(elite: bool, amount: int) -> void:
	if amount > 0:
		(pending_chest_gold["elite" if elite else "normal"] as Array).append(amount)


func pop_pending_chest_gold(elite: bool) -> int:
	var q: Array = pending_chest_gold["elite" if elite else "normal"]
	return int(q.pop_front()) if not q.is_empty() else 0


## ================================================================ EFSUN SİSTEMİ (2026-09-25)
## Efsun ekranı artık SADECE elit sandıklardan gelirdi (bkz. yukarıdaki pending_elite_chests) - eski "her 5 levelde bir",
## "boss ölünce herkese" ve "sandıkların %20'si" kuralları kaldırıldı (kullanıcı isteği 2026-09-25). 2026-10-07: efsunlar
## kapalı (EnchantDefs.enabled), elit sandık epik eşya veriyor - efsun ekranı yalnız debug menüsünden açılır.
## Bir silah kopyasının efsunu owned_weapons girdisinin "enchant" alanında: {"id", "steps": [kart gücü...], "askin"}.
var enchant_banish_left: int = 3
var enchant_banished: Array = [] ## "<slot>:<efsun id>" - o kopyanın havuzundan run boyunca çıkan Temel kartlar
var enchant_reaction_power: float = 0.0 ## genel Aşkın kartı "Tepkime Gücü" (oyuncunun kendi tepkimelerine)
var enchant_damage_percent: float = 0.0 ## genel Aşkın kartı "hasar"



## Kullanıcı isteği: "ayarlara tuş ataması özelliği ekle, isteyen istediği
## tuşu istediği şeyle değiştirebilsin" - bkz. settings_screen.gd TUŞLAR bölümü (eski keybind_menu.gd; yeni ayrı
## popup - mevcut ayarlar paneli sığmadığı için) ve set_keybind_override/
## get_keybind_keycode altındaki notlar. ui_sound.gd'nin ses/görüntü
## ayarlarıyla AYNI ConfigFile + user:// deseni.
const KEYBIND_SETTINGS_PATH := "user://keybind_settings.cfg"

## Tuş atama menüsünde gösterilecek, rebind edilebilir action listesi -
## _setup_input_actions()'daki _bind() çağrılarıyla eşleşir (F9 debug paneli
## gibi oyuncuya yönelik olmayanlar bilerek dışarıda bırakıldı).
## Etiketler oyundaki yuva adlarıyla (kullanıcı isteği 2026-10-04): skill = Q yeteneği, skill2 = E yeteneği, skill3 = R = Ulti.
const REBINDABLE_ACTIONS := [
	{"action": "move_up", "label": "Yukarı Hareket"},
	{"action": "move_down", "label": "Aşağı Hareket"},
	{"action": "move_left", "label": "Sola Hareket"},
	{"action": "move_right", "label": "Sağa Hareket"},
	{"action": "skill", "label": "Q Yeteneği"},
	{"action": "skill2", "label": "E Yeteneği"},
	{"action": "skill3", "label": "Ulti"},
	{"action": "skill4", "label": "Ruhani Yetenek"},
	{"action": "mana_shield", "label": "Mana Kalkanı"},
	{"action": "interact", "label": "Etkileşim / Eve Gir"},
	{"action": "inventory", "label": "Envanter"},
	{"action": "hide_ui", "label": "Arayüzü Gizle"},
]

## action_name -> Key (int) - diskten okunan yerel tuş override'ları,
## _setup_input_actions() çalışmadan ÖNCE _load_keybind_overrides() ile
## doldurulur; _bind() varsa bunu, yoksa kendi varsayılanını kullanır.
var _keybind_overrides: Dictionary = {}

## DÜZELTME (kullanıcı isteği: "gamepad desteği ekle") - klavye override'ları
## ile AYNI mantık ama TAMAMEN AYRI depolama (action_name -> Dictionary
## descriptor, bkz. _make_joypad_event). _bind_joypad() varsa bunu, yoksa
## kendi varsayılanını kullanır. Klavye ve gamepad override'larının birbirini
## SİLMEMESİ (bkz. set_keybind_override/set_keybind_joypad_override'daki
## kök neden notu) için bilerek iki ayrı Dictionary.
var _joypad_overrides: Dictionary = {}

enum JoypadKind { BUTTON, AXIS }


func _ready() -> void:
	SecurityGuardScript.scan_install() ## yalnız exportta: ek paket / --main-pack gibi değiştirme belirtileri (bkz. security_guard.gd)
	## Fizik interpolasyonu: kökte KAPALI, sadece opt_in'li varlıklar açık (bkz. physics_interp.gd).
	PhysicsInterp.setup_root(get_tree())
	## Telefon: arayüz ölçeği + en-boy (bkz. mobile_ui.gd). Masaüstünde no-op.
	MobileUI.apply(get_tree())
	_load_keybind_overrides()
	_setup_input_actions()
	## Kumandayla menü/kart gezinmesi (ilk odak, odak çerçevesi) - bkz. gamepad_ui.gd.
	var gamepad_ui: Node = load("res://scripts/gamepad_ui.gd").new()
	gamepad_ui.name = "GamepadUi"
	add_child(gamepad_ui)
	## Dokunmatik kaydırma: kartların/düğmelerin üstünden de sürükleyerek kaydırma (bkz. touch_scroll.gd).
	var touch_scroll: Node = load("res://scripts/touch_scroll.gd").new()
	touch_scroll.name = "TouchScroll"
	add_child(touch_scroll)
	## Takılma kaydedici: uzun kareleri user://hitch_log.txt'ye bağlamıyla yazar (bkz. hitch_log.gd). Başsız çalışmada kendini kapatır.
	var hitch_log: Node = load("res://scripts/hitch_log.gd").new()
	hitch_log.name = "HitchLog"
	add_child(hitch_log)


func _load_keybind_overrides() -> void:
	var config := ConfigFile.new()
	if config.load(KEYBIND_SETTINGS_PATH) != OK:
		return
	if config.has_section("keybinds"):
		for action_name in config.get_section_keys("keybinds"):
			_keybind_overrides[action_name] = int(config.get_value("keybinds", action_name))
	## DÜZELTME (kullanıcı isteği: "gamepad desteği ekle") - AYNI dosyada
	## ayrı bir bölüm; ConfigFile Dictionary değerlerini native serileştirdiği
	## için descriptor'lar (bkz. _make_joypad_event) doğrudan yazılıp okunabiliyor.
	if config.has_section("keybinds_joypad"):
		for action_name in config.get_section_keys("keybinds_joypad"):
			_joypad_overrides[action_name] = config.get_value("keybinds_joypad", action_name)


## Bir action'ın event listesinden SADECE istenen türdeki (klavye YA DA
## gamepad) event'leri siler, diğer türü DOKUNMADAN bırakır.
## DÜZELTME (kullanıcı bildirimi/kök neden - eskiden set_keybind_override()
## InputMap.action_erase_events() ile TÜM event'leri (klavye + varsa gamepad)
## siliyordu; bir action'a gamepad ataması eklendikten sonra o action'ın
## klavye tuşu değiştirilirse gamepad ataması da sessizce kaybolurdu, ve
## tam tersi) - artık her iki set_keybind_*_override() SADECE kendi türünü
## siliyor.
func _erase_events_of_kind(action_name: String, want_key: bool) -> void:
	for event in InputMap.action_get_events(action_name):
		var is_key: bool = event is InputEventKey
		var is_joy: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
		if (want_key and is_key) or (not want_key and is_joy):
			InputMap.action_erase_event(action_name, event)


## Aynı KEYBIND_SETTINGS_PATH dosyasına ekleyerek yazar (diğer action'ların/
## diğer bölümün override'larını korumak için önce yükler) - ui_sound.gd
## set_master_volume_percent ile AYNI ConfigFile deseni.
func _save_override(section: String, action_name: String, value) -> void:
	var config := ConfigFile.new()
	config.load(KEYBIND_SETTINGS_PATH)
	config.set_value(section, action_name, value)
	config.save(KEYBIND_SETTINGS_PATH)


## settings_screen.gd'den çağrılır - bir action'ın KLAVYE tuşunu anında
## değiştirir VE diske kaydeder. Gamepad ataması varsa (bkz. yukarıdaki kök
## neden notu) artık DOKUNULMUYOR.
func set_keybind_override(action_name: String, keycode: int) -> void:
	_keybind_overrides[action_name] = keycode
	_erase_events_of_kind(action_name, true)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)
	_save_override("keybinds", action_name, keycode)


## settings_screen.gd'den çağrılır - bir action'ın GAMEPAD atamasını anında
## değiştirir VE diske kaydeder. `descriptor`: {"kind":JoypadKind.BUTTON,
## "button":JoyButton} ya da {"kind":JoypadKind.AXIS,"axis":JoyAxis,
## "sign":1.0/-1.0}. Klavye atamasına DOKUNMUYOR.
func set_keybind_joypad_override(action_name: String, descriptor: Dictionary) -> void:
	_joypad_overrides[action_name] = descriptor
	_erase_events_of_kind(action_name, false)
	var ev: InputEvent = _make_joypad_event(descriptor)
	if ev:
		InputMap.action_add_event(action_name, ev)
	_save_override("keybinds_joypad", action_name, descriptor)


## Bir action'a şu an atanmış fiziksel tuş kodunu döndürür (yoksa KEY_NONE).
func get_keybind_keycode(action_name: String) -> int:
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey:
			return event.physical_keycode
	return KEY_NONE


## Bir action'a şu an atanmış gamepad tanımlayıcısını döndürür (yoksa boş
## Dictionary) - settings_screen.gd'nin kumanda sütununu doldurmak için.
func get_keybind_joypad_descriptor(action_name: String) -> Dictionary:
	for event in InputMap.action_get_events(action_name):
		if event is InputEventJoypadButton:
			return {"kind": JoypadKind.BUTTON, "button": event.button_index}
		if event is InputEventJoypadMotion:
			return {"kind": JoypadKind.AXIS, "axis": event.axis, "sign": signf(event.axis_value)}
	return {}


## descriptor Dictionary'sinden gerçek bir InputEvent üretir (set_keybind_
## joypad_override/_bind_joypad ORTAK fabrikası - iki yer asla sapamaz).
## device = -1: HANGİ kumandanın kaçıncı slotta takılı olduğuna bakmaz,
## bağlı herhangi bir kumandadan gelen basışı kabul eder (tek oyuncu bir
## makinede tek kumanda kullandığı için cihaz numarası ayırt etmeye gerek yok).
func _make_joypad_event(d: Dictionary) -> InputEvent:
	match int(d.get("kind", -1)):
		JoypadKind.BUTTON:
			var e := InputEventJoypadButton.new()
			e.button_index = int(d.get("button", -1)) as JoyButton
			e.device = -1
			return e
		JoypadKind.AXIS:
			var e2 := InputEventJoypadMotion.new()
			e2.axis = int(d.get("axis", -1)) as JoyAxis
			e2.axis_value = float(d.get("sign", 1.0))
			e2.device = -1
			return e2
	return null


func _setup_input_actions() -> void:
	_bind("move_left", KEY_A)
	_bind_joypad("move_left", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_X, "sign": -1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_LEFT},
	])
	_bind("move_right", KEY_D)
	_bind_joypad("move_right", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_X, "sign": 1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_RIGHT},
	])
	_bind("move_up", KEY_W)
	_bind_joypad("move_up", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_Y, "sign": -1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_UP},
	])
	_bind("move_down", KEY_S)
	_bind_joypad("move_down", [
		{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_LEFT_Y, "sign": 1.0},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_DPAD_DOWN},
	])
	## Tüm karakterlerde: TEMEL yetenek E, ULTİ (ana "skill" alanı) Q.
	## "skill2" alanı olmayan karakterlerde E tuşuna basmanın hiçbir etkisi
	## yok (bkz. player.gd get_skill2_id()/_activate_skill2()).
	_bind("skill", KEY_Q)
	## DÜZELTME (kullanıcı isteği: "gamepad desteği ekle... yetenek
	## tuşlarını da buna göre ayarla") - A/B menü onay/geri için ayrıldı (aşağıda ui_accept/ui_cancel), bu yüzden
	## 3 yetenek X/Y/RB'ye, interact LB'ye dağıtıldı - hepsi kolayca yeniden atanabilir.
	_bind_joypad("skill", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_Y}])
	_bind("skill2", KEY_E)
	_bind_joypad("skill2", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_X}])
	## Üçüncü aktif yetenek slotu (bkz. player.gd SKILL3_TIMING notu -
	## kullanıcı isteği: Shaman'ın 3 BAĞIMSIZ totem yeteneği var). "skill3"
	## alanı olmayan karakterlerde R tuşuna basmanın hiçbir etkisi yok.
	_bind("skill3", KEY_R)
	_bind_joypad("skill3", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_RIGHT_SHOULDER}])
	## Ev'e girip çıkma etkileşimi (bkz. scripts/house_interior.gd) -
	## kullanıcı isteği: "yaklaşınca F'ye basarak içeri girilsin".
	## Kullanıcı isteği (2026-09-21): "dükkan açma gibi etkileşim tuşu artık space oluyor çünkü yeni skiller geldi" -
	## F artık Ruhani Yetenek (skill4, bkz. spiritual_skills.gd). Gamepad: etkileşim LB'de kaldı (alışkanlık bozulmasın),
	## ruhani yetenek sağ analog çubuğa basmaya (R3) atandı - A/B motorun ui_accept/ui_cancel'ı olduğu için boş kalan düğme.
	_bind("interact", KEY_SPACE)
	_bind_joypad("interact", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_LEFT_SHOULDER}])
	_bind("skill4", KEY_F)
	_bind_joypad("skill4", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_RIGHT_STICK}])
	## Mana Kalkanı aç/kapa (madde 842, kullanıcı 2026-11-30). Kumanda: sağ tetik (boştaki tek rahat giriş).
	_bind("mana_shield", KEY_TAB)
	_bind_joypad("mana_shield", [{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_TRIGGER_RIGHT, "sign": 1.0}])
	InputMap.action_set_deadzone("mana_shield", 0.6)
	## Test/geliştirme paneli: saldırı efektlerinin rotasyon/boyutunu oyun
	## içinden ayarlamak için (bkz. debug_tuning_panel.gd). Dev-only - gamepad
	## varsayılanı bilerek yok.
	_bind("debug_tuning", KEY_F9)
	## Arayüzü gizle/göster (madde 612, bkz. ui_hide.gd): HUD + bildirimler + karakter üstü çubuklar tek tuşla kapanır. F1/F2 teslim oylamasında
	## kullanıldığı için F3. Yalnız klavye (kumandada boş düğme yok, telefonda anahtar yok); Ayarlar > TUŞLAR'dan değiştirilebilir.
	_bind("hide_ui", KEY_F3)
	## Chat (kullanıcı isteği: "enter tuşuna basarak mesaj yazabiliriz") -
	## bkz. hud.gd _unhandled_input - kutu kapalıyken Enter'a basınca açılır,
	## açıkken (LineEdit odaktayken) Enter'a basmak LineEdit'in KENDİ
	## text_submitted sinyalini tetikler (bu action'ı hiç TEKRAR tetiklemez,
	## çünkü odaklı bir Control tuşu önce kendi _gui_input'unda işler).
	## Serbest metin yazımı gamepad'de karşılığı olmadığı için (kullanıcı
	## kararı: sanal klavye YOK) gamepad varsayılanı bilerek eklenmedi.
	_bind("chat", KEY_ENTER)
	## Envanter (kullanıcı bildirimi 2026-10-03: kumandayla "bazı eksiklikler var") - eskiden SADECE ekrandaki ENVANTER
	## düğmesiyle açılıyordu; kumandada karşılığı yoktu. Klavye I, kumanda Select/Back (bkz. hud.gd _unhandled_input).
	_bind("inventory", KEY_I)
	_bind_joypad("inventory", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_BACK}])
	## MENÜ ONAY / GERİ / DURAKLAT (aynı bildirim: "butonları onaylayamıyorum ayarları açamıyorum"): Godot 4.7'nin
	## varsayılan ui_accept / ui_cancel eylemlerinde HİÇ kumanda düğmesi YOK (sadece Enter/Space/Escape - ölçüldü; eski
	## "A/B zaten motorun varsayılanı" notu yanlıştı). A = onay, B = geri, Start = duraklatma menüsü (main.gd pause_game ile
	## açar/kapatır). Yeniden atanamaz (motor eylemleri); kart/düğme odağı için bkz. gamepad_ui.gd.
	_bind_joypad("ui_accept", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_A}])
	_bind_joypad("ui_cancel", [
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_B},
		{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_START},
	])
	## Kullanıcı isteği (2026-10-04): "joystickteki oyun durdurma tuşunun sadece start tuşu olmasını istiyorum başka bi tuş daha
	## oyunu durduruyor" - main.gd duraklatmayı eskiden ui_cancel'dan açıyordu, B de ui_cancel olduğu için B oyunu duraklatıyordu.
	## Artık oyun içi duraklatma AYRI bir eylem: Esc + Start. B sadece menülerde "geri" (ui_cancel). Esc ve Start ayrıca
	## ui_cancel'da kaldığı için "panel kendi geri basışını tüketti" mantığı (mark_ui_cancel_consumed) aynen çalışır.
	if not InputMap.has_action("pause_game"):
		InputMap.add_action("pause_game")
	var pause_key := InputEventKey.new()
	pause_key.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause_game", pause_key)
	_bind_joypad("pause_game", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_START}])
	## Takım paneli kumandayla (kumanda denetimi 547): L3 = Hasar sıralaması aç/kapa, LT = arkadaşa altın gönder penceresi (açıkken LB/RB
	## arkadaş değiştirir). Klavyede karşılığı yok (fare: satırdaki $ düğmesi / Hasar sekmesi). Tetik yalnız yarıdan fazla çekilince sayılır.
	_bind_joypad("party_stats", [{"kind": JoypadKind.BUTTON, "button": JOY_BUTTON_LEFT_STICK}])
	_bind_joypad("party_gift", [{"kind": JoypadKind.AXIS, "axis": JOY_AXIS_TRIGGER_LEFT, "sign": 1.0}])
	InputMap.action_set_deadzone("party_gift", 0.6)


func _bind(action_name: String, keycode: Key) -> void:
	## Kayıtlı bir kullanıcı override'ı varsa (bkz. _load_keybind_overrides)
	## varsayılan yerine o kullanılır.
	var effective_keycode: int = int(_keybind_overrides.get(action_name, keycode))
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey and event.physical_keycode == effective_keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = effective_keycode
	InputMap.action_add_event(action_name, ev)


## _bind()'ın gamepad karşılığı - `defaults`, bu action için gamepad
## atanmamışsa kullanılacak descriptor listesi (bkz. _make_joypad_event) -
## ör. hareket action'ları hem analog çubuk HEM D-pad'i (2 event) alıyor,
## yetenekler tek bir buton (1 event) alıyor. Kayıtlı bir kullanıcı
## override'ı varsa (bkz. _joypad_overrides) TÜM varsayılanların yerine
## SADECE o kullanılır (_bind()'taki "override varsa öncelikli" mantığıyla
## birebir aynı).
func _bind_joypad(action_name: String, defaults: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var effective: Array = [_joypad_overrides[action_name]] if _joypad_overrides.has(action_name) else defaults
	for d in effective:
		var ev: InputEvent = _make_joypad_event(d)
		if ev == null:
			continue
		var already_present: bool = false
		for existing in InputMap.action_get_events(action_name):
			if existing is InputEventJoypadButton and ev is InputEventJoypadButton \
					and existing.button_index == ev.button_index:
				already_present = true
				break
			if existing is InputEventJoypadMotion and ev is InputEventJoypadMotion \
					and existing.axis == ev.axis and is_equal_approx(existing.axis_value, ev.axis_value):
				already_present = true
				break
		if not already_present:
			InputMap.action_add_event(action_name, ev)


## Bir action'ın ekranda gösterilecek tuş adı (ipucu yazıları için: "Eve girmek için BOŞLUK tuşuna bas").
func get_action_key_label(action_name: String) -> String:
	## Telefonda klavye yok: uyarılar ekrandaki düğmenin adını söyler (bkz. hud.gd _setup_mobile_hud).
	if MobileUI.enabled and action_name == "interact":
		return tr("ETKİLEŞİM") ## kalıba girer ("%s tuşuna bas"), Label çevirisi tutmaz (madde 446)
	var code: int = get_keybind_keycode(action_name)
	if code == KEY_NONE:
		return "?"
	if code == KEY_SPACE:
		return tr("BOŞLUK")
	return OS.get_keycode_string(code as Key).to_upper()


## Kumandayla oynanıyor mu (son girdi kumandadan geldi; bkz. gamepad_ui.gd joypad_active).
func pad_hints_active() -> bool:
	var g: Node = get_node_or_null("GamepadUi")
	return g != null and bool(g.get("joypad_active"))


## OYUN İÇİ ipucu / HUD tuş kapağı için tuş adı: kumandayla oynanıyorsa o eylemin kumanda düğmesi (A/B/X/Y/LB/RB/R3...), yoksa klavye adı
## (kullanıcı atamasına göre). Kumanda denetimi 547: "BOŞLUK tuşuna bas" iken kumandada LB'ydi, yetenek kapakları Q/E/R'ydi. Menü ekranları
## (karakter seçimi vb.) klavye adı veren `get_action_key_label`'ı kullanmaya devam eder.
func get_action_hint_label(action_name: String) -> String:
	if pad_hints_active():
		var d: Dictionary = get_keybind_joypad_descriptor(action_name)
		if not d.is_empty():
			return joypad_short_label(d)
	return get_action_key_label(action_name)


## Tuş kapağına sığan kısa kumanda adı (settings_screen.gd joypad_label uzun Türkçe adlar verir).
static func joypad_short_label(d: Dictionary) -> String:
	if int(d.get("kind", -1)) == JoypadKind.BUTTON:
		match int(d.get("button", -1)):
			JOY_BUTTON_A: return "A"
			JOY_BUTTON_B: return "B"
			JOY_BUTTON_X: return "X"
			JOY_BUTTON_Y: return "Y"
			JOY_BUTTON_LEFT_SHOULDER: return "LB"
			JOY_BUTTON_RIGHT_SHOULDER: return "RB"
			JOY_BUTTON_LEFT_STICK: return "L3"
			JOY_BUTTON_RIGHT_STICK: return "R3"
			JOY_BUTTON_BACK: return "SELECT"
			JOY_BUTTON_START: return "START"
			JOY_BUTTON_DPAD_UP: return "D-YUK"
			JOY_BUTTON_DPAD_DOWN: return "D-AŞA"
			JOY_BUTTON_DPAD_LEFT: return "D-SOL"
			JOY_BUTTON_DPAD_RIGHT: return "D-SAĞ"
		return "B%d" % int(d.get("button", -1))
	var axis: int = int(d.get("axis", -1))
	if axis == JOY_AXIS_TRIGGER_LEFT:
		return "LT"
	if axis == JOY_AXIS_TRIGGER_RIGHT:
		return "RT"
	var side: String = "L" if axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_LEFT_Y else "R"
	var neg: bool = float(d.get("sign", 1.0)) < 0.0
	var horizontal: bool = axis == JOY_AXIS_LEFT_X or axis == JOY_AXIS_RIGHT_X
	return "%s-%s" % [side, ("SOL" if neg else "SAĞ") if horizontal else ("YUK" if neg else "AŞA")]


## Ruhani Yetenek "Para" pasifi: dükkandaki altın bedelleri %10 azalır (kullanıcı isteği). Tüm dükkan fiyatları
## (shop_panel.gd _upgrade_cost/_copy_cost/_item_cost, merchant_shop_screen.gd _entry_cost) son adımda buradan geçer.
## Kalıcı "Fiyat İndirimi" geliştirmesi (Ruh Mağazası, meta_upgrades.gd) ile TOPLANIR (en fazla MetaUpgradesScript.DISCOUNT_CAP).
func shop_discount_fraction() -> float:
	var d: float = MetaUpgradesScript.bonus("discount") + Characters.signature_value(selected_char_id, "discount") ## + karaktere özel stat (Korsan, madde 677)
	if selected_spiritual == SpiritualSkillsScript.PARA:
		d += SpiritualSkillsScript.PARA_SHOP_DISCOUNT
	return minf(d, MetaUpgradesScript.DISCOUNT_CAP)


func apply_shop_discount(cost: int) -> int:
	var d: float = shop_discount_fraction()
	if d <= 0.0 or cost <= 1:
		return cost
	return maxi(1, int(round(float(cost) * (1.0 - d))))


## Dükkan alımı (kullanıcı isteği 2026-11-09: "para kazandıran ruhani yeteneğin kaç altın indirim sağlayıp kar sağladığı görünmüyor"):
## altını düşer + Para ruhani yeteneğinin indirimden sağladığı tasarrufu Shift ipucu sayacına yazar (`para_discount_saved`).
## ÖDENEN tutardan geri hesaplanır (alım yolları indirimli fiyatı zaten `apply_shop_discount` ile alıyor). Yeni bir dükkan alım yolu eklersen
## `gold -= cost` yerine bunu çağır; yoksa indirim sayacı o alımı görmez.
func spend_shop_gold(cost: int) -> void:
	gold -= cost
	var saved: float = para_discount_saved(cost)
	if saved > 0.0:
		BalanceLogScript.on_util("s:ruhani_para", "discount", saved)
		BalanceLogScript.on_util("s:ruhani_para", "profit", saved)


## `paid` altına alınan bir şeyde Para ruhanisinin indirimi (altın, kesirli): indirimin kalıcı geliştirmeyle ortak toplamından Para'nın payı.
func para_discount_saved(paid: int) -> float:
	if selected_spiritual != SpiritualSkillsScript.PARA or paid <= 1:
		return 0.0
	var raw_sum: float = MetaUpgradesScript.bonus("discount") + Characters.signature_value(selected_char_id, "discount") + SpiritualSkillsScript.PARA_SHOP_DISCOUNT
	var d: float = minf(raw_sum, MetaUpgradesScript.DISCOUNT_CAP)
	if d <= 0.0 or d >= 1.0:
		return 0.0
	var full: float = float(paid) / (1.0 - d)
	return (full - float(paid)) * SpiritualSkillsScript.PARA_SHOP_DISCOUNT / raw_sum


## ---------- Seyyar Satıcı güvenli bölgesi ----------
## Kullanıcı isteği: "Dükkanın olduğu alanda ... 3 kat daha geniş[tir] ...
## Dışardaki yaratıklar oyuncular bariyerin içindeyken geçirilen zamanla
## güçlenmez veya yeni yaratıklar spawn olmaz." - traveling_merchant.gd
## satıcı belirdiğinde/ayrıldığında bu üç alanı günceller, enemy.gd/
## enemy_spawner.gd/player.gd hepsi BURADAN (tek kaynak) okuyor.
var merchant_zone_active: bool = false
var merchant_zone_pos: Vector2 = Vector2.ZERO
## Şovalye Adam'ın Koruma Baloncuğu'nun (bkz. player.gd PALADIN_ULTI_ZONE_
## RADIUS = 126.0) eskiden TAM 3 katıydı (kullanıcı isteği: "3 kat daha
## geniştir"). DÜZELTME (kullanıcı isteği: "seyyar satıcının kalkan
## bariyerini %30 küçült") - görsel bariyer (bkz. traveling_merchant.gd
## _create_protection_bubble, bubble.radius = MERCHANT_ZONE_RADIUS) bu
## değere DOĞRUDAN bağlı, o yüzden gerçek güvenli bölge de birlikte
## küçültüldü - aksi halde görünen bariyer ile gerçekte güvenli olan alan
## birbirini tutmazdı. 378.0 * 0.7 = 264.6. İkinci tur (kullanıcı isteği 2026-09-26: "seyyar satıcının koruma kalkanının
## boyutunu %30 küçült"): 264.6 * 0.7 = 185.22 - görsel kubbe, güvenli bölge, düşman itme sınırı ve ses boğma halkası
## hepsi bu tek sabitten okuyor.
const MERCHANT_ZONE_RADIUS := 185.22

func is_position_in_merchant_zone(pos: Vector2) -> bool:
	return merchant_zone_active and merchant_zone_pos.distance_to(pos) <= MERCHANT_ZONE_RADIUS


## enemy_spawner.gd'nin _any_living_player_outdoors()'unun TERSİ: sadece
## bölge aktifse VE canlı HER oyuncu (yerel + tüm uzaklar) şu an bölge
## içindeyse true döner. Tek bir oyuncu bile dışarıda kalırsa false -
## takım, biri dışarıda dövüşürken diğeri bölgede "kamp yaparak" zorluğu/
## spawn'ı donduramaz (kullanıcı isteği: "tabii eğer herkes bariyerin
## içindeyse").
func all_living_players_in_merchant_zone() -> bool:
	if not merchant_zone_active:
		return false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var found_any: bool = false
	var local_p: Node = tree.get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		found_any = true
		if not (local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()):
			return false
	if NetworkManager.is_multiplayer_active:
		for rp: Node in tree.get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true:
				continue
			found_any = true
			var rp_in_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_in_zone:
				return false
	return found_any


## NOT: Eskiden burada testi amaçlı bir "saniyede 1 altın" taban gelir
## (gold_regen_timer/GOLD_REGEN_INTERVAL) VE satın alınabilen Maden/Altın
## Toplayıcı yatırımlarının pasif üretimi vardı - ikisi de kullanıcı
## istekleriyle KALDIRILDI (bkz. yukarıdaki "altın toplayıcı ve madeni
## oyundan tamamen kaldır" notu). Artık altın SADECE savaşarak (düşman
## düşürmesi, bkz. gold_drop.gd) ve seviye atlama ödülüyle kazanılıyor.
## 2026-11-14 (kullanıcı: "oyun aktif olduğu sürece 2 saniyede 1 altın kazansın, +1 +1 diye gösterilmicek"): SESSİZ pasif gelir geri
## geldi - bkz. _process_passive_gold.
const PASSIVE_GOLD_INTERVAL := 5.0 ## sn; 2026-11-15 (kullanıcı: "önerdiğin her şeyi yap, oyun kolay olmasın"): 2 -> 5 (oyuncu başı 30 -> 12 altın/dk; yaratık altını artık takımca bölündüğü için zayıf oyuncunun geliri buna bağlı değil, madde 700)
const PASSIVE_GOLD_AMOUNT := 1
## Bu makinede SESSİZ kazanılan toplam altın (hiç azalmaz, reset() sıfırlamaz): gold_gain_popup.gd sayaç artışından bunun artışını düşer,
## böylece pasif gelir "+1" yazısı çıkarmaz (sayaç yine artar).
var passive_gold_total: int = 0
var _passive_gold_left: float = PASSIVE_GOLD_INTERVAL
## Birim test çalıştırıcısı (tools/enemy_rewrite/run_tests.gd) kapatır: altını TAM sayan testler gerçek kare beklerken +1 görmesin.
var passive_gold_enabled: bool = true


## Pasif altın: oyun saati aktığı sürece (oyun bitmedi, açılış geri sayımı / satıcı bölgesi değil, ağaç duraklatılmadı) her makine KENDİ
## oyuncusuna PASSIVE_GOLD_INTERVAL sn'de 1 altın verir - altın kişisel, ağa gitmez (her eş kendi saatini sayar). Menüde de game_time aktığı için oyuncu
## sahnede yoksa ("player" grubu boş) altın verilmez. Ölü / yerde yatan oyuncu da kazanır ("oyun aktif olduğu sürece").
func _process_passive_gold(delta: float) -> void:
	if not passive_gold_enabled:
		return
	_passive_gold_left -= delta
	if _passive_gold_left > 0.0:
		return
	_passive_gold_left = maxf(0.0, _passive_gold_left + PASSIVE_GOLD_INTERVAL)
	if get_tree().get_first_node_in_group("player") == null:
		return
	passive_gold_total += PASSIVE_GOLD_AMOUNT
	gold += PASSIVE_GOLD_AMOUNT


func _process(delta: float) -> void:
	## Kullanıcı isteği: "yaratıklar ... geçirilen zamanla güçlenmez" - zorluk
	## SADECE game_time'a bağlı olduğu için (bkz. enemy_spawner.gd
	## _current_tier/_current_interval) herkes seyyar satıcının güvenli
	## bölgesindeyken bu saat tamamen duruyor - dışarıdaki hâlâ hayattaki
	## yaratıklar donduğu andaki güçlerinde kalır, yeni bir Kademe'ye
	## geçilmez. is_game_over ile AYNI basit koruma deseni.
	if not is_game_over:
		## Açılış (madde 313): yaratıklar daha adaya varmadı - saat geri sayım bitince başlar.
		if not all_living_players_in_merchant_zone() and not invasion_pending:
			game_time += delta
			_process_passive_gold(delta)
		if _mini_shop_cooldown_remaining > 0.0:
			_mini_shop_cooldown_remaining -= delta
	## Dirilme hakkı yenilenmesi - bkz. _process_revive_regen üstündeki not.
	if not is_game_over:
		_process_revive_regen(delta)


var max_revives: int = 3 ## bu makinenin oyuncusunun başlangıç hakkı: 3 + kalıcı "Dirilme Hakkı" geliştirmesi (bkz. reset)
## Kalıcı "Ücretsiz Karıştırma" geliştirmesi: HER level atlama kartında (her level_up_screen açılışında) bedava karıştırma hakkı.
## Hak koşu başına değil kart başına: kullanılan sayısı ekranın kendisinde tutulur (level_up_screen.gd _free_rerolls_used).
var free_rerolls_per_card: int = 0
var reroll_cost_mult: float = 1.0 ## Ruh Ağacı "Kumarbaz" (madde 888): ücretli level kartı karıştırması bu kadar pahalı
## EVRİM kartı (5 levelde bir) karıştırması için KOŞU BAŞINA ücretsiz hak (2026-11-13, kullanıcı: "oyun başına en fazla 2"). reset() doldurur:
## MetaUpgrades.BASE_FREE_EVO_REROLLS (1) + kalıcı "Evrim Karıştırma" geliştirmesi (+1) = en fazla 2. Altınla karıştırma yok.
## Çok oyunculuda her oyuncu kendi makinesindeki hakkı harcar.
var free_evo_rerolls_left: int = 0
## Tek oyunculu (ve multiplayer'da eski/yedek yol) için - tek oyuncu olduğu
## için zaten "kişisel" sayılır, dokunulmadı.
var revives_remaining: int = 3

## DÜZELTME (kullanıcı isteği: "multiplayerda canların takım canı değil
## kişisel olmasını istiyorum herkesin 3 canı olacak") - eskiden yukarıdaki
## TEK revives_remaining TÜM takımın PAYLAŞILAN canlanma hakkıydı (biri
## harcayınca herkesin hakkı azalıyordu). Artık multiplayer'da her oyuncunun
## KENDİ bağımsız hakkı bu sözlükte (peer_id -> kalan hak) tutuluyor - bkz.
## network_manager.gd _consume_revive_authoritative/sync_revive_consumed.
## Henüz hiç harcanmamış bir peer_id burada YOK demektir, o yüzden
## get_peer_revives() görmediği bir id için max_revives döndürür (yeni
## katılan/henüz hiç ölmemiş oyuncu için ayrıca bir "başlangıç" ataması
## gerekmiyor).
var peer_revives: Dictionary = {}

func get_peer_revives(peer_id: int) -> int:
	## Henüz bildirilmemiş BAŞKA bir oyuncu için taban 3 (kendi geliştirmesini NetworkManager.announce_meta_revive_bonus ile bildirir);
	## bu makinenin oyuncusu için max_revives (taban + kendi geliştirmesi).
	var local_id: int = multiplayer.get_unique_id() if multiplayer != null and multiplayer.has_multiplayer_peer() else 0
	var fallback: int = max_revives if peer_id == local_id or local_id == 0 else MetaUpgradesScript.BASE_REVIVES
	return int(peer_revives.get(peer_id, fallback))


signal revives_updated(remaining: int)

## Kullanıcı isteği (2026-09-24, eski "1 hak kalınca 3 dakikada bir +1" kuralının YERİNE): "Son 1 canı kalan kişi
## öldüğünde son canı da ölüp cansız kaldığında 1 tane kalp 5 dakikalık bir yenilenme sürecine girsin bu sadece 1 can
## bile kalmadığında olsun. yani yenilenme sadece 1 can verebilir ... altında da bekleme süresi görünsün." - sayaç
## SADECE hak tam 0'ken işler, dolunca hakkı 1 yapar (asla 1'in üstüne çıkarmaz); 1+ hak varken hiç işlemez. Tek
## oyunculuda (anahtar 0 -> revives_remaining) ve çok oyunculuda (peer_id -> peer_revives) aynı kural. Çok oyunculuda
## host yetkili (bkz. network_manager.gd _consume_revive_authoritative ile AYNI mimari); istemciler kalan süreyi
## NetworkManager.sync_revive_regen'den alıp HUD için yerelde sayar (bkz. get_revive_regen_left).
## Kalıcı ölmüş (izleyici) bir oyuncuda da işler - hak kendiliğinden diriltmez, sadece sonraki ölüm için hazır bekler
## (dükkandan diriltme satın alınırsa işe yarar).
## Kalkan TÜRLERİNİN (ShieldEnchantDefs) kendi yenilenme değeri çarpanı (kullanıcı isteği 2026-10-14: "kalkanların kalkan yenilenmesi %30").
## Sadece ShieldEnchantDefs.stats() (oyun + kart/demirci metinleri aynı sayıyı gösterir); eşya düz/yüzde yenilenmesi, Şovalye Q, Aegis, Kalkan Bağı, evcil/görev kalkanları DEĞİŞMEDİ.
const SHIELD_REGEN_SPEED_MULT := 1.3
## GÜNCELLEME (kullanıcı isteği 2026-10-14: "hiç can kalmadığında değil her kalp eksildiğinde kalp yenilenme süresi başlayacak: 2 kalp varsa 8 dk,
## 1 kalp varsa 6,5 dk, 0 kalp varsa 5 dk"): sayaç artık azami kalbin ALTINDA olunca işler (eskiden sadece 0'ken); süre MEVCUT kalp sayısına göre
## seçilir (2+ kalp 8 dk, 1 kalp 6,5 dk, 0 kalp 5 dk). Süre dolunca +1 kalp verilir, hâlâ azamının altındaysa sayaç yeni kalp sayısının süresiyle
## yeniden başlar. Sayaç çalışırken kalp sayısı değişirse (kalp harcandı / dükkandan alındı) kalan süre yeni sürenin ÜSTÜNE çıkamaz (min ile kısılır).
const REVIVE_REGEN_INTERVAL := 300.0 ## 0 kalpken: 5 dakika
const REVIVE_REGEN_INTERVAL_ONE_HEART := 390.0 ## 1 kalpken: 6,5 dakika
const REVIVE_REGEN_INTERVAL_TWO_PLUS := 480.0 ## 2+ kalpken: 8 dakika
const REVIVE_REGEN_SYNC_INTERVAL := 5.0 ## host, istemci aynasını bu aralıkla düzeltir (kayma birikmesin)
## Anahtar -> kalan saniye (tek oyunculu: 0, çok oyunculu: peer_id). Host/tek oyunculuda gerçek sayaç, istemcide ayna.
var _revive_regen_left: Dictionary = {}
var _revive_regen_sync_timer: float = 0.0
## YANINDA BEKLEYEN ARKADAŞ HIZLANDIRMASI (kullanıcı isteği 2026-10-08: "bir arkadaş öldüğünde ve hiç canı kalmadığında canının 5 dakikalık
## bekleme süresi, yanında bulunan ve onu diriltmek için yanında bekleyen her arkadaş başına %80 hızlansın"): hakkı 0 olan oyuncu ölü/yerde
## yatan durumdaysa ve cesedinin ETRAFINDA (diriltme kanalının menzilinde) hayatta, yerde yatmayan arkadaşlar varsa sayaç her arkadaş için
## +%80 hızlı akar: hız = 1 + 0.8 x arkadaş sayısı (TOPLAMSAL: 1 arkadaş 1,8x, 2 arkadaş 2,6x, 3 arkadaş 3,4x). Hakkı olan ya da hâlâ
## yaşayan oyuncuda etkisiz (sayaç zaten sadece hak 0'ken işler). Menzil player.gd REVIVE_RANGE ile AYNI (testle eşitliği doğrulanır).
const REVIVE_REGEN_ASSIST_BONUS := 0.8
const REVIVE_REGEN_ASSIST_RANGE := 90.0
const REVIVE_REGEN_ASSIST_CHECK_INTERVAL := 0.25 ## host: yakındaki arkadaş sayısı bu aralıkla yeniden sayılır
var _revive_regen_assist: Dictionary = {} ## host: peer_id -> yanında bekleyen arkadaş sayısı
var _revive_regen_rate: Dictionary = {} ## peer_id -> sayaç hızı (host: hesaplanan, istemci: host'tan gelen ayna)
var _revive_regen_rate_sent: Dictionary = {} ## host: istemcilere son bildirilen hız
var _revive_assist_timer: float = 0.0


static func revive_regen_rate(assist_count: int) -> float:
	return 1.0 + REVIVE_REGEN_ASSIST_BONUS * float(maxi(0, assist_count))


## Mevcut kalp sayısına göre bir kalbin yenilenme süresi (saniye): 0 -> 300, 1 -> 390, 2+ -> 480.
static func revive_regen_interval(hearts: int) -> float:
	if hearts <= 0:
		return REVIVE_REGEN_INTERVAL
	if hearts == 1:
		return REVIVE_REGEN_INTERVAL_ONE_HEART
	return REVIVE_REGEN_INTERVAL_TWO_PLUS


## Host: bir oyuncunun yenilenmeyle ulaşabileceği azami kalp. Kendi makinem: max_revives; diğerleri: tabanın üstü, o oyuncunun
## gördüğümüz en yüksek kalp sayısı (kalıcı "Dirilme Hakkı" geliştirmesi ilan edilince peer_revives'a yazılır, bkz. announce_meta_revive_bonus).
var _revive_peak: Dictionary = {} ## peer_id -> görülen en yüksek kalp sayısı
var _revive_regen_hearts: Dictionary = {} ## peer_id -> sayaç çalışırken son görülen kalp sayısı (değişince kalan süre kısılır)


func _revive_cap_for(peer_id: int, hearts: int) -> int:
	var local_id: int = multiplayer.get_unique_id() if multiplayer != null and multiplayer.has_multiplayer_peer() else 0
	if peer_id == local_id or local_id == 0:
		return maxi(max_revives, hearts)
	var peak: int = maxi(int(_revive_peak.get(peer_id, 0)), hearts)
	_revive_peak[peer_id] = peak
	return maxi(MetaUpgradesScript.BASE_REVIVES, peak)


## peer_id'nin oyuncu düğümü: yerel Player ya da peer_id'li RemotePlayer (ceset sahnede KALIR, bkz. remote_player.gd _play_death_animation).
func _player_node_for_peer(peer_id: int) -> Node2D:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	if peer_id == my_id:
		return tree.get_first_node_in_group("player") as Node2D
	for rp: Node in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and int(rp.get("peer_id")) == peer_id:
			return rp as Node2D
	return null


## Host: peer_id ölü/yerde yatıyorsa cesedinin menzilindeki hayatta (ölü ve yerde yatan DEĞİL) arkadaş sayısı; yaşıyorsa 0.
func revive_assist_count(peer_id: int) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var corpse: Node2D = _player_node_for_peer(peer_id)
	if tree == null or corpse == null or not is_instance_valid(corpse):
		return 0
	if corpse.get("is_dead") != true and corpse.get("is_downed") != true:
		return 0
	var anchor: Vector2 = corpse.global_position
	if corpse.has_method("_revive_anchor_position"):
		anchor = corpse.call("_revive_anchor_position") ## Hadime hayaleti: ceset
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var count: int = 0
	var candidates: Array = tree.get_nodes_in_group("remote_players").duplicate()
	if peer_id != my_id:
		candidates.append(tree.get_first_node_in_group("player"))
	for n in candidates:
		if n == null or not is_instance_valid(n) or n == corpse or not (n is Node2D):
			continue
		if n.get("is_dead") == true or n.get("is_downed") == true:
			continue
		if (n as Node2D).global_position.distance_to(anchor) <= REVIVE_REGEN_ASSIST_RANGE:
			count += 1
	return count


func _process_revive_regen(delta: float) -> void:
	if not NetworkManager.is_multiplayer_active:
		var hearts_sp: int = revives_remaining
		if hearts_sp >= max_revives:
			_revive_regen_left.erase(0)
			return
		var interval_sp: float = revive_regen_interval(hearts_sp)
		var left_sp: float = minf(float(_revive_regen_left.get(0, interval_sp)), interval_sp) - delta
		if left_sp <= 0.0:
			revives_remaining = hearts_sp + 1
			if revives_remaining >= max_revives:
				_revive_regen_left.erase(0)
			else:
				_revive_regen_left[0] = revive_regen_interval(revives_remaining)
			revives_updated.emit(revives_remaining)
		else:
			_revive_regen_left[0] = left_sp
		return
	if not NetworkManager.is_host:
		## İstemci aynası: sadece HUD göstergesi için geri sayar (host'un bildirdiği hızla); hakkı host verir (sync_revive_consumed).
		for key in _revive_regen_left.keys():
			_revive_regen_left[key] = maxf(0.0, float(_revive_regen_left[key]) - delta * float(_revive_regen_rate.get(key, 1.0)))
		return
	_revive_regen_sync_timer -= delta
	var periodic_sync: bool = _revive_regen_sync_timer <= 0.0
	if periodic_sync:
		_revive_regen_sync_timer = REVIVE_REGEN_SYNC_INTERVAL
	_revive_assist_timer -= delta
	var recount_assist: bool = _revive_assist_timer <= 0.0
	if recount_assist:
		_revive_assist_timer = REVIVE_REGEN_ASSIST_CHECK_INTERVAL
	for peer_id in NetworkManager.lobby_players.keys():
		var hearts: int = get_peer_revives(peer_id)
		if hearts >= _revive_cap_for(int(peer_id), hearts):
			if _revive_regen_left.has(peer_id):
				_revive_regen_left.erase(peer_id)
				_revive_regen_assist.erase(peer_id)
				_revive_regen_rate.erase(peer_id)
				_revive_regen_rate_sent.erase(peer_id)
				_revive_regen_hearts.erase(peer_id)
				NetworkManager.sync_revive_regen.rpc(peer_id, -1.0)
			continue
		var interval: float = revive_regen_interval(hearts)
		var started: bool = not _revive_regen_left.has(peer_id)
		## Sayaç çalışırken kalp sayısı değiştiyse (harcandı / satın alındı) kalan süre yeni sürenin üstüne çıkamaz; istemciye hemen bildirilir.
		var hearts_changed: bool = not started and int(_revive_regen_hearts.get(peer_id, hearts)) != hearts
		_revive_regen_hearts[peer_id] = hearts
		if recount_assist or started:
			_revive_regen_assist[peer_id] = revive_assist_count(int(peer_id))
		var rate: float = revive_regen_rate(int(_revive_regen_assist.get(peer_id, 0)))
		_revive_regen_rate[peer_id] = rate
		var left: float = minf(float(_revive_regen_left.get(peer_id, interval)), interval) - delta * rate
		if left <= 0.0:
			_revive_regen_assist.erase(peer_id)
			_revive_regen_rate.erase(peer_id)
			_revive_regen_rate_sent.erase(peer_id)
			var new_hearts: int = hearts + 1
			peer_revives[peer_id] = new_hearts
			NetworkManager.sync_revive_consumed.rpc(peer_id, new_hearts)
			if new_hearts >= _revive_cap_for(int(peer_id), new_hearts):
				_revive_regen_left.erase(peer_id)
				_revive_regen_hearts.erase(peer_id)
				NetworkManager.sync_revive_regen.rpc(peer_id, -1.0)
			else:
				## Hâlâ azamının altında: sayaç yeni kalp sayısının süresiyle baştan başlar.
				var next_interval: float = revive_regen_interval(new_hearts)
				_revive_regen_left[peer_id] = next_interval
				_revive_regen_hearts[peer_id] = new_hearts
				NetworkManager.sync_revive_regen.rpc(peer_id, next_interval, 1.0)
			continue
		_revive_regen_left[peer_id] = left
		## Hız değişince (arkadaş geldi/gitti) hemen bildir ki istemcideki geri sayım doğru hızda aksın.
		var rate_changed: bool = absf(float(_revive_regen_rate_sent.get(peer_id, 1.0)) - rate) > 0.001
		if started or periodic_sync or rate_changed or hearts_changed:
			_revive_regen_rate_sent[peer_id] = rate
			NetworkManager.sync_revive_regen.rpc(peer_id, left, rate)


## İstemcide host'tan gelen kalan süre (bkz. NetworkManager.sync_revive_regen); seconds_left < 0 = sayaç yok. rate: sayaç hızı (1 = normal).
func apply_revive_regen_sync(peer_id: int, seconds_left: float, rate: float = 1.0) -> void:
	if seconds_left < 0.0:
		_revive_regen_left.erase(peer_id)
		_revive_regen_rate.erase(peer_id)
	else:
		_revive_regen_left[peer_id] = seconds_left
		_revive_regen_rate[peer_id] = maxf(rate, 0.0)


## Bu istemcinin KENDİ kalbinin yenilenmesine kalan saniye; sayaç yoksa -1 (HUD, revive_hearts_hud.gd okur).
func get_local_revive_regen_left() -> float:
	var key: int = 0
	if NetworkManager.is_multiplayer_active:
		key = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return float(_revive_regen_left.get(key, -1.0))


## Bu istemcinin kalbinin sayacı şu an kaç kat hızlı akıyor (yanında bekleyen arkadaşlar; 1 = normal). HUD "x2.6" yazar.
func get_local_revive_regen_rate() -> float:
	var key: int = 0
	if NetworkManager.is_multiplayer_active:
		key = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return float(_revive_regen_rate.get(key, 1.0))


## Ortak Takım Seviyesi ve EXP Havuzu (Multiplayer & Tek Oyunculu)
var team_level: int = 1
var team_xp: float = 0.0
## Kullanıcı isteği (İKİNCİ tur - ilk turdaki "karekök" düzeltmesi yönü TERS
## çevirmişti, bkz. aşağıdaki tarihçe): "Erken levellerde hafif kolay, sonraki
## levellerde hafif zorlaşsın - şu anki hali tam tersi olmuş. İlerleyen
## levellerde aşırı zor olmasın, genel olarak da aşırı kolay olmasın."
##
## TARİHÇE:
## 1) ORİJİNAL EĞRİ (üstel, XP_GROWTH_FACTOR=1.192 çarpımı): L1'de 15 XP
##    (neredeyse anında level atlanıyordu), L10'da 76, L20'de 487, L30'da
##    1267 XP. Erken oyun aşırı kolay, geç oyun aşırı zordu.
## 2) İLK DÜZELTME (karekök eğrisi, BASE 50 + 25*sqrt(level-1)): bunun
##    TERSİNE düştü - L1'de 50 XP ile başlıyordu (eskisinden daha zor
##    başlangıç) ama artış hızı seviye başına küçüldüğü için L20'den sonra
##    neredeyse düzleşiyordu (L20: 159, L30: 185, L50: 225 - aşırı kolay
##    geç oyun). Yani "erken kolay, geç hafif zor" isteğinin TAM TERSİ.
##
## 3) BU EĞRİ (doğru yön): gereksinim düşük bir tabanla başlar (erken
##    levellerde hızlı atlama = kolay), sonra HER seviyede bir öncekinden
##    biraz daha FAZLA XP istenir (artış miktarı seviye başına büyür = hafif
##    zorlaşma) - ama bu artış miktarının kendisi bir TAVANDA (MAX_XP_
##    INCREMENT) sınırlanır, yani belirli bir noktadan sonra artış SABİT
##    kalır ve asla üstel şekilde patlamaz ("aşırı zor" olmaz).
##
## Örnek gereksinimler (L1'den itibaren): 30, 36, 44, 54, 66, 80, 96, 114,
## 134, 156 (L10), 204 (L12, tavana ulaşıldı), 276 (L15), 396 (L20),
## 636 (L30), 1116 (L50) - eskisinden (sqrt eğrisi) erken levellerde daha
## kolay, geç levellerde belirgin şekilde daha zor, ama üstel eğrideki gibi
## hiçbir noktada patlamıyor (seviye başına artış hiçbir zaman MAX_XP_
## INCREMENT'i aşmıyor).
## DÜZELTME (kullanıcı isteği: "level atlamak hala çok kolay, şuanki halinin
## %60'ı kadar kolay olsun") - eğrinin 4 sabiti de (BASE/MIN/GROWTH/MAX)
## AYNI ×(1/0.6)=×5/3 çarpanıyla büyütüldü. _xp_needed_for_level() bu 4
## sabitin SADECE doğrusal bir bileşimi olduğu için (başka hiçbir üstel/
## sabit terim yok) bu, eğrinin ŞEKLİNİ (kaç seviyede tavana ulaşılacağı,
## RAMP_STEPS=10) KORUYUP çıktının HER seviyede aynı oranda (×5/3) daha
## fazla XP istemesini sağlıyor - "erken kolay, geç hafif zor" karakteri
## aynen kalıyor, sadece tamamı ~%67 daha zorlaştı.
## DÜZELTME (kullanıcı isteği: "level atlamayı genel olarak %50 zorlaştır") -
## bkz. hemen üstteki DÜZELTME notuyla AYNI yöntem: eğrinin 4 sabiti de
## (BASE/MIN/GROWTH/MAX) AYNI ×1.5 çarpanıyla büyütüldü - şekil (RAMP_STEPS,
## kaç seviyede tavana ulaşılacağı) korunuyor, sadece her seviye %50 daha
## fazla XP istiyor.
const BASE_XP_NEEDED := 75.0
## Seviye 1'den 2'ye geçiş için gereken ilk artış - düşük tutulur ki erken
## oyun hızlı ve kolay hissettirsin.
const MIN_XP_INCREMENT := 15.0
## Her sonraki seviye atlayışında bir önceki artışa eklenen miktar - eğrinin
## "hafifçe zorlaşan" kısmı. Büyütmek zorlaşmayı hızlandırır.
const XP_INCREMENT_GROWTH := 5.0
## Seviye başına artışın asla aşamayacağı tavan - eğrinin "aşırı zor
## olmasın" kısmı. Bu tavana ulaşıldıktan sonra her seviye SABİT bu kadar
## XP daha ister (doğrusal büyüme), üstel/patlayan bir artış YOK.
## Kullanıcı isteği (2026-09-24 denge turu): 60 -> 110. Sadece rampadan SONRAKİ (seviye 12+) adımları etkiler -
## rampa toplamı (MIN_XP_INCREMENT/XP_INCREMENT_GROWTH) bu sabite bağlı değil, seviye 1-11 eğrisi birebir aynı.
## Kök neden: yaratık başına XP geç oyunda ~16 kat büyürken gereksinim sabit +60 artıyordu, seviye hızlanıyordu.
const MAX_XP_INCREMENT := 110.0
## Artışın MIN_XP_INCREMENT'ten MAX_XP_INCREMENT'e ulaşması kaç seviye
## sürer (6, 8, 10, ..., 24 -> 10 adım). MAX_XP_INCREMENT/MIN_XP_INCREMENT/
## XP_INCREMENT_GROWTH değiştirilirse bu da elle güncellenmeli.
const RAMP_STEPS := 10
## Kullanıcı isteği (2026-09-30): "level atlamayı %10 kolaylaştırır mısın genel olarak" - her seviyenin gereksinimi x0.9.
## Eğrinin 4 sabitine dokunmadan tek çarpan: şekil (rampa, tavan) aynen kalır, her seviye %10 daha az XP ister.
const XP_NEEDED_MULT := 0.9
## 2026-10-18 (madde 269, kullanıcı onayı: "1-3-4"): sonsuz mod koşusunda (Elara, 113 dk) seviye 306'ya çıktı - 306. seviye 4,4M XP ister, normal oyunun sonu (seviye ~60) 143k;
## her seviye +1 saldırı gücü, +15 can, +1 parça yuvası, +1 kart verdiği için güç eğrisi koptu. Seviye 60'tan SONRA her seviye artışı (MAX_XP_INCREMENT) ayrıca
## XP_LATE_INCREMENT_GROWTH kadar büyür (n. seviyede +3n): normal oyun (seviye <= ~60) etkilenmez, sonsuzda seviye 306 yerine ~190'a iner (aynı XP gelirinde).
const XP_LATE_FROM_LEVEL := 60
const XP_LATE_INCREMENT_GROWTH := 3.0
## Toplam XP bonusu (kart + Tecrübe Kitabı vb.) üst sınırı +%100: 41 Tecrübe Kitabı +%205 XP veriyordu (seviye -> yuva -> kitap -> seviye geri beslemesi).
const EXP_GAIN_CAP := 1.0
var team_xp_needed: float = round(BASE_XP_NEEDED * XP_NEEDED_MULT)


## Ham XP bonusunu (exp_gain_percent) üst sınırla etkin bonusa çevirir. XP orbu (xp_orb.gd), uzak oyuncu (remote_player.gd) ve stat paneli AYNI işlevi okur.
func effective_exp_gain(raw: float) -> float:
	return clampf(raw, 0.0, EXP_GAIN_CAP)

## Bir SONRAKİ seviye için gereken XP (bkz. yukarıdaki eğri notu). Her
## seviye atlayışı bir "adım" sayılır (1'den level-1'e kadar); ilk
## RAMP_STEPS adımın artışı MIN_XP_INCREMENT'ten başlayıp XP_INCREMENT_
## GROWTH ile büyür, ondan sonraki adımlar sabit MAX_XP_INCREMENT ekler.
## Tam sayıya yuvarlanıyor ki HUD'da "143 / 156" gibi düzgün görünsün.
func _xp_needed_for_level(level: int) -> float:
	var steps: int = maxi(level - 1, 0)
	var ramp_steps_done: int = mini(steps, RAMP_STEPS)
	var ramp_sum: float = ramp_steps_done * MIN_XP_INCREMENT \
			+ XP_INCREMENT_GROWTH * (ramp_steps_done * (ramp_steps_done - 1) / 2.0)
	var capped_steps: int = maxi(steps - RAMP_STEPS, 0)
	var capped_sum: float = capped_steps * MAX_XP_INCREMENT
	## Geç oyun eğrisi (XP_LATE_FROM_LEVEL üstü): artış her seviyede XP_LATE_INCREMENT_GROWTH kadar daha büyür -> toplam growth * n(n+1)/2.
	var late_n: int = maxi(level - XP_LATE_FROM_LEVEL, 0)
	var late_sum: float = XP_LATE_INCREMENT_GROWTH * float(late_n) * float(late_n + 1) / 2.0
	return round((BASE_XP_NEEDED + ramp_sum + capped_sum + late_sum) * XP_NEEDED_MULT)

## #48 DÜZELTME (kullanıcı isteği: "Level kartı reroll'u altınla olsun,
## level başına +1 altın"): her takım seviye atlayışında oyuncuya kişisel
## +1 altın veriliyor - böylece reroll'a (bkz. level_up_screen.gd
## LEVEL_UP_REROLL_COST) harcanacak bir kaynak birikiyor. Altın KİŞİSEL
## olduğu için (bkz. gold_drop.gd yorumları) bu artış hem host'un DOĞRUDAN
## _level_up_team() çağırdığı yolda HEM DE her istemcinin senkronize
## set_team_xp_state() çağırdığı yolda AYRI AYRI uygulanıyor - yoksa
## sadece host altın kazanıp diğer oyuncular hiç kazanmazdı.
const LEVEL_UP_GOLD_REWARD := 1

signal team_xp_changed(current: float, needed: float)
signal team_leveled_up(new_level: int)
## Görev sistemi (bkz. world_event_manager.gd) için: bir yaratık öldüğünde HOST'ta yayınlanır
## (enemy.gd die() zaten sadece host'ta çalışıyor - bkz. o fonksiyonun dosya başı notu). "Alanı
## Güvenceye Al" görevi bunu dinleyip ölüm konumu görev alanının içindeyse sayacı artırır.
## Ayrı bir RPC/ağ senkronu GEREKMİYOR: world_event_manager zaten sadece host'ta sayıyor ve
## ilerlemeyi (bkz. broadcast_world_event_progress) kendi standart yayınıyla istemcilere iletiyor.
signal enemy_died(death_pos: Vector2)
## "Ağacı Koru" görevi (bkz. world_event_manager.gd/mission_tree.gd) aktifken yaratıkların
## _apply_aggro_overrides ile hedefini buraya yönlendirmesi için - merchant_zone_pos/active
## İLE AYNI desen (paylaşılan global durum GameManager üzerinden). enemy.gd SADECE host'ta
## çalıştığı için bu değer client'larda hiç okunmaz/önemli değildir.
var defend_tree_active: bool = false
var defend_tree_ref: Node2D = null
## EV KUŞATMASI + AÇILIŞ (madde 313, house_intro.gd / house_siege.gd): açılış (huzur -> deprem -> 30 sn geri sayım) sürerken
## true - yaratık doğmaz, oyun saati (game_time) işlemez; geri sayım bitince host false yapar (herkese eşitlenir). Varsayılan
## false: açılışı yalnız gerçek oyun başı (house_interior.gd) açar, testler/yeniden katılım etkilenmez.
var invasion_pending: bool = false
## Ev yıkılınca dışarı atılan BABAANNE (savaşamaz, can 100): yaratıklar ona da saldırır (enemy_world_bridge.gd hedef listesi,
## enemy_projectile.gd isabet). Dışarıda ve canlıyken dolu, yoksa null.
var babaanne_target: Node2D = null
## Babaanne öldü: bu koşuda bir daha dirilmez (evde de görünmez).
var babaanne_dead: bool = false

func add_team_xp(amount: float) -> void:
	if amount <= 0.0 or is_game_over:
		return
	team_xp += amount
	team_xp_changed.emit(team_xp, team_xp_needed)
	while team_xp >= team_xp_needed:
		_level_up_team()

func _level_up_team() -> void:
	team_level += 1
	team_xp -= team_xp_needed
	## bkz. _xp_needed_for_level üstündeki eğri notu - eskiden burada üstel
	## çarpma vardı (team_xp_needed * XP_GROWTH_FACTOR), artık gereksinim
	## doğrudan seviyenin fonksiyonu (her zaman aynı sonucu verir, yeniden
	## yüklenen/geç kalan istemcilerde sapma birikmez).
	team_xp_needed = _xp_needed_for_level(team_level)
	gold += LEVEL_UP_GOLD_REWARD
	team_leveled_up.emit(team_level)
	team_xp_changed.emit(team_xp, team_xp_needed)

func set_team_xp_state(new_xp: float, new_needed: float, new_level: int) -> void:
	var old_level: int = team_level
	team_xp = new_xp
	team_xp_needed = new_needed
	team_level = new_level
	team_xp_changed.emit(team_xp, team_xp_needed)
	if new_level > old_level:
		for lvl in range(old_level + 1, new_level + 1):
			gold += LEVEL_UP_GOLD_REWARD
			team_leveled_up.emit(lvl)


## Kullanıcı isteği: "haritamdaki 'su' ve 'ev' layerlarını collisionshape
## olarak atar mısın, bunların olduğu hiçbir şeye hiç kimse giremez,
## yaratıklar orada spawnlanamaz, içinden geçemez" - TileSet'e fiziksel
## collision shape EKLEMEK yerine (bkz. scenes/harita_baked.tscn: TÜM
## TileMapLayer'lar TEK bir paylaşılan TileSet kullanıyor - aynı atlas
## karosu başka bir katmanda da kullanılırsa collision oraya da "sızardı";
## ayrıca YATI her yeniden bake'te TileSet'i sıfırdan ürettiği için elle
## eklenen fiziği kaybederdi, bkz. tools/bake_harita.gd) doğrudan KARO
## SORGUSUNA dayalı hafif bir engelleme kullanılıyor - player.gd
## _block_movement_into_enemies()/_block_movement_into_players() ile AYNI
## teknik (hıza girmek istediği yöndeki bileşeni iptal etmek), ama başka
## bir cismin gövdesine değil harita_baked.tscn'deki "Su/Su" ve "ev/Ev"
## karolarına karşı. Bu yöntem TileSet'e hiç dokunmadığı için harita Tiled'da
## yeniden düzenlenip bake edildiğinde OTOMATİK olarak güncel kalır (ekstra
## bir post-bake düzeltmesi gerekmez, animation_columns/ekstra 2 gibi).
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const VisionOccludersScript := preload("res://scripts/vision_occluders.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd") ## ZİNDANLAR (madde 373): duvar/engel hücreleri orman ızgarasında
var _terrain_su_layer: TileMapLayer = null
var _terrain_ice_layer: TileMapLayer = null ## Ayaz Dağı "Yer/Buz" (donmuş göl / dere, yürünür); ana haritada yok -> null
var _terrain_ice_edge_layer: TileMapLayer = null ## "Yer/Zemin Çimen": buz kıyısındaki kar kenarı hücreleri (kayma saymaz)
var _terrain_ev_layer: TileMapLayer = null
var _terrain_forest_layer: TileMapLayer = null
var _terrain_tree_layers: Array[TileMapLayer] = []
var _terrain_layers_searched: bool = false
var _map_world_rect: Rect2 = Rect2()
var _camera_world_rect: Rect2 = Rect2()
var _map_world_rect_searched: bool = false


func _find_terrain_layers() -> void:
	if _terrain_layers_searched:
		return
	_terrain_layers_searched = true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var harita: Node = tree.current_scene.get_node_or_null("Harita")
	if harita == null:
		return
	_terrain_su_layer = harita.get_node_or_null("Su/Su") as TileMapLayer
	_terrain_ice_layer = harita.get_node_or_null("Yer/Buz") as TileMapLayer
	_terrain_ice_edge_layer = harita.get_node_or_null("Yer/Zemin Çimen") as TileMapLayer
	_terrain_ev_layer = harita.get_node_or_null("ev/Ev") as TileMapLayer
	_terrain_forest_layer = harita.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	## Ağaç katmanları ("Shader Eklenecek/Ağaç 0/1/2" - terrain_collision.gd TREE_PARENT/TREE_PREFIX ile aynı kural): görüşü keser (vision_occluders.gd).
	_terrain_tree_layers.clear()
	var tree_parent: Node = harita.get_node_or_null(TerrainCollisionScript.TREE_PARENT)
	if tree_parent != null:
		for child: Node in tree_parent.get_children():
			if child is TileMapLayer and (child as TileMapLayer).tile_set != null and String(child.name).begins_with(TerrainCollisionScript.TREE_PREFIX):
				_terrain_tree_layers.append(child as TileMapLayer)


## KULLANICI İSTEĞİ (2026-09-21): "Oyuncular haritanın dışını görememeli" - ana haritanın (sahnedeki "Harita" düğümü)
## DÜNYA koordinatlarındaki sınırları: içindeki tüm TileMapLayer'ların dolu karo alanlarının birleşimi. Sınırı elle bir
## sabite yazmak yerine karolardan okumak, harita Tiled'da büyütülüp yeniden bake edilince kendiliğinden güncel kalır.
## Harita sahnede yoksa (ana menü, testler) Rect2() döner ve sonuç ÖNBELLEĞE ALINMAZ (harita sonradan gelirse bulunur).
##
## DIŞ ÇERÇEVE (2026-10-13, madde 119): harita eski 256x256 oyun alanının DIŞINA 32/20 hücrelik geçilmez orman + su çerçevesi aldı (kenara yaklaşınca kamera
## sınıra dayanıp oyuncu ekranın kenarına kaçıyor, "boğucu" hissettiriyordu). Artık iki dikdörtgen var:
##  - get_map_world_rect()    = OYUN ALANI (eski 256x256 hücre = 4096x4096 px; MAP_PLAY_CELLS ile kırpılmış katman alanları). Oyuncu/boss/görev/satıcı/minimap/çatlak
##                              sınırlarının hepsi bunu kullanır - eski davranış AYNEN korunur.
##  - get_camera_world_rect() = çerçeve DAHİL tüm katmanların birleşimi. SADECE camera_map_limits.gd (kamera limiti) kullanır: kamera artık oyuncu eski kenarda dururken
##                              bile sınıra değmez, çünkü çerçeve ekran yarısından (480x270 px, zoom 2,0) daha geniştir.
const MapFrameScript := preload("res://scripts/map_frame.gd")
const MAP_PLAY_CELLS: Rect2i = MapFrameScript.PLAY_CELLS

func get_map_world_rect() -> Rect2:
	_compute_map_rects()
	return _map_world_rect


func get_camera_world_rect() -> Rect2:
	_compute_map_rects()
	return _camera_world_rect


func _compute_map_rects() -> void:
	if _map_world_rect_searched:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	var harita: Node = tree.current_scene.get_node_or_null("Harita")
	if harita == null:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	var total: Rect2 = Rect2()
	var total_play: Rect2 = Rect2()
	var found: bool = false
	var found_play: bool = false
	var stack: Array[Node] = [harita]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if not (n is TileMapLayer):
			continue
		var layer: TileMapLayer = n
		var used: Rect2i = layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var half: Vector2 = (Vector2(layer.tile_set.tile_size) if layer.tile_set != null else Vector2(16.0, 16.0)) * 0.5
		var r: Rect2 = _cells_world_rect(layer, used, half)
		total = r if not found else total.merge(r)
		found = true
		var used_play: Rect2i = used.intersection(MapFrameScript.play_cells())
		if used_play.size != Vector2i.ZERO:
			var rp: Rect2 = _cells_world_rect(layer, used_play, half)
			total_play = rp if not found_play else total_play.merge(rp)
			found_play = true
	if not found:
		_map_world_rect = Rect2()
		_camera_world_rect = Rect2()
		return
	_camera_world_rect = total
	_map_world_rect = total_play if found_play else total
	_map_world_rect_searched = true


func _cells_world_rect(layer: TileMapLayer, cells: Rect2i, half: Vector2) -> Rect2:
	var top_left: Vector2 = layer.to_global(layer.map_to_local(cells.position) - half)
	var bottom_right: Vector2 = layer.to_global(layer.map_to_local(cells.position + cells.size - Vector2i.ONE) + half)
	return Rect2(top_left, Vector2.ZERO).expand(bottom_right)


## Kullanıcı isteği (2026-09-26): "oyunun ilk 10 dakikasında görevler ve seyyar satıcı haritanın köşelerine yakın
## yerlerde spawnlanmamalı". Tek kaynak - hem world_event_manager.gd (_random_map_position: görev noktası, konvoy
## varışı, toplama objeleri) hem traveling_merchant.gd (_pick_spawn_position) bunu sorar.
## "Köşeye yakın" = haritanın dört köşesinden birine, haritanın KISA kenarının CORNER_AVOID_FRACTION'ı kadar yakın.
const CORNER_AVOID_DURATION := 600.0
const CORNER_AVOID_FRACTION := 0.3

func is_spawn_blocked_by_early_corner(pos: Vector2) -> bool:
	if game_time >= CORNER_AVOID_DURATION:
		return false
	var rect: Rect2 = get_map_world_rect()
	if rect.size == Vector2.ZERO:
		return false
	var limit: float = minf(rect.size.x, rect.size.y) * CORNER_AVOID_FRACTION
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		if pos.distance_to(corner) < limit:
			return true
	return false


## Kullanıcı isteği: "Orman parçaları Node2D'nin içindeki 'Orman parçaları'
## layerını collision shape ile kaplamanı istiyorum ve bu ayrıca görüş alanını
## da kısıtlayacak, bunun ardındaki hiçbir şeyi görememeliyiz" - bu katman
## (plato/uçurum kaya duvarları) HEM geçilmez (bkz. is_position_blocked_by_forest)
## HEM görüşü keser (bkz. vision_fog.gd / vision_occluders.gd, katmanı buradan
## alıyorlar - yolun TEK kaynağı burası). Ana harita sahnede yoksa null.
func get_forest_layer() -> TileMapLayer:
	_find_terrain_layers()
	return _terrain_forest_layer if is_instance_valid(_terrain_forest_layer) else null


## Su katmanı (Harita/Su/Su - çarpışmalı su). Akarsu sesi (stream_ambient.gd) en yakın suya uzaklığı buradan hesaplar. Harita yoksa null.
func get_water_layer() -> TileMapLayer:
	_find_terrain_layers()
	return _terrain_su_layer if is_instance_valid(_terrain_su_layer) else null


## BUZ ZEMİNİ (madde 680): world_pos (ayak noktası) Ayaz Dağı'nda donmuş göl / dere buzunun ÜSTÜNDEYSE true - "Yer/Buz" hücresi dolu VE aynı hücrede
## "Yer/Zemin Çimen" kar kenarı yok (kıyıdaki yarı kar hücreleri kaydırmaz). Buz katmanı olmayan haritada (ana, çöl, zindan) hep false, ucuz bir hücre sorgusu.
func is_position_on_ice(world_pos: Vector2) -> bool:
	_find_terrain_layers()
	if not is_instance_valid(_terrain_ice_layer):
		return false
	var cell: Vector2i = _terrain_ice_layer.local_to_map(_terrain_ice_layer.to_local(world_pos))
	if _terrain_ice_layer.get_cell_source_id(cell) == -1:
		return false
	if is_instance_valid(_terrain_ice_edge_layer) and _terrain_ice_edge_layer.get_cell_source_id(cell) != -1:
		return false
	return true


## Görüşü kesen ağaç katmanları (Harita/Shader Eklenecek/Ağaç *); harita yoksa ya da VisionOccluders.TREES_BLOCK_VISION kapalıysa boş.
func get_vision_tree_layers() -> Array[TileMapLayer]:
	_find_terrain_layers()
	var out: Array[TileMapLayer] = []
	if not VisionOccludersScript.TREES_BLOCK_VISION:
		return out
	for l: TileMapLayer in _terrain_tree_layers:
		if is_instance_valid(l):
			out.append(l)
	return out


## world_pos'ta orman katmanında (Harita/Orman parçaları/Orman parçaları) bir
## karo varsa true. player.gd/enemy.gd'nin hareket engellemesi SADECE bunu
## kullanıyor: su/ev engeli oyuncu ve yaratıklar için hâlâ bilerek KAPALI (bkz.
## oradaki "GEÇİCİ OLARAK DEVRE DIŞI" notu - kullanıcı o collision'ları
## sıfırdan, parça parça yeniden diziyor; orman ilk parça).
func is_position_blocked_by_forest(world_pos: Vector2) -> bool:
	var forest: TileMapLayer = get_forest_layer()
	if forest == null:
		return false
	var cell: Vector2i = forest.local_to_map(forest.to_local(world_pos))
	return forest.get_cell_source_id(cell) != -1 or DungeonWorldScript.has_wall_cell(cell)


## HAREKET engeli (kullanıcı isteği 2026-10-08, "collision herşey için"): orman duvarı VEYA terrain_collision.gd'nin hesapladığı su / bina tabanı / ağaç
## gövdesi / maden / düşman üssü ayak izi. Oyuncu, evcil hayvanlar/çağrılanlar, görev kopyaları, ışınlanma/atılış noktaları bunu kullanır (yaratıklar C++
## EnemyWorld'de aynı hücre kümesiyle). Mermi, görüş, duvara çarptırma ve yetenek menzili BİLEREK SADECE orman duvarı (is_position_blocked_by_forest):
## ağaç/ev/su ateşi ve görüşü kesmez.
func is_position_blocked_by_walls(world_pos: Vector2) -> bool:
	var forest: TileMapLayer = get_forest_layer()
	if forest == null:
		return false
	## ZİNDAN / zindan biçimli harita: hareket AYAK noktasından (dungeon_world.gd AYAK KURALI notu; 2026-11-08). Görüş/mermi kaymaz.
	if DungeonWorldScript.feet_rule_at(world_pos):
		var fc: Vector2i = forest.local_to_map(forest.to_local(world_pos + Vector2(0.0, DungeonWorldScript.FEET_SHIFT)))
		return forest.get_cell_source_id(fc) != -1 or DungeonWorldScript.has_wall_cell(fc) or DungeonWorldScript.is_move_blocked_cell(fc) \
				or TerrainCollisionScript.is_blocked(forest, world_pos)
	if is_position_blocked_by_forest(world_pos):
		return true
	return TerrainCollisionScript.is_blocked(forest, world_pos) or DungeonWorldScript.is_move_blocked_cell(forest.local_to_map(forest.to_local(world_pos)))


## world_pos'ta (Harita/Su/Su, Harita/ev/Ev ya da orman katmanında) bir karo
## varsa true döner - "su", "ev" (dış bina) ya da orman duvarı alanına
## giriliyor demektir. Ana harita sahnede yoksa (ör. ana menü, ev içi ayrı
## bir bake) her zaman false. Spawner/satıcı yerleşimi/pet'ler bunu kullanır.
func is_position_blocked_by_terrain(world_pos: Vector2) -> bool:
	_find_terrain_layers()
	## 2026-10-08: su / bina tabanı / ağaç gövdesi / maden ayak izleri de engel (bkz. terrain_collision.gd).
	if is_instance_valid(_terrain_forest_layer) and TerrainCollisionScript.is_blocked(_terrain_forest_layer, world_pos):
		return true
	if is_instance_valid(_terrain_su_layer):
		var cell: Vector2i = _terrain_su_layer.local_to_map(_terrain_su_layer.to_local(world_pos))
		if _terrain_su_layer.get_cell_source_id(cell) != -1:
			return true
	if is_instance_valid(_terrain_ev_layer):
		var cell2: Vector2i = _terrain_ev_layer.local_to_map(_terrain_ev_layer.to_local(world_pos))
		if _terrain_ev_layer.get_cell_source_id(cell2) != -1:
			return true
	return is_position_blocked_by_forest(world_pos)


## ==============================================================================
## ENGELLEYİCİ PANEL KAYDI (kullanıcı isteği: "gamepad desteği ekle") -
## shop_panel.gd/merchant_shop_screen.gd gibi ekranlar BİLEREK get_tree().
## paused KULLANMIYOR (takım arkadaşları dışarıda oynamaya devam edebilsin
## diye) - bu yüzden main.gd'nin global ui_cancel/pause-toggle kontrolü
## (bkz. main.gd _process) bu ekranlar açıkken de koşulsuz çalışıp pause
## menüsünü ÜSTLERİNE açardı. Bu ekranlar artık kendi ui_cancel'larını
## KENDİLERİ işleyip kapanıyor (bkz. ilgili script'lerdeki _process); main.gd
## ise "şu an açık bir engelleyici panel var mı" diye burayı sorup varsa
## kendi pause-toggle'ını atlıyor. Input.is_action_just_pressed() bir input
## event'i DEĞİL, global bir "bu karede basıldı mı" bayrağı olduğu için
## normal set_input_as_handled() ile bastırılamıyor - bu yüzden olay tabanlı
## değil, DURUM tabanlı (bu Array) bir koruma kullanılıyor.
## ==============================================================================
var _blocking_panels: Array = []

func register_blocking_panel(panel: Node) -> void:
	if not _blocking_panels.has(panel):
		_blocking_panels.append(panel)


func unregister_blocking_panel(panel: Node) -> void:
	_blocking_panels.erase(panel)


## Bir panel "geri" basışını (ui_cancel) kendisi kullandıysa işaretler: main.gd duraklatma menüsünü _process'te
## Input.is_action_just_pressed ile açtığı için set_input_as_handled onu durdurmaz; panel o basışla kapanınca "engelleyici
## panel yok" görüp AYNI basışla menüyü açıyordu (kumanda B ile envanter kapatma, 2026-10-03). Girdi karesi ile _process
## karesi arasında sayaç bir artabildiği için 1 kare tolerans.
var _ui_cancel_consumed_frame: int = -100


func mark_ui_cancel_consumed() -> void:
	_ui_cancel_consumed_frame = Engine.get_process_frames()


func was_ui_cancel_consumed() -> bool:
	return Engine.get_process_frames() - _ui_cancel_consumed_frame <= 1


func is_any_blocking_panel_open() -> bool:
	for i in range(_blocking_panels.size() - 1, -1, -1):
		if not is_instance_valid(_blocking_panels[i]):
			_blocking_panels.remove_at(i) ## sahne değişimiyle sessizce geçersizleşenleri süpür
	for panel in _blocking_panels:
		if panel.visible:
			return true
	return false


## Geri katılım (2026-10-04): bu oyuncunun KOŞU durumunun (reset()'in sıfırladığı kişisel kısım) kopyası / geri yüklenmesi.
## Takım seviyesi/XP buraya dahil DEĞİL (takım ortak, host'tan gelir - bkz. NetworkManager._apply_rejoin_game_state).
func capture_run_state() -> Dictionary:
	return {
		"gold": gold, "weapon_shards": weapon_shards, "spray_level": spray_level, "shield_standart_level": shield_standart_level,
		"dungeon_resources": dungeon_resources.duplicate(),
		"shield_enchant": shield_enchant, "shield_enchant_ups": shield_enchant_ups.duplicate(true),
		"owned_weapons": owned_weapons.duplicate(true), "owned_items": owned_items.duplicate(true),
		"enchant_banish_left": enchant_banish_left, "enchant_banished": enchant_banished.duplicate(true),
		"enchant_reaction_power": enchant_reaction_power, "enchant_damage_percent": enchant_damage_percent,
		"run_kills": run_kills, ## geri katılan "Öldürme" sütununda sıfırdan başlamasın (bkz. NetworkManager.rejoin_snapshot_signature: imzaya girmez)
		## Koşu başına evrim karıştırma hakkı (madde 872): çıkıp dönmek doldurmasın. set_run_character'dan SONRA geri yüklenmeli.
		"free_evo_rerolls_left": free_evo_rerolls_left,
	}


func restore_run_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	gold = int(state.get("gold", gold))
	weapon_shards = int(state.get("weapon_shards", weapon_shards))
	dungeon_resources = (state.get("dungeon_resources", dungeon_resources) as Dictionary).duplicate()
	spray_level = int(state.get("spray_level", spray_level))
	shield_standart_level = int(state.get("shield_standart_level", shield_standart_level))
	shield_enchant = str(state.get("shield_enchant", shield_enchant))
	shield_enchant_ups = (state.get("shield_enchant_ups", []) as Array).duplicate(true)
	owned_weapons = (state.get("owned_weapons", []) as Array).duplicate(true)
	owned_items = (state.get("owned_items", []) as Array).duplicate(true)
	enchant_banish_left = int(state.get("enchant_banish_left", enchant_banish_left))
	enchant_banished = (state.get("enchant_banished", []) as Array).duplicate(true)
	enchant_reaction_power = float(state.get("enchant_reaction_power", enchant_reaction_power))
	enchant_damage_percent = float(state.get("enchant_damage_percent", enchant_damage_percent))
	run_kills = int(state.get("run_kills", run_kills))
	free_evo_rerolls_left = int(state.get("free_evo_rerolls_left", free_evo_rerolls_left))


## reset() koşunun durumunu silmeden HEMEN önce yayınlanır: açık Main koşu sonu toplamlarını (süre/öldürme/koşu sayısı) yazabilsin.
## Yeniden başlatma yolları (pause_menu _on_restart, çok oyunculu _rpc_start_game) reset()'i sahne değişmeden ÖNCE çağırıyor; Main'in
## _exit_tree'si çalıştığında süre/öldürme zaten sıfırdı ve o koşu kayda geçmiyordu (2026-10-05).
signal run_about_to_reset


## Koşunun karakterini yazan TEK yer (madde 871): reset() karakter atanmadan ÖNCE çalışır (seçim ekranı, HIZLI BAŞLA, lobi başlangıcı,
## geri katılım, host devri), bu yüzden karaktere bağlı başlangıç hakları burada yeniden hesaplanır. Koşu BAŞLAMADAN çağrılır
## (hakları doldurur); capture_run_state / restore_run_state'in alanlarına dokunmaz.
func set_run_character(char_id: int) -> void:
	selected_char_id = char_id
	selected_character = int(Characters.get_def(char_id).get("skill", 1))
	_apply_character_start_rights()
	revives_updated.emit(revives_remaining)


## Dirilme / karıştırma hakları: taban + kalıcı geliştirme + karaktere özel başlangıç statı (Characters.SIGNATURE_STATS, madde 677:
## Hadime dirilme, Talon ücretsiz karıştırma, Shaman evrim karıştırma).
func _apply_character_start_rights() -> void:
	## Ruh Ağacı (madde 888): "Ölümsüz İrade" ana taşı -1 dirilme (yerinde ölüm atlatma karşılığı), "Kumarbaz" +2 ücretsiz karıştırma.
	max_revives = MetaUpgradesScript.BASE_REVIVES + int(MetaUpgradesScript.bonus("revive")) + int(Characters.signature_value(selected_char_id, "revive")) \
			- int(MetaUpgradesScript.fx_if("olumsuz_irade", "revive"))
	free_rerolls_per_card = int(MetaUpgradesScript.bonus("free_reroll")) + int(Characters.signature_value(selected_char_id, "free_reroll")) \
			+ int(MetaUpgradesScript.fx_if("kumarbaz", "rerolls"))
	reroll_cost_mult = MetaUpgradesScript.fx_value("kumarbaz", "cost") if MetaUpgradesScript.has_fx("kumarbaz") else 1.0
	free_evo_rerolls_left = MetaUpgradesScript.BASE_FREE_EVO_REROLLS + int(MetaUpgradesScript.bonus("evo_reroll")) + int(Characters.signature_value(selected_char_id, "evo_reroll"))
	revives_remaining = max_revives


func reset() -> void:
	run_about_to_reset.emit()
	_blocking_panels.clear()
	_terrain_su_layer = null
	_terrain_ice_layer = null
	_terrain_ice_edge_layer = null
	_terrain_ev_layer = null
	_terrain_forest_layer = null
	_terrain_tree_layers.clear()
	_terrain_layers_searched = false
	TerrainCollisionScript.reset()
	DungeonWorldScript.reset() ## zindan kapıları yeni koşuda açık (madde 373)
	preload("res://scripts/kill_gold.gd").reset_pool() ## yarım kalan yaratık altını havuzu yeni koşuya taşınmasın (madde: altın havuzu)
	_map_world_rect = Rect2()
	_map_world_rect_searched = false
	game_time = 0.0
	_passive_gold_left = PASSIVE_GOLD_INTERVAL
	invasion_pending = false
	babaanne_target = null
	babaanne_dead = false
	is_game_over = false
	run_surrendered = false
	victory_reached = false
	endless_active = false
	endless_layer = 0
	run_max_tier = 1
	run_kills = 0
	run_shards_banked = 0
	run_victory_shards_given = false
	run_shards_earned = 0
	run_shard_marks = {"tier": 0, "layer": 0, "min": 0}
	run_keys.clear()
	_key_tiers_given.clear()
	leave_test_map() ## test haritasının açtığı debug yeni koşuya taşınmasın (madde 731); test haritası yeniden açılırsa Main._enter_tree yine açar
	run_debug_used = debug_mode_unlocked or content_unlock_mode ## koşu başında debug zaten açıksa (menüden "Debug Modu") koşu işaretli kalır
	run_clock_origin = 0.0
	## Önceki oyundan kalma bir seyyar satıcı bölgesi yeni oyuna sızmasın.
	merchant_zone_active = false
	merchant_zone_pos = Vector2.ZERO
	_mini_shop_cooldown_remaining = 0.0
	team_level = 1
	team_xp = 0.0
	team_xp_needed = _xp_needed_for_level(1)
	team_xp_changed.emit(team_xp, team_xp_needed)
	_apply_character_start_rights() ## ESKİ karakterle; yeni karakter yazılınca set_run_character yeniden hesaplar
	peer_revives.clear()
	_revive_regen_left.clear()
	_revive_regen_assist.clear()
	_revive_regen_rate.clear()
	_revive_regen_rate_sent.clear()
	_revive_regen_hearts.clear()
	_revive_peak.clear()
	_revive_assist_timer = 0.0
	_revive_regen_sync_timer = 0.0
	revives_updated.emit(revives_remaining)
	gold = 0
	weapon_shards = 0
	dungeon_resources = {}
	spray_level = 0
	## Kullanıcı isteği: "kimsenin başlangıç kalkanı yok" - bkz. yukarıdaki
	## var bildirimi üzerindeki AYNI yorum.
	shield_standart_level = 0
	shield_enchant = ""
	shield_enchant_ups = []
	owned_weapons = []
	owned_items = []
	market_saved = []
	market_banned = []
	pending_chest_tiers = []
	pending_elite_chests = 0
	pending_chest_gold = {"normal": [], "elite": []}
	enchant_banish_left = 3
	enchant_banished = []
	enchant_reaction_power = 0.0
	enchant_damage_percent = 0.0
