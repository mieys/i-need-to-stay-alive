extends Node
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

## Vampir Çocuk FX yardımcısı (broadcast_player_vfx "vampir_fx" dalı).
const VampirMathScript := preload("res://scripts/vampir_math.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const ParrotTreeLoot := preload("res://scripts/parrot_tree_loot.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd") ## harita seçimi (madde 444)
const TeamsScript := preload("res://scripts/pvp/teams.gd") ## 2v2 PvP takımları (madde 607 / 616)
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const AudioBuses := preload("res://scripts/audio_buses.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const KillGold := preload("res://scripts/kill_gold.gd")
## Suriyeli Hadime "hadime_fx" kozmetik efektleri (bkz. broadcast_player_vfx) - yerel oyuncuyla AYNI yardımcı.
const HadimeMathScript := preload("res://scripts/hadime_math.gd")
## Cadı "cadi_fx" / "cadi_throw" kozmetik efektleri (bkz. broadcast_player_vfx) - yerel oyuncuyla AYNI yardımcı.
const CadiMathScript := preload("res://scripts/cadi_math.gd")
## Assasin ULTİ (Gölge Hücumu) "assasin_fx" / "assasin_blink" kozmetik efektleri - yerel oyuncuyla AYNI yardımcı (2026-10-16).
const AssasinUltFxScript := preload("res://scripts/assasin_ult_fx.gd")
## Yetenek evrimi dünya alanları (Korsan ateş/mayın) - broadcast_evo_area.
const EvoAreaScript := preload("res://scripts/evo_area.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const EnchantFxScript := preload("res://scripts/enchant_fx.gd")
const SpiritualSkillsScript := preload("res://scripts/spiritual_skills.gd")

## NetworkManager: Godot'nun yerleşik ENet çoklu oyuncu altyapısı üzerinden DOĞRUDAN
## (host <-> client) bağlantı kurar. Kullanıcı isteği: "multiplayerdan ziva altyapısını
## kaldır, üyeliğimi iptal ettim, multiplayerda ziva seçeneği de olmayacak" - bulut
## relay'i (WebSocketMultiplayerPeer, oda kodu, "en düşük id host olur" seçimi, yeniden
## bağlanma denemeleri) TAMAMEN kaldırıldı; tek bağlantı yolu artık host_lan/join_lan.
##
## Host = ENet sunucusu = HER ZAMAN peer id 1 (bkz. _refresh_host). Lobideyken host ayrılırsa
## oda kapanır: katılımcılar server_disconnected/host_left_game sinyaliyle ana menüye döner. OYUN SÜRERKEN
## host ayrılırsa (2026-10-08'den beri) HOST DEVRİ vardır: sıradaki oyuncu yeni host olur, diğerleri ona
## bağlanıp geri katılım akışından geçer ("HOST DEVRİ" bloğu, scripts/net/host_migration.gd); devir kurulamazsa
## eski davranışa (ana menü) düşülür. İnternet üzerinden oynamak için (2026-10-02'den beri) Epic Online Services odası var: port açma /
## Radmin gerekmez, PC ve Android birlikte oynar - bkz. host_online/join_online ("İNTERNET ODASI" bloğu).
##
## "Oda kodu" (room_code) artık sadece bağlantı bilgisi metnidir: host'ta "LAN:<port>",
## katılımcıda "<ip>:<port>" - lobide gösterilir.

signal lobby_updated
signal connection_status_changed(status_text: String)
signal game_started
signal server_disconnected
## Host oyunu kapatıp/ana menüye dönüp bağlantıyı tamamen kestiğinde SADECE
## client'larda (host'un kendisinde DEĞİL) yayınlanır - main.gd bunu dinleyip
## "Host oyundan ayrıldı" bildirimini gösterip ana menüye döndürür (bkz.
## kullanıcı bildirimi: "host oyunu kapattığında ... katılımcılar oyundan
## çıkınca veya bağlantısı kesilince oyundan çıktığını gösteren bir bildirim
## yok sadece donuk vaziyette kalıyor").
signal host_left_game
## Bir peer (host DEĞİL) lobiden/oyundan ayrıldığında (bkz. _on_peer_disconnected)
## kalan herkese "adı ayrıldı" bildirimi göstermek için yayınlanır (kullanıcı
## bildirimi: "katılımcılar oyundan çıkınca ... bildirim yok").
signal player_left_game(player_name: String, peer_id: int)
## DÜZELTME (kullanıcı bildirimi: "ölüm ekranı yok ölünce hiçbir gösterge
## v.s yok"): sync_game_over RPC'si eskiden SADECE is_game_over bayrağını
## sessizce true yapıyordu - takımdan önce ölüp "izleyicisin" ekranında
## bekleyen oyuncular, son kişi de öldüğünde bunu hiçbir şekilde ÖĞRENEMİYORDU
## (bkz. main.gd _show_death_overlay/_on_game_over_synced). Artık bu sinyal
## de yayınlanıyor, main.gd ekranı "OYUN BİTTİ"ye günceller.
signal game_over_synced
## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu - host migrasyonu):
## eski host ayrılıp bu peer host olduğunda (bkz. _refresh_host) enemy_
## spawner.gd gibi "sadece host çalıştırır" mantığı olan node'ların yerel
## sayaçları (ör. bir sonraki düşman ağ id'si, hangi boss Kademelerinin
## zaten doğduğu) hâlâ İLK/boş değerindeydi - bu da zaten geçmiş boss/final
## Kademelerin YENİDEN doğmasına ve ağ kimliklerinin halen hayatta olan
## nesnelerle çakışmasına yol açıyordu. Bu sinyal SADECE is_host false'tan
## true'ya geçtiğinde (yeni host olunduğunda) yayınlanır - ilgilenen
## node'lar kendi sayaçlarını sahnenin GÜNCEL durumundan yeniden tohumlar.
signal became_host
## Kullanıcı isteği: "oyundan çıkmış biri tekrar oda kodunu girerek hazır
## olma tuşuyla oyuna katılabilmeli, oyundaki son haliyle oyuna katılmalı" -
## host bu sinyali, geç katılan bir oyuncuyu kabul ettiğinde (bkz.
## request_join_in_progress_game) yayınlar; enemy_spawner.gd bunu dinleyip
## hâlâ hayatta olan tüm yaratıkları o SPESİFİK oyuncuya "yakalama" (catch-up)
## yayınıyla gönderir - aksi halde yeni katılan boş bir savaş alanı görürdü.
signal peer_needs_game_catchup(peer_id: int)

var is_multiplayer_active: bool = false
## Bağlantı bilgisi metni (bkz. dosya başı not) - lobide gösterilir.
var room_code: String = ""
## Bu istemci host mu? ENet sunucusu (peer id 1) = host (bkz. _refresh_host).
var is_host: bool = false
var local_player_name: String = "Oyuncu"
var local_char_id: int = 1

## DÜZELTME (kullanıcı isteği: "oyunda isim profili olsun 1 kere ismini
## yazınca bi daha yazman gerekmesin") - UISound'un ses/ekran ayarları
## için kullandığı AYNI ConfigFile deseni (bkz. ui_sound.gd SETTINGS_PATH).
## Kaydedilen isim _ready()'de local_player_name'e yüklenir (lobby_menu.gd
## bunu LineEdit'e önceden doldurur), her isim değişikliğinde (host_lan/
## join_lan/update_local_player_name) tekrar kaydedilir.
const PLAYER_NAME_CONFIG_PATH := "user://player_settings.cfg"
const SecurityGuardScript := preload("res://scripts/security/security_guard.gd") ## geliştirici ortam değişkenleri yalnız editörde (2026-11-12)

func _save_local_player_name() -> void:
	## Test/denetim süreçleri (LILSLAYERS_UID ile başlatılır, bkz. tools/mp_audit) oyuncunun kayıtlı adını ezmesin.
	if SecurityGuardScript.dev_env("LILSLAYERS_UID") != "":
		return
	var config := ConfigFile.new()
	config.set_value("player", "name", local_player_name)
	config.save(PLAYER_NAME_CONFIG_PATH)


## ---------- OYUNCU KİMLİĞİ (kullanıcı isteği 2026-10-04: "oyundan düşmüş biri geri katılabilsin, kaldığı haliyle") ----------
## Her kurulumun KALICI rastgele kimliği (user://player_identity.cfg). Peer id her bağlanışta değişir, isim de değişebilir - host
## bu kimlikle "bu oyuncu bu oyunun içindeydi" diye tanır. Test için LILSLAYERS_UID ortam değişkeni geçersiz kılar (aynı bilgisayarda
## iki süreç aynı user:// klasörünü paylaşır).
const PLAYER_IDENTITY_PATH := "user://player_identity.cfg"
var local_player_uid: String = ""
## KİMLİK ÇALMAYI ÖNLEME (hile koruması, madde 613): uid roster ile herkese görünür, bu yüzden tek başına kimlik KANITI değil. Her kurulumun
## ayrıca GİZLİ bir sırrı var (player_identity.cfg, ağa/roster'a ASLA gitmez); host'a yalnız türevi (kanıt) gider, host onun bir kez daha özetini
## (doğrulayıcı) saklar ve aynı uid'le gelen sonraki bağlantıda kanıtı denetler. Roster'a/devire yalnız doğrulayıcı gider (geri çevrilemez).
var _local_player_secret: String = ""
var _uid_verifier: Dictionary = {} ## host: uid -> doğrulayıcı (kanıtın SHA-256'sı); oda kapanana kadar, host devrinde yeni host'a taşınır


func _load_or_create_player_uid() -> void:
	var env_uid: String = SecurityGuardScript.dev_env("LILSLAYERS_UID") ## yalnız editörde (hile koruması: exportta kimlik taklidi kısayolu yok)
	if env_uid != "":
		local_player_uid = env_uid
		_local_player_secret = "dev|" + env_uid ## test süreçleri: aynı uid hep aynı sırrı üretir (geri katılım denetimleri aynı uid'le yeniden bağlanır)
		return
	var config := ConfigFile.new()
	var dirty: bool = false
	if config.load(PLAYER_IDENTITY_PATH) == OK:
		local_player_uid = str(config.get_value("player", "uid", ""))
		_local_player_secret = str(config.get_value("player", "secret", ""))
	var crypto := Crypto.new()
	if local_player_uid == "":
		local_player_uid = crypto.generate_random_bytes(12).hex_encode()
		config.set_value("player", "uid", local_player_uid)
		dirty = true
	if _local_player_secret == "": ## eski kurulum (yalnız uid vardı) ya da yeni kurulum
		_local_player_secret = crypto.generate_random_bytes(24).hex_encode()
		config.set_value("player", "secret", _local_player_secret)
		dirty = true
	if dirty:
		config.save(PLAYER_IDENTITY_PATH)


## Host'a giden kimlik kanıtı (sırdan türer; sır kendisi hiç gitmez).
func local_player_proof() -> String:
	return ("proof|" + _local_player_secret).sha256_text()


## Kanıt geçerli mi? Biçim (64 onaltılık) doğru olmalı; host bu uid'in doğrulayıcısını biliyorsa (expected != "") kanıtın özeti onunla eşleşmeli,
## bilmiyorsa (ilk kayıt) kabul edilir ve öğrenilir.
static func identity_proof_ok(proof: String, expected_verifier: String) -> bool:
	if proof.length() != 64 or not proof.is_valid_hex_number(false):
		return false
	return expected_verifier == "" or proof.sha256_text() == expected_verifier


## Host: bu uid için beklenen doğrulayıcı ("" = henüz öğrenilmedi). Host'un kendi uid'i her zaman bilinir (istemci onu üstlenemez).
func _expected_verifier(uid: String) -> String:
	if uid == local_player_uid:
		return local_player_proof().sha256_text()
	return str(_uid_verifier.get(uid, ""))


func _load_saved_player_name() -> void:
	var config := ConfigFile.new()
	if config.load(PLAYER_NAME_CONFIG_PATH) == OK:
		var saved: String = str(config.get_value("player", "name", "")).strip_edges()
		if not saved.is_empty():
			local_player_name = saved

## Key: peer_id (int), Value: { "name": String, "char_id": int, "is_ready": bool, "is_host": bool }
var lobby_players: Dictionary = {}

## Yükleme ekranı senkronizasyonu (kullanıcı isteği: "multiplayerda herkesin
## yükleme barı dolmadan oyun başlamamalı") - bkz. loading_screen.gd ve
## mark_local_loading_done/all_players_loading_done. set_local_ready ile
## BİREBİR AYNI desen: her peer kendi sözlüğünü doğrudan günceller, RPC
## (call_local OLMADAN) sadece diğerlerine bildirir - host'un dinamik
## olarak değişebildiği bu mimaride (bkz. yukarıdaki _host_peer notu) tek
## bir "toplayıcı" otoriteye bağımlı kalmamak için her peer aynı tamamlanma
## kontrolünü kendi başına yapar. _rpc_start_game() sahne değişiminden hemen
## önce bunu temizler (bkz. orada).
var _loading_done: Dictionary = {} ## peer_id (int) -> true

var _peer: MultiplayerPeer = null

const MAX_PLAYERS := 8

## ============================================================================
## ODA AYARLARI + GİRİŞ DOĞRULAMASI + LOBİ AŞAMASI (kullanıcı isteği 2026-10-11: "insanlar oda kurup odalarına şifre koyup
## oyuncu sayısı v.b limitleri koyup birbirlerinin odalarına girebilmeli ... önce lobi kurulacak sonra karakter seçim ekranına
## geçilecek ve hazır olunca host oyunu başlatacak")
## ============================================================================
## Akış: oda listesi (room_browser.gd) -> karakter seçimi (lobby_menu.gd, lobby_phase "select") -> herkes hazır -> host oyunu başlatır.
## 2026-10-16 (kullanıcı: "oda kurulduktan sonra direk karakter seçim ekranına geçilsin ve o esnada oyuncular bağlansın, 2 aşamalı
## halden hoşlanmıyorum"): kurulan oda DOĞRUDAN "select" aşamasında başlar, oda lobisi (room_lobby.gd, "room") aradan çıktı -
## katılanlar kabul edilince seçim ekranına düşer; host bağlanmakta olanları pending_join_count() ile "BAĞLANIYOR" kartı olarak görür.
## PHASE_ROOM sadece bağlantı sıfırlanınca kalan varsayılan (eski sürümle uyum); arayüz artık ona geçmez.
## GİRİŞ: bağlanan peer host'ta önce DOĞRULANIR (bkz. _on_peer_connected): host rastgele bir kod (nonce) yollar, istemci
## sha256(kod + şifre) + protokol sürümü + kalıcı kimliğiyle cevap verir (_rpc_auth_response). Şifre ağdan AÇIK gitmez; oda
## listesinde sadece "kilitli" bilgisi yayınlanır. Yanlış şifre / oda dolu / atılmış / eski sürüm -> sebep mesajı + bağlantı kesilir.
## Kabul edilmeden istemci kendini odaya yazmaz/yayınlamaz (eski _on_connected_to_server gövdesi artık _complete_admission'da).
## Host devri: kabul edilen herkes şifreyi bilir (room_password = girdiği şifre) - yeni host aynı ayarlarla kurar, diğerleri aynı
## şifreyle otomatik doğrulanır.
const ROOM_MIN_PLAYERS := 2
## lobi-44 (madde 872): geri katılım / host devri RPC'leri yaşam durumunu da taşır (_rpc_receive_rejoin_snapshot, _rpc_migration_roster).
const LOBBY_PROTOCOL := "lobi-44"## (2026-12-01: lobi-42 -> lobi-43, rastgele karakter kartı: "?" seçenin char_id'si EKSİ gider ve oyun başlarken açılır - eski exe açmaz, o oyuncuyu Talon sanır.) (2026-11-15: lobi-41 -> lobi-42: eski asist yolu silindi - "grant_kill_gold" ve "_rpc_report_support" RPC'leri yok, eski exe RPC listesi uyuşmaz.) (2026-11-13: lobi-40 -> lobi-41, madde 652: yeni silah anahtarı "makineli" - eski exe kuklada sahnesini bulamaz. 2026-11-12: lobi-39 -> lobi-40, madde 625: Toplayıcı ruhanisi - yeni "request_toplayici_pull" / "request_toplayici_cancel" / "sync_toplayici_pull" / "sync_toplayici_cancel", eski exe RPC listesi uyuşmaz.) (2026-11-12: lobi-38 -> lobi-39, madde 617: 2v2 PvP tamamlandı - PvpNet yeni "_rpc_report_death" / "_rpc_score" / "_rpc_match_end" / "_rpc_boss_buff", "_rpc_cc" yeni "slow" türü, takım başına XP (sync_team_xp yalnız kendi takımına), teslim oylaması takım içi; eski exe RPC listesi uyuşmaz.) (2026-11-12: lobi-37 -> lobi-38, madde 620: dünya haritası OYLAMASI - yeni "_rpc_cast_world_map_vote" (eş host'a oyunu yollar) / "_rpc_world_map_votes" (host herkese oy listesi + süre) / "_rpc_world_map_vote_result" (kazanan), eski exe RPC listesi uyuşmaz.) (2026-11-12: lobi-36 -> lobi-37, madde 615: PvP hasarı - PvpNet yeni "_rpc_hit" / "_rpc_cc" (rakip oyuncuya hasar / kontrol, kurban doğrular), eski exe RPC listesi uyuşmaz.) (2026-11-12: lobi-35 -> lobi-36, madde 613: kimlik doğrulayıcı - "_rpc_register_uid" 3. argüman (kanıt), "_rpc_migration_roster" 4. argüman (doğrulayıcılar); eski exe imzası uyuşmaz.) (2026-11-12: lobi-34 -> lobi-35, madde 608: PvpNet yeni "_rpc_request_team" (2v2 seçim ekranında oyuncu takım seçer, host doğrular, "_rpc_state" yayınlar); lobi-33 -> lobi-34, madde 607: PvPvE modu - NetworkManager altında yeni "PvpNet" düğümü (_rpc_state / _rpc_bases / _rpc_request_bases), eski exe düğümü bilmez.) (2026-11-12: lobi-32 -> lobi-33, madde 607: dünya haritası seçim ekranı - host "_rpc_world_map" RPC'si (açık/seçim) yollar, eski exe bilmez; harita artık OYUNU BAŞLAT'tan sonra seçilir.) (2026-11-12: lobi-31 -> lobi-32, madde 605: harita anahtarı - host "broadcast_boss_keys" RPC'si yollar, eski exe bilmez (RPC düğüm yolu uyuşmaz); anahtar kaydı her oyuncunun kendi makinesinde.) (2026-11-11: lobi-30 -> lobi-31, madde 591: Çakram özelliği Seken Çelik - uzak çakram kopyası "bounce_left"/"net_pid" alır ve kasterin "chakram_leg" mesajıyla seker, final kopyası "chakram_mill" - eski exe sekmeyi göstermez, çakram kopyası düşmanda döner.) (2026-11-10: lobi-29 -> lobi-30, madde 551: Gökkuşağı Asası "rbeam_update" yeni "sp" (finalde ışık saçılmasının merkezi) + "rbeam_start" "ln" (gönderiliş) + "rbeam_stop" kuklada incelerek söner - eski exe finalde saçılmayı göstermez, eski ve yeni exe farklı menzil/hasar görür.) (2026-11-10: lobi-28 -> lobi-29, madde 550: Ateş Asası püskürtmesi yeni sayfa adları "flame_shower_*" + sprite verisinde "under" - eski exe sayfayı bulamaz, başkasının alevini hiç göstermez.) (2026-11-09: lobi-27 -> lobi-28, madde 543: "Dükkan" ruhani yeteneği silindi - eski exe "dukkan" seçip "spirit_cancel"/FxSpiritDukkan gönderir, yeni exe tanımaz.) (2026-11-09: lobi-26 -> lobi-27, madde 540: teslim oylaması RPC'leri `_rpc_*surrender*` - eski exe bilmez.) (2026-11-09: lobi-25 -> lobi-26, madde 516: Vampir Yarasa Formu geçişi "vampir_fx" kind "bat_in"/"bat_out" (eski "puff" kalktı) - eski exe yeni türü tanımaz, geçiş efektini hiç göstermez) (2026-11-09: lobi-24 -> lobi-25, madde 509: yeni evciller Minik Cadı + Hayalet - broadcast_slime / broadcast_hayalet RPCleri, durum anlık görüntüsünde "psz" - eski exe RPC listesi uyuşmaz) (2026-11-08: lobi-23 -> lobi-24, madde 499: altın hediyesi duyurusu _rpc_announce_gold_gift (herkesin sohbetinde satır) - eski exe RPC listesi uyuşmaz) (2026-11-08: lobi-22 -> lobi-23, madde 496: 4 yeni görev + vurulabilen görev hedefi RPC'leri broadcast_world_event_target_state / _dead / request_world_event_target_damage, zindan haritalarında görevler - eski exe RPC listesi uyuşmaz) (2026-11-08: lobi-21 -> lobi-22, madde 463: ana haritada DungeonManager düğümü yok, derin orman / zindan kalktı) (2026-11-07: lobi-20 -> lobi-21, Taşkın Hisar KÖPRÜ KOLU: DungeonManager._rpc_req_lever (kol gruptaki parmaklıkları indirir) + Lağım Ağı GAZ FIÇISI: _rpc_req_barrel / _rpc_barrel, _rpc_full_state 4. argüman (fıçılar) - eski exe RPC listesi uyuşmaz, madde 449); (2026-11-07: lobi-19 -> lobi-20, yeni silah Pompalı Tüfek "pompali" + request_enemy_damage 5. argüman (sep: saçma hasar sayıları ayrı) + "damage_number" "sep" alanı - eski exe silahı tanımaz, madde 448); (2026-11-07: lobi-18 -> lobi-19, HARİTA SEÇİMİ: _rpc_start_game / _rpc_join_in_progress_game harita kimliği argümanı + LAN ilanına 9. alan (harita) - eski exe RPC imzası uyuşmaz, madde 444); (2026-11-06: lobi-17 -> lobi-18, level pazarı ayrı ekran: _rpc_extend_level_up_countdown (pazarın kendi süresi) - eski exe RPC listesi uyuşmaz, madde 432); (2026-11-06: lobi-16 -> lobi-17, lobi seçimlerine evcil hayvan: _rpc_sync_player_loadout üçüncü argüman "pet" - eski exe 2 argümanla çağırır, RPC reddedilir); (2026-11-06: lobi-15 -> lobi-16, ağ gecikmesi düzeltmesi: güvenilir RPC'ler ayrı aktarım kanallarında (CH_*), oyuncu durum paketi delta (main.gd _rpc_player_state), yaratık senkron kaydında değişmeyen can/kalkan atlanır (enemy_sync_codec FLAG_NO_HP), bağlantı kalitesi ping/pong RPC'leri - eski exe ile kanal/RPC listesi uyuşmaz, madde 419); (2026-10-23: lobi-14 -> lobi-15, yaratık yeteneği "bone" (İskelet Kemik Atışı) dünya efekti - eski exe tanımaz, görünmez kemikten hasar alırdı, madde 368); (2026-10-21: lobi-13 -> lobi-14, Oakley yetenek evrimleri: "oakley_revive" oyuncu efekti + "oakley_tree" süre/alan verisi + bee_poison RPC param2 (Salgın Zehir) - eski exe tanımaz, madde 348); (2026-10-20: lobi-12 -> lobi-13, yeni silah Kalkan "kalkan" + "kalkan_*" darbe verisi - eski exe silahı tanımaz, madde 338); (2026-10-19: lobi-11 -> lobi-12, yeni silah Gökkuşağı Asası "gokkusagi" + "rbeam_*" oyuncu efektleri - eski exe silahı/ışını tanımaz, madde 306); (lobi-10 -> lobi-11, Yıldırım Asası vuruş sesi: "beam_hit" oyuncu efekti - eski exe tanımaz, tikleri sessiz duyar, madde 294); lobi-10: (2026-10-19: lobi-9 -> lobi-10, saklanma çalılığı: request_brush_reveal RPC'si + "brush_search_*"/"brush_alert" yaratık efektleri, madde 283); lobi-9: (2026-10-19: lobi-8 -> lobi-9, broadcast_enemy_projectile'a mermi stili argümanı - lich Ruh Alevi, madde 280); lobi-8: (2026-10-15: lobi-7 -> lobi-8, asist sistemi: destek bildirimi RPC'si + grant_kill_gold imzası); lobi-7: (2026-10-15: lobi-6 -> lobi-7, yaratık altını yere düşmez: grant_kill_gold RPC'si - eski exe bu RPC'yi tanımaz); lobi-6: (2026-10-14: lobi-5 -> lobi-6, kalkan orbu düşmesi - eski exe "shield_orb" türünü tanımaz, orbu göremez); lobi-5: (2026-10-14: lobi-4 -> lobi-5, host menüye dönerken istemci balans kayıtlarını toplama RPC'leri); lobi-4: (2026-10-13: lobi-3 -> lobi-4, debug uyarısı RPC; önce lobi-2 -> lobi-3, Cadı/Peri/Necro değişiklikleri; eski exe'li oyuncu host'a girmesin) eski sürümle (doğrulamasız) karışmasın: farklıysa host reddeder
const AUTH_TIMEOUT_MS := 10000 ## host: bu sürede doğrulanmayanı atar; istemci: bu sürede kabul gelmezse vazgeçer

## AKTARIM KANALLARI (madde 419, ağ gecikmesi düzeltmesi; analiz madde 349): güvenilir (reliable) paketler kanal başına SIRALI gelir -
## bir paket kaybolunca o kanalda arkasındaki HER ŞEY yeniden gönderimi bekler. Eskiden 144 güvenilir RPC'nin hepsi tek kanaldaydı:
## RTT 120 ms + %5 kayıpta hasar/vuruş olayı tek yön p50 269 ms, p99 ~1 sn (istemci->host p99 2,1 sn). Artık sık giden, birbirinden
## bağımsız aileler AYRI kanalda: biri kayıp beklerken diğerleri akar. Kural: birbirine SIRA bağımlılığı olan RPC'ler (aç/kapa çiftleri,
## doğ/sil...) AYNI kanalda kalmalı - yeni bir RPC'yi buraya taşımadan önce eşini kontrol et. 0 = varsayılan (lobi, sandık, dükkan,
## ödül, doğuş/silme, seyrek olaylar). Güvenilmez (unreliable) RPC'ler kanalsız kalır (ENet'te zaten ayrı sistem kanalı).
## Epic (EOSG) kanal numarasını EOS P2P "Channel"a geçirir; EOS'ta sıralı güvenilir paketlerin kanal başına mı sıralandığı canlı
## DOĞRULANMADI (madde 349) - ENet'te (LAN) ölçüldü. Kanallar 1-3 Epic'te de sorunsuz (EOS 0-255 kabul eder).
const CH_COMBAT := 1 ## hasar/vuruş: istemci->host yaratık hasarı/etkisi, host->istemci oyuncuya hasar/savrulma/yansıyan hasar
const CH_ENEMY_FX := 2 ## host->istemci yaratık görsel olayları (vuruş parlaması, hasar sayısı, saldırı/ölüm pozu, durum aç/kapa çiftleri)
const CH_STATE := 3 ## oyuncu durum paketi (main.gd _rpc_player_state, delta)
const PHASE_ROOM := "room"
const PHASE_SELECT := "select"
## Reddetme sebepleri (istemci arayüzü şifre sorusunu buna göre açar).
const REJECT_PASSWORD_NEEDED := 1
const REJECT_PASSWORD_WRONG := 2
const REJECT_FULL := 3
const REJECT_KICKED := 4
const REJECT_VERSION := 5
const REJECT_IDENTITY := 6 ## kimlik (uid) başkasına ait: kanıt uyuşmuyor ya da yok (hile koruması, madde 613)

signal room_entered ## host odayı kurdu / istemci odaya KABUL edildi (arayüz oda lobisine ya da karakter seçimine geçer)
signal room_join_rejected(code: int, message: String)
signal lobby_phase_changed(phase: String)

var room_name: String = ""
## Host: kurulan şifre (boş = açık oda). İstemci: kabul edilince girdiği şifre (host devrinde gerekir).
var room_password: String = ""
var room_max_players: int = MAX_PLAYERS
## İstemci: katılmaya çalışırken girilen şifre (oda listesi / IP ile katıl doldurur).
var join_password: String = ""
var lobby_phase: String = PHASE_ROOM
## Son bağlantı durumu metni (oda listesine geri dönülünce gösterilir; bkz. _ready'deki bağlantı).
var last_status_message: String = ""
## Lobi sohbeti geçmişi (oda lobisi <-> karakter seçimi sahne değişince kaybolmasın); bkz. menu_lobby_chat.gd.
var lobby_chat_log: Array = [] ## [{"name": String, "text": String}]
const LOBBY_CHAT_KEEP := 50
var _auth_nonce: Dictionary = {} ## host: peer_id -> {"nonce": String, "deadline": int}
var _admitted: Dictionary = {} ## host: kabul edilmiş peer_id -> true
var _kicked_uids: Dictionary = {} ## host: bu odadan atılanların kalıcı kimlikleri (oda kapanana kadar geri giremez)
var _auth_deadline_msec: int = 0 ## istemci: kabul beklenirken zaman aşımı
var _rejected_message: String = "" ## istemci: host reddetti, bağlantı kopunca "koptu" yerine bunu göster


## Oda listesinden "Oda kur" penceresi çağırır - host_lan/host_online ÖNCESİ.
func configure_room(p_name: String, password: String, max_players: int, map_id: String = "") -> void:
	room_name = p_name.strip_edges().replace("|", " ").left(32)
	room_password = password
	room_max_players = clampi(max_players, ROOM_MIN_PLAYERS, MAX_PLAYERS)
	## HARİTA SEÇİMİ (madde 444): odanın haritası = host'un GameManager.selected_map'i (ilan + oyun başlatma + geç katılım bunu taşır;
	## host devrinde yeni host da aynı haritada olduğu için doğru ilan eder). Boş = değiştirme.
	if map_id != "":
		GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID


func _default_room_name() -> String:
	return Loc.t("%s odası") % local_player_name


## Odada yer var mı (host, doğrulama sırasında). Oyun sürerken geri katılanlar da sayıya dahil.
func _room_has_space() -> bool:
	return lobby_players.size() < room_max_players


static func password_proof(nonce: String, password: String) -> String:
	return "" if password.is_empty() else (nonce + password).sha256_text()


## host_lan/host_online başarıyla kurulunca: yeni odanın lobi durumu (ayarlar configure_room'dan kalır).
func _begin_hosted_room() -> void:
	if room_name.is_empty():
		room_name = _default_room_name()
	lobby_phase = PHASE_SELECT ## 2026-10-16: oda lobisi yok, doğrudan karakter seçimi (bkz. blok başı notu)
	_admitted.clear()
	_auth_nonce.clear()
	_kicked_uids.clear()


func _on_chat_for_lobby_log(_peer_id: int, player_name: String, text: String) -> void:
	lobby_chat_log.append({"name": player_name, "text": text})
	while lobby_chat_log.size() > LOBBY_CHAT_KEEP:
		lobby_chat_log.pop_front()


## Host: yeni bağlanan peer'i doğrulamaya al (bkz. blok başı notu).
func _begin_peer_auth(peer_id: int) -> void:
	var nonce: String = Crypto.new().generate_random_bytes(16).hex_encode()
	_auth_nonce[peer_id] = {"nonce": nonce, "deadline": Time.get_ticks_msec() + AUTH_TIMEOUT_MS}
	_rpc_auth_challenge.rpc_id(peer_id, nonce, not room_password.is_empty())


## Host -> bağlanan: doğrulama kodu. İstemci girdiği şifreyle kanıt üretip cevaplar.
@rpc("any_peer", "reliable")
func _rpc_auth_challenge(nonce: String, _locked: bool) -> void:
	if is_host or not _from_host():
		return
	_rpc_auth_response.rpc_id(_host_peer_id(), password_proof(nonce, join_password), LOBBY_PROTOCOL, local_player_uid)


## İstemci -> host: kanıt. Host karar verir: kabul (_rpc_auth_accepted + kendi bilgisini yollar) ya da ret (sebep + bağlantı kesilir).
@rpc("any_peer", "reliable")
func _rpc_auth_response(proof: String, protocol: String, uid: String) -> void:
	if not is_host:
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if not _auth_nonce.has(sender_id):
		return
	var nonce: String = str(_auth_nonce[sender_id]["nonce"])
	_auth_nonce.erase(sender_id)
	var code: int = 0
	if protocol != LOBBY_PROTOCOL:
		code = REJECT_VERSION
	elif _kicked_uids.has(uid):
		code = REJECT_KICKED
	elif not room_password.is_empty() and proof != password_proof(nonce, room_password):
		code = REJECT_PASSWORD_NEEDED if proof.is_empty() else REJECT_PASSWORD_WRONG
	elif not _room_has_space():
		code = REJECT_FULL
	if code != 0:
		_reject_peer(sender_id, code)
		return
	_admitted[sender_id] = true
	_rpc_auth_accepted.rpc_id(sender_id, room_name, room_max_players, not room_password.is_empty(), lobby_phase)
	## Eskiden _on_peer_connected'daydı: host'un kendi bilgisi ancak kabulden sonra gider.
	var my_info: Dictionary = lobby_players.get(multiplayer.get_unique_id(), {"name": local_player_name, "char_id": local_char_id})
	_rpc_sync_player_info.rpc_id(sender_id, my_info["name"], my_info["char_id"], true)
	_rpc_sync_player_loadout.rpc_id(sender_id, GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


static func reject_message(code: int) -> String:
	match code:
		REJECT_PASSWORD_NEEDED:
			return "Bu oda şifreli. Şifreyi girip tekrar dene."
		REJECT_PASSWORD_WRONG:
			return "Şifre yanlış. Tekrar dene."
		REJECT_FULL:
			return "Oda dolu."
		REJECT_KICKED:
			return "Host seni bu odadan çıkardı."
		REJECT_VERSION:
			return "Oyun sürümün bu odayla uyuşmuyor. İkiniz de aynı sürümü kullanmalısınız."
		REJECT_IDENTITY:
			return "Kimlik doğrulanamadı."
	return "Odaya girilemedi."


func _reject_peer(peer_id: int, code: int) -> void:
	_rpc_auth_rejected.rpc_id(peer_id, code, reject_message(code))
	_disconnect_peer_later(peer_id)


## Ret mesajının ulaşması için kısa gecikmeyle bağlantıyı kes (_kick_stranger_later ile aynı desen).
func _disconnect_peer_later(peer_id: int) -> void:
	await get_tree().create_timer(0.6).timeout
	if is_host and _peer != null and multiplayer.get_peers().has(peer_id):
		_peer.disconnect_peer(peer_id)


@rpc("any_peer", "reliable")
func _rpc_auth_rejected(code: int, message: String) -> void:
	if is_host or not _from_host():
		return
	_auth_deadline_msec = 0
	_rejected_message = message
	connection_status_changed.emit(message)
	room_join_rejected.emit(code, message)


@rpc("any_peer", "reliable")
func _rpc_auth_accepted(p_room_name: String, p_max: int, _locked: bool, phase: String) -> void:
	if is_host or not _from_host():
		return
	_auth_deadline_msec = 0
	room_name = p_room_name
	room_max_players = clampi(p_max, ROOM_MIN_PLAYERS, MAX_PLAYERS)
	room_password = join_password
	lobby_phase = phase if phase in [PHASE_ROOM, PHASE_SELECT] else PHASE_ROOM
	_complete_admission()
	room_entered.emit()


## Host: bağlanmış ama henüz doğrulanmamış (şifre/sürüm kontrolü süren) oyuncu sayısı - seçim ekranında "BAĞLANIYOR" kartı.
func pending_join_count() -> int:
	if not is_host or not is_multiplayer_active:
		return 0
	return _auth_nonce.size()


## Host: kabul edilmemiş (doğrulamayı geçmemiş) bir peer'in lobi RPC'si mi? Öyleyse yok sayılır - odaya kendini yazamaz.
func _from_unadmitted_peer() -> bool:
	if not is_host or not is_multiplayer_active:
		return false
	var sender: int = multiplayer.get_remote_sender_id()
	return sender > 1 and not _admitted.has(sender)


## Host: oyuncuyu odadan çıkar (oda kapanana kadar geri giremez).
func kick_player(peer_id: int) -> void:
	if not is_host or peer_id == multiplayer.get_unique_id() or not lobby_players.has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if uid != "":
		_kicked_uids[uid] = true
	_reject_peer(peer_id, REJECT_KICKED)


## Host: herkes oda lobisinden karakter seçimine (ya da geri). Hazır durumları sıfırlanır (host hep hazır).
func set_lobby_phase(phase: String) -> void:
	if not is_host or not is_multiplayer_active or not (phase in [PHASE_ROOM, PHASE_SELECT]):
		return
	_rpc_set_lobby_phase.rpc(phase)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_lobby_phase(phase: String) -> void:
	if not _from_host() or not (phase in [PHASE_ROOM, PHASE_SELECT]):
		return
	lobby_phase = phase
	for pid in lobby_players.keys():
		lobby_players[pid]["is_ready"] = (int(pid) == _host_peer_id())
	lobby_updated.emit()
	lobby_phase_changed.emit(phase)


## Her karede: host doğrulanmayanları, istemci gelmeyen kabulü zaman aşımına uğratır.
func _process_room_auth() -> void:
	var now: int = Time.get_ticks_msec()
	if is_host and not _auth_nonce.is_empty():
		for pid in _auth_nonce.keys():
			if now > int(_auth_nonce[pid]["deadline"]):
				_auth_nonce.erase(pid)
				if _peer != null and multiplayer.get_peers().has(int(pid)):
					_peer.disconnect_peer(int(pid))
	if not is_host and _auth_deadline_msec > 0 and now > _auth_deadline_msec:
		_auth_deadline_msec = 0
		_clear_peer_state()
		connection_status_changed.emit("Oda cevap vermedi (sürüm farkı olabilir). Listeyi yenileyip tekrar dene.")
		server_disconnected.emit()

## Şu an host kabul edilen gerçek peer id (bkz. _refresh_host). 0 = henüz
## belirlenmedi (bağlı değiliz).
var _host_peer: int = 0

## Relay, kötüye kullanımı önlemek için HER bağlantıya saniyelik mesaj/byte
## bütçesi uyguluyor ve bunu aşan "sel" (flood) durumunda bağlantıyı sessizce
## KAPATIYOR (bkz. Ziva multiplayer dokümanı: "Per-connection byte budget:
## each connection has a rolling messages-per-second and bytes-per-second
## limit. Floods are closed, not relayed."). Yoğun aksiyon anlarında (çok
## sayıda düşman/vuruş/efekt aynı anda ağa RPC gönderdiğinde) bu bütçe
## aşılırsa host veya katılımcı aniden oyundan düşer - kullanıcı bildirimi:
## "çok fazla aksiyon olduğunda birden hostun ya da katılımcının oyunu
## kapanıyor" tam olarak budur. Çözüm sunucu tarafında bir ayar DEĞİL - salt
## kozmetik/yüksek frekanslı RPC'leri (hasar sayıları, silah VFX'i gibi)
## göndermeden ÖNCE istemci tarafında sınırlamak gerekiyor (bkz. aşağıdaki
## should_throttle, çağrı yerleri için enemy.gd/weapon.gd içindeki
## "NetworkManager.should_throttle" kullanımlarına bakın).
var _last_broadcast_at: Dictionary = {} ## key(String) -> Time.get_ticks_msec() (int)

## DÜZELTME (kullanıcı bildirimi: "oyun ilerleyince yaratıklar çok
## çoğalmasa bile bir süre sonra fps aşırı düşüyor"): bu sözlük, tıpkı
## enemy_spawner.gd'nin daha önce düzeltilen _last_dead_sent'i gibi, HİÇBİR
## ZAMAN tek tek temizlenmiyordu - sadece tam bağlantı kopunca (bkz.
## _clear_peer_state) toptan siliniyordu. Anahtarlar "dmgnum_<yaratık_id>"
## (enemy.gd - HER hasar alan yaratık için) ve "petpos_<pet_instance_id>"
## (skeleton_pet.gd/wraith_pet.gd/player_pet.gd - HER çağrılan Necromancer
## yaratığı/Matthew tilkisi için) gibi BENZERSİZ, bir daha asla tekrar
## kullanılmayan kimlikler kullanıyor - yani bu Dictionary, oturum boyunca
## şimdiye kadar spawn olmuş/hasar almış HER ŞEYİN kalıcı bir kaydını
## tutarak sınırsız büyüyordu (uzun bir multiplayer oturumunda binlerce
## ölü anahtar birikip hem bellek hem de aşağıdaki should_throttle'ın her
## çağrısında büyüyen bir Dictionary üzerinde çalışması nedeniyle zamanla
## performansı düşürüyordu). Artık periyodik olarak (bkz. _process'teki
## çağrı) bir süredir hiç kullanılmamış anahtarlar süpürülüyor.
const THROTTLE_SWEEP_INTERVAL := 30.0 ## saniye
const THROTTLE_STALE_MS := 15000 ## bu süre kullanılmayan anahtar "ölü" sayılır
var _throttle_sweep_timer: float = 0.0

func _sweep_stale_throttle_keys() -> void:
	if _last_broadcast_at.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var stale_keys: Array = []
	for key in _last_broadcast_at.keys():
		if now - int(_last_broadcast_at[key]) > THROTTLE_STALE_MS:
			stale_keys.append(key)
	for key in stale_keys:
		_last_broadcast_at.erase(key)

## true dönerse ÇAĞIRAN TARAF O RPC'Yİ GÖNDERMEMELİDİR (bkz. yukarıdaki not) -
## aynı "key" için son gönderimden bu yana min_interval_sec'den az zaman
## geçmişse limitler. Sadece kozmetik/sık tekrarlı broadcast'ler için
## kullanılmalı; hasar/ekonomi gibi oyunun doğruluğunu etkileyen RPC'ler asla
## bu şekilde atlanmamalı.
func should_throttle(key: String, min_interval_sec: float) -> bool:
	var now: int = Time.get_ticks_msec()
	var last: int = _last_broadcast_at.get(key, 0)
	if now - last < int(min_interval_sec * 1000.0):
		return true
	_last_broadcast_at[key] = now
	return false


## Saniyede gönderilen paket sayısını ve toplu senkronizasyonları dengelemek
## için XP ve Drop silme tamponları (batching buffers)
var _pending_xp_sync: bool = false
var _xp_sync_timer: float = 0.0
const XP_SYNC_INTERVAL := 0.08 ## Saniyede max ~12.5 kez XP sync RPC
var _pending_removed_drops: Array = []
var _drop_remove_timer: float = 0.0
const DROP_REMOVE_INTERVAL := 0.05 ## Saniyede max 20 kez toplu drop silme

func _ready() -> void:
	_load_saved_player_name()
	_load_or_create_player_uid()
	## PvPvE (madde 607): mod / takım / üs RPC'leri ayrı düğümde (scripts/pvp/pvp_net.gd) - her makinede aynı yol /root/NetworkManager/PvpNet.
	var pvp_net: Node = preload("res://scripts/pvp/pvp_net.gd").new()
	pvp_net.name = "PvpNet"
	add_child(pvp_net)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	lobby_updated.connect(_sync_online_lobby_state)
	connection_status_changed.connect(func(t: String) -> void: last_status_message = t)
	chat_message_received.connect(_on_chat_for_lobby_log)
	## Level atlama geri sayımı (bkz. update_level_up_timer) TAM OLARAK
	## oyun duraklatılmışken (get_tree().paused = true, level atlama
	## ekranı açıkken) işlemesi gerekiyor - varsayılan process_mode
	## (PAUSABLE) bu autoload'ı da duraklatırdı. ALWAYS ile bağlantı
	## yeniden deneme mantığı da (aynı şekilde duraklatılmışken donmaması
	## gereken bir şey) artık bu sayede duraklamadan bağışık.
	process_mode = Node.PROCESS_MODE_ALWAYS




func _process(delta: float) -> void:
	## Level atlama geri sayımını her karede tikle - fonksiyonun kendisi
	## zaten level_up_timer_active değilse hemen çıkıyor, bu yüzden
	## koşulsuz çağırmak ucuz ve güvenli (bkz. main.gd _process üzerindeki
	## not - eskiden burası Main node'unun duraklayan _process'indeydi).
	update_level_up_timer(delta)
	## bkz. yukarıdaki "SANDIK SEÇİM GERİ SAYIMI" notu - level atlama
	## geri sayımıyla AYNI şekilde koşulsuz her karede tiklenir.
	update_chest_countdown(delta)
	## Mini dükkan (bkz. aşağıdaki "MİNİ DÜKKAN SENKRONİZASYONU" bloğu) -
	## level atlama/sandık geri sayımlarıyla AYNI şekilde koşulsuz tiklenir.
	update_mini_shop_timer(delta)
	## Yeniden başlatma onay oylaması (bkz. "YENİDEN BAŞLATMA ONAYI" bloğu) -
	## sadece host'ta ve bir oylama sürerken bir şey yapar.
	update_restart_vote_timer(delta)
	update_surrender_vote_timer(delta) ## teslim oylaması (madde 540)
	update_world_map_vote_timer(delta) ## dünya haritası oylaması (madde 620)

	## bkz. _sweep_stale_throttle_keys üstündeki not - FPS'in zamanla düşmesi
	## bugu için düzeltme.
	_throttle_sweep_timer += delta
	if _throttle_sweep_timer >= THROTTLE_SWEEP_INTERVAL:
		_throttle_sweep_timer = 0.0
		_sweep_stale_throttle_keys()

	if is_multiplayer_active and is_host:
		_process_batched_syncs(delta)
	_process_team_gold(delta) ## yaratık altını takım payları (bkz. host_split_creature_gold)
	_process_online_session()
	_process_room_auth()
	_process_host_heartbeat(delta)
	_process_link_quality(delta) ## bağlantı kalitesi ping/özet (madde 419)
	_process_migration()

	## LAN OTOMATİK KEŞİF: host'ken periyodik "buradayım" yayını, herkeste (bağlı
	## olsun olmasın, fonksiyonların kendisi no-op guard'lı) gelen paketleri dinleme.
	if _discovery_send_peer != null:
		_discovery_beacon_timer += delta
		if _discovery_beacon_timer >= DISCOVERY_BEACON_INTERVAL:
			_discovery_beacon_timer = 0.0
			_send_lan_beacon()
	_poll_lan_discovery()


func host_lan(port: int = 7777, player_name: String = "Oyuncu", char_id: int = 1) -> bool:
	disconnect_from_room(false)
	is_multiplayer_active = true
	_set_local_identity(player_name, char_id)
	is_host = true
	_host_peer = 1
	## DÜZELTME (kullanıcı isteği: "ip adresimi otomatik olarak lan'da görünsün ipmi
	## sürekli yazmak istemiyorum") - eskiden burası sadece "LAN:<port>" yazıyordu,
	## gerçek IP'yi kullanıcı CMD'de "ipconfig" çalıştırıp KENDİSİ okuyup arkadaşına
	## SÖYLEMEK zorundaydı. Artık get_local_lan_ip() ile yerel ağ IP'si OTOMATİK
	## algılanıp buraya yazılıyor - lobby_menu.gd'deki bağlantı etiketi bunu doğrudan
	## gösterir, hiçbir yerde elle IP aramak/yazmak gerekmiyor.
	var detected_ip: String = get_local_lan_ip()
	room_code = "%s:%d" % [detected_ip, port] if detected_ip != "" else "LAN:%d" % port

	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		is_multiplayer_active = false
		connection_status_changed.emit(Loc.t("LAN Sunucu başlatılamadı: %s") % error_string(err))
		return false

	_peer = peer
	multiplayer.multiplayer_peer = _peer

	lobby_players[1] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": true,
		"is_host": true,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}

	_begin_hosted_room()
	connection_status_changed.emit(Loc.t("LAN Sunucu Kuruldu! Port: %d") % port)
	lobby_updated.emit()
	## Artık kendisi de ağda bir "beacon" (duyuru) yayınlar - bkz. LAN OTOMATİK KEŞİF
	## bloğu altındaki _start_lan_beacon notu. Katılan taraf IP'yi hiç YAZMADAN, lobi
	## ekranındaki "Bulunan Oyunlar" listesinden tıklayıp katılabilir.
	stop_lan_discovery_listen()
	_start_lan_beacon(port)
	room_entered.emit()
	return true


func join_lan(ip: String = "127.0.0.1", port: int = 7777, player_name: String = "Oyuncu", char_id: int = 1) -> bool:
	disconnect_from_room(false)
	is_multiplayer_active = true
	_set_local_identity(player_name, char_id)
	is_host = false
	_host_peer = 1
	room_code = "%s:%d" % [ip, port]
	_rejected_message = ""

	var peer := ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, port)
	if err != OK:
		is_multiplayer_active = false
		connection_status_changed.emit(Loc.t("LAN Sunucuya bağlanılamadı: %s") % error_string(err))
		return false

	_peer = peer
	multiplayer.multiplayer_peer = _peer
	connection_status_changed.emit(Loc.t("LAN Sunucuya bağlanılıyor (%s:%d)...") % [ip, port])
	stop_lan_discovery_listen()
	return true


## ============================================================================
## İNTERNET ODASI - Epic Online Services (kullanıcı isteği 2026-10-02: "hem androidden hem pcden crossplay sağlanması
## radmin olmadan")
## ============================================================================
## LAN ile AYNI oyun kodu: tek fark bağlantı katmanı. ENet yerine Epic P2P (EOSGMultiplayerPeer; NAT delme + gerekirse
## Epic relay, port açmaya gerek yok), FragmentPeer ile sarılı (Epic'in ~1170 baytlık paket sınırı - bkz. fragment_peer.gd).
## Host yine peer id 1. Epic girişi/oda ilanı scripts/net/eos_online.gd (EosOnline autoload).
const FragmentPeerScript := preload("res://scripts/net/fragment_peer.gd")
## Epic'te host'a ulaşılamazsa bağlantı "bağlanıyor"da asılı kalabiliyor - bu süre sonunda başarısız sayılır.
const ONLINE_CONNECT_TIMEOUT_MS := 20000

## true: şu anki oda Epic üzerinden (host ya da katılımcı).
var is_online_session: bool = false
## Her host_online/join_online/bağlantı kesme çağrısında artar; uzun süren Epic adımları (await) bittiğinde oyuncu bu
## arada vazgeçtiyse (geri/başka oda) eski deneme sessizce iptal olur.
var _online_attempt: int = 0
var _online_connect_deadline_msec: int = 0


## Oyuncuya internet seçeneğini göstermeli mi? (eos_credentials.cfg dolu mu)
func is_online_available() -> bool:
	return EosOnline.is_configured()


func host_online(player_name: String = "Oyuncu", char_id: int = 1) -> void:
	disconnect_from_room(false)
	_online_attempt += 1
	var attempt: int = _online_attempt
	_set_local_identity(player_name, char_id)
	connection_status_changed.emit("Epic'e bağlanılıyor...")
	var err: String = await EosOnline.ensure_ready_async(local_player_name)
	if attempt != _online_attempt:
		return
	if not err.is_empty():
		connection_status_changed.emit(err)
		return
	var eos_peer := EOSGMultiplayerPeer.new()
	if eos_peer.create_server(EosOnline.SOCKET_ID) != OK:
		connection_status_changed.emit("İnternet odası kurulamadı (Epic P2P).")
		return
	connection_status_changed.emit("İnternet odası ilan ediliyor...")
	if room_name.is_empty():
		room_name = _default_room_name()
	var listed: bool = await EosOnline.host_lobby_async(local_player_name, room_max_players, room_name, not room_password.is_empty(), GameManager.selected_map)
	if attempt != _online_attempt:
		eos_peer.close()
		EosOnline.close_lobby_async()
		return
	if not listed:
		eos_peer.close()
		connection_status_changed.emit("Epic oda ilanı oluşturulamadı.")
		return

	is_multiplayer_active = true
	is_online_session = true
	is_host = true
	_host_peer = 1
	room_code = Loc.t("İnternet (Epic) - %s") % local_player_name
	_peer = _wrap_eos_peer(eos_peer)
	multiplayer.multiplayer_peer = _peer
	lobby_players[1] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": true,
		"is_host": true,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}
	stop_lan_discovery_listen()
	_begin_hosted_room()
	connection_status_changed.emit("İnternet odası kuruldu! Arkadaşların listede görüp katılabilir.")
	lobby_updated.emit()
	room_entered.emit()


## host_id: odayı kuranın Epic kullanıcı kimliği (EosOnline.search_lobbies_async sonucundaki "host_id").
func join_online(host_id: String, host_name: String, player_name: String = "Oyuncu", char_id: int = 1) -> void:
	disconnect_from_room(false)
	_online_attempt += 1
	var attempt: int = _online_attempt
	_set_local_identity(player_name, char_id)
	connection_status_changed.emit("Epic'e bağlanılıyor...")
	var err: String = await EosOnline.ensure_ready_async(local_player_name)
	if attempt != _online_attempt:
		return
	if not err.is_empty():
		connection_status_changed.emit(err)
		return
	var eos_peer := EOSGMultiplayerPeer.new()
	if eos_peer.create_client(EosOnline.SOCKET_ID, host_id) != OK:
		connection_status_changed.emit("Odaya bağlanılamadı (Epic P2P).")
		return
	is_multiplayer_active = true
	is_online_session = true
	is_host = false
	_host_peer = 1
	room_code = Loc.t("İnternet (Epic) - %s") % host_name
	_rejected_message = ""
	_peer = _wrap_eos_peer(eos_peer)
	multiplayer.multiplayer_peer = _peer
	_online_connect_deadline_msec = Time.get_ticks_msec() + ONLINE_CONNECT_TIMEOUT_MS
	stop_lan_discovery_listen()
	connection_status_changed.emit(Loc.t("%s odasına bağlanılıyor...") % host_name)


## host_lan/join_lan/host_online/join_online'ın ortak başlangıcı: oyuncu adı (kaydedilir) + karakter.
func _set_local_identity(player_name: String, char_id: int) -> void:
	local_player_name = player_name.strip_edges()
	if local_player_name.is_empty():
		local_player_name = "Oyuncu"
	_save_local_player_name()
	local_char_id = char_id


## Her karede (_process): katılımcıda bağlantı zaman aşımı, host'ta oda ilanındaki oyuncu sayısı.
func _process_online_session() -> void:
	if not is_online_session or _peer == null or not _migration.is_empty():
		return
	if not is_host and _online_connect_deadline_msec > 0:
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_online_connect_deadline_msec = 0
		elif Time.get_ticks_msec() > _online_connect_deadline_msec:
			_online_connect_deadline_msec = 0
			_clear_peer_state()
			connection_status_changed.emit("Odaya bağlanılamadı (zaman aşımı). Oda kapanmış olabilir, listeyi yenile.")


## Host'ta: oda ilanındaki oyuncu sayısı / oyunda mı bilgisi (lobby_updated ve oyun başlangıcında).
func _sync_online_lobby_state() -> void:
	if is_online_session and is_host:
		EosOnline.set_lobby_state(lobby_players.size(), _is_game_in_progress)


## ============================================================================
## LAN OTOMATİK KEŞİF (kullanıcı isteği: "ip adresimi otomatik olarak lan'da
## görünsün ipmi sürekli yazmak istemiyorum")
## ============================================================================
## Oyunun asıl bağlantısı (ENet, host_lan/join_lan) bundan TAMAMEN BAĞIMSIZ - bu
## katman SADECE aynı yerel ağdaki (LAN) host'ları BULUP IP:Port'u otomatik
## doldurmak için var, kendi ayrı UDP portunu (DISCOVERY_PORT) kullanır:
##   - Host: her ~1sn'de bir küçük bir "buradayım" paketini ağa YAYINLAR (broadcast).
##   - Henüz bağlanmamış herkes (lobby_menu.gd açıkken) bu portu dinler, gelen
##     paketlerin GÖNDEREN IP'sini (PacketPeerUDP.get_packet_ip() - istemcinin
##     KENDİ yazması GEREKMEYEN kısım tam olarak bu) + paketteki port/isim'i
##     "Bulunan Oyunlar" listesine ekler.
## Güvenlik duvarı/farklı alt ağ gibi sebeplerle keşif paketleri ulaşmazsa (ya da
## AYNI bilgisayarda ikinci bir test istemcisi zaten aynı portu dinliyorsa, bkz.
## CLAUDE.md "Test/doğrulama" - host+client'ı tek PC'de test etme) sessizce hiçbir
## şey BOZULMAZ: manuel IP:Port alanı her zaman olduğu gibi çalışmaya devam eder.
const DISCOVERY_PORT := 7778
## v2 (2026-10-11, lobi sistemi): oda adı / oyuncu sayısı / sınır / kilit / oyunda bilgisi de taşır. v1 (doğrulamasız eski sürüm) yok sayılır.
const DISCOVERY_MAGIC := "INSA_LAN_v2"
const DISCOVERY_BEACON_INTERVAL := 1.0
const DISCOVERY_STALE_SEC := 4.0

signal lan_games_updated

var _discovery_send_peer: PacketPeerUDP = null
var _discovery_beacon_timer: float = 0.0
var _discovery_hosting_port: int = 0

var _discovery_listen_peer: PacketPeerUDP = null
var _discovery_listening: bool = false
## key "ip:port" (String) -> {"ip":String, "port":int, "name":String, "last_seen_msec":int}
var _discovered_games: Dictionary = {}


## Yerel ağdaki (192.168.x.x / 10.x.x.x / 172.16-31.x.x) IPv4 adresini döner, yoksa "".
## host_lan()'da room_code'a otomatik yazmak için kullanılır - kullanıcı bir daha CMD'de
## "ipconfig" çalıştırıp kendi IP'sini aramak zorunda kalmasın diye.
static func get_local_lan_ip() -> String:
	for addr in IP.get_local_addresses():
		if _is_private_lan_ipv4(addr):
			return addr
	return ""


static func _is_private_lan_ipv4(ip: String) -> bool:
	if ip.count(".") != 3:
		return false
	if ip.begins_with("192.168.") or ip.begins_with("10."):
		return true
	if ip.begins_with("172."):
		var parts: PackedStringArray = ip.split(".")
		if parts.size() == 4 and parts[1].is_valid_int():
			var second: int = int(parts[1])
			return second >= 16 and second <= 31
	return false


func _start_lan_beacon(port: int) -> void:
	_discovery_hosting_port = port
	_discovery_beacon_timer = 0.0
	var peer := PacketPeerUDP.new()
	peer.set_broadcast_enabled(true)
	_discovery_send_peer = peer
	_send_lan_beacon()


func _stop_lan_beacon() -> void:
	_discovery_send_peer = null
	_discovery_hosting_port = 0


func _send_lan_beacon() -> void:
	if _discovery_send_peer == null:
		return
	## "|" ile ayrılan 9 alan: sihirli önek (rastgele ağ trafiğine yanlış tepki vermemek için) + host adı ("|" isimde olamaz,
	## değiştirilir) + gerçek oyun (ENet) portu + oda adı + oyuncu sayısı + oda sınırı + kilitli (1/0) + oyunda (1/0) + harita kimliği
	## (madde 444). Şifrenin kendisi GİTMEZ.
	var safe_name: String = local_player_name.replace("|", " ")
	var payload: PackedByteArray = ("%s|%s|%d|%s|%d|%d|%d|%d|%s" % [DISCOVERY_MAGIC, safe_name, _discovery_hosting_port, room_name.replace("|", " "),
		maxi(1, lobby_players.size()), room_max_players, 1 if not room_password.is_empty() else 0, 1 if _is_game_in_progress else 0,
		GameManager.selected_map]).to_utf8_buffer()
	var peer: PacketPeerUDP = _discovery_send_peer
	## DÜZELTME (gerçek makinede test edilip bulundu): genel yayın adresi
	## (255.255.255.255) bu makinede bir VPN/sanal ağ bağdaştırıcısı (Radmin/Hamachi
	## türü, bkz. dosya başı "internet üzerinden oynamak için..." notu) üzerinden
	## çıkıyor - gerçek LAN'a hiç ulaşmayabiliyor. Alt ağa YÖNELİK yayın adresini de
	## (ör. 192.168.1.255, /24 varsayımıyla - ev/ofis ağlarının BÜYÜK ÇOĞUNLUĞU) AYRICA
	## gönderiyoruz; aynı küçük paket saniyede bir kez, ikisi de göndermek zararsız.
	peer.set_dest_address("255.255.255.255", DISCOVERY_PORT)
	peer.put_packet(payload)
	var subnet_bcast: String = _guess_subnet_broadcast(get_local_lan_ip())
	if subnet_bcast != "":
		peer.set_dest_address(subnet_bcast, DISCOVERY_PORT)
		peer.put_packet(payload)


static func _guess_subnet_broadcast(local_ip: String) -> String:
	if local_ip == "" or local_ip.count(".") != 3:
		return ""
	var parts: PackedStringArray = local_ip.split(".")
	return "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]


## Lobi ekranı açıldığında (henüz bir odaya bağlanmamışken) çağrılır - bkz. lobby_menu.gd.
## Bağlanınca (host olunca ya da katılınca) OTOMATİK durdurulur (host_lan/join_lan).
func start_lan_discovery_listen() -> void:
	if _discovery_listening:
		return
	var peer := PacketPeerUDP.new()
	var err: Error = peer.bind(DISCOVERY_PORT)
	if err != OK:
		## Port başka bir yerel süreç tarafından tutuluyor olabilir (ör. AYNI PC'de
		## açılmış ikinci bir test istemcisi, bkz. CLAUDE.md) - sessizce vazgeç,
		## "Bulunan Oyunlar" listesi boş kalır ama manuel IP alanı bozulmaz.
		return
	_discovery_listen_peer = peer
	_discovery_listening = true
	_discovered_games.clear()


func stop_lan_discovery_listen() -> void:
	_discovery_listen_peer = null
	_discovery_listening = false
	_discovered_games.clear()


func get_discovered_lan_games() -> Array:
	var out: Array = _discovered_games.values()
	out.sort_custom(func(a, b): return String(a["name"]) < String(b["name"]))
	return out


func _poll_lan_discovery() -> void:
	if not _discovery_listening or _discovery_listen_peer == null:
		return
	var peer: PacketPeerUDP = _discovery_listen_peer
	var changed: bool = false
	while peer.get_available_packet_count() > 0:
		var buf: PackedByteArray = peer.get_packet()
		var parts: PackedStringArray = buf.get_string_from_utf8().split("|")
		if parts.size() >= 8 and parts[0] == DISCOVERY_MAGIC and parts[2].is_valid_int():
			var ip: String = peer.get_packet_ip()
			var g_port: int = int(parts[2])
			var key: String = "%s:%d" % [ip, g_port]
			_discovered_games[key] = {"ip": ip, "port": g_port, "name": parts[1], "room_name": parts[3], "players": int(parts[4]),
				"max_players": int(parts[5]), "locked": parts[6] == "1", "in_game": parts[7] == "1", "last_seen_msec": Time.get_ticks_msec(),
				"map": parts[8] if parts.size() > 8 else MapProfilesScript.DEFAULT_ID}
			changed = true
	## Beacon'ı kesilen (host kapanmış/ayrılmış) oyunları listeden düşür.
	var now: int = Time.get_ticks_msec()
	for key in _discovered_games.keys():
		if now - int(_discovered_games[key]["last_seen_msec"]) > int(DISCOVERY_STALE_SEC * 1000.0):
			_discovered_games.erase(key)
			changed = true
	if changed:
		lan_games_updated.emit()


func disconnect_from_room(show_status: bool = true) -> void:
	_clear_peer_state()
	if show_status:
		connection_status_changed.emit("Bağlantı kesildi.")


func _clear_peer_state() -> void:
	_net_log("_clear_peer_state (oturum kapanıyor / tek oyunculuya dönüş) çağıran: %s" % str(get_stack().slice(1, 4)))
	_link.reset()
	world_map_open = false
	_world_map_reset_votes()
	if _peer:
		_peer.close()
		_peer = null
	## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-26: "görevler hala görünmüyor singleplayerda ... sağda görünmüyor
	## panelleri"): burada eskiden `multiplayer_peer = null` vardı. Godot oyunu varsayılan bir OfflineMultiplayerPeer ile
	## başlatır ve call_local RPC'ler (ör. broadcast_world_event_announced) tek oyunculuda onun sayesinde YEREL çalışır;
	## null'a çekilince "Trying to call an RPC while no multiplayer peer is active" hatasıyla HİÇ çalışmıyordu. Ana menüdeki
	## TEK OYUNCULU butonu her seferinde disconnect_from_room() çağırdığı için gerçek tek oyunculu oyunda görev duyuruları
	## (ve .rpc() ile giden diğer tüm yerel olaylar) sessizce kayboluyordu - sahneyi doğrudan açan testlerde ise peer hâlâ
	## varsayılan Offline olduğundan görünmüyordu. Oyun açılışındaki durumla BİREBİR aynı: çevrimdışı peer.
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_multiplayer_active = false
	## İnternet odası (bkz. host_online): süren Epic denemesini iptal et, host'sak oda ilanını kaldır.
	_online_attempt += 1
	_online_connect_deadline_msec = 0
	if is_online_session:
		EosOnline.close_lobby_async()
	is_online_session = false
	is_host = false
	_host_peer = 0
	room_code = ""
	lobby_players.clear()
	_last_broadcast_at.clear()
	_pending_xp_sync = false
	_xp_sync_timer = 0.0
	_pending_removed_drops.clear()
	_drop_remove_timer = 0.0
	## #58: bir sonraki oda/oyuna eski odadan kalma "biri hâlâ sandık açıyor"
	## durumuyla girilmesin diye.
	chest_busy_peers.clear()
	_chest_turn_last_peer = 0 ## yeni odada normal sandık sırası baştan başlar
	level_up_busy_peers.clear()
	level_up_timer_active = false
	chest_countdown_active = false
	_flow_clock_carry = false
	## bkz. _is_game_in_progress/_is_rejoining_midgame üstündeki DÜZELTME
	## notu - eski odadan kalan bu bayraklarla yeni bir odaya girilmesin.
	_is_game_in_progress = false
	_is_rejoining_midgame = false
	_peer_uid.clear()
	_uid_verifier.clear()
	_peer_addr.clear()
	_peer_eos.clear()
	_roster_order.clear()
	_migration_roster = []
	_migration_known_uids = []
	_migration_known_ver = {}
	host_handover = {}
	migration_handover = {}
	_last_atmosphere_state = {}
	_migration = {}
	_game_roster_uids.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_rejoin_snapshots.clear()
	_clear_life_states()
	_join_blocked_by_game = false
	_denied_by_game = false
	_pending_rejoin = {}
	_admitted.clear()
	_auth_nonce.clear()
	_kicked_uids.clear()
	_auth_deadline_msec = 0
	_rejected_message = ""
	lobby_phase = PHASE_ROOM
	lobby_chat_log.clear()
	## Oda kapandı/bağlantı kesildi - host'sak artık "buradayım" yayınını durdur
	## (bkz. LAN OTOMATİK KEŞİF bloğu). Dinleme YENİDEN başlatılmıyor burada -
	## lobby_menu.gd _ready()'de zaten tekrar start_lan_discovery_listen() çağırır.
	_stop_lan_beacon()


func _on_connected_to_server() -> void:
	## Sunucu (host) her zaman peer id 1'dir; bu callback sadece client'ta tetiklenir.
	is_host = false
	_host_peer = 1
	_tune_enet_peer(1) ## ENet kısıcısı güvenilmez paketleri atmasın (madde 419)
	if not _migration.is_empty():
		_migration["status"] = "joining"
	## Odaya girmeden önce host'un doğrulaması (bkz. ODA AYARLARI bloğu) - kabul gelince _complete_admission.
	_auth_deadline_msec = Time.get_ticks_msec() + AUTH_TIMEOUT_MS
	connection_status_changed.emit("Bağlanıldı, oda onayı bekleniyor...")


## Host kabul etti (bkz. _rpc_auth_accepted): kendimi odaya yazıp herkese duyururum.
func _complete_admission() -> void:
	var my_id: int = multiplayer.get_unique_id()
	lobby_players[my_id] = {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": is_host,
		"is_host": is_host,
		"weapon": GameManager.selected_start_weapon,
		"spirit": GameManager.selected_spiritual,
		"pet": _local_pet(),
	}

	connection_status_changed.emit(Loc.t("Odaya girildi: %s") % room_name)
	lobby_updated.emit()

	## Host'a kalıcı kimliğimi bildir (oyun sürüyorsa geri katılma hakkımı buna göre verir/vermez).
	_rpc_register_uid.rpc_id(1, local_player_uid, EosOnline.local_user_id() if is_online_session else "", local_player_proof())

	# Broadcast our info to everyone in the room
	_rpc_sync_player_info.rpc(local_player_name, local_char_id, is_host)
	_rpc_sync_player_loadout.rpc(GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


## Bağlı diğer peer'ler (Godot'nun multiplayer.get_peers() davranışı gereği KENDİMİZ hariç).
func _real_peers() -> Array:
	var out: Array = []
	if not multiplayer.has_multiplayer_peer():
		return out
	for p in multiplayer.get_peers():
		out.append(int(p))
	return out


## Host'u belirler: ENet sunucusu = peer id 1 = host, host devri YOK (bkz. dosya başı not).
## Parametre eski çağıranlarla uyum için duruyor, artık bir anlamı yok.
func _refresh_host(_include_self_floor: bool = true) -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	var was_host: bool = is_host
	var me: int = multiplayer.get_unique_id()
	_host_peer = 1
	is_host = (me == 1)
	if lobby_players.has(me):
		lobby_players[me]["is_host"] = is_host
	if is_host and not was_host:
		_on_became_host()


## bkz. became_host sinyali üstündeki DÜZELTME notu. _next_drop_id burada
## (autoload'ın kendi sorumluluğu olan tek sayaç) doğrudan yeniden
## tohumlanır; enemy_spawner.gd gibi diğer node'lar için sinyal yayınlanır.
func _on_became_host() -> void:
	var max_drop_id: int = 0
	for group_name in ["xp_orbs", "gold_drops", "food_drops", "magnet_drops", "chest_drops", "weapon_shard_drops", "shield_orb_drops"]:
		for n: Node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(n):
				max_drop_id = max(max_drop_id, int(n.get_meta("drop_network_id", 0)))
	for id in _visual_drops.keys():
		max_drop_id = max(max_drop_id, int(id))
	_next_drop_id = max_drop_id + 1
	became_host.emit()


@rpc("any_peer", "reliable")
func _rpc_set_player_ready(is_ready: bool) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if lobby_players.has(sender_id):
		lobby_players[sender_id]["is_ready"] = is_ready
		lobby_updated.emit()


func set_local_ready(is_ready: bool) -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id <= 0:
		return
	if lobby_players.has(my_id):
		lobby_players[my_id]["is_ready"] = is_ready
		lobby_updated.emit()
		_rpc_set_player_ready.rpc(is_ready)
	## Kullanıcı isteği: "oyundan çıkmış biri tekrar oda kodunu girerek hazır
	## olma tuşuyla oyuna katılabilmeli" - oyun zaten başlamışken (host bu
	## odada _rpc_start_game'i çoktan çalıştırdıysa) "HAZIRIM"a basmak,
	## host'un bir daha "OYUNU BAŞLAT"a basmasını beklemeden doğrudan bu
	## oyuncuyu oyuna sokma isteği gönderir.
	if is_ready and _is_game_in_progress and not is_host and not _is_rejoining_midgame:
		request_join_in_progress_game.rpc_id(_host_peer_id())


## Kullanıcı isteği: "insanlar lobiye girdikten sonra ismini değiştiremiyor"
## - kök neden: local_player_name/lobby_players sadece host_lan/
## join_lan sırasında BİR KEZ yazılıyordu, odaya girdikten SONRA
## ismi değiştirip yeniden yayınlayan hiçbir yol yoktu (bkz. lobby_menu.gd
## PlayerNameInput - text_submitted artık bunu çağırıyor). Boşsa yok sayılır,
## host DAHİL herkes için çalışır (host da _rpc_sync_player_info ile kendi
## güncel ismini diğerlerine yayınlar).
func update_local_player_name(new_name: String) -> void:
	var trimmed: String = new_name.strip_edges()
	if trimmed.is_empty():
		return
	local_player_name = trimmed
	_save_local_player_name()
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id > 0 and lobby_players.has(my_id):
		lobby_players[my_id]["name"] = trimmed
		lobby_updated.emit()
	if is_multiplayer_active and multiplayer.has_multiplayer_peer():
		_rpc_sync_player_info.rpc(local_player_name, local_char_id, is_host)


func all_players_ready() -> bool:
	if lobby_players.is_empty():
		return false
	for info: Dictionary in lobby_players.values():
		if not info.get("is_ready", false):
			return false
	return true


## Yerel oyuncu, loading_screen.gd'de main.tscn'i tamamen yükleyip barını
## doldurunca çağırılır. Tekli oyuncuda bu bilginin bir önemi yok (loading_
## screen zaten hemen devam eder), sadece multiplayer'da diğer herkese
## yayınlanır - bkz. all_players_loading_done.
func mark_local_loading_done() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	_loading_done[my_id] = true
	if is_multiplayer_active and multiplayer.has_multiplayer_peer():
		_rpc_mark_loading_done.rpc()


@rpc("any_peer", "reliable")
func _rpc_mark_loading_done() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id > 0:
		_loading_done[sender_id] = true


## Host (peer 1) kendi yüklemesini bitirdi mi? İstemci, host'un yüklemesi sürerken zaman aşımıyla ONSUZ oyuna girmesin (loading_screen.gd:
## host yüklemede takılınca istemciler 30 sn sonra başlayıp host'a "Node not found: Main" RPC'leri yağdırıyordu, 2026-10-05).
## Host'un kendisi, tekli oyuncu ve geç katılan için true.
func is_host_loading_done() -> bool:
	if not is_multiplayer_active or is_host or _is_rejoining_midgame:
		return true
	return bool(_loading_done.get(_host_peer_id(), false))


## Tekli oyuncuda her zaman true (bekleyecek başka kimse yok). Multiplayer'da
## lobideki HERKES (bkz. lobby_players - oyun başlarken zaten tüm peer'lerde
## aynı) kendi yüklemesini bitirmiş olmalı. Bir oyuncu bağlantısı koparsa
## _on_peer_disconnected onu lobby_players'tan siler, böylece kalanlar onu
## sonsuza dek beklemeye devam etmez.
func all_players_loading_done() -> bool:
	if not is_multiplayer_active:
		return true
	## bkz. _is_rejoining_midgame üstündeki DÜZELTME notu - geç katılan
	## oyuncu diğerlerini beklemez, onlar zaten oyunda.
	if _is_rejoining_midgame:
		return true
	if lobby_players.is_empty():
		return true
	for pid in lobby_players.keys():
		if not _loading_done.get(pid, false):
			return false
	return true


## ==============================================================================
## YENİDEN BAŞLATMA ONAYI (kullanıcı isteği: "Multiplayerda host oyunu
## yeniden başlatabilsin eskiden yeniden başlatmayı seçerek fakat önce diğer
## oyunculara onayı sorulsun") - SADECE host isteği başlatabilir; TÜM
## bağlı oyunculara bir Onayla/Reddet sorusu gider, HERKES onaylarsa
## (host'un kendi isteği zaten kendiliğinden bir "evet" sayılır) HERKES odaya
## (lobi ekranına) döner: bağlantı ve oyuncu listesi korunur, "hazır" durumları
## sıfırlanır, herkes karakterini YENİDEN seçip hazır olur ve host "OYUNU
## BAŞLAT"a basınca normal start akışıyla (_rpc_start_game) yeni oyun başlar.
## DÜZELTME (kullanıcı bildirimi: "yeniden başlat butonuna basıp onay alınca oyun
## yeniden başlamıyor, ben zaten direkt aynı oyunu yeniden başlatsın istemiyorum,
## odaya atıp var olan oyuncularla tekrar karakter seçimi yaparak başlasın"):
##  1) kök neden - oylama sırasında ağaç DURAKLATILIYOR (pause_menu.gd/main.gd),
##     onaylanınca kimse duraklatmayı kaldırmıyordu; eskiden doğrudan
##     _rpc_start_game() ile açılan yükleme ekranı duraklı ağaçta hiç ilerlemeden
##     (_process çalışmıyor) sonsuza dek takılıyordu. Artık _return_to_lobby_for_restart
##     duraklatmayı kaldırır.
##  2) akış - aynı oyuna doğrudan yeniden giriş yerine oda ekranı.
## Herhangi biri reddederse ya da RESTART_VOTE_TIMEOUT içinde herkes cevap
## vermezse istek İPTAL edilir, kimse yeniden başlatılmaz.
## ==============================================================================
var restart_vote_pending: bool = false
var restart_vote_responses: Dictionary = {} ## peer_id -> bool (onayladı mı)
const RESTART_VOTE_TIMEOUT := 20.0
var _restart_vote_timer: float = 0.0

signal restart_request_received ## client: host onay istiyor, bir Onayla/Reddet diyaloğu göster
signal restart_vote_result(approved: bool, rejecter_name: String) ## herkes: oylama bitti, sonucu bildir


## Sadece host tarafından çağrılır (bkz. pause_menu.gd _on_restart).
func request_restart_vote() -> void:
	if not is_host or not is_multiplayer_active or restart_vote_pending:
		return
	restart_vote_pending = true
	restart_vote_responses.clear()
	_restart_vote_timer = RESTART_VOTE_TIMEOUT
	## Host isteği başlattığı için zaten onaylamış sayılır - kendine ayrıca
	## bir diyalog gösterilmez.
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id > 0:
		restart_vote_responses[my_id] = true
	_rpc_request_restart_vote.rpc()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_restart_vote() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != _host_peer_id():
		return
	restart_request_received.emit()


## Her client (host HARİÇ - kendi oyu request_restart_vote()'ta zaten
## verildi) diyalogdaki cevabını bununla host'a gönderir.
func submit_restart_vote(approved: bool) -> void:
	if not is_multiplayer_active or is_host:
		return
	_rpc_submit_restart_vote.rpc_id(_host_peer_id(), multiplayer.get_unique_id(), approved)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_restart_vote(peer_id: int, approved: bool) -> void:
	if not is_host or not restart_vote_pending or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != peer_id:
		return
	restart_vote_responses[peer_id] = approved
	## Biri reddettiyse geri kalanları beklemeye gerek yok, hemen iptal et.
	if not approved:
		_finish_restart_vote(peer_id)
		return
	_check_restart_vote_complete()


func _check_restart_vote_complete() -> void:
	if not restart_vote_pending:
		return
	for pid in lobby_players.keys():
		if not restart_vote_responses.has(pid):
			return ## hâlâ birinin cevabı bekleniyor
	_finish_restart_vote(0)


## rejecter_peer_id > 0 ise İSTEK O KİŞİ YÜZÜNDEN reddedildi demektir (erken
## çıkış); 0 ise ya herkes onayladı ya da zaman aşımı (bkz. update_restart_
## vote_timer) - iki durumda da mevcut restart_vote_responses'a bakılarak
## nihai karar hesaplanır (zaman aşımında cevap vermeyenler "onaylamadı"
## sayılır, bkz. o fonksiyon).
func _finish_restart_vote(rejecter_peer_id: int) -> void:
	if not restart_vote_pending:
		return
	restart_vote_pending = false
	var all_approved: bool = rejecter_peer_id <= 0
	if all_approved:
		for approved in restart_vote_responses.values():
			if not approved:
				all_approved = false
				break
	var rejecter_name: String = get_player_names([rejecter_peer_id]) if rejecter_peer_id > 0 else ""
	_rpc_broadcast_restart_vote_result.rpc(all_approved, rejecter_name)


@rpc("any_peer", "call_local", "reliable")
func _rpc_broadcast_restart_vote_result(approved: bool, rejecter_name: String) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != _host_peer_id():
		return
	restart_vote_pending = false
	restart_vote_result.emit(approved, rejecter_name)
	## Onaylandıysa HER peer (host dahil) bu sonucu kendi tarafında işleyip odaya döner -
	## sonuç zaten tüm peer'lere güvenilir kanaldan gidiyor, ayrıca bir "başlat" RPC'sine gerek yok.
	if approved:
		_return_to_lobby_for_restart()


## true iken lobby_menu.gd açılışta "yeniden başlatma onaylandı" bilgisini gösterir (bir kez).
var restart_returned_to_lobby: bool = false


## Yeniden başlatma onaylanınca oyun oturumuna ait TÜM durumu sıfırlar - bağlantı (lobby_players,
## isimler, host) KORUNUR. Sahne değiştirmez (bkz. _return_to_lobby_for_restart), böylece
## tek başına test edilebilir.
func _reset_for_restart_lobby() -> void:
	get_tree().paused = false
	GameManager.reset()
	restart_vote_pending = false
	restart_vote_responses.clear()
	_restart_vote_timer = 0.0
	reset_surrender_vote()
	_loading_done.clear()
	world_map_open = false ## önceki oyunun harita oylaması karakter seçimine sızmasın
	_world_map_reset_votes()
	_is_game_in_progress = false
	_is_rejoining_midgame = false
	_game_roster_uids.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_rejoin_snapshots.clear()
	_clear_life_states()
	_join_blocked_by_game = false
	## Önceki oyundan kalma "biri hâlâ sandık/level/dükkan ekranında" bekleme durumları yeni oyuna sızmasın.
	chest_busy_peers.clear()
	_chest_turn_last_peer = 0
	chest_countdown_active = false
	_flow_clock_carry = false
	level_up_busy_peers.clear()
	level_up_timer_active = false
	mini_shop_pending_peers.clear()
	mini_shop_timer_active = false
	_mini_shop_first_close_happened = false
	_confirmed_dead_peers.clear()
	_pending_revive_responses.clear()
	_pending_removed_drops.clear()
	_visual_drops.clear()
	_pending_xp_sync = false
	## Lobideki ilk halinin aynısı: sadece host hazır, herkes karakterini yeniden seçip "HAZIRIM"a basar.
	for pid in lobby_players.keys():
		lobby_players[pid]["is_ready"] = (int(pid) == _host_peer_id())
	lobby_phase = PHASE_SELECT ## yeniden başlatma doğrudan karakter seçimine döner
	restart_returned_to_lobby = true


func _return_to_lobby_for_restart() -> void:
	_reset_for_restart_lobby()
	lobby_updated.emit()
	get_tree().change_scene_to_file("res://scenes/lobby_menu.tscn")


## network_manager.gd _process()'inden koşulsuz her karede tiklenir (diğer
## geri sayımlarla - level atlama/sandık/mini dükkan - AYNI desen).
func update_restart_vote_timer(delta: float) -> void:
	if not restart_vote_pending or not is_host:
		return
	_restart_vote_timer -= delta
	if _restart_vote_timer <= 0.0:
		## Zaman aşımı - cevap vermeyen herkes "onaylamadı" sayılır, bu
		## yüzden en az bir eksik varsa sonuç otomatik olarak "reddedildi".
		for pid in lobby_players.keys():
			if not restart_vote_responses.has(pid):
				restart_vote_responses[pid] = false
		_finish_restart_vote(0)


## ==============================================================================
## TESLİM OYLAMASI (madde 540, 2026-11-09; kullanıcı: "oyuna esc de teslim olma seçeneği ekle oylama ile loldeki gibi"; kurallar
## kullanıcının seçimi: OYBİRLİĞİ, oyunun her anında açık). Herkes ESC'den başlatabilir, başlatan "evet" sayılır; bağlı TÜM oyuncular
## (ölüler/yerde yatanlar dahil = lobby_players) oy verir. Host yetkilidir: oyları o toplar; biri "hayır" derse ya da
## SURRENDER_VOTE_TIMEOUT dolarsa oylama düşer ve takım SURRENDER_VOTE_COOLDOWN boyunca yeni oylama açamaz. Geçerse HER eş kendi
## ekranında koşuyu bitirir (_rpc_surrender_vote_result -> _apply_surrender -> surrender_passed -> main.gd _on_surrender_passed).
## Tek oyunculuda oylama yok: pause_menu.gd'deki onay basışından sonra request_surrender_vote doğrudan _apply_surrender.
## İstemci oylamayı kendi saatiyle de kapatır (host oylama sırasında koparsa panel asılı kalmasın). Panel: surrender_vote_panel.gd.
## ==============================================================================
const SURRENDER_VOTE_TIMEOUT := 30.0
const SURRENDER_VOTE_COOLDOWN := 120.0
const _SURRENDER_CLIENT_GRACE := 3.0 ## istemcinin yerel kapanışı host'un zaman aşımından bu kadar sonra
var surrender_vote_active: bool = false
var surrender_vote_initiator: int = 0
var surrender_votes: Dictionary = {} ## peer_id -> bool; host'ta yetkili kayıt, istemcide son yayının kopyası
var surrender_voters: PackedInt32Array = PackedInt32Array() ## son yayındaki oy verenler (artan peer id)
var _surrender_time_left: float = 0.0
var _surrender_cooldown_until_msec: int = 0
var _surrender_my_vote: int = -1 ## istemci: -1 yok, 0 hayır, 1 evet (host yayını gecikirken düğmeler tekrar açılmasın)
var _surrender_announced: bool = false ## bu oylama için surrender_vote_started yayıldı mı (host'ta da bir kez)

signal surrender_vote_started(initiator: int) ## yeni oylama açıldı (sohbet satırı)
signal surrender_vote_changed ## oylama açıldı / oy geldi (panel yeniden çizer)
signal surrender_vote_ended(passed: bool, yes_count: int, total: int) ## total 0 = sessiz kapanış (oyun bitti / host koptu)
signal surrender_passed ## koşu teslimle bitti (tek oyunculu dahil)


func surrender_time_left() -> float:
	return maxf(_surrender_time_left, 0.0)


func surrender_cooldown_left() -> float:
	return maxf(0.0, float(_surrender_cooldown_until_msec - Time.get_ticks_msec()) / 1000.0)


## Bu eşin oyu: -1 vermedi, 0 hayır, 1 evet.
func my_surrender_vote() -> int:
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if surrender_votes.has(me):
		return 1 if bool(surrender_votes[me]) else 0
	return _surrender_my_vote


## TESLİM OL düğmesi neden basılamaz ("" = basılabilir). Oylama sürüyorsa düğme oy verir (bkz. pause_menu.gd).
func surrender_block_reason() -> String:
	if GameManager.is_game_over:
		return "Oyun bitti"
	if surrender_vote_active:
		return "" if my_surrender_vote() < 0 else "Oy verdin"
	var cd: float = surrender_cooldown_left()
	if cd > 0.0:
		return Loc.t("Yeni oylama %d sn sonra") % ceili(cd)
	return ""


## Herkes çağırabilir (pause_menu.gd). Tek oyunculuda doğrudan teslim (onayı menü aldı).
func request_surrender_vote() -> void:
	if GameManager.is_game_over:
		return
	if not is_multiplayer_active:
		_apply_surrender()
		return
	if surrender_vote_active:
		submit_surrender_vote(true) ## sürmekte olan oylamada TESLİM OL = evet
		return
	if is_host:
		_host_start_surrender_vote(multiplayer.get_unique_id())
	else:
		_rpc_request_surrender_vote.rpc_id(_host_peer_id())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_surrender_vote() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_start_surrender_vote(multiplayer.get_remote_sender_id())


func _host_start_surrender_vote(initiator: int) -> void:
	if not is_host or GameManager.is_game_over or surrender_vote_active or initiator <= 0:
		return
	if not lobby_players.has(initiator) or surrender_cooldown_left() > 0.0:
		return
	surrender_vote_active = true
	surrender_vote_initiator = initiator
	surrender_votes.clear()
	surrender_votes[initiator] = true
	_surrender_time_left = SURRENDER_VOTE_TIMEOUT
	if not _check_surrender_vote_complete(): ## odada tek kişi kaldıysa anında geçer
		_broadcast_surrender_vote()


func submit_surrender_vote(yes: bool) -> void:
	if not is_multiplayer_active or not surrender_vote_active or my_surrender_vote() >= 0:
		return
	if is_host:
		_host_record_surrender_vote(multiplayer.get_unique_id(), yes)
		return
	_surrender_my_vote = 1 if yes else 0
	surrender_vote_changed.emit()
	_rpc_submit_surrender_vote.rpc_id(_host_peer_id(), yes)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_surrender_vote(yes: bool) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_record_surrender_vote(multiplayer.get_remote_sender_id(), yes)


## Teslim oyu kullanabilecekler: co-op'ta odadaki herkes (oybirliği); 2v2 PvP'de yalnız oylamayı başlatanın TAKIMI (rakip oy kullanmaz, madde 617).
func _surrender_eligible() -> Array:
	if not GameModeScript.is_pvp() or surrender_vote_initiator <= 0:
		return lobby_players.keys()
	var out: Array = []
	var team: int = TeamsScript.team_of(surrender_vote_initiator)
	for pid in lobby_players.keys():
		if TeamsScript.team_of(int(pid)) == team:
			out.append(pid)
	return out


func _host_record_surrender_vote(pid: int, yes: bool) -> void:
	if not is_host or not surrender_vote_active or not lobby_players.has(pid) or surrender_votes.has(pid):
		return
	if not _surrender_eligible().has(pid):
		return
	surrender_votes[pid] = yes
	if not yes:
		_finish_surrender_vote(false) ## oybirliği: tek "hayır" yeter
		return
	if not _check_surrender_vote_complete():
		_broadcast_surrender_vote()


## Oybirliği: lobideki herkes "evet" dediyse oylamayı bitirir. true = bitti.
func _check_surrender_vote_complete() -> bool:
	if not surrender_vote_active:
		return false
	for pid in _surrender_eligible():
		if not bool(surrender_votes.get(pid, false)):
			return false
	_finish_surrender_vote(true)
	return true


func _broadcast_surrender_vote() -> void:
	var ids: Array = _surrender_eligible()
	ids.sort()
	var voters := PackedInt32Array()
	var yes := PackedInt32Array()
	var no := PackedInt32Array()
	for pid in ids:
		voters.append(int(pid))
		if surrender_votes.has(pid):
			if bool(surrender_votes[pid]):
				yes.append(int(pid))
			else:
				no.append(int(pid))
	_rpc_surrender_vote_state.rpc(surrender_vote_initiator, voters, yes, no, _surrender_time_left)


@rpc("any_peer", "call_local", "reliable")
func _rpc_surrender_vote_state(initiator: int, voters: PackedInt32Array, yes: PackedInt32Array, no: PackedInt32Array, time_left: float) -> void:
	if not _from_host() or GameManager.is_game_over:
		return
	if GameModeScript.is_pvp() and not voters.has(TeamsScript.local_peer()):
		return ## 2v2: rakip takımın teslim oylamasını görmem / oy kullanmam (madde 617)
	## Host durumu yayından ÖNCE kurar (_host_start_surrender_vote) - "yeni oylama mı" etkin bayraktan değil duyuru bayrağından anlaşılır.
	var fresh: bool = not _surrender_announced
	_surrender_announced = true
	surrender_vote_active = true
	surrender_vote_initiator = initiator
	surrender_voters = voters
	if not is_host:
		if fresh:
			_surrender_my_vote = -1
		surrender_votes.clear()
		for p in yes:
			surrender_votes[p] = true
		for p in no:
			surrender_votes[p] = false
		_surrender_time_left = time_left
	if fresh:
		surrender_vote_started.emit(initiator)
	surrender_vote_changed.emit()


func _finish_surrender_vote(passed: bool) -> void:
	if not is_host or not surrender_vote_active:
		return
	var yes_n: int = 0
	var eligible: Array = _surrender_eligible()
	for pid in eligible: ## yalnız hâlâ odada olanların oyu sayılır
		if bool(surrender_votes.get(pid, false)):
			yes_n += 1
	_rpc_surrender_vote_result.rpc(passed, yes_n, eligible.size())


@rpc("any_peer", "call_local", "reliable")
func _rpc_surrender_vote_result(passed: bool, yes_n: int, total: int) -> void:
	if not _from_host():
		return
	var initiator: int = surrender_vote_initiator
	var mine: bool = not GameModeScript.is_pvp() or surrender_voters.has(TeamsScript.local_peer())
	_clear_surrender_vote_state()
	if mine:
		if not passed:
			_surrender_cooldown_until_msec = Time.get_ticks_msec() + int(SURRENDER_VOTE_COOLDOWN * 1000.0)
		surrender_vote_ended.emit(passed, yes_n, total)
	if passed:
		if GameModeScript.is_pvp(): ## 2v2: teslim eden takım kaybeder, host maçı bitirir (madde 617)
			var net: Node = get_node_or_null("PvpNet")
			if is_host and net != null and initiator > 0:
				net.host_end_match(1 - clampi(TeamsScript.team_of(initiator), 0, 1), "surrender")
		else:
			_apply_surrender()


## Koşuyu teslimle bitirir (her eş kendi tarafında; tek oyunculuda doğrudan). Oyun bitti ekranını main.gd kurar.
func _apply_surrender() -> void:
	if GameManager.is_game_over:
		return
	GameManager.run_surrendered = true
	GameManager.is_game_over = true
	surrender_passed.emit()


func _clear_surrender_vote_state() -> void:
	surrender_vote_active = false
	surrender_vote_initiator = 0
	surrender_votes.clear()
	surrender_voters = PackedInt32Array()
	_surrender_time_left = 0.0
	_surrender_my_vote = -1
	_surrender_announced = false


## Yeni koşu / odaya dönüş: oylama + bekleme sıfırlanır (main.gd _ready, _reset_for_restart_lobby).
func reset_surrender_vote() -> void:
	_clear_surrender_vote_state()
	_surrender_cooldown_until_msec = 0


## _process'ten her karede (ALWAYS). Host zaman aşımını işler; istemci host'un sonucu hiç gelmezse kendisi kapatır.
func update_surrender_vote_timer(delta: float) -> void:
	if not surrender_vote_active:
		return
	if GameManager.is_game_over or not is_multiplayer_active:
		_clear_surrender_vote_state()
		surrender_vote_ended.emit(false, 0, 0)
		return
	_surrender_time_left -= delta
	if is_host:
		if _surrender_time_left <= 0.0:
			_finish_surrender_vote(false)
	elif _surrender_time_left <= -_SURRENDER_CLIENT_GRACE:
		_clear_surrender_vote_state()
		surrender_vote_ended.emit(false, 0, 0)


## Bir eş koptu (host): oybirliği artık sağlanmış olabilir; değilse güncel oy veren listesini yay.
func _on_surrender_voter_left() -> void:
	if not is_host or not surrender_vote_active:
		return
	if not _check_surrender_vote_complete():
		_broadcast_surrender_vote()


func close_room() -> void:
	if not is_host:
		return
	_rpc_close_room.rpc()
	disconnect_from_room()


@rpc("any_peer", "call_local", "reliable")
func _rpc_close_room() -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	_net_log("_rpc_close_room alındı, gönderen %d" % sender_id)
	if sender_id != 0 and sender_id != _host_peer_id():
		return
	## sender_id == 0 -> bu, host'un KENDİ çağrısı (yerel) - host'a "host
	## ayrıldı" bildirimi göstermeye gerek yok, sadece client'larda (sender_id
	## != 0, yani ağdan gelen bir çağrı olarak alındıysa) tetikleniyor.
	if sender_id != 0:
		if _try_begin_host_migration():
			return ## oyun sürüyor: kapanan host'un yerine yeni host seçilir (bkz. HOST DEVRİ bloğu)
		host_left_game.emit()
	disconnect_from_room()


## Gönderen host mu (ya da çağrı yerel call_local mı)? SADECE host'un gönderdiği RPC'lerin ilk satırı (bkz. `if not _from_host(): return`).
## Eskiden bu RPC'lerin çoğunda gönderen kontrolü yoktu: bağlı herhangi bir peer (Epic internet odasında yabancı biri de) oyunu bitirebilir,
## takım XP'sini yazabilir, zafer ilan edebilirdi. Host ENet sunucusu = peer 1 (host devrinden sonra da yeni sunucu 1 olur, bkz. host migrasyonu).
## HİLE KORUMASI (2026-11-12): "peer_id" argümanı taşıyan any_peer RPC'lerde gönderen, iddia ettiği oyuncu (ya da host) mu? Aksi hâlde
## herhangi bir istemci başkası adına işlem yapabilir (sohbet, istatistik, menü meşguliyeti). Tekli/çevrimdışı çağrı her zaman geçer.
const MAX_NAME_LEN := 32
const MAX_CHAT_LEN := 240
var _redirect_bonds: Dictionary = {} ## Şovalye Koruma Bariyeri: BİZİM hasar aktarım bağı kurduğumuz dostun peer id'si -> bağın bitiş zamanı (msec)


## player.gd _apply_damage_redirect_to_ally: bağ kurulunca (percent > 0) ya da bitince (<= 0) çağrılır - sync_redirected_damage yalnız bağlı dosttan kabul eder.
func note_redirect_bond(target_peer_id: int, percent: float, duration: float) -> void:
	if percent > 0.0:
		_redirect_bonds[target_peer_id] = Time.get_ticks_msec() + int((maxf(duration, 0.0) + 3.0) * 1000.0)
	else:
		_redirect_bonds.erase(target_peer_id)
## Host'a gelen istemci istekleri için makul üst sınırlar (hile koruması, madde 613). Meşru tek vuruş hasarı milyonlar mertebesinde (kademe 13
## toplamı ~16 milyon) - 1e9 üstü saçma; yaratığın canına GÖRE kırpma YAPILMAZ (aşırı hasar/hasar sıralaması + balans kaydı bozulurdu).
const MAX_REQUEST_DAMAGE := 1.0e9
const MAX_REQUEST_KNOCKBACK := 600.0
const MAX_REQUEST_FORCE := 2000.0
const MAX_REQUEST_PARAM := 1.0e9
const MAX_REQUEST_CONTROL_SEC := 60.0
const CONTROL_EFFECTS: Array[String] = ["stun", "freeze", "fear", "fear_wander", "taunt", "taunt_ally", "root", "madness"]


static func _sane_f(v: float, lo: float, hi: float) -> float:
	if is_nan(v):
		return lo
	return clampf(v, lo, hi)
## Uzaktan gelen efekt/mermi sahne yolu (broadcast_projectile / broadcast_player_vfx ...): saldırgan yol vererek istemcide ana menü, harita,
## zindan gibi ağır/yapısal sahneleri örnekletemesin. Meşru efektlerin hepsi res://scenes/ altında.
const _DENIED_SCENE_NAMES: Array[String] = ["main", "main_menu", "character_select", "loading_screen", "lobby_menu", "pause_menu", "room_browser", "room_lobby", "chest_menu"]

func _vfx_scene_ok(path: String) -> bool:
	if not path.begins_with("res://scenes/") or not path.ends_with(".tscn") or path.contains(".."):
		return false
	if path.contains("/zindan/") or path.contains("/creatures/"):
		return false
	var base: String = path.get_file().get_basename()
	if base.ends_with("_baked") or _DENIED_SCENE_NAMES.has(base):
		return false
	return ResourceLoader.exists(path)

func _sender_may_act_for(peer_id: int) -> bool:
	if not multiplayer.has_multiplayer_peer():
		return true
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 0 or sender == peer_id or sender == 1 or sender == _host_peer_id()


func _from_host() -> bool:
	## Tekli oyunda (OfflineMultiplayerPeer, is_multiplayer_active false) çağrı yereldir: gönderen kimliği 1 görünür ama _host_peer 0'dır.
	if not is_multiplayer_active:
		return true
	var sender: int = multiplayer.get_remote_sender_id()
	return sender == 0 or sender == _host_peer_id()


## Host = ENet sunucusu = HER ZAMAN peer id 1 - bkz. _refresh_host.
## Henüz belirlenmediyse (bağlı değilsek) 0 döner.
func _host_peer_id() -> int:
	return _host_peer


## host: şu an OYUNUN İÇİNDE olan peer'ler (oyun başlarken lobideki herkes + sonradan kabul edilen geri katılımcılar - ayrılanlar silinir).
## 2026-10-08 (MP denetimi): eskiden oyuncu sayısı `lobby_players.size()` idi; başlamış odaya bağlanıp "Bu oyun başlamış" alan bir yabancı
## lobi listesinde hayalet olarak kalıyor ve yaratıkların canını/XP bölüşümünü her hayalet için şişiriyordu.
var _game_peers: Dictionary = {}


## Takımın GERÇEK oyuncu sayısı (yaratık can/kalkan çarpanı, XP bölüşümü, doğuş sıklığı için). Tekli oyunda 1. Host oyun başlamadan
## önce / oyun kaydı yokken (testler, lobi) lobi sayısına düşer. İstemci yaratık doğuşunda sayıyı host'tan RPC ile alır (bkz.
## enemy_spawner.gd _rpc_client_spawn_creature) - bu işlev istemcide yetkili DEĞİL.
func game_player_count() -> int:
	if not is_multiplayer_active:
		return 1
	if is_host and not _game_peers.is_empty():
		return maxi(1, _game_peers.size())
	return maxi(1, lobby_players.size())


## host: Main sahnesi KURULMUŞ (RPC alabilir) oyun peer'leri (bkz. notify_main_ready_for_catchup / _rpc_main_ready).
var _main_ready_peers: Dictionary = {}
## HERKES: host'un duyurduğu "Main'i hazır" peer listesi (host dahil). İstemciler sık Main RPC'lerini (konum, durum) sadece bunlara yollar.
var _ready_roster: Array = []
var _ready_roster_known: bool = false


## Main'de duran düğümlerin (konum paketi vb.) RPC'lerinin gideceği peer'ler: `for pid in NetworkManager.main_rpc_targets(): f.rpc_id(pid, ...)`.
## Henüz liste gelmediyse [0] (= herkese yayın, eski davranış); sonra sadece Main'i hazır olanlar - yükleme ekranındaki geri katılana ve
## lobideki yabancıya "Node not found: Main" paketi gitmez (MP denetimi bulgusu 2). Kendimiz ve bağlı olmayanlar hariç.
func main_rpc_targets() -> Array:
	if not _migration.is_empty():
		return [] ## host devri sürerken (bağlantı yok / yeni host'a bağlanılıyor) kimseye gönderim yok
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return [0]
	if not _ready_roster_known:
		return [0]
	var me: int = multiplayer.get_unique_id()
	var connected: PackedInt32Array = multiplayer.get_peers()
	var out: Array = []
	for pid in _ready_roster:
		if int(pid) != me and connected.has(int(pid)):
			out.append(int(pid))
	return out


## Host: Main hazır listesi değişti (biri hazır oldu / ayrıldı) -> herkese duyur (küçük, güvenilir; NetworkManager düğümü her yerde var).
func _publish_ready_roster() -> void:
	if not is_host or not is_multiplayer_active or not multiplayer.has_multiplayer_peer() or _peer == null:
		return
	var list: Array = []
	for pid in _main_ready_peers.keys():
		list.append(int(pid))
	list.sort()
	_ready_roster = list
	_ready_roster_known = true
	for pid in multiplayer.get_peers():
		_rpc_ready_roster.rpc_id(int(pid), list)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ready_roster(list: Array) -> void:
	if is_host or not _from_host():
		return
	_ready_roster = list
	_ready_roster_known = true


## Host'un sık yayınlarının (yaratık durumu, doğuş) gideceği peer'ler: oyunun içinde VE Main'i hazır olanlar. 2026-10-08 (MP denetimi
## bulgusu 2): eskiden `lobby_players` herkese gidiyordu - yükleme ekranındaki geri katılana ya da lobide duran yabancıya saniyede
## onlarca "Node not found: Main/EnemySpawner" hatalı paket yağıyor, o sırada giden güvenilir olaylar da kayboluyordu. Oyun kaydı
## yoksa (lobi, testler) eski davranış: tüm uzak lobi peer'leri. Host'un kendisi dahil değildir.
func game_ready_peers() -> Array:
	var out: Array = []
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return out
	var local_id: int = multiplayer.get_unique_id()
	if _game_peers.is_empty():
		for pid in lobby_players.keys():
			if int(pid) > 0 and int(pid) != local_id:
				out.append(int(pid))
		return out
	for pid in _game_peers.keys():
		if int(pid) != local_id and _main_ready_peers.has(int(pid)):
			out.append(int(pid))
	return out


func _on_connection_failed() -> void:
	if not is_multiplayer_active:
		return
	if not _migration.is_empty():
		_migration["failed"] = true ## devirde aday henüz hazır değil: _process_migration yeniden dener
		return
	_clear_peer_state()
	connection_status_changed.emit("Sunucuya bağlanılamadı. IP/port doğru mu ve host sunucuyu kurdu mu?")


## Bağlantı olay günlüğü (2026-10-12, "oyuncular durduk yere single player'a atılıyor" araştırması): kopma/devir kararlarının NEDENİ
## `user://net_log.txt` dosyasına yazılır (yeniden başlatmada 1 MB üstü sıfırlanır). Sadece çok oyunculu oturumda yazar.
func _net_log(msg: String) -> void:
	if not is_multiplayer_active and not msg.begins_with("!"):
		return
	var path := "user://net_log.txt"
	var mode: FileAccess.ModeFlags = FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE
	var f := FileAccess.open(path, mode)
	if f == null:
		return
	if f.get_length() > 1048576:
		f.close()
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return
	f.seek_end()
	var who: String = "host" if is_host else "istemci"
	f.store_line("[%s] %s | %s peer=%d host_peer=%d online=%s oyunda=%s devir=%s | %s" % [Time.get_datetime_string_from_system(), "t=%.0f" % (Time.get_ticks_msec() / 1000.0),
		who, multiplayer.get_unique_id() if (multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED) else -1, _host_peer, str(is_online_session), str(_is_game_in_progress), str(not _migration.is_empty()), msg])
	f.close()


func _on_server_disconnected() -> void:
	_net_log("server_disconnected sinyali; son host mesajından beri %d ms" % (Time.get_ticks_msec() - _last_host_msg_msec))
	if not is_multiplayer_active:
		return
	if not _migration.is_empty():
		return
	## Oyun sürerken host düştüyse: host devri (bkz. HOST DEVRİ bloğu). Başlamazsa (lobi, sıra listesi yok...) eski akış.
	if _try_begin_host_migration():
		return
	var was_denied: bool = _denied_by_game
	var rejected: String = _rejected_message
	_clear_peer_state()
	if not rejected.is_empty():
		connection_status_changed.emit(rejected)
		server_disconnected.emit()
		return
	if was_denied:
		connection_status_changed.emit("Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	connection_status_changed.emit("Sunucu bağlantısı koptu.")
	server_disconnected.emit()


func _on_peer_connected(peer_id: int) -> void:
	_net_log("peer_connected: %d" % peer_id)
	_tune_enet_peer(peer_id) ## ENet kısıcısı güvenilmez paketleri atmasın (madde 419)
	if is_host and _peer is ENetMultiplayerPeer:
		var enet_peer: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(peer_id)
		if enet_peer != null:
			_peer_addr[peer_id] = enet_peer.get_remote_address() ## devirde diğer istemciler yeni host'a bu adresle ulaşır
	## Host: önce doğrulama (şifre / oda sınırı / atılmış / sürüm - bkz. ODA AYARLARI bloğu). Host'un kendi bilgisi ancak kabulde gider.
	if is_host:
		_begin_peer_auth(peer_id)
		return
	## İstemci: henüz kabul edilmediysem kimseye (host'a da - istemcide host için de peer_connected gelir) bilgi yollamam.
	if not lobby_players.has(multiplayer.get_unique_id()):
		return
	# Send our info to the newly joined peer
	var my_info: Dictionary = lobby_players.get(multiplayer.get_unique_id(), {
		"name": local_player_name,
		"char_id": local_char_id,
		"is_ready": is_host,
		"is_host": is_host
	})
	_rpc_sync_player_info.rpc_id(peer_id, my_info["name"], my_info["char_id"], my_info.get("is_host", false))
	_rpc_sync_player_loadout.rpc_id(peer_id, GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())
	## (Geri katılım bildirimi burada DEĞİL: host, peer'in kimliğini _rpc_register_uid ile öğrenince bildirir.)


func _on_peer_disconnected(peer_id: int) -> void:
	_net_log("peer_disconnected: %d (oyun peer'i: %s)" % [peer_id, str(_game_peers.has(peer_id))])
	_link.forget(peer_id)
	_stash_leaver_life(peer_id) ## madde 872: aşağıdaki silmelerden ve kukla kaldırılmadan ÖNCE
	_admitted.erase(peer_id)
	_auth_nonce.erase(peer_id)
	var was_game_peer: bool = _game_peers.erase(peer_id)
	_peer_addr.erase(peer_id)
	_peer_eos.erase(peer_id)
	if _main_ready_peers.erase(peer_id):
		_publish_ready_roster()
	if was_game_peer and is_host:
		_publish_migration_roster.call_deferred()
	var left_name: String = ""
	if lobby_players.has(peer_id):
		left_name = str(lobby_players[peer_id].get("name", "Bir oyuncu"))
		lobby_players.erase(peer_id)
		## bkz. _check_all_players_dead üstündeki DÜZELTME notu - son canlı
		## oyuncu ölmek yerine bağlantısı koparsa, geride kalan (zaten kalıcı
		## ölü) takım sonsuza dek "izleyicisin" ekranında takılı kalmasın.
		_check_all_players_dead()
		_on_surrender_voter_left() ## teslim oylaması: ayrılanın oyu gerekmez (madde 540)
		_on_world_map_voter_left(peer_id) ## harita oylaması: ayrılanın oyu düşer (madde 620)
	## DÜZELTME: ayrılan peer kart/silah/kalkan seçerken kopmuşsa (level_up_
	## busy_peers'ta kalmış olabilir) TEMİZLENMEZSE geri kalan herkes
	## SONSUZA KADAR "bir oyuncu seçim yapıyor" bekleme durumunda donup
	## kalırdı - chest_busy_peers ile AYNI düzeltme.
	if level_up_busy_peers.has(peer_id):
		level_up_busy_peers.erase(peer_id)
		if level_up_busy_peers.is_empty():
			level_up_timer_active = false ## bkz. _begin_shared_wait_clock
		level_up_busy_state_changed.emit()
	## #58 DÜZELTME: ayrılan peer sandık seçerken kopmuşsa (chest_busy_peers'ta
	## kalmış olabilir) TEMİZLENMEZSE geri kalan herkes SONSUZA KADAR "bir
	## oyuncu sandık açıyor" bekleme ekranında donup kalırdı.
	if chest_busy_peers.has(peer_id):
		chest_busy_peers.erase(peer_id)
		if chest_busy_peers.is_empty():
			chest_countdown_active = false
			_flow_clock_carry = false
		chest_busy_state_changed.emit()
	## BUG DÜZELTMESİ (kullanıcı bildirimi: "bazen bir anda tüm yaratıklar
	## donuyor") - level_up_pending_peers/chest_busy_peers'la AYNI temizlik,
	## eskiden mini_shop_pending_peers burada HİÇ temizlenmiyordu: ayrılan
	## peer mini dükkanı kapatmadan kopmuşsa, kalan oyuncular "herkes kapattı
	## mı" kontrolünü (_check_all_mini_shop_closed) bir daha asla hızlı yoldan
	## geçemiyor, her seferinde 30sn'lik sayacın dolmasını beklemek zorunda
	## kalıyordu.
	if mini_shop_pending_peers.has(peer_id):
		mini_shop_pending_peers.erase(peer_id)
		_check_all_mini_shop_closed()
	## Ayrılan peer host'tuysa, kalan en düşük id yeni host olur - hiçbir
	## zamanlayıcı/oylama gerekmez (bkz. dosya başı notu).
	_refresh_host()
	lobby_updated.emit()
	## Kullanıcı bildirimi: "katılımcılar oyundan çıkınca veya bağlantısı
	## kesilince oyundan çıktığını gösteren bir bildirim yok" - kalan
	## herkese kimin ayrıldığını gösteren bir toast bildirimi tetikler.
	## DÜZELTME (kullanıcı bildirimi: "necromancer oynayınca yaratıklar bazen
	## kopyalanıyor ve insanlar rasgele oyundan atılıyor"): buraya kadar
	## SADECE bir bildirim gösteriliyordu - ayrılan oyuncunun RemotePlayer
	## kuklası (ve varsa üstündeki necromancer yaratık kozmetik kopyaları,
	## bkz. remote_player.gd _pet_visuals) sahneden HİÇ kaldırılmıyordu.
	## Biri relay'in flood/bütçe sınırını aşıp (bkz. should_throttle üstündeki
	## Ziva notu) "atılıp" sonra yeniden bağlandığında, ESKİ (artık hayalet)
	## kuklası sahnede donuk kalmaya devam ederken YENİ bir peer_id ile TAZE
	## bir kukla daha oluşuyordu - "aynı oyuncu/yaratıkları ikiye katlanmış"
	## görüntüsünün asıl kaynağı muhtemelen buydu. Artık peer_id de sinyalle
	## birlikte gönderiliyor, main.gd bu id'ye ait RemotePlayer'ı (ve onun
	## tüm pet kozmetik kopyalarını) gerçekten sahneden kaldırıyor.
	if is_multiplayer_active:
		player_left_game.emit(left_name, peer_id) ## isim boşsa bile kukla silinsin (main.gd bildirimi atlar)


@rpc("any_peer", "reliable")
func _rpc_sync_player_info(p_name: String, p_char_id: int, p_is_host: bool) -> void:
	if _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var prev_ready: bool = false
	if lobby_players.has(sender_id):
		prev_ready = lobby_players[sender_id].get("is_ready", false)
	else:
		prev_ready = (sender_id == _host_peer)
	## Var olan kaydı GÜNCELLE (yeniden yazma): silah/ruhani yetenek (_rpc_sync_player_loadout) ayrı geliyor, silinmesin.
	var info: Dictionary = lobby_players.get(sender_id, {})
	info["name"] = p_name
	info["char_id"] = p_char_id
	info["is_ready"] = prev_ready
	info["is_host"] = (sender_id == _host_peer)
	lobby_players[sender_id] = info
	lobby_updated.emit()


## ==============================================================================
## KART/SİLAH/KALKAN SEÇİM KUYRUĞU SENKRONİZASYONU (level atlama kartları +
## başlangıç silah/kalkan seçimi)
## ==============================================================================
## DÜZELTME (kullanıcı isteği: "bir oyuncu diğerlerinin seçmesini beklemeden
## tüm kartlarını seçebilsin FAKAT hepsini seçtikten sonra bekleme süresi
## başlayacak... hepsi ortak bir bekleme süresine bağlı olacak ve bu bekleme
## süresi son kartı seçtikten sonra başlayacak") - eskiden bu ekranlar (bkz.
## silinen level_up_pending_peers/start_team_level_up_waiting/mark_local_
## upgrade_chosen/_check_all_upgrades_chosen) HER TUR (her tek kart seçimi)
## ayrı bir "herkes bu turu seçti mi" turu açıp kapatıyordu - bir oyuncunun
## kendi kuyruğunda (main.gd _pending_level_ups) 5 kart olsa bile HER kartı
## diğer oyuncu(lar) da AYNI turu bitirmeden bir sonrakini GÖREMİYORDU.
##
## Artık chest_busy_peers/start_chest_countdown ile BİREBİR AYNI, KANITLANMIŞ
## deseni kullanıyor (bkz. o bloktaki kök neden notu - sandık kuyruğu zaten
## bu deseni kullanıyordu): HER oyuncu kendi kuyruğunu TAMAMEN kendi hızında,
## ağdan bağımsız olarak bitirir (main.gd _advance_level_up_queue artık
## ağı hiç beklemeden bir sonraki kartı hemen açıyor); sadece kuyruğu
## TÜKENİNCE "meşgul değilim" diye bildirir - oyun, EN SON biten oyuncu da
## bitirene kadar devam etmez. Geri sayım (level_up_countdown) artık HER yeni
## ekranda sıfırlanmaz: kart + sandık akışı için TEK ortak 25 sn (bkz.
## _begin_shared_wait_clock).
var level_up_busy_peers: Dictionary = {} ## peer_id -> true (kuyruğu hâlâ dolu)
var level_up_timer_active: bool = false
var level_up_countdown: float = 25.0

signal level_up_busy_state_changed
signal multiplayer_level_up_timer_tick(remaining: float)


## main.gd _advance_level_up_queue()/_show_item_select_screen() tarafından
## çağrılır - yerel kart/silah/kalkan kuyruğu meşgul/boş olduğunda TÜM
## peer'lere (kendimiz DAHİL, "call_local") bildirir. bkz. set_chest_busy
## ile AYNI desen.
func set_level_up_busy(busy: bool) -> void:
	if not is_multiplayer_active:
		return
	_rpc_set_level_up_busy.rpc(multiplayer.get_unique_id(), busy)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_level_up_busy(peer_id: int, busy: bool) -> void:
	if not _sender_may_act_for(peer_id):
		return ## hile koruması: kimse başkasını "menüde" (ruh hâli) ya da kalıcı hayalet yapamaz
	if busy:
		level_up_busy_peers[peer_id] = true
	else:
		level_up_busy_peers.erase(peer_id)
		if level_up_busy_peers.is_empty():
			level_up_timer_active = false ## akış bitti (bkz. _begin_shared_wait_clock)
	level_up_busy_state_changed.emit()


func is_any_level_up_busy() -> bool:
	return not level_up_busy_peers.is_empty()


## bkz. start_chest_countdown ile AYNI desen: TEK bir "reliable"+"call_local"
## RPC TÜM peer'lerde geri sayımı aynı anda 25sn'ye başlatır/resetler, her
## istemci kendi _process()'inde BAĞIMSIZ tikler. Her YENİ kart/silah/kalkan
## ekranı açıldığında (main.gd _show_level_up_screen/_show_item_select_screen)
## tekrar çağrılır - biri hâlâ kendi kuyruğundaki bir sonrakini seçtiği
## sürece kimse zaman aşımına uğramaz.
func start_level_up_countdown() -> void:
	if is_multiplayer_active:
		_rpc_start_level_up_countdown.rpc()
	else:
		_begin_shared_wait_clock()


## ORTAK BEKLEME SAYACI (kullanıcı bildirimi: "kart seçim ekranından sandık
## ekranına geçince 25 saniyelik bekleme süresi sıfırlanıyor, her sandık
## açışında bidaha sıfırlanıyor, bu süre hepsi için ortak olmalıydı"): 25 sn
## kart akışı BAŞLARKEN bir kez kurulur (ilk kart ekranı açan oyuncu) ve
## akış bitene kadar (kart + sandık kuyrukları, EN SON oyuncu da bitirene dek)
## SIFIRLANMAZ - sonraki kart ekranı, kart -> sandık geçişi ve her yeni sandık
## başlatma çağrısı sadece "akış sürüyor" diye yutulur. Süre dolunca
## seçimini yapmamış herkes için otomatik seçim zaten devrede; sonradan açılan
## ekranlar da ilk karede otomatik seçilir. "Akış sürüyor" = sayaç açık VE en az
## bir oyuncu meşgul (meşgul kümesi boşalınca sayaç da kapanır, bkz.
## _rpc_set_level_up_busy/_rpc_set_chest_busy) - ayrılan oyuncu yüzünden
## kapanmadan kalmış eski bir sayaç yeni akışı bozmaz.
const SHARED_WAIT_SECONDS: float = 25.0
var _flow_clock_carry: bool = false ## kart akışının sayacı sandık aşamasına devredilebilir


func _begin_shared_wait_clock() -> void:
	level_up_timer_active = true
	level_up_countdown = SHARED_WAIT_SECONDS
	_flow_clock_carry = true


@rpc("any_peer", "call_local", "reliable")
func _rpc_start_level_up_countdown() -> void:
	if level_up_timer_active and not level_up_busy_peers.is_empty():
		return
	_begin_shared_wait_clock()


## Level pazarı (madde 432): pazar kart akışının SONUNDA açılır ve kendi süresini ister - ortak sayaç herkeste en az `sec`'e
## uzar (kısalmaz). Sayaç kapalıysa (tek oyunculu / akış bitti) bir şey yapmaz. Gelen değer MAX_MARKET_EXTEND'e kırpılır.
const MAX_MARKET_EXTEND := 30.0


func extend_level_up_countdown(sec: float) -> void:
	if is_multiplayer_active:
		_rpc_extend_level_up_countdown.rpc(sec)


@rpc("any_peer", "call_local", "reliable")
func _rpc_extend_level_up_countdown(sec: float) -> void:
	if level_up_timer_active:
		level_up_countdown = maxf(level_up_countdown, clampf(sec, 0.0, MAX_MARKET_EXTEND))


func stop_level_up_countdown() -> void:
	if is_multiplayer_active:
		_rpc_stop_level_up_countdown.rpc()
	else:
		level_up_timer_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_stop_level_up_countdown() -> void:
	level_up_timer_active = false


## Kullanıcı isteği: "25 saniyelik bekleme sürelerinde (kart seçim, sandık
## seçim, dükkan vb) kimi beklediğimiz yazsın" - verilen peer_id listesini
## lobby_players'taki isimlere çevirir; level_up_screen.gd/weapon_select_
## screen.gd/mini_shop_screen.gd/chest_menu.gd HEPSİ bunu çağırır - isim
## çözümleme mantığı TEK yerde.
func get_player_names(peer_ids: Array) -> String:
	var names: Array = []
	for pid in peer_ids:
		var pname: String = "Oyuncu"
		if lobby_players.has(pid):
			pname = str(lobby_players[pid].get("name", "Oyuncu"))
		names.append(pname)
	return ", ".join(names)


## Şu an kart/silah/kalkan kuyruğu dolu (hâlâ seçim yapmakla meşgul)
## oyuncuların isimleri - bkz. get_chest_busy_names ile AYNI desen.
func get_level_up_busy_names() -> String:
	return get_player_names(level_up_busy_peers.keys())


## Mini dükkanı henüz kapatmamış oyuncuların isimleri.
func get_mini_shop_pending_names() -> String:
	var pending: Array = []
	for pid in mini_shop_pending_peers.keys():
		if not mini_shop_pending_peers[pid]:
			pending.append(pid)
	return get_player_names(pending)


## Şu an sandık açmakla meşgul oyuncuların isimleri.
func get_chest_busy_names() -> String:
	return get_player_names(chest_busy_peers.keys())


func update_level_up_timer(delta: float) -> void:
	if not level_up_timer_active:
		return
	level_up_countdown = max(0.0, level_up_countdown - delta)
	multiplayer_level_up_timer_tick.emit(level_up_countdown)


## ==============================================================================
## MİNİ DÜKKAN SENKRONİZASYONU (kullanıcı isteği: "her 3 dakikada bir mini
## dükkan açılsın") - level_up_pending_peers/_rpc_peer_chose_upgrade/
## update_level_up_timer üstteki bloğun BİREBİR AYNI deseni, sadece "seçim
## yapıldı" yerine "kapat'a basıldı" tetikleyicisiyle. Mini dükkan mandatory
## pick GEREKTİRMEDİĞİ için (level-up'tan farklı - 0/1/2/3 kart alınabilir)
## "seçim" burada sadece "ekranı kapattım" anlamına geliyor.
## ==============================================================================
var mini_shop_pending_peers: Dictionary = {} ## peer_id -> bool (kapattı mı)
var mini_shop_timer_active: bool = false
var mini_shop_countdown: float = 30.0
## Kullanıcı isteği: "bir kişi dükkanda çarpıya basınca diğerlerinin bekleme
## süresi başlayacak." - dükkan açıldığında başlayan sayaç (aşağıdaki güvenlik
## ağı) DEĞİŞMEDİ; ek olarak İLK kapatma anında kalan oyuncular için bekleme
## süresi (yeniden) başlatılıyor. Bu bayrak "ilk kapatma oldu mu" ve "yeni bir
## dükkan oturumu başladı mı" durumunu tutar - ikinci/üçüncü kapatmalar süreyi
## uzatmasın diye sadece ilkinde sıfırlanır.
const MINI_SHOP_WAIT_AFTER_FIRST_CLOSE := 30.0
var _mini_shop_first_close_happened: bool = false

signal multiplayer_mini_shop_timer_tick(remaining: float)
signal multiplayer_mini_shop_all_closed


## BUG DÜZELTMESİ (kullanıcı bildirimi: "bazen bir anda tüm yaratıklar
## donuyor genel bir ağ sorunu var") - kök neden: mini dükkan mandatory pick
## gerektirmediği için (bkz. dosya başı notu) mini_shop_timer_active eskiden
## SADECE birisi "Kapat"a basınca/alışveriş yapınca (_rpc_peer_closed_mini_
## shop) devreye giriyordu. Mini dükkan 3 dakikada bir OTOMATİK açıldığı ve
## hiçbir zorunlu etkileşim gerektirmediği için, takımdaki HERKES aynı anda
## (ör. savaş ortasında) ekranı fark etmeyip hiç dokunmazsa bu sayaç asla
## başlamıyor, get_tree().paused HİÇBİR client'ta (host dahil) bir daha asla
## false olmuyordu - host'un enemy_spawner.gd/enemy.gd'si PAUSABLE olduğu
## için bu TÜM takımın yaratıklarının kalıcı olarak donması demekti. Sandık
## kuyruğundaki AYNI hata sınıfı zaten CHEST_QUEUE_TOTAL_TIMEOUT_MSEC ile
## koşulsuz bir üst sınırla çözülmüştü - burada da AYNI mantıkla, sayaç artık
## kimse dokunmasa bile ekran açılır açılmaz (her client kendi local
## açılışında bunu çağırıyor, bkz. main.gd _show_mini_shop_screen) koşulsuz
## başlıyor.
func start_team_mini_shop_waiting() -> void:
	if not is_multiplayer_active:
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	for pid in lobby_players.keys():
		if not mini_shop_pending_peers.has(pid):
			mini_shop_pending_peers[pid] = false
	if my_id >= 1 and not mini_shop_pending_peers.has(my_id):
		mini_shop_pending_peers[my_id] = false
	## Yeni bir dükkan oturumu: "ilk kapatma" bayrağı sıfırlanır ki bu
	## oturumda da birileri çarpıya bastığında kalanların bekleme süresi
	## başlasın (bkz. _begin_mini_shop_waiting_after_first_close).
	_mini_shop_first_close_happened = false
	if not mini_shop_timer_active:
		mini_shop_timer_active = true
		mini_shop_countdown = MINI_SHOP_WAIT_AFTER_FIRST_CLOSE


## Kullanıcı isteği: "bir kişi dükkanda çarpıya basınca diğerlerinin bekleme
## süresi başlayacak." - dükkan açıldığında zaten bir GÜVENLİK
## sayacı başlıyor (bkz. yukarıdaki not: hiç kimse dokunmazsa oyun kalıcı
## olarak donmasın diye). Bu fonksiyon onun ÜSTÜNE, ilk kapatma anında kalan
## oyuncular için bekleme süresini YENİDEN 30 saniyeye kurar: o ana kadar
## rahatça alışveriş yapan oyuncular, birileri bitirir bitirmez "kalan süre"
## içinde kendi işlerini bitirmek zorunda kalır (süre dolarsa host herkesi
## zorla devam ettirir - bkz. update_mini_shop_timer).
## Tüm peer'lerde çağrılır (RPC "call_local"), böylece sayaç herkeste aynı anda
## sıfırlanır.
func _begin_mini_shop_waiting_after_first_close() -> void:
	if _mini_shop_first_close_happened:
		return ## sadece İLK kapatma süreyi başlatır, sonrakiler uzatmaz
	_mini_shop_first_close_happened = true
	mini_shop_timer_active = true
	mini_shop_countdown = MINI_SHOP_WAIT_AFTER_FIRST_CLOSE


## "Birisi çarpıya bastı mı?" - main.gd, dükkanı hâlâ açık olan oyunculara
## kalan süreyi gösterip göstermeyeceğine karar verirken kullanır (o sayaç
## dükkan açılır açılmaz DEĞİL, ilk kapatmadan sonra anlamlıdır).
func is_mini_shop_wait_started() -> bool:
	return _mini_shop_first_close_happened


func mark_local_mini_shop_closed() -> void:
	if not is_multiplayer_active:
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	mini_shop_pending_peers[my_id] = true
	_rpc_peer_closed_mini_shop.rpc(my_id)


@rpc("any_peer", "call_local", "reliable")
func _rpc_peer_closed_mini_shop(p_id: int) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != p_id:
		return
	mini_shop_pending_peers[p_id] = true
	## Kullanıcı isteği: bir kişi çarpıya bastığı an DİĞERLERİNİN bekleme
	## süresi başlar (bkz. fonksiyon üstündeki not) - dükkan açılışında
	## başlayan güvenlik sayacının yerine geçmez, onu tazeler.
	_begin_mini_shop_waiting_after_first_close()
	_check_all_mini_shop_closed()


func _check_all_mini_shop_closed() -> void:
	if not is_host:
		return
	for pid in lobby_players.keys():
		if not mini_shop_pending_peers.has(pid):
			mini_shop_pending_peers[pid] = false
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if my_id >= 1 and not mini_shop_pending_peers.has(my_id):
		mini_shop_pending_peers[my_id] = false

	if mini_shop_pending_peers.is_empty():
		return
	var all_done: bool = true
	for pid in mini_shop_pending_peers.keys():
		if not mini_shop_pending_peers[pid]:
			all_done = false
			break
	if all_done:
		mini_shop_timer_active = false
		mini_shop_pending_peers.clear()
		_rpc_broadcast_mini_shop_all_closed.rpc()


func update_mini_shop_timer(delta: float) -> void:
	if not mini_shop_timer_active:
		return
	mini_shop_countdown = max(0.0, mini_shop_countdown - delta)
	multiplayer_mini_shop_timer_tick.emit(mini_shop_countdown)
	if mini_shop_countdown <= 0.0:
		if is_host:
			mini_shop_timer_active = false
			mini_shop_pending_peers.clear()
			_rpc_broadcast_mini_shop_all_closed.rpc()
		else:
			mini_shop_timer_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_broadcast_mini_shop_all_closed() -> void:
	mini_shop_timer_active = false
	mini_shop_pending_peers.clear()
	multiplayer_mini_shop_all_closed.emit()


## ==============================================================================
## MİNİ DÜKKAN "ŞİMDİ AÇILSIN MI" KARARI (host otoritesi)
## ==============================================================================
## Kullanıcı bildirimi: "Level atladıktan sonra dükkan açılıyor ama ... bazen
## hostta açılıp diğer oyunlarda açılmıyor."
##
## KÖK NEDEN: 5 dakikalık bekleme süresi (GameManager._mini_shop_cooldown_
## remaining) HER peer'te YEREL sayılıyordu ve her peer kendi dükkan
## açılışında (bkz. main.gd _show_mini_shop_screen -> start_mini_shop_cooldown)
## kendi sayacını sıfırdan başlatıyordu. Peer'lerin dükkanı açıldığı AN farklı
## olduğu için (ör. ilk silah/kalkan seçimini herkes farklı anda bitiriyor,
## ayrıca kare hızı/duraklama süreleri farklı) sayaçlar birbirinden kayıyordu.
## Sonuç: AYNI level atlamasında host "süre doldu, dükkan açılsın" derken bir
## client "daha dolmadı" diyor, dükkan yalnızca bazı ekranlarda açılıyordu.
##
## ÇÖZÜM: karar TEK bir yerde veriliyor - çok oyunculuda HOST kendi bekleme
## süresine bakıp karar verir ve sonucu TÜM peer'lere yayınlar; client'lar
## kendi başlarına dükkan AÇMAZ, host'un kararını uygular (bkz. main.gd
## _resume_gameplay_after_level_flow/_on_mini_shop_decision_received).
## Client kararı alamazsa (kopma/host değişimi) kısa bir süre sonra yerel
## kararına düşer - oyun asla askıda kalmaz (bkz. main.gd
## MINI_SHOP_DECISION_WAIT/_on_mini_shop_decision_timeout).
signal mini_shop_decision_received(open_shop: bool)


## Host tarafından çağrılır (bkz. main.gd _resume_gameplay_after_level_flow) -
## "bu level atlamasından sonra dükkan açılacak mı" kararını yayınlar.
## "call_local" YOK: host kararı zaten doğrudan kendi akışında uyguluyor,
## ayrıca kendine mesaj göndermenin bir anlamı yok.
func broadcast_mini_shop_decision(open_shop: bool) -> void:
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return
	_rpc_mini_shop_decision.rpc(open_shop)


@rpc("any_peer", "reliable")
func _rpc_mini_shop_decision(open_shop: bool) -> void:
	## Kararı YALNIZCA host verir - başka bir peer'den gelen mesaj yok sayılır
	## (yoksa bir client takımın geri kalanına dükkan açtırabilirdi).
	if multiplayer.get_remote_sender_id() != _host_peer_id():
		return
	mini_shop_decision_received.emit(open_shop)


## ==============================================================================
## #58 DÜZELTME: SANDIK AÇILIŞI SENKRONİZASYONU
## ==============================================================================
## Kullanıcı bildirimi: "sandık açılımı esnasında oyun diğer oyuncularda
## devam ediyor gibi görünüyor kart bekleme ekranının aktif kalması
## gerekiyor o esnada." Sandık kuyruğu (bkz. GameManager.pending_chest_
## tiers) her oyuncuda AYRI/YEREL, ağdan bağımsız bir liste - biri 3 sandık
## toplamış, biri 1 olabilir. main.gd _try_open_next_pending_chest() eskiden
## kendi kuyruğu bitince SADECE kendi get_tree().paused'unu false yapıyordu -
## level_up_pending_peers'ın AKSİNE bu hiç ağa duyurulmuyordu, yani biri hâlâ
## kart seçerken kuyruğu daha kısa olan diğer oyuncu(lar)da oyun/simülasyon
## normal akmaya devam ediyordu. Artık her oyuncunun sandık kuyruğu meşgul/
## boş durumu chest_busy_peers üzerinden TÜM peer'lere bildiriliyor - hiçbir
## oyuncu, EN SON oyuncu da kendi kuyruğunu bitirene kadar devam edemiyor
## (bkz. main.gd _on_chest_busy_state_changed/_try_open_next_pending_chest).
var chest_busy_peers: Dictionary = {} ## peer_id -> true (kuyruğu hâlâ dolu)

signal chest_busy_state_changed


## main.gd _try_open_next_pending_chest() tarafından çağrılır - yerel sandık
## kuyruğu meşgul/boş olduğunda TÜM peer'lere (kendimiz DAHİL, "call_local")
## bildirir.
func set_chest_busy(busy: bool) -> void:
	if not is_multiplayer_active:
		return
	_rpc_set_chest_busy.rpc(multiplayer.get_unique_id(), busy)


@rpc("any_peer", "call_local", "reliable")
func _rpc_set_chest_busy(peer_id: int, busy: bool) -> void:
	if not _sender_may_act_for(peer_id):
		return ## hile koruması (bkz. _rpc_set_level_up_busy)
	if busy:
		chest_busy_peers[peer_id] = true
	else:
		chest_busy_peers.erase(peer_id)
		if chest_busy_peers.is_empty():
			chest_countdown_active = false ## akış bitti (bkz. _begin_shared_wait_clock)
			_flow_clock_carry = false
	chest_busy_state_changed.emit()


func is_any_chest_busy() -> bool:
	return not chest_busy_peers.is_empty()


## ==============================================================================
## SANDIK SEÇİM GERİ SAYIMI (kullanıcı isteği: "bir oyuncu sandık seçerken
## diğer oyuncularda ve sandık seçen kişide 25 saniyelik bekleme süresi
## olmuyor, onun da bekleme süresi olması gerekiyor, tıpkı level kartı seçme
## ekranı gibi") - level atlama geri sayımıyla (bkz. yukarıdaki
## level_up_timer_active/level_up_countdown/update_level_up_timer) BİREBİR
## AYNI desen: TEK bir "reliable"+"call_local" RPC TÜM peer'lerde geri
## sayımı aynı anda 25sn'ye başlatır, sonrasında her istemci kendi
## _process()'inde BAĞIMSIZ tikler (sürekli RPC trafiği gerekmez). Sandık
## kuyrukları her oyuncuda AYRI/YEREL işlediği (bkz. chest_busy_peers notu)
## için start_chest_countdown() her YENİ sandık menüsü açıldığında (bkz.
## main.gd _try_open_next_pending_chest) çağrılır, ama (kullanıcı bildirimi:
## "her sandık açışında sıfırlanıyor, ortak olmalıydı") sayacı SIFIRLAMAZ:
## sandık akışının ilk çağrısı kart akışından kalan süreyi devralır, sonrakiler
## yutulur (bkz. _begin_shared_wait_clock). Süre dolunca seçimini yapmamış
## herkes için otomatik seçim tetiklenir (bkz. chest_menu.gd _on_countdown_tick).
var chest_countdown_active: bool = false
var chest_countdown: float = 25.0

signal chest_countdown_tick(remaining: float)


func start_chest_countdown() -> void:
	if is_multiplayer_active:
		_rpc_start_chest_countdown.rpc()
	else:
		_begin_chest_phase_clock()


## Sandık aşaması ORTAK sayaca bağlanır (bkz. _begin_shared_wait_clock): kart
## akışından geliniyorsa kalan süre DEVRALINIR (25'e dönmez), sonraki her sandık
## açışı sayacı sıfırlamaz.
func _begin_chest_phase_clock() -> void:
	chest_countdown_active = true
	chest_countdown = clampf(level_up_countdown, 0.0, SHARED_WAIT_SECONDS) if _flow_clock_carry else SHARED_WAIT_SECONDS


@rpc("any_peer", "call_local", "reliable")
func _rpc_start_chest_countdown() -> void:
	if chest_countdown_active and not chest_busy_peers.is_empty():
		return
	_begin_chest_phase_clock()


func stop_chest_countdown() -> void:
	if is_multiplayer_active:
		_rpc_stop_chest_countdown.rpc()
	else:
		chest_countdown_active = false


@rpc("any_peer", "call_local", "reliable")
func _rpc_stop_chest_countdown() -> void:
	chest_countdown_active = false


func update_chest_countdown(delta: float) -> void:
	if not chest_countdown_active:
		return
	chest_countdown = max(0.0, chest_countdown - delta)
	chest_countdown_tick.emit(chest_countdown)


## Kozmetik yakın dövüş savuruşu - her vuruşta gelir: diğer silah görselleri (weapon_fire/recoil/melee_hit) gibi
## unreliable. 2026-09-30 çok oyunculu silah senkron analizi: eskiden reliable + sınırsızdı; paket kaybında güvenilir
## kanalın sıralı teslimi aynı kanaldaki hasar/element isteklerini (request_enemy_damage...) bu görsellerin arkasında
## bekletiyordu. Tek bir kayıp savuruş görseli fark edilmez.
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_weapon_attack(source_pos: Vector2, target_pos: Vector2, shop_key: String, _weapon_type: String) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player:
		return
	## DÜZELTME (#55 - kullanıcı bildirimi: "topuzun görsel efektini
	## değiştirmiştim fakat multiplayerda diğer oyuncular eski versiyonunu
	## görüyor"): local oyuncu topuzu player.gd _configure_topuz_melee()
	## üzerinden zaten DOĞRU efekti (fx_topuz_slash.tscn) kullanıyordu, ama
	## bu kozmetik BROADCAST yolu (diğer oyunculara gösterilen kopya) hâlâ
	## eski/yanlış "fx_sovalye_slash.tscn"yi (şovalye kılıcının efekti)
	## yüklüyordu - iki yol birbirinden bağımsız, biri güncellenince öteki
	## unutulmuş.
	var slash_scene: PackedScene = null
	match shop_key:
		"dagger": slash_scene = load("res://scenes/fx_assasin_slash.tscn")
		"pence": slash_scene = load("res://scenes/fx_pence_slash.tscn")
		"uzunkilic": slash_scene = load("res://scenes/fx_uzunkilic_slash.tscn")
		"topuz": slash_scene = load("res://scenes/fx_topuz_slash.tscn")
		_: slash_scene = load("res://scenes/fx_assasin_slash.tscn")
	
	if slash_scene:
		var slash: Node2D = slash_scene.instantiate() as Node2D
		get_tree().current_scene.add_child(slash)
		var dir: Vector2 = (target_pos - source_pos).normalized()
		slash.global_position = target_pos - dir * 18.0
		slash.rotation = dir.angle()
		## DÜZELTME (2026-09-24, pençe efekti yenilenirken bulundu): kasterin kendi ekranında weapon.gd _spawn_slash_fx
		## efekti oyuncu kökünün ölçeğiyle (0.5, main.tscn) çarpıyor, bu kozmetik kopya çarpmıyordu - diğer oyuncular
		## TÜM yakın dövüş savuruşlarını 2 kat büyük görüyordu. Uzak kukla da aynı 0.5 ölçekte (remote_player.tscn).
		slash.scale *= (local_player as Node2D).scale
		AllyFxDensity.soften(slash, null) ## başkasının yakın dövüş savuruşu = KİŞİSEL (kasteri bilinmez -> form kontrolü yok)



## Projectile broadcast: when a player fires a ranged weapon, other peers
## see the same projectile (visual-only, damage handled by host authority).
@rpc("any_peer", "call_remote", "unreliable")
## look: efsunlu merminin görünümü (renk tonu, parçacık izi, ölçek - bkz. EnchantFx.apply_projectile_look). Kaster
## tarafında AYNI fonksiyon uygulanır (weapon.gd _fire_at), uzak kopya birebir aynı görünür.
func broadcast_projectile(scene_path: String, spawn_pos: Vector2, direction: Vector2, proj_speed: float, proj_scale: Vector2, target_pos: Vector2, player_id: int = 0, look: Dictionary = {}) -> void:
	if not _vfx_scene_ok(scene_path):
		return
	var proj_scene: PackedScene = load(scene_path) as PackedScene
	if not proj_scene:
		return
	var proj: Node2D = proj_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(proj)
	proj.global_position = spawn_pos
	if "direction" in proj:
		proj.direction = direction
	if proj_speed > 0.0 and "speed" in proj:
		proj.speed = proj_speed
	if proj_scale != Vector2.ZERO:
		proj.scale = proj_scale
	if target_pos != Vector2.ZERO and "target_position" in proj:
		proj.target_position = target_pos
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = direction.angle()
	# Tag as network-spawned so it doesn't deal duplicate damage on remote peers.
	proj.set_meta("network_spawned", true)
	if not look.is_empty():
		EnchantFxScript.apply_projectile_look(proj, look)
	## Başkasının mermisi KİŞİSEL (ama oyun bilgisi: yalnız hafifçe soluklaşır, AllyFxDensity PROJ_ALPHA); formdaki kasterinki tam.
	AllyFxDensity.soften(proj, _find_remote_player(player_id) if player_id > 0 else null, "proj")
	# For boomerang return: set player_node to the remote player so it returns properly
	if player_id > 0 and "player_node" in proj:
		var rp: RemotePlayer = _find_remote_player(player_id)
		if rp:
			proj.player_node = rp
			## Kasterdeki gibi silah yuvasına döner (boomerang_projectile.gd return_anchor).
			if "return_anchor" in proj and rp.has_method("weapon_icon_for_key"):
				proj.return_anchor = rp.weapon_icon_for_key("boomerang")
	if player_id > 0 and "return_callback_target" in proj:
		var rp2: RemotePlayer = _find_remote_player(player_id)
		if rp2:
			proj.return_callback_target = rp2


## Drop broadcast: when the host spawns XP/gold/food/chest drops, clients see
## visual-only copies (non-interactive) so the battlefield looks correct.
## Each drop gets a unique network_id so it can be removed when collected.
var _next_drop_id: int = 1
var _visual_drops: Dictionary = {}  # network_id -> Node2D (on clients)

func _gen_drop_id() -> int:
	var id := _next_drop_id
	_next_drop_id += 1
	return id

## Kullanıcı bildirimi: "altınar ve elmalar katılımcılarda görünmüyor onlar
## toplayamıyor bu yüzden hiç" - kök neden burasıydı: bu RPC eskiden
## "unreliable" idi, yani Ziva Cloud gibi yüksek gecikmeli/paket kaybı
## olabilen bir bağlantıda bu TEK SEFERLİK "böyle bir eşya var" mesajı
## sessizce kaybolabiliyordu - bir daha ASLA tekrar gönderilmediği için o
## eşya o client'ta HİÇ var olmuyordu. Şimdi "reliable" - tek seferlik ve
## kritik bir spawn olayı olduğu için garantili teslimat şart.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_drop(drop_type: String, pos: Vector2, amount: int, network_id: int, real_xp_value: float = -1.0) -> void:
	if not _from_host():
		return
	_spawn_visual_drop(drop_type, pos, amount, network_id, real_xp_value)


## Görsel kopya kurulumu: broadcast_drop (canlı yayın) ve _rpc_drop_catchup (geri katılana yakalama) ortak. Aynı kimlik zaten varsa atlanır.
func _spawn_visual_drop(drop_type: String, pos: Vector2, amount: int, network_id: int, real_xp_value: float = -1.0) -> void:
	if _visual_drops.has(network_id) and is_instance_valid(_visual_drops[network_id]):
		return
	var drop_scene: PackedScene = null
	match drop_type:
		"xp":
			drop_scene = load("res://scenes/xp_orb.tscn")
		"gold":
			drop_scene = load("res://scenes/gold_drop.tscn")
		"food":
			drop_scene = load("res://scenes/food_drop.tscn")
		"chest", "elite_chest":
			drop_scene = load("res://scenes/chest_drop.tscn")
		## Silah parçacığı (2026-10-08): "amount" = bu drop'un herkese vereceği parçacık sayısı (genelde 1), bkz. weapon_shard_drop.gd.
		"weapon_shard":
			drop_scene = load("res://scenes/weapon_shard_drop.tscn")
		## DÜZELTME (görünmezlik): Korsan'ın bıraktığı bomba önceden
		## _broadcast_skill_scene() ile gönderiliyordu - o yol kozmetik
		## kopyayı DOĞRUDAN atan oyuncunun RemotePlayer'ının ÇOCUĞU yapıp
		## konumunu (0,0) yerel ofsete sabitliyordu, yani bomba dünyada
		## bırakıldığı yerde DEĞİL, Korsan'ın üstünde/içinde görünüyordu ve
		## Korsan uzaklaşınca onunla birlikte kayıp gidiyordu - katılımcılar
		## için pratikte "bomba hiç görünmüyor" gibi algılanıyordu. Burada
		## var olan genel "dünya konumlu, kalıcı, id'li görsel obje" (drop)
		## sistemini bombalar için de kullanıyoruz - bkz. player.gd
		## _korsan_try_place_bomb (spawn) ve _skill_korsan_detonate_all
		## (remove_drop ile temizlik + patlama efekti).
		"korsan_bomb":
			drop_scene = load("res://scenes/korsan_bomb.tscn")
		"magnet":
			drop_scene = load("res://scenes/magnet_drop.tscn")
		## Kalkan orbu (2026-10-14): "amount" = orb kademesi (1 = %15, 2 = %30), bkz. shield_orb_drop.gd.
		"shield_orb":
			drop_scene = load("res://scenes/shield_orb_drop.tscn")
		_:
			return
	if not drop_scene:
		return
	var drop: Node2D = drop_scene.instantiate() as Node2D
	if "amount" in drop:
		drop.amount = amount
	## Kullanıcı bildirimi (eski): "expler orblar bazen diğer oyuncularda
	## farklı görünüyor" - kök neden host'tan gönderilen gerçek tier/değerin
	## kozmetik kopyaya hiç uygulanmamasıydı. DÜZELTME (5 orb tier güncellemesi
	## - bkz. xp_orb.gd TIERS/enemy.gd _roll_orb_tier): artık görsel tier
	## xp_value EŞİĞİNDEN DEĞİL, orb'u düşüren yaratığın Kademesinden (ağırlıklı
	## rastgele) geliyor - bu yüzden "amount" alanı burada GERÇEK bir xp miktarı değil,
	## doğrudan görsel tier numarası (1-5) taşıyor (kozmetik kopyalar zaten
	## gerçek XP vermez, sadece doğru RENKTE görünmesi gerekir). add_child'dan
	## ÖNCE atanıyor ki _ready()/_setup_visual() doğru tier'ı görsün.
	if drop_type == "xp" and "xp_tier" in drop:
		drop.xp_tier = amount
	## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu - host migrasyonu):
	## kozmetik kopyanın xp_value'su eskiden HİÇ ayarlanmıyordu (sadece görsel
	## xp_tier taşınıyordu), script varsayılanında (xp_orb.gd: 5.0) kalıyordu.
	## Normalde zararsızdı çünkü kozmetik kopyalar asla ödül hesaplamaz - AMA
	## eski host oyundan ayrılıp biri host olursa (bkz. NetworkManager.
	## became_host), o anda hayattaki bu kozmetik kopya artık O peer'in
	## tek/"gerçek" nesnesi olur; request_drop_pickup onu bulup bu (yanlış,
	## sabit) değeri ödüllendirirdi. Artık gerçek değer de birlikte taşınıyor.
	if drop_type == "xp" and real_xp_value >= 0.0 and "xp_value" in drop:
		drop.xp_value = real_xp_value
	## Kullanıcı isteği (5 yemek tier'i - bkz. food_drop.gd FOOD_TIERS): "amount"
	## burada da (xp_tier ile AYNI desen) gerçek bir heal miktarı değil,
	## host'un enemy.gd._drop_food()'da zaten ağırlıklı rastgele seçtiği
	## görsel/heal tier numarasını (1-5) taşıyor - kozmetik kopya add_child'dan
	## ÖNCE bunu görmeli ki _ready()/_setup_visual() doğru ikonu göstersin.
	if (drop_type == "food" or drop_type == "shield_orb") and "tier" in drop:
		drop.tier = amount
	## Elit sandık (2026-09-25): kopya da elit görünsün (mor sandık); toplanınca host'taki GERÇEK sandık kuralı uygular.
	if drop_type == "elite_chest":
		drop.set("is_elite", true)
	if get_tree().current_scene == null:
		drop.queue_free() ## sahne değişirken / lobideyken (geç katılım) gelen paket
		return
	get_tree().current_scene.add_child(drop)
	drop.global_position = pos
	# Multiplayer görsel kopya — client'lar body_entered ile toplayabilir
	# (request_drop_pickup RPC ile host'a iletilir).
	drop.set_meta("network_spawned", true)
	drop.set_meta("drop_network_id", network_id)
	# monitoring AÇIK bırakılıyor ki client oyuncu üzerine yürüdüğünde
	# body_entered tetiklensin ve request_drop_pickup RPC'si gönderilsin.
	# drop script'leri network_spawned meta'sını kontrol edip host'a yönlendirir.
	# Track for later removal
	_visual_drops[network_id] = drop
	## #53 DÜZELTME (kullanıcı bildirimi: "Yaratıkların düşürdüğü XP orbları
	## bir süre sonra kayboluyor"): kök neden bulundu - bu "fallback cleanup"
	## zamanlayıcısı SADECE 30 saniyeydi. Host'taki GERÇEK obje toplanana
	## kadar süresiz beklerken (bkz. xp_orb.gd/gold_drop.gd - hiçbir yaşam
	## süresi yok), diğer istemcilerdeki bu KOZMETİK GÖRSEL KOPYA 30sn sonra
	## remove_drop RPC'si hiç gelmemiş gibi otomatik siliniyordu - yoğun bir
	## çarpışmada ya da kimse hemen toplamadığında bu çok sık gerçekleşiyordu,
	## katılımcıların ekranında orb/altın/yemek 30sn'de "kayboluyormuş" gibi
	## görünüyordu (host'un kendi ekranı bu koddan etkilenmediği için host
	## bunu hiç yaşamıyordu). Bu zamanlayıcı sadece GERÇEK bir kaçak/paket
	## kaybı durumuna karşı son çare olmalı, normal oynanışta HİÇBİR ZAMAN
	## tetiklenmemeli - 30sn'den 5 dakikaya (300sn) çıkarıldı.
	## Lambda düğümü DOĞRUDAN yakalamaz: kopya neredeyse hep 300 sn dolmadan toplanıp silinir ve silinmiş yakalama, is_instance_valid
	## korumasına rağmen her seferinde "Lambda capture at index 0 was freed" basıyordu (istemci günlüğünde 5 dk sonra toplu hata).
	var drop_ref: WeakRef = weakref(drop)
	var timer: SceneTreeTimer = get_tree().create_timer(300.0)
	timer.timeout.connect(func():
		var d: Object = drop_ref.get_ref()
		if d != null and is_instance_valid(d):
			if _visual_drops.get(network_id) == d:
				_visual_drops.erase(network_id)
			(d as Node).queue_free()
	)


## Game over sync: only called (see _check_all_players_dead below) once EVERY
## player is confirmed permanently dead - notifies all clients.
@rpc("any_peer", "call_remote", "reliable")
func sync_game_over() -> void:
	if not _from_host():
		return
	GameManager.is_game_over = true
	game_over_synced.emit()


## DÜZELTME (kullanıcı bildirimi: "herkes ölünce oyun bitmiyor bazen bianda
## biri canlanıp bianda yok oluyor istatistikleri göremiyoruz") - kök neden:
## "herkes öldü mü" kararı eskiden HER istemcide KENDİ yerel remote_player
## kuklalarının is_dead bayrağına bakılarak, SADECE o istemcinin kendi ölümü
## anında BİR KEZ veriliyordu (bkz. eski main.gd _on_player_died). O bayrak
## genel extra_state senkronunun (main.gd _process_multiplayer_sync, en
## fazla 5Hz + "sadece değişince gönder" throttle) bir PARÇASI - birden
## fazla oyuncu neredeyse aynı anda kalıcı ölürse, SON ölen oyuncunun
## ekranındaki diğerlerinin is_dead bilgisi henüz gelmemiş (bayat)
## olabiliyordu; kontrol SADECE O ANDA yapılıp bir daha ASLA tekrarlanmadığı
## için (bayat veri sonradan gelse bile) "herkes öldü" kararı hiç
## verilmiyor, oyun asla bitmiyordu - "izleyicisin" durumunda takılı kalan
## oyuncuların "biri canlanıp yok oluyor" hissi de muhtemelen aynı bayat
## veriden besleniyordu (spectate kamerası da AYNI is_dead alanına bakıyor).
##
## Artık kalıcı ölüm, genel extra_state'ten TAMAMEN BAĞIMSIZ, ayrı/anında/
## güvenilir bir RPC ile SADECE HOST'a bildiriliyor (bkz. report_player_
## permanently_dead/report_self_permanently_dead). Host kendi KESİN/güncel
## "kim kalıcı öldü" kümesini bu bildirimlerden tutuyor ve HER yeni
## bildirimde (+ bir peer ayrılınca, bkz. _on_peer_disconnected) yeniden
## kontrol ediyor - lobideki HERKES bu kümedeyse oyunu KESİN olarak
## bitiriyor. Karar artık dağınık/istemci-taraflı bir anlık görüntüye değil,
## TEK bir yetkili kaynağa (host) ve TEK bir güvenilir sinyale dayanıyor.
var _confirmed_dead_peers: Dictionary = {} ## peer_id -> true, SADECE host'ta anlamlı

@rpc("any_peer", "reliable")
func report_player_permanently_dead() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	_mark_peer_permanently_dead(sender_id)


## bkz. report_player_permanently_dead üstündeki DÜZELTME notu - host'un
## KENDİ kalıcı ölümü için (RPC'ye gerek yok, zaten host üzerinde çalışıyor).
## Tek oyunculuda (is_multiplayer_active false) no-op - o akış zaten ayrı
## (main.gd _on_player_died'ın multiplayer dalına hiç girmiyor).
func report_self_permanently_dead() -> void:
	if not is_multiplayer_active:
		return
	if is_host:
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		if my_id > 0:
			_mark_peer_permanently_dead(my_id)
	else:
		report_player_permanently_dead.rpc_id(_host_peer_id())


func _mark_peer_permanently_dead(peer_id: int) -> void:
	_confirmed_dead_peers[peer_id] = true
	_check_all_players_dead()


## 2026-10-07: kalıcı ölü oyuncu tekrar yaşıyor/yerde yatıyor (dükkandan diriltme ya da hakkı yenilenince kurtarılabilir hale
## gelme, bkz. player.gd _rise_from_permadeath_to_downed) - host'un "kalıcı öldü" kaydı SİLİNMEZSE diğerleri ölünce bu oyuncu ölü
## sayılıp oyun erken biterdi. report_player_permanently_dead'in tersi, aynı yetkili kayıt.
@rpc("any_peer", "reliable")
func report_player_alive_again() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	_confirmed_dead_peers.erase(sender_id)


func report_self_alive_again() -> void:
	if not is_multiplayer_active:
		return
	if is_host:
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		if my_id > 0:
			_confirmed_dead_peers.erase(my_id)
	else:
		report_player_alive_again.rpc_id(_host_peer_id())


## bkz. report_player_permanently_dead üstündeki DÜZELTME notu - hem yeni bir
## ölüm bildiriminde hem bir peer ayrılınca (bkz. _on_peer_disconnected)
## çağrılır: son canlı oyuncu ölmek yerine bağlantısı koparsa bile geride
## kalanlar sonsuza kadar "izleyicisin" ekranında takılı kalmamalı.
func _check_all_players_dead() -> void:
	if not is_host or GameManager.is_game_over or lobby_players.is_empty():
		return
	if _is_awaiting_return():
		return ## host devri: yaşayan oyuncular henüz geri bağlanmadı (madde 872)
	if GameModeScript.is_pvp(): ## 2v2: oyun herkes ölünce değil, bir takımın TÜM oyuncuları kalıcı ölünce biter (madde 617)
		var net: Node = get_node_or_null("PvpNet")
		if net != null:
			net.host_check_elimination()
		return
	for pid in lobby_players.keys():
		if not _confirmed_dead_peers.has(pid):
			return ## hâlâ hayatta/henüz bildirmemiş biri var
	GameManager.is_game_over = true
	game_over_synced.emit() ## host'un KENDİ ekranı için - "call_remote" kendine ulaşmaz
	sync_game_over.rpc()


## Oyun sonu istatistik ekranı (kullanıcı isteği: "oyun sonuna istatistik
## penceresi ekleyip kimin ne kadar vurduğunu ne kadar hasar tankladığını
## göster") - herkes oyun bittiğinde KENDİ toplamlarını (player.gd
## match_damage_dealt/match_damage_taken) buradan diğer herkese yayınlar.
## broadcast_player_vfx/broadcast_pet_spawn'daki AYNI desen: gönderen kendi
## peer_id'sini AÇIKÇA parametre olarak taşır (get_remote_sender_id() call_local
## RPC'lerde yerel çağrıda 0 döner, bu yüzden güvenilmez).
## 2026-10-05: tabloya "Öldürme" sütunu (GameManager.run_kills) - son parametre.
signal match_stats_received(peer_id: int, player_name: String, damage_dealt: float, damage_taken: float, kills: int)

@rpc("any_peer", "call_local", "reliable")
func sync_match_stats(peer_id: int, player_name: String, damage_dealt: float, damage_taken: float, kills: int = 0) -> void:
	if not _sender_may_act_for(peer_id):
		return ## hile koruması: başkası adına istatistik yazılamaz
	match_stats_received.emit(peer_id, player_name.left(MAX_NAME_LEN), damage_dealt, damage_taken, kills)


## Balans telemetrisi (bkz. balance_log.gd): istemci koşu bitince kaydını host'a yollar, host kendi dosyasına ekler. SADECE host işler;
## boyut sınırı balance_log.gd'de, oturum başına peer başına en çok 20 kayıt.
var _balance_records_by_peer: Dictionary = {}

@rpc("any_peer", "call_remote", "reliable")
func submit_balance_record(json_text: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or int(_balance_records_by_peer.get(sender, 0)) >= 20:
		_net_log("balans: istemci kaydı REDDEDİLDİ (peer %d): peer başına 20 kayıt sınırı ya da geçersiz gönderen" % sender)
		return
	if BalanceLogScript.ingest_remote(json_text, sender):
		_balance_records_by_peer[sender] = int(_balance_records_by_peer.get(sender, 0)) + 1
		_net_log("balans: istemci kaydı alındı (peer %d, %d karakter)" % [sender, json_text.length()])
	else:
		_net_log("balans: istemci kaydı REDDEDİLDİ (peer %d, %d karakter): %s" % [sender, json_text.length(), BalanceLogScript.last_ingest_reason])


## Sync game time from host to clients so difficulty scaling stays consistent.
@rpc("any_peer", "call_remote", "unreliable")
func sync_game_time(time: float) -> void:
	if not _from_host():
		return
	GameManager.game_time = time


## Chat (kullanıcı isteği: "oyuna chat ekle, enter tuşuna basarak mesaj
## yazabiliriz solda chat penceresi olacak ve karakterler konuşunca üstlerinde
## mini chat balonu çıkacak") - sync_match_stats ile AYNI desen: "call_local"
## sayesinde gönderen de KENDİ mesajını bu sinyalden alır, ayrı bir "yerel
## yankı" kodu yazmaya gerek YOK. Bir mesaj kaybolursa (unreliable VFX'lerin
## aksine) fark edilir/rahatsız edici olacağı için "reliable".
signal chat_message_received(peer_id: int, player_name: String, text: String)

@rpc("any_peer", "call_local", "reliable")
func broadcast_chat_message(peer_id: int, player_name: String, text: String) -> void:
	if not _sender_may_act_for(peer_id):
		return ## hile koruması: başkası adına sohbet mesajı yazılamaz
	chat_message_received.emit(peer_id, player_name.left(MAX_NAME_LEN), text.left(MAX_CHAT_LEN)) ## uzunluk sınırı (yalnız istemcideki max_length'e güvenilmez)


## DEBUG MODU UYARISI (kullanıcı isteği 2026-10-13: "multiplayerda biri debug modundan bişey yaparsa diğer tüm oyunculara uyarı ve
## bildirim gelsin"): debug menüsünden/chat koduyla yapılan HER eylem herkese bildirilir (ekranda uyarı + sohbet satırı, bkz. main.gd
## _on_debug_action_announced). Tek oyunculuda ağ yok -> no-op (uyarılacak kimse yok). Metin kısa tutulur/kırpılır (sahte uzun metin yok).
signal debug_action_announced(player_name: String, text: String)

func announce_debug_action(text: String) -> void:
	if not is_multiplayer_active:
		return
	broadcast_debug_action.rpc(local_player_name, text)


@rpc("any_peer", "call_local", "reliable")
func broadcast_debug_action(player_name: String, text: String) -> void:
	GameManager.run_debug_used = true ## odada KİMSE debug açtıysa koşu anahtar vermez (madde 605)
	debug_action_announced.emit(player_name.substr(0, 24), text.substr(0, 120))


## Seyyar satıcı (kullanıcı isteği: "dükkan geldiğinde oyunculara bildirim
## gelir ve ne tarafta olduğu haritada işaretle gösterilir") - SADECE HOST
## karar verir (ne zaman/nerede, bkz. traveling_merchant.gd _process), "call_
## local" sayesinde host da KENDİ kararını bu sinyalden alır - chat_message_
## received ile AYNI desen.
## Kullanıcı isteği (İKİNCİ tur): "Seyyar satıcı dükkandan rasgele 8 item
## gösterecek." - stok (hangi 8 eşya/silah/kalkan, eşyalarınsa hangi tier'da)
## satıcı BELİRİRKEN host tarafından bir kez çekilir (bkz. traveling_
## merchant.gd _generate_stock) ve TÜM peer'lerin AYNI stoku görmesi için
## bu sinyalin payload'ına eklendi - her Dictionary {"type","key"} ve
## type=="item" ise ayrıca "tier" taşır (bkz. merchant_shop_screen.gd).
signal merchant_spawned(pos: Vector2, stock: Array)
signal merchant_departed()

@rpc("any_peer", "call_local", "reliable")
func broadcast_merchant_spawned(pos: Vector2, stock: Array) -> void:
	if not _from_host():
		return
	merchant_spawned.emit(pos, stock)

@rpc("any_peer", "call_local", "reliable")
func broadcast_merchant_departed() -> void:
	if not _from_host():
		return
	merchant_departed.emit()


## Yaratık Kademesi bildirimi (kullanıcı isteği 2026-10-04: "yaratıkların kademesi arttığında insanlara bildirim gelsin, kademe
## numarası yazsın"). Karar HOST'ta (enemy_spawner.gd _check_tier_announcement - Kademe saati orada), bu RPC herkese (host/tek
## oyunculu dahil, call_local) numarayı iletir; main.gd bildirimi (toast) gösterir. tier == LAST_TIER (10) = son kademe (madde 597).
signal creature_tier_reached(tier: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_creature_tier_reached(tier: int) -> void:
	if not _from_host():
		return
	creature_tier_reached.emit(tier)


## ZAFER + SONSUZ MOD (kullanıcı isteği 2026-10-05): Final Kademe'nin 13 bossu da ölünce HOST karar verir
## (enemy_spawner.gd _check_victory), bu üç RPC herkese (host/tek oyunculu dahil, call_local) iletir. Her biri GameManager
## bayrağını burada set eder (main.gd henüz hazır değilse bile durum doğru kalır), main.gd sinyalden pencere/bildirim gösterir.
##  - broadcast_victory: zafer penceresi açılır (devam kararı host'ta). `elapsed` host'un oyun saati (bilgi).
##  - broadcast_endless_started: host "Sonsuza Devam Et"e bastı - pencere kapanır, Kat 1 başlar.
##  - broadcast_endless_layer: yeni sonsuz kat (2, 3, ...) - toast + HUD göstergesi.
signal victory_reached(elapsed: float)
signal endless_started
signal endless_layer_reached(layer: int)

## HARİTA ANAHTARI (madde 605): K5 / K10 bossu ölünce HOST karar verir (GameManager.award_boss_keys, kademe başına bir kez), herkes (host dahil)
## kendi kaydına yazar. Adet/harita alıcıda da doğrulanır (host'tan gelmeyen / bilinmeyen tür / makul olmayan adet yok sayılır).
@rpc("any_peer", "call_local", "reliable")
func broadcast_boss_keys(map_id: String, count: int) -> void:
	if not _from_host() or count < 1 or count > 5:
		return
	GameManager.grant_boss_keys(map_id, count)


@rpc("any_peer", "call_local", "reliable")
func broadcast_victory(elapsed: float) -> void:
	if not _from_host():
		return
	GameManager.victory_reached = true
	victory_reached.emit(elapsed)


@rpc("any_peer", "call_local", "reliable")
func broadcast_endless_started() -> void:
	if not _from_host():
		return
	GameManager.endless_active = true
	GameManager.endless_layer = 1
	endless_started.emit()


@rpc("any_peer", "call_local", "reliable")
func broadcast_endless_layer(layer: int) -> void:
	if not _from_host():
		return
	GameManager.endless_layer = layer
	endless_layer_reached.emit(layer)


## Sonradan katılan / yeniden bağlanan oyuncuya koşunun durumu (bkz. enemy_spawner.gd _on_peer_needs_game_catchup): zafer
## penceresi açıkken girdiyse pencere de açılır, sonsuzdaysa kat göstergesi + en yüksek kademe (rekor/başarım için) doğru başlar.
@rpc("any_peer", "call_remote", "reliable")
func sync_run_phase_state(victory: bool, endless: bool, layer: int, max_tier: int) -> void:
	if not _from_host():
		return
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, max_tier)
	GameManager.victory_reached = victory
	GameManager.endless_active = endless
	GameManager.endless_layer = layer if endless else 0
	if endless:
		endless_layer_reached.emit(layer)
	elif victory:
		victory_reached.emit(0.0)


## GÜN-GECE + HAVA DURUMU (kullanıcı isteği 2026-09-25, bkz. scripts/atmosphere.gd): saat ve hava durumunu SADECE host
## yürütür/seçer, bu RPC ile birkaç saniyede bir + her hava değişiminde herkese (sonradan katılana peer_needs_game_catchup
## ile hedefli) gönderir. state: {"t" döngü saniyesi, "w" hava türü, "ri"/"wi" yağmur/rüzgar şiddeti, "wa" rüzgar açısı,
## "wr" havanın kalan süresi (host devri olursa yeni host kaldığı yerden sürdürsün), "ts" debug saat hızı}.
## call_remote: host kendi durumunu zaten biliyor.
signal atmosphere_state_received(state: Dictionary)

@rpc("any_peer", "call_remote", "reliable")
func broadcast_atmosphere_state(state: Dictionary) -> void:
	if not _from_host():
		return
	_last_atmosphere_state = state ## host devrinde yeni host'un gün/hava durumu kaldığı yerden sürsün
	atmosphere_state_received.emit(state)


## SAĞANAK YILDIRIMI (kullanıcı isteği 2026-09-25, bkz. scripts/weather_storm.gd): yıldırımın konumunu SADECE host seçer,
## bu RPC herkese (call_local: host dahil) iletir; her istemci aynı noktada uyarı + yıldırımı yerel oynatır. Yaratık
## hasarını host, oyuncu hasarını her istemci kendi oyuncusuna uygular. Ek veri yok (zamanlama sabit, WARN_TIME).
signal lightning_strike_received(pos: Vector2)

@rpc("any_peer", "call_local", "reliable")
func broadcast_lightning_strike(pos: Vector2) -> void:
	if not _from_host():
		return
	lightning_strike_received.emit(pos)


## =====================================================================================
## Rastgele dünya görevleri (bkz. world_event_manager.gd) - kullanıcı isteği (2026-09-23):
## "Oyuna rasgele aralıklarla gerçekleşen bir görev sistemi ekliyoruz". Seyyar satıcı
## AYNI deseni: karar HOST'ta (world_event_manager.gd, sadece NetworkManager.is_host'ta
## çalışır), sonuç bu RPC'lerle TÜM istemcilere (host dahil, call_local) yayılır - hiçbir
## istemci kendi başına görev seçmez/zamanlamaz, sadece host'un yayınını gösterir.
## `extra` görev TÜRÜNE özgü kurulum verisi taşır (ör. Topla görevinde toplanacak obje
## sayısı, Alanı Güvenceye Al'da hedef öldürme sayısı) - CLAUDE.md'nin uyardığı "iki ayrı
## yer" hatasından kaçınmak için bu sabitler SADECE world_event_manager.gd'de tanımlı,
## burada tekrar YAZILMIYOR.
signal world_event_announced(mission_id: int, kind: String, pos: Vector2, radius: float, warn_seconds: float, label: String)
signal world_event_started(mission_id: int, kind: String, pos: Vector2, radius: float, duration: float, extra: Dictionary)
signal world_event_progress(mission_id: int, value: float, target: float)
signal world_event_completed(mission_id: int, kind: String, success: bool)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_announced(mission_id: int, kind: String, pos: Vector2, radius: float, warn_seconds: float, label: String) -> void:
	if not _from_host():
		return
	world_event_announced.emit(mission_id, kind, pos, radius, warn_seconds, label)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_started(mission_id: int, kind: String, pos: Vector2, radius: float, duration: float, extra: Dictionary) -> void:
	if not _from_host():
		return
	world_event_started.emit(mission_id, kind, pos, radius, duration, extra)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_progress(mission_id: int, value: float, target: float) -> void:
	if not _from_host():
		return
	world_event_progress.emit(mission_id, value, target)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_completed(mission_id: int, kind: String, success: bool) -> void:
	if not _from_host():
		return
	world_event_completed.emit(mission_id, kind, success)

## Topla (Collect) görevi: obje konumları sabit olduğu için her istemci world_event_started'ın
## `extra["items"]` alanından KENDİ kozmetik kopyalarını kurar (bkz. mission_collect_item.gd) -
## ayrı bir "spawn" RPC'sine gerek yok. Bu RPC sadece TOPLAMA anını taşır: hangi istemcinin
## KENDİ yerel oyuncusu bir objeye dokunduysa "any_peer" ile burayı çağırır (host dahil kendi
## objesi için de), host bunu dinleyip (bkz. world_event_manager.gd) ilerlemeyi ilerletir VE
## bu AYNI RPC'nin call_local'ı sayesinde TÜM istemciler o objeyi (item_index) yerel kopyalarında
## gizler - iki taraf da (mantık + görsel) aynı yayından besleniyor, ayrı bir "kaldır" RPC'si
## gerekmiyor.
signal world_event_item_collected(mission_id: int, item_index: int)

@rpc("any_peer", "call_local", "reliable")
func broadcast_world_event_item_collected(mission_id: int, item_index: int) -> void:
	world_event_item_collected.emit(mission_id, item_index)


## AKTİF görevin geri katılana/geç yüklenene yakalaması (2026-10-08, MP denetimi bulgusu 1): görev bildirimi/başlangıcı o peer'in Main'i
## yokken yayınlandığı için hiç görmüyordu - bayrak/alan/konvoy/ağaç/kopyalar kurulmuyor, görev çubuğu yoktu. TEK RPC: etiket + başlangıç
## verisi (extra) + KALAN süre + ilerleme + toplanmış obje indeksleri; main.gd bildirim/ses olmadan aynı kurulumu yapar.
signal world_event_catchup(mission_id: int, kind: String, label: String, pos: Vector2, radius: float, remaining: float, extra: Dictionary,
		progress: float, target: float, collected: Array)

@rpc("any_peer", "call_remote", "reliable")
func broadcast_world_event_catchup(mission_id: int, kind: String, label: String, pos: Vector2, radius: float, remaining: float,
		extra: Dictionary, progress: float, target: float, collected: Array) -> void:
	if not _from_host():
		return
	world_event_catchup.emit(mission_id, kind, label, pos, radius, remaining, extra, progress, target, collected)

## "Kopyanı Öldür" (Kill your copy) - kopyalar sadece host'ta gerçek simüle edilir (enemy.gd'nin
## AYNI host-authoritative deseni), diğer istemcilerde kozmetik bir kopya bu yayınla pozisyonunu/
## canlılığını takip eder (bkz. mission_player_copy.gd) - enemy.gd'nin tam senkron sistemine
## (network_enemy_id/interest management) girmiyor çünkü Enemy tipi DEĞİL; bunun yerine AYRI,
## küçük, ilgi-alanı-YÖNETİMSİZ (kopya sayısı zaten oyuncu sayısı kadar, az) bir periyodik yayın.
## health_ratio: kopyanın can oranı (0..1) - kozmetik kopyaların can barı da güncellensin diye
## (yoksa host olmayan oyuncular barı hep DOLU görür, bkz. CLAUDE.md "kaster görür, diğerleri
## görmez" hata sınıfı).
## shield_ratio: kalkan oranı (0..1) - kopyanın kalkanı var (oyuncununkinin 3 katı, bkz. mission_player_copy.gd).
signal world_event_copy_state(mission_id: int, copy_index: int, pos: Vector2, alive: bool, health_ratio: float, shield_ratio: float)

@rpc("any_peer", "call_local", "unreliable")
func broadcast_world_event_copy_state(mission_id: int, copy_index: int, pos: Vector2, alive: bool, health_ratio: float = 1.0, shield_ratio: float = 0.0) -> void:
	if not _from_host():
		return
	world_event_copy_state.emit(mission_id, copy_index, pos, alive, health_ratio, shield_ratio)

## Host olmayan istemcinin kozmetik kopyaya verdiği hasar -> host'taki gerçek kopya (bkz. mission_player_copy.gd take_damage).
signal world_event_copy_damage_requested(mission_id: int, copy_index: int, amount: float)

@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_world_event_copy_damage(mission_id: int, copy_index: int, amount: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_copy_damage_requested.emit(mission_id, copy_index, _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE))

## Kopyaya itme (bkz. mission_player_copy.gd apply_knockback_distance) - hasar isteğiyle AYNI yol: istemcinin vuruşu
## host'taki GERÇEK kopyaya iletilir (yaratıklardaki request_enemy_knockback'in karşılığı).
signal world_event_copy_knockback_requested(mission_id: int, copy_index: int, dir: Vector2, distance: float)

@rpc("any_peer", "call_remote", "reliable")
func request_world_event_copy_knockback(mission_id: int, copy_index: int, dir: Vector2, distance: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_copy_knockback_requested.emit(mission_id, copy_index, dir, distance)

## Kopyanın yakın dövüş savuruşu (bkz. mission_player_copy.gd _process_attacks) - hasar host'ta verilir, bu yayın
## diğer istemcilerdeki kozmetik kopyanın silah ikonlarının da AYNI anda savrulmasını sağlar.
signal world_event_copy_swing(mission_id: int, copy_index: int, dir: Vector2)

@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_copy_swing(mission_id: int, copy_index: int, dir: Vector2) -> void:
	if not _from_host():
		return
	world_event_copy_swing.emit(mission_id, copy_index, dir)

## Kopyanın menzilli mermisi (bkz. mission_player_copy.gd _fire_at) - host'ta gerçek mermi zaten
## hasar veriyor; bu yayın diğer istemcilerde AYNI atışın hasarsız, salt görsel kopyasını çizer.
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_copy_bolt(from_pos: Vector2, to_pos: Vector2, weapon_key: String = "") -> void:
	if not _from_host():
		return
	## weapon_key (2026-10-05): kopyanın kendi silahının mermi/ışın görseli istemcide de aynı çıksın (mission_player_copy.gd attack_info).
	## load() (preload/class_name DEĞİL): autoload <-> mission_player_copy.gd döngüsel derleme bağımlılığı olmasın.
	load("res://scripts/mission_player_copy.gd").spawn_bolt(from_pos, to_pos, 0.0, null, true, weapon_key)


## VURULABİLEN GÖREV HEDEFLERİ (madde 496: yuva / ritüel kristali / kaçan hazine; bkz. mission_target.gd). Kopyayla aynı desen: host gerçek
## hedefi simüle eder, istemcideki kozmetik hedef konum/can/kalkanı bu yayınlardan alır, istemcinin vuruşu host'a iletilir.
signal world_event_target_state(mission_id: int, target_index: int, pos: Vector2, health_ratio: float, shield_ratio: float)
signal world_event_target_dead(mission_id: int, target_index: int, vanished: bool)
signal world_event_target_damage_requested(mission_id: int, target_index: int, amount: float)

@rpc("any_peer", "call_remote", "unreliable")
func broadcast_world_event_target_state(mission_id: int, target_index: int, pos: Vector2, health_ratio: float, shield_ratio: float) -> void:
	if not _from_host():
		return
	world_event_target_state.emit(mission_id, target_index, pos, health_ratio, shield_ratio)

## vanished: öldürülmedi, görev bitince kayboldu (Kaçan Hazine kaçtı) - istemci ölüm patlaması yerine sönme görselini oynatır.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_world_event_target_dead(mission_id: int, target_index: int, vanished: bool = false) -> void:
	if not _from_host():
		return
	world_event_target_dead.emit(mission_id, target_index, vanished)

@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_world_event_target_damage(mission_id: int, target_index: int, amount: float) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	world_event_target_damage_requested.emit(mission_id, target_index, _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE))


## Remove a visual drop on all clients when it's collected on the host.
##
## NOT (kritik çökme düzeltmesi): "as Node2D" statik cast'i BİLEREK
## kaldırıldı. Bir client kendi görsel drop kopyasını topladığında
## (bkz. xp_orb.gd/gold_drop.gd/food_drop.gd/magnet_drop.gd/chest_drop.gd
## _on_body_entered'daki network_spawned dalı) o kopyayı KENDİSİ hemen
## queue_free() ediyor ve artık discard_visual_drop() ile _visual_drops'tan
## da siliyor. Ama host'un "toplandı, sil" onayı (bu RPC) ağ gecikmesi
## yüzünden GEÇ gelebilir - eski kodda bu RPC geldiğinde _visual_drops'ta
## hâlâ (silinmesi unutulmuş) bir kayıt bulunuyor, ve node ÇOKTAN
## silinmiş (freed) olduğu için "var drop: Node2D = ... as Node2D" satırı
## "Trying to cast a freed object" hatasıyla client'ı çökertiyordu -
## kullanıcı bildirimi: "host level atladığında/oyun ilerledikçe
## katılımcının oyunu donup kapanıyor" tam olarak buydu (Ziva Cloud'da
## gecikme yüksek olduğu için hemen, LAN'da düşük gecikme yüzünden birkaç
## level/dakika sonra tetikleniyordu). is_instance_valid() dondurulmuş
## (freed) nesnelerde de GÜVENLE çalışır - statik "as" cast'i ise çalışmaz,
## bu yüzden artık cast YAPILMADAN önce geçerlilik kontrol ediliyor.
@rpc("any_peer", "call_remote", "reliable")
func remove_drop(network_id: int) -> void:
	if not _from_host(): ## görsel drop'u sadece host kaldırır (sahte RPC başkasının yerdeki ödülünü silemesin)
		return
	if _visual_drops.has(network_id):
		var drop = _visual_drops[network_id]
		_visual_drops.erase(network_id)
		if is_instance_valid(drop):
			drop.queue_free()


@rpc("any_peer", "call_remote", "reliable")
func remove_drops_batch(drop_ids: Array) -> void:
	if not _from_host():
		return
	for drop_id in drop_ids:
		var net_id: int = int(drop_id)
		if _visual_drops.has(net_id):
			var drop = _visual_drops[net_id]
			_visual_drops.erase(net_id)
			if is_instance_valid(drop):
				drop.queue_free()


## Bir client kendi görsel drop kopyasını (network_spawned) doğrudan kendisi
## queue_free() ettiğinde (bkz. yukarıdaki not) _visual_drops sözlüğündeki
## karşılık gelen kaydı da temizlemek için çağrılır. Node zaten silindiği
## için burada TEKRAR queue_free() çağrılmaz - sadece artık sarkan
## (dangling) referans sözlükten kaldırılır, böylece host'tan daha sonra
## gelecek remove_drop/remove_drops_batch RPC'si bu ID'ye bir daha hiç
## dokunmaz.
func discard_visual_drop(network_id: int) -> void:
	_visual_drops.erase(network_id)


## Host tarafında drop silme isteğini tampona ekler
func queue_remove_drop(drop_network_id: int) -> void:
	if not is_host or drop_network_id <= 0:
		return
	if not _pending_removed_drops.has(drop_network_id):
		_pending_removed_drops.append(drop_network_id)


## Host tarafında XP ve Drop silme paketlerini toplu (batched) olarak gönderir
func _process_batched_syncs(delta: float) -> void:
	if _pending_xp_sync:
		_xp_sync_timer += delta
		if _xp_sync_timer >= XP_SYNC_INTERVAL:
			_xp_sync_timer = 0.0
			_pending_xp_sync = false
			sync_team_xp.rpc(GameManager.team_xp, GameManager.team_xp_needed, GameManager.team_level)
	
	if not _pending_removed_drops.is_empty():
		_drop_remove_timer += delta
		if _drop_remove_timer >= DROP_REMOVE_INTERVAL or _pending_removed_drops.size() >= 15:
			_drop_remove_timer = 0.0
			var batch_to_send: Array = _pending_removed_drops.duplicate()
			_pending_removed_drops.clear()
			if batch_to_send.size() == 1:
				remove_drop.rpc(int(batch_to_send[0]))
			elif batch_to_send.size() > 1:
				remove_drops_batch.rpc(batch_to_send)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_wave_fx(from_pos: Vector2, target_node_path: String, wave_type: String, caster_peer_id: int = 0, target_peer_id: int = 0) -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	## Caster (ör. Oakley) her zaman BAŞKA bir gerçek oyuncudur (call_remote
	## kendi gönderene hiç gitmez) - bu yüzden onu görüntüleyen her istemcide
	## bir RemotePlayer kuklası olarak bulunur; ışının başlangıcı ona bağlanır
	## (bkz. fx_wave_beam.gd caster_node) ki caster hareket ettikçe takip etsin.
	var caster: Node2D = _find_remote_player(caster_peer_id) if caster_peer_id > 0 else null
	## Hedef İSE alıcı istemcinin KENDİSİ olabilir (Oakley müttefiğini
	## iyileştiriyorsa, o müttefiğin kendi ekranında hedef "RemotePlayer" değil
	## kendi yetkili Player node'udur - eski path tabanlı arama bu durumda hep
	## null dönüp ışının hedefe hiç ulaşmamış gibi görünmesine yol açıyordu).
	var target: Node2D = null
	if target_peer_id > 0:
		if my_id == target_peer_id:
			target = get_tree().get_first_node_in_group("player") as Node2D
		else:
			target = _find_remote_player(target_peer_id)
	if target == null:
		target = get_tree().root.get_node_or_null(target_node_path) as Node2D
	## Melek Q/E bağı (madde 212): tik = hedefin bağının üstünden dalga paketi (bkz. player.gd _spawn_wave_beam_to_ally,
	## melek_bond_fx.gd). Bağın kendisi broadcast_ally_aura_start ile kuruldu; henüz yoksa (sıra) paket sessizce düşer.
	if wave_type == "heal" or wave_type == "shield":
		MelekBondScript.pulse_on(target, wave_type)
		return
	var wave_scene: PackedScene = load("res://scenes/fx_wave_beam.tscn")
	if wave_scene:
		var wave: Node2D = wave_scene.instantiate() as Node2D
		get_tree().current_scene.add_child(wave)
		if wave.has_method("setup"):
			wave.setup(from_pos, target, wave_type, caster)


## Kullanıcı isteği ("efekt sistemi" - iyileşme.png/kalkan.png): Melek'in
## Can Basma/Kalkan Yenileme yeteneğinin müttefik hedefinde beliren, süreklİ
## döngülü aura efektinin başlama/durma bildirimi. broadcast_wave_fx'teki
## AYNI hedef çözümleme deseni (_resolve_aura_target) - hedef bu isteği alan
## istemcinin KENDİ yerel oyuncusu olabilir (Melek başka birini
## iyileştiriyorsa, o kişinin kendi ekranında hedef bir RemotePlayer değil
## kendi yetkili Player node'udur) YA DA bir RemotePlayer kuklası.
## start/stop AYRI RPC'ler (wave_fx gibi tek seferlik değil): aura sürekli
## döngülü bir görsel, bağ HER tik'te değil SADECE bağlandığında/koptuğunda
## bir kez tetiklenmeli - aksi halde her saniye yeniden başlayıp intro'dan
## tekrar oynardı.
func _resolve_aura_target(target_peer_id: int) -> Node2D:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if target_peer_id <= 0:
		return null
	if my_id == target_peer_id:
		return get_tree().get_first_node_in_group("player") as Node2D
	return _find_remote_player(target_peer_id)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_ally_aura_start(caster_peer_id: int, target_peer_id: int, aura_type: String) -> void:
	var target: Node2D = _resolve_aura_target(target_peer_id)
	if target and target.has_method("start_ally_aura_fx"):
		## Melek bağının ipi kasterin halesinden çıkar (madde 212) - kaster bu istemcide hep bir kukla (call_remote).
		var caster: Node2D = _find_remote_player(caster_peer_id) if caster_peer_id > 0 else null
		target.start_ally_aura_fx(aura_type, caster)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_ally_aura_stop(target_peer_id: int, aura_type: String) -> void:
	var target: Node2D = _resolve_aura_target(target_peer_id)
	if target and target.has_method("stop_ally_aura_fx"):
		target.stop_ally_aura_fx(aura_type)


## PERF DÜZELTMESİ (kullanıcı bildirimi: "birisi bianda çok fazla yaratık öldürünce oyun laglanıyor ve yaratıklar
## yerinde duruyor"): request_enemy_damage/request_enemy_effect/broadcast_enemy_vfx/forward_damage_to_peer/
## broadcast_enemy_projectile yaratığı ağ kimliğiyle bulmak için HER ÇAĞRIDA "enemies" grubunun tamamını
## kopyalayıp (get_nodes_in_group) tek tek get_meta ile tarıyordu. Tek bir alan hasarı onlarca yaratığı
## öldürünce aynı karede yüzlerce bu RPC'den gelir (katılımcının her isabeti bir request_enemy_damage; host'tan
## her yaratığa damage_number + hit_flash/death_state) - 300 yaratıkta tek karede on binlerce get_meta, yani tam
## o anda uzun bir takılma. Artık kimlik atanırken (TEK yer: enemy_spawner.gd _spawn_creature) bu sözlüğe
## kaydediliyor, sahneden çıkınca siliniyor - arama O(1).
var _enemies_by_net_id: Dictionary = {} ## network_enemy_id -> Enemy node


func register_enemy_net_id(enemy: Node, network_id: int) -> void:
	if network_id <= 0 or enemy == null:
		return
	_enemies_by_net_id[network_id] = enemy
	enemy.tree_exited.connect(_on_registered_enemy_exited.bind(network_id, enemy.get_instance_id()), CONNECT_ONE_SHOT)


func _on_registered_enemy_exited(network_id: int, instance_id: int) -> void:
	var cur: Variant = _enemies_by_net_id.get(network_id)
	## Aynı kimlik bu arada başka bir yaratığa verilmişse (host göçü sonrası yeniden tohumlanan sayaç) ona dokunma.
	if cur == null or not is_instance_valid(cur) or (cur as Object).get_instance_id() == instance_id:
		_enemies_by_net_id.erase(network_id)


func find_enemy_by_net_id(network_id: int) -> Node:
	if network_id <= 0:
		return null
	var e: Variant = _enemies_by_net_id.get(network_id)
	if e != null and is_instance_valid(e) and (e as Node).is_inside_tree():
		return e as Node
	return null


## Host-authoritative enemy damage: non-host clients send damage requests here.
## The host validates, applies damage to the enemy, and state syncs back to all peers.
const DamageNumbersRef := preload("res://scripts/damage_numbers.gd")


@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_damage(network_id: int, amount: float, is_crit: bool, shield_pen_percent: float, sep: bool = false) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	amount = _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE) ## NaN/sonsuz/negatif/saçma büyük hasar (hile koruması, madde 613)
	shield_pen_percent = _sane_f(shield_pen_percent, 0.0, 100.0)
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("take_damage_host"):
		## Gerçek saldıran katılımcının peer id'si - Korsan'ın "öldürdüğün her
		## düşman 1 altın kazandırır" pasifi gibi öldürene özel ödüller için
		## (bkz. enemy.gd last_attacker_peer_id/_notify_kill_passives).
		## get_remote_sender_id() sadece BU RPC'nin işlendiği an geçerli
		## olduğu için burada okunup parametre olarak taşınıyor.
		var attacker_id: int = multiplayer.get_remote_sender_id()
		DamageNumbersRef.separate_hits = sep ## Pompalı saçması: vurana giden sayı ayrı (madde 448)
		target_enemy.take_damage_host(amount, is_crit, shield_pen_percent, attacker_id)
		DamageNumbersRef.separate_hits = false


## İstemcinin silah/mermi itişi -> host'taki gerçek yaratık (bkz. enemy.gd apply_knockback_distance). Konum host'ta
## hesaplanıp normal yaratık konum yayınıyla herkese gider.
@rpc("any_peer", "call_remote", "unreliable")
func request_enemy_knockback(network_id: int, dir: Vector2, distance: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_knockback_distance"):
		target_enemy.apply_knockback_distance(dir, _sane_f(distance, 0.0, MAX_REQUEST_KNOCKBACK))


## İstemcinin hız-tabanlı itişi (gövde itişi, alan itmeleri) -> host'taki gerçek yaratık (bkz. enemy.gd apply_knockback_force
## üstündeki BUG DÜZELTMESİ). request_enemy_knockback ile aynı desen.
@rpc("any_peer", "call_remote", "unreliable")
func request_enemy_knockback_force(network_id: int, dir: Vector2, force: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_knockback_force"):
		target_enemy.apply_knockback_force(dir, _sane_f(force, 0.0, MAX_REQUEST_FORCE))


## İstemcinin yetenek itmesi (mesafe cinsinden, bkz. enemy.gd apply_skill_push) -> host'taki gerçek yaratık.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_skill_push(network_id: int, dir: Vector2, distance: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_skill_push"):
		target_enemy.apply_skill_push(dir, clampf(distance, 0.0, 400.0), true) ## istemci ulti dışı boss itmesini zaten göndermez (enemy.gd)


## DÜZELTME (KRİTİK - multiplayer öldürme-bazlı pasifler): host, enemy.gd
## die() içinde gerçek öldürenin kendisi olmadığını (last_attacker_peer_id)
## tespit ettiğinde bunu doğrudan o istemciye bildirir - Korsan'ın "öldürme
## şansı" ve Necromancer'ın "ruh kazanımı" pasifleri artık SADECE host bizzat
## o karakteri oynarken değil, HANGİ istemci öldürürse o istemcide tetiklenir.
## DÜZELTME (Büyücü Kız'ın "her öldürdüğü yaratık patlar" pasifi): ölüm
## konumu artık üçüncü (isteğe bağlı) parametre olarak taşınıyor - bkz.
## enemy.gd die()'daki çağrı ve player.gd on_enemy_killed_remote/
## _buyucu_on_kill. Varsayılan Vector2.ZERO eski çağrılarla (parametresiz)
## geriye dönük uyumluluk için.
@rpc("any_peer", "call_remote", "reliable")
func notify_kill_passive(is_boss_kill: bool, death_pos: Vector2 = Vector2.ZERO) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("on_enemy_killed_remote"):
		local_player.on_enemy_killed_remote(is_boss_kill, death_pos)


## ================================================================ EFSUN SİSTEMİ (2026-09-25)
## İstemcinin efsun elementi (zehir/yanma/şok/uyku/çatlak...) -> host'taki gerçek yaratık (bkz. enemy.gd apply_element).
## Tepkimeler host'ta çözülür ve hasarı bu isteği gönderen oyuncuya atfedilir.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_element(network_id: int, kind: String, params: Dictionary) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if target_enemy and is_instance_valid(target_enemy) and target_enemy.has_method("apply_element_host"):
		target_enemy.apply_element_host(kind, params, multiplayer.get_remote_sender_id())


## Host'ta gerçekleşen ve bir oyuncuya ait efsun olayı o oyuncunun kendi istemcisine (Kobra canı, Veba sayacı...) -
## bkz. enemy.gd _notify_enchant_owner, player.gd on_enchant_event.
@rpc("any_peer", "call_remote", "reliable")
func enchant_event(event: String, data: Dictionary) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("on_enchant_event"):
		local_player.on_enchant_event(event, data)


## Efsun görselleri (patlama, halka, zincir, yazı, alan...) - yerelde EnchantFx.play oynatır ve bunu çağırır; uzakta
## AYNI EnchantFx.spawn çalışır (tek kaynak, bkz. CLAUDE.md "iki ayrı yer" hata sınıfı).
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_enchant_fx(kind: String, pos: Vector2, data: Dictionary) -> void:
	if get_tree().current_scene == null:
		return
	EnchantFxScript.spawn(get_tree(), kind, pos, data)


## Kalıcı efsun ALANLARI ("area": kara delik, ok yağmuru, Zeus ışını, yarık/iz hatları, lav/buz zemini, kozmik disk,
## Astral küreleri, shuriken...) ve erken bitişleri ("area_end") - TEK SEFERLİK olaylar, tekrar gönderilmez. Eskiden
## yukarıdaki unreliable kanaldan gidiyordu: tek kayıp paket o alanı diğer oyuncuda TÜM süresi boyunca hiç göstermiyor,
## kayıp "area_end" ise uzak kopyayı asılı bırakıyordu (2026-09-30 çok oyunculu silah senkron analizi). Kısa ömürlü tek
## seferlik görseller (patlama, kıvılcım, sprite) unreliable kalır - kaybolmaları fark edilmez.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_enchant_area(kind: String, pos: Vector2, data: Dictionary) -> void:
	if get_tree().current_scene == null:
		return
	EnchantFxScript.spawn(get_tree(), kind, pos, data)


## Host-authoritative enemy status effect: non-host clients send poison/bleed/chill here.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func request_enemy_effect(network_id: int, effect_type: String, param1: float, param2: float, param3: float) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if not target_enemy or not is_instance_valid(target_enemy):
		return
	## Hile koruması (madde 613): NaN/sonsuz/saçma değerler elenir, kontrol (stun/dondurma/korku/kışkırtma/kök/delilik) süresi en çok 60 sn.
	param1 = _sane_f(param1, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	param2 = _sane_f(param2, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	param3 = _sane_f(param3, -MAX_REQUEST_PARAM, MAX_REQUEST_PARAM)
	if CONTROL_EFFECTS.has(effect_type):
		param1 = clampf(param1, 0.0, MAX_REQUEST_CONTROL_SEC)
	match effect_type:
		## Tüftüf zehri - param1=yükün saniyelik hasarı, param2=yük üst sınırı,
		## param3=yükün ömrü (bkz. enemy.gd apply_poison).
		"poison":
			if target_enemy.has_method("apply_poison"):
				target_enemy.apply_poison(param1, param2, param3)
		## Shaman pasifi (Totem Auraları) - bkz. enemy.gd apply_burn.
		"burn":
			if target_enemy.has_method("apply_burn"):
				target_enemy.apply_burn(param1, param3)
		"bleed":
			if target_enemy.has_method("apply_bleed"):
				target_enemy.apply_bleed(param1, int(param2), int(param3))
		"chill":
			if target_enemy.has_method("apply_chill"):
				target_enemy.apply_chill(int(param1))
		"mark":
			if target_enemy.has_method("apply_mark_stack"):
				target_enemy.apply_mark_stack(int(param1))
		"slow":
			if target_enemy.has_method("apply_slow"):
				target_enemy.apply_slow(param1, param2, param3 > 0.5)
		## Cadı'nın Delilik İksiri - param1=süre (bkz. enemy.gd apply_madness; boss/elit orada elenir).
		"madness":
			if target_enemy.has_method("apply_madness"):
				target_enemy.apply_madness(param1)
		## Oakley'in Sarmaşıklar yeteneği - bkz. enemy.gd apply_root.
		"root": ## param2 = kök görseli stili (0 E sarmaşığı, 1 Hayat Ağacı kökü - enemy.gd apply_root)
			if target_enemy.has_method("apply_root"):
				target_enemy.apply_root(param1, int(param2))
		## Oakley'in Arı Sürüsü yeteneği - bkz. enemy.gd apply_bee_poison.
		"bee_poison":
			if target_enemy.has_method("apply_bee_poison"):
				target_enemy.apply_bee_poison(param1, param2 > 0.5) ## param2: Salgın Zehir bayrağı (Oakley evrimi, madde 348)
		"stun":
			if target_enemy.has_method("apply_stun"):
				target_enemy.apply_stun(param1)
		## Büyücü Kız'ın "Don Nova" temel yeteneği (bkz. enemy.gd
		## apply_freeze_full) - "stun" ile AYNI host-yönlendirme deseni.
		"freeze":
			if target_enemy.has_method("apply_freeze_full"):
				target_enemy.apply_freeze_full(param1, param2 > 0.5) ## param2: bosslar da donar (Zaman Kıran)
		## Melek'in yeni 3. yeteneği (Kutsal Korku) - param1=süre,
		## param2/param3=kaçış merkezinin x/y'si (bkz. enemy.gd apply_fear).
		"fear":
			if target_enemy.has_method("apply_fear"):
				target_enemy.apply_fear(Vector2(param2, param3), param1)
		## Necromancer ULTİ (Lanetli Kafatası) - rastgele yürüyen korku: param1=süre, param2>0.5 => bosslar da korkar
		## (bkz. enemy.gd apply_fear_wander).
		"fear_wander":
			if target_enemy.has_method("apply_fear_wander"):
				target_enemy.apply_fear_wander(param1, param2 > 0.5)
		## Şovalye'nin E yeteneği (Kışkırtma, bkz. enemy.gd apply_taunt) -
		## param1=süre, param2=kışkırtan oyuncunun peer id'si (host o peer'in
		## oyuncu node'unu kendi tarafında bulup yaratığın hedefi yapar).
		"taunt":
			if target_enemy.has_method("apply_taunt"):
				var taunter_peer: int = int(param2)
				var taunter: Node = _find_player_by_peer_id(taunter_peer) if taunter_peer > 0 else null
				target_enemy.apply_taunt(param1, taunter as Node2D)
		## Necromancer E finali (Son Çare Golemi): param2=sahibin peer id'si; host o oyuncunun EN YENİ golem kopyasını kışkırtan yapar
		## (bkz. remote_player.gd get_newest_golem_visual). Kopya henüz yoksa sessizce yok sayılır.
		"taunt_ally":
			if target_enemy.has_method("apply_taunt") and int(param2) > 0:
				var owner_rp: RemotePlayer = _find_remote_player(int(param2))
				var golem: Node2D = owner_rp.get_newest_golem_visual() if owner_rp != null else null
				if golem != null:
					target_enemy.apply_taunt(param1, golem)


## Broadcast enemy status VFX so all peers see poison/freeze/chill visuals.
## Kullanıcı bildirimi: "yaratıklar single playerdaki ve hosttaki
## animasyonlarla gelmiyorlar katılımcılarda" - bu RPC saldırı/yaralanma
## animasyonu/parlamasını tetiklemesini (attack_state/hit_flash) ve tüm durum efektlerini
## (poison/rage/freeze/stun start-stop) taşıyor. "unreliable" olarak
## işaretliydi; relay'in bağlantı başına byte bütçesi/sel koruması (bkz.
## dosya başı notu) veya sıradan paket kaybı bu paketleri SESSİZCE
## düşürebiliyordu - konum senkronu gibi "bir sonraki paket zaten düzeltir"
## türünden SÜREKLİ bir veri değil, TEK SEFERLİK, seyrek tetiklenen bir olay
## (yaratık ancak gerçekten saldırdığında/vurulduğunda gönderiliyor). Bu
## yüzden kaybolursa asla telafi edilmiyordu ve o yaratık katılımcının
## ekranında sonsuza dek yürüme animasyonunda donuk kalıyordu. En yaygın/en
## sağlıklı pratik: sürekli değişen transform verisi unreliable, seyrek/tek
## seferlik durum olayları reliable olmalı - bkz. enemy_spawner.gd
## _sync_enemy_positions (o hâlâ doğru şekilde unreliable, çünkü kaybolsa
## bile 0.15sn sonraki paket zaten üzerine yazacak).
## vfx_type listesi: poison_start/stop, freeze_start/stop, stun_start/stop, burn_start/stop, slow_start/stop, bleed,
## rage_start, chill_tint, damage_number, attack_state, hit_flash, death_state + yaratık yetenekleri (2026-09-24):
## ghost_vanish, ghost_reveal, vampire_blink (extra_data: from/to), fear_start (extra_data: duration)/fear_stop (korku
## göstergesi - Melek korkusu + Necromancer Lanetli Kafatası), taunt_start (extra_data: duration)/taunt_stop (Şovalye
## Kışkırtma'sının öfke damarı göstergesi), root_start (extra_data: duration)/root_stop (Oakley Sarmaşıklar'ın bacaklara
## sarılan dikenleri, bkz. fx_oakley_entangle.gd), shock_start/shock_stop (efsun Şok durumu, bkz. enemy.gd
## _apply_shock_host/_clear_shock - istemcideki is_shocked() bu görselin varlığından okunur), frost_slow_start (extra_data:
## duration - Büyücü Kız Don Nova'nın buz yavaşlatması: mavimsi ton + buz kristalleri, bkz. enemy.gd _spawn_frost_chill_fx),
## brush_search_start/brush_search_stop/brush_alert (saklanma çalılığında arayan yaratığın "?"si / halkada görenin "!"si, madde 283) - yeni
## bir dal eklersen buraya da yaz.
@rpc("any_peer", "call_remote", "reliable", CH_ENEMY_FX)
func broadcast_enemy_vfx(network_id: int, vfx_type: String, extra_data: Dictionary = {}) -> void:
	## SADECE host yayınlar (2026-10-09 denetimi: gönderen kontrolü yoktu - herhangi bir peer sahte "death_state"/"worm_pose"/"minotaur_pose" yollayıp başkasının yaratıklarını öldürebilir/bozabilirdi).
	if not _from_host():
		return
	var target_enemy: Node = find_enemy_by_net_id(network_id)
	if not target_enemy or not is_instance_valid(target_enemy):
		return
	match vfx_type:
		"shock_start":
			if target_enemy.has_method("_spawn_shock_status_fx"):
				target_enemy._spawn_shock_status_fx()
		"shock_stop":
			if target_enemy.has_method("_remove_shock_status_fx"):
				target_enemy._remove_shock_status_fx()
		"poison_start":
			if target_enemy.has_method("_spawn_poison_status_fx"):
				target_enemy._spawn_poison_status_fx()
		"poison_stop":
			if target_enemy.has_method("_remove_poison_status_fx"):
				target_enemy._remove_poison_status_fx()
		"freeze_start":
			## BUG DÜZELTMESİ (çok oyunculu genel kontrol sırasında bulundu):
			## host bu RPC'yi GERÇEK donma süresini extra_data["duration"]
			## içinde göndererek yayınlıyor (bkz. enemy.gd apply_freeze_full/
			## _start_freeze), ama burada hiç okunmadan argümansız çağrılıyordu -
			## _spawn_freeze_status_fx()'in varsayılanı (FREEZE_DURATION=Buz
			## Asası'nın süresi) kullanılıyordu. Büyücü Kız'ın Don Nova'sı
			## (BUYUCU_NOVA_FREEZE_DURATION=6.0, FARKLI bir süre) tetiklediğinde
			## host'ta doğru sürede biten efekt, diğer istemcilerde HEP 5sn'de
			## bitiyordu - kastın ekranında doğru, diğerlerinde yanlış süre.
			if target_enemy.has_method("_spawn_freeze_status_fx"):
				var freeze_duration: float = float(extra_data.get("duration", 5.0))
				target_enemy._spawn_freeze_status_fx(freeze_duration)
		"freeze_stop":
			if target_enemy.has_method("_remove_freeze_status_fx"):
				target_enemy._remove_freeze_status_fx()
		"stun_start":
			if target_enemy.has_method("_spawn_stun_status_fx"):
				var duration: float = float(extra_data.get("duration", 3.0))
				target_enemy._spawn_stun_status_fx(duration)
		"stun_stop":
			if target_enemy.has_method("_remove_stun_status_fx"):
				target_enemy._remove_stun_status_fx()
		"fear_start":
			if target_enemy.has_method("_spawn_fear_status_fx"):
				target_enemy._spawn_fear_status_fx(float(extra_data.get("duration", 3.0)))
		"fear_stop":
			if target_enemy.has_method("_remove_fear_status_fx"):
				target_enemy._remove_fear_status_fx()
		## Şovalye Adam Q (Kışkırtma) - yaratığın başının üstündeki öfke damarı (bkz. enemy.gd _set_taunt_visual).
		"taunt_start":
			if target_enemy.has_method("_spawn_taunt_status_fx"):
				target_enemy._spawn_taunt_status_fx(float(extra_data.get("duration", 5.0)))
		"taunt_stop":
			if target_enemy.has_method("_remove_taunt_status_fx"):
				target_enemy._remove_taunt_status_fx()
		## Saklanma çalılığı (madde 283): saklı oyuncuyu arayan yaratığın "?" göstergesi + halkada görenin "!" (bkz. enemy.gd set_brush_search_visual / show_brush_alert).
		"brush_search_start":
			if target_enemy.has_method("_spawn_brush_search_fx"):
				target_enemy._spawn_brush_search_fx()
		"brush_search_stop":
			if target_enemy.has_method("_remove_brush_search_fx"):
				target_enemy._remove_brush_search_fx()
		"brush_alert":
			if target_enemy.has_method("_spawn_brush_alert_fx"):
				target_enemy._spawn_brush_alert_fx()
		## Oakley Sarmaşıklar - kök salan yaratığın bacaklarına sarılan dikenler (bkz. enemy.gd _set_root_visual).
		"root_start":
			if target_enemy.has_method("_spawn_entangle_fx"):
				target_enemy._spawn_entangle_fx(float(extra_data.get("duration", 4.0)), int(extra_data.get("style", 0)))
		"root_stop":
			if target_enemy.has_method("_remove_entangle_fx"):
				target_enemy._remove_entangle_fx()
		## Shaman pasifi (Totem Auraları) yakma göstergesi - bkz. enemy.gd
		## apply_burn/_process_burn. Görsel, hasar mekaniğinden TAMAMEN ayrı;
		## sadece hedefin üzerindeki alev sprite'ını kurar/kaldırır.
		"burn_start":
			if target_enemy.has_method("_spawn_burn_status_fx"):
				target_enemy._spawn_burn_status_fx()
		"burn_stop":
			if target_enemy.has_method("_remove_burn_status_fx"):
				target_enemy._remove_burn_status_fx()
		## Yavaşlatma göstergesi (Alan Totemi) - bkz. enemy.gd apply_slow/
		## _spawn_slow_status_fx. duration, istemcinin kendi başına sayacağı
		## görsel ömürdür; yavaşlatma SİMÜLASYONU yalnızca host'ta çalışır.
		## Cadı'nın Delilik İksiri göstergesi (bkz. enemy.gd _set_mad_visual).
		"mad_start":
			if target_enemy.has_method("_spawn_mad_status_fx"):
				target_enemy._spawn_mad_status_fx(float(extra_data.get("duration", 4.0)))
		"mad_stop":
			if target_enemy.has_method("_remove_mad_status_fx"):
				target_enemy._remove_mad_status_fx()
		"slow_start":
			if target_enemy.has_method("_spawn_slow_status_fx"):
				var slow_fx_duration: float = float(extra_data.get("duration", 1.5))
				target_enemy._spawn_slow_status_fx(slow_fx_duration)
		"slow_stop":
			if target_enemy.has_method("_remove_slow_status_fx"):
				target_enemy._remove_slow_status_fx()
		## Büyücü Kız Don Nova (2026-10-04): buz yavaşlatmasının mavimsi tonu + buz kristalleri (bkz. enemy.gd
		## _apply_frost_slow_host). Yavaşlatma simülasyonu host'ta; burada sadece görsel (ömrünü efekt kendisi sayar).
		"frost_slow_start":
			if target_enemy.has_method("_spawn_frost_chill_fx"):
				target_enemy._spawn_frost_chill_fx(float(extra_data.get("duration", 6.0)), bool(extra_data.get("tint_only", false))) ## madde 749 Buz Asası: yalnız ton
		"bleed":
			if target_enemy.has_method("_spawn_bleed_fx"):
				target_enemy._spawn_bleed_fx()
		"rage_start":
			if target_enemy.has_method("_enter_rage_mode"):
				target_enemy._enter_rage_mode()
		## Yaratık yetenekleri (2026-09-24, bkz. enemy_abilities.gd / enemy.gd on_ability_vfx): hayaletin görünmez
		## olması/görünür olması, vampirin ışınlanması (extra_data: from, to) - yaratığın KENDİ durumu değiştiği için
		## burada (dünyada duran etkiler ayrı RPC'de: broadcast_enemy_ability_fx).
		"ghost_vanish", "ghost_reveal", "vampire_blink":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		## Minotaur (Kademe 3 bossu, 2026-10-08, bkz. minotaur_charge.gd): minotaur_pose (extra_data: pose, cap - hücum/eğilme/doğrulma
		## pozu + ağ hızı tavanı), minotaur_impact (extra_data: pos, dir, power - isabet/duvar tozu + kamera sarsıntısı).
		"minotaur_pose", "minotaur_impact":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		## Yeraltı Canavarı (Kademe 5 bossu, 2026-10-09, bkz. underground_boss.gd / worm_limb.gd): worm_setup (extra_data: kind), worm_pose (pose),
		## worm_strike (pos, dir, power) - uzuv; worm_rumble/worm_growl (v), worm_ambient - boss'un yeraltı sesleri (her peer yerelde çalar).
		"worm_setup", "worm_pose", "worm_strike", "worm_rumble", "worm_growl", "worm_ambient", "boss_event":
			if target_enemy.has_method("on_ability_vfx"):
				target_enemy.on_ability_vfx(vfx_type, extra_data)
		"chill_tint":
			if target_enemy.has_method("_refresh_chill_tint"):
				target_enemy._refresh_chill_tint()
		"damage_number":
			if target_enemy.has_method("_spawn_floating_text"):
				var dmg_val: float = float(extra_data.get("amount", 0.0))
				var dmg_crit: bool = extra_data.get("is_crit", false)
				DamageNumbersRef.separate_hits = bool(extra_data.get("sep", false)) ## madde 448: saçma sayıları birleşmez
				target_enemy._spawn_floating_text(dmg_val, dmg_crit, String(extra_data.get("dot", ""))) ## "dot": süreli hasar kaynağı (madde 429, soluk renk); eski host göndermez -> normal vuruş
				DamageNumbersRef.separate_hits = false
		"attack_state":
			## DÜZELTME (mimari sadeleştirme): süre artık ağdan gelmiyor -
			## _enter_state_networked() bunu enemy.gd'nin KENDİ sabit
			## animasyon verisinden (_anim_length_for) hesaplıyor, host'un
			## hesapladığı değerle birebir aynı sonucu verir (bkz. enemy.gd
			## _broadcast_attack_state notu).
			if target_enemy.has_method("_enter_state_networked"):
				target_enemy._enter_state_networked()
		"hit_flash":
			## Yaratığın beyaz vuruş parlaması (eski "hurt_state" - HURT animasyonu
			## kaldırıldı, bkz. enemy.gd _broadcast_hit_flash).
			if target_enemy.has_method("_play_hit_flash_networked"):
				target_enemy._play_hit_flash_networked()
		"death_state":
			## enemy.gd _broadcast_death_state notuna bkz.: die() zaten en
			## başta is_dead kontrolüyle korunduğu için periyodik
			## _sync_enemy_positions'tan gelecek olası bir ikinci "öl"
			## çağrısıyla güvenle çakışabilir (no-op olur).
			if target_enemy.has_method("die"):
				target_enemy.die()


## Generic player VFX broadcast: muzzle flash, skill burst/ring, hit impacts, etc.
## vfx_type: "muzzle_flash", "skill_burst", "skill_ring", "hitscan_impact", "melee_hit",
## "skill_scene", "beam_start", "beam_stop", "beam_update", "paladin_barrier_flash",
## "shield_hit_flash",
## "hadime_fx" (Suriyeli Hadime Q laneti: kind "curse" pos = kitap, to/net_id = hedef - bkz. hadime_math.gd spawn_fx;
## E Kara Delik oyun etkisi taşıdığı için AYRI ve reliable: broadcast_hadime_black_hole),
## "teleport_snap" (pos = kaster kuklasının anında sıçrayacağı nokta - Assasin "Gölge Kopyası" ışınlanması)
## extra_data: {"scene_path": "...", "direction": Vector2, "color": Color, "scale": float, ...}
## Pet spawn/despawn - broadcast_player_vfx'ten (yukarısı) BİLEREK AYRI ve
## "reliable": o fonksiyon "unreliable" - kozmetik/yüksek frekanslı VFX'ler
## (namlu alevi vb.) için paket kaybı sorun değil, bir sonraki tekrar zaten
## gelir. Ama pet_spawn/pet_despawn TEK SEFERLİK, KALICI bir sahne durumu
## değişikliği (bir yaratık ekleniyor/çıkarılıyor) - "unreliable" kanalda bu
## paket kaybolursa BİR DAHA HİÇ tekrar gönderilmediği için o yaratık ilgili
## istemcide SONSUZA KADAR görünmez kalırdı (bkz. kullanıcı bildirimi:
## "Necromancer yaratık çağırınca diğer oyuncular hiç görmüyor" - kök
## nedenlerden biri buydu). instance_id: player.gd'de her çağırmaya
## üretilen benzersiz bir kimlik - remote_player.gd bunu Necromancer'ın aynı
## anda birden fazla yaratığını AYRI AYRI takip etmek için kullanıyor (bkz.
## orada _pet_visuals).
## DÜZELTME (kullanıcı bildirimi: "Necromancerin bazı yaratıkları bazı
## oyuncularda eksik gözüküyor"): "reliable" olması bu RPC'nin PAKETİNİN
## mutlaka ulaşacağını garanti eder, ama _find_remote_player(player_id) o an
## null dönerse (ör. bir yaratık, bu alıcı istemcide o oyuncunun RemotePlayer
## kuklası HENÜZ oluşturulmadan - yeni katılma/yeniden bağlanma sırasındaki
## kurulum gecikmesi yüzünden - çağrılan bir yaratık çağırma anına denk
## gelirse) çağrı sessizce hiçbir şey yapmadan döner ve bir daha ASLA tekrar
## denenmezdi - o TEK yaratık bu istemcide sonsuza kadar görünmez kalırdı,
## diğer (RemotePlayer zaten hazırken çağrılan) yaratıklar ise normal
## görünüyordu - "bazı yaratıklar bazı oyuncularda eksik" tam olarak bu
## demek. Artık RemotePlayer henüz yoksa birkaç kez kısa aralıklarla tekrar
## denenir (toplam ~2.5sn) - normal bağlantı kurulum gecikmesini kolayca
## karşılar, yine de bulunamazsa (oyuncu gerçekten ayrılmış olabilir) sessizce
## vazgeçilir.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_pet_spawn(player_id: int, pet_scene: String, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	var attempts: int = 0
	while not rp and attempts < 5:
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
		rp = _find_remote_player(player_id)
		attempts += 1
	if not rp:
		return
	if rp.has_method("_spawn_pet_visual"):
		rp._spawn_pet_visual(pet_scene, instance_id)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_pet_despawn(player_id: int, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_despawn_pet_visual"):
		rp._despawn_pet_visual(instance_id)


## Pet konum senkronu - kullanıcı bildirimi: "necromancerin yaratıklarını
## ufacık ve çok hızlı hareket ederken görüyorlar". Kök neden: kozmetik pet
## kopyası, GERÇEK pet ile aynı script'i taşıyıp owner_player set edilmeden
## çalıştığı için (bkz. skeleton_pet.gd/wraith_pet.gd dosya başı notu)
## KENDİ BAŞINA "enemies" grubunu tarayıp en yakın yaratığı kovalıyordu -
## gerçek pet'ten tamamen bağımsız, senkronize olmayan bir yapay zeka.
## Artık gerçek pet (sahibinin istemcisinde) kendi konumunu/saldırı
## durumunu bu RPC ile periyodik yayınlıyor (bkz. skeleton_pet.gd/
## wraith_pet.gd/player_pet.gd _physics_process sonundaki broadcast bloğu),
## kozmetik kopya ise mark_as_network_visual() ile kendi yapay zekasını
## kapatıp SADECE buradan gelen konuma yumuşakça kayıyor - enemy.gd'nin
## istemci tarafı konum senkronuyla birebir aynı desen. "unreliable" +
## should_throttle: enemy pozisyon senkronuyla aynı sıklık sınıfında,
## saniyede onlarca kez gönderilebilecek yüksek frekanslı bir güncelleme.
## DÜZELTME (kritik hata: Necromancer'ın Golem'i multiplayer'da açıkken sürekli
## script hatası veriyordu) - golem_pet.gd _broadcast_network_state() bu
## fonksiyonu 6 argümanla (health_ratio/shield_ratio de ekleyerek) çağırıyordu
## ama burası hâlâ eski 4 parametreli haliyle duruyordu (bkz. dosya başı genel
## not - bu ikisi daha önce bir kez genişletilmişti ama Godot editörünün
## dosyayı açık tutup üzerine eski hafızadaki halini "Save All" ile geri
## yazması yüzünden sessizce eski haline dönmüştü). Şimdi tekrar genişletildi,
## bu sefer İSKELET/HORTLAK/Matthew'in tilkisi gibi çubuksuz pet'lerle GERİYE
## DÖNÜK UYUMLU kalması için health_ratio/shield_ratio varsayılan -1.0 (yani
## "bu pet'in çubuğu yok") - sadece Golem gerçekten 0.0-1.0 arası bir değer
## gönderiyor (bkz. remote_player.gd _update_pet_visual_state'teki dağıtım).
## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu: "necromancerın
## yaratıklarının animasyonları diğer oyunculara yanlış gösteriliyor") -
## sprite_row eklendi (bkz. skeleton_pet.gd/golem_pet.gd update_network_
## pet_state/update_network_golem_state üstündeki notlar) - eskiden yön hiç
## yayınlanmıyordu, kozmetik kopya kendi hareketinden yanlış tahmin ediyordu.
## DÜZELTME (kullanıcı isteği 2026-09-22: "tüm bu değişikliklerin multiplayerda
## da geçerli olmasını istiyorum, senkronizasyon kontrolü") - Matthew'in yeni
## Q'su (Tilki Hücumu) tilkiyi ANINDA ışınlıyor; kozmetik kopya normalde
## player_pet.gd _process_network_visual'da HER ZAMAN yumuşakça kayıyor
## (lerp), yani ışınlanma diğer oyunculara "Matthew'in tilkisi 0.3-0.5sn'de
## süzülerek geldi" gibi görünüyordu - kasterin ekranındaki ANINDA ışınlanmadan
## FARKLI (CLAUDE.md'deki "kaster doğru görür, diğerleri farklı görür" hata
## sınıfının bir varyasyonu). "teleport" eklendi: true ise kozmetik kopya
## _network_target_position'a kaymak YERİNE konuma ANINDA sıçrar (bkz.
## player_pet.gd update_network_pet_state).
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_pet_state(player_id: int, instance_id: String, pos: Vector2, is_attacking: bool, health_ratio: float = -1.0, shield_ratio: float = -1.0, sprite_row: int = -1, teleport: bool = false) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_update_pet_visual_state"):
		rp._update_pet_visual_state(instance_id, pos, is_attacking, health_ratio, shield_ratio, sprite_row, teleport)


## Kullanıcı isteği: "senkronize et, ben nasıl görüyosam diğer oyuncular da
## öyle görmeli" - Oakley'in Sarmaşıklar yeteneği (bkz. oakley_vine.gd) eskiden
## SADECE döken oyuncunun kendi istemcisinde vardı (kozmetik yayın yoktu,
## hasar/sabitleme enemy.gd üzerinden zaten senkronize oluyordu ama sarmaşığın
## KENDİSİ diğer oyunculara hiç görünmüyordu). broadcast_pet_spawn/despawn/
## state ile BİREBİR AYNI desen (bkz. o üçünün üstündeki notlar) - tek fark,
## sarmaşığın Line2D'si sadece kendi konumuna değil O ANKİ hedefine de bağlı
## olduğu için state mesajı hedef konumunu da taşıyor (kozmetik kopyanın
## gerçek bir Enemy referansı yok, bu yüzden hedefin KENDİSİ değil ANLIK
## KONUMU gönderiliyor).
@rpc("any_peer", "call_remote", "reliable")
func broadcast_oakley_vine_spawn(player_id: int, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_spawn_vine_visual"):
		rp._spawn_vine_visual(instance_id)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_oakley_vine_despawn(player_id: int, instance_id: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_despawn_vine_visual"):
		rp._despawn_vine_visual(instance_id)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_oakley_vine_state(player_id: int, instance_id: String, pos: Vector2, target_pos: Vector2, has_target: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	if rp.has_method("_update_vine_visual_state"):
		rp._update_vine_visual_state(instance_id, pos, target_pos, has_target)


## Morgana birlik efektleri (ok / ateş sütunu / diriltme) - bkz. "necro_fx" dalı.
const NecroFxScript := preload("res://scripts/necro_fx.gd")


## OYUNCU GÖRSELLERİNİ GÖNDERMENİN TEK YOLU: send_player_vfx (broadcast_player_vfx.rpc'yi doğrudan çağırma).
## Senkron analizi (2026-10-04, kullanıcı: "bazı şeyler senkron değil gibi geliyor"): bütün oyuncu görselleri tek bir
## GÜVENİLMEZ RPC'den gidiyordu - kaybolan TEK paket = o yeteneğin efekti diğer oyuncuda HİÇ çıkmaz (ya da ışın / gizli
## silah ikonu takılı kalır). Epic internet odasında büyük paketler parçalandığı için (fragment_peer.gd) kayıp daha olası.
## Artık seyrek + kaybı görünür türler (yetenek sahnesi/halka/patlama, ışınlanma, ışın başı/sonu, ikon görünürlüğü...)
## güvenilir kopyadan gider; sık tekrarlanan isabet/namlu/ses/ışın güncellemesi güvenilmez kalır (kaybı fark edilmez,
## güvenilir kanalı tıkamasın - bkz. 2026-09-30 broadcast_weapon_attack notu). Yeni bir tür eklerken bu listeye bak.
const RELIABLE_PLAYER_VFX := {
	"skill_scene": true, "skill_ring": true, "skill_burst": true, "teleport_snap": true, "speed_line": true,
	"beam_start": true, "beam_stop": true, "weapon_icon_visibility": true,
	"rbeam_start": true, "rbeam_stop": true, ## Gökkuşağı Asası ışını (madde 306) - başlangıç/bitiş kaybolursa ışın görünmez / asılı kalır
	"oakley_flower_spawn": true, "oakley_flower_bond": true, "spirit_blink": true,
	"weapon_reload": true, ## Tabanca/Tüfek şarjör doldurma (madde 296) - silah başına ~5-10 sn'de bir; kaybolursa doldurma diğer ekranda hiç görünmez
	"cadi_fx": true, ## Cadı Q bulutu + biniş dumanı - kaybolursa diğer ekranda bulut eksik/erken söner (0,3-1,2 sn'de bir, trafik önemsiz)
	"cadi_throw": true, ## Cadı R şişesi - kaybolursa alan/patlama diğer oyuncularda hiç görünmez (8 sn'de bir, trafik önemsiz)
	"assasin_blink": true, ## Assasin R cast/dönüş patlaması - ulti başına 2 (sıçrayış/kesik "assasin_fx" saniyede ~9, güvenilmez kalır)
	"assasin_passive": true, ## Assasin pasifi (Bıçak Uzmanlığı) tetiklenmesi - yetenek başına bir kez; kaybolursa 3 sn'lik gölge kopyaları hiç görünmez
	"oakley_tree": true, ## Oakley R Hayat Ağacı dikimi - ulti başına bir kez; kaybolursa ağaç diğer oyuncularda hiç çıkmaz
	"oakley_tree_root": true, ## Hayat Ağacı kök dalgası (2 sn'de bir, 3 hedef) - kaybolursa yer altı izi eksik kalır
	"oakley_revive": true, ## Kadim Diriliş (Oakley R finali, madde 348) - ağaç başına bir kez; kaybolursa dost ayağa kalkmaz
	"kemik_charges": true, ## Kemik Kolye diş sayısı (madde 742) - en çok 6 / 10 sn; kaybolursa diğer ekranda diş havada asılı kalır
}
## "melek_sparkle" (2026-10-10): Melek pasifinin iyileştirme işareti - extra "peers" = işaretin çıkacağı oyuncular (Melek dahil); her istemci kendi
## yerel oyuncusu ya da ilgili kukla altında fx_melek_heal_sparkle.gd kurar. Güvenilmez (kaybolursa bir sonraki 3 sn'de yine gelir).
const FxMelekSparkleScript := preload("res://scripts/fx_melek_heal_sparkle.gd")
## Başkalarının KİŞİSEL efektlerini soluklaştırma (madde 425, scripts/ally_fx_density.gd): skill_scene/hitscan_impact/muzzle_flash/melee_hit/
## chain_lightning/arcane_skull_bounce + uzak mermi/savuruş. TAKIM / ÇAĞRILAN / FORM efektleri o tabloda yok -> hep tam opak.
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const FxSovalyeEchoScript := preload("res://scripts/fx_sovalye_echo.gd")
const MelekBondScript := preload("res://scripts/melek_bond_fx.gd")


func send_player_vfx(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	if RELIABLE_PLAYER_VFX.has(vfx_type):
		broadcast_player_vfx_reliable.rpc(player_id, vfx_type, pos, extra_data)
	else:
		broadcast_player_vfx.rpc(player_id, vfx_type, pos, extra_data)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_player_vfx_reliable(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	broadcast_player_vfx(player_id, vfx_type, pos, extra_data)


@rpc("any_peer", "call_remote", "unreliable")
func broadcast_player_vfx(player_id: int, vfx_type: String, pos: Vector2, extra_data: Dictionary) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	match vfx_type:
		"melek_sparkle":
			var my_id: int = multiplayer.get_unique_id()
			for pid in (extra_data.get("peers", []) as Array):
				var host_node: Node = get_tree().get_first_node_in_group("player") if int(pid) == my_id else _find_remote_player(int(pid))
				if host_node != null and is_instance_valid(host_node):
					host_node.add_child(FxMelekSparkleScript.new())
		"muzzle_flash":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty():
				return
			if not _vfx_scene_ok(scene_path):
				return
			var fx_scene: PackedScene = load(scene_path) as PackedScene
			if not fx_scene:
				return
			var fx: Node2D = fx_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(fx)
			fx.global_position = pos
			fx.rotation = float(extra_data.get("rotation", 0.0))
			AllyFxDensity.soften(fx, rp) ## başkasının namlu parıltısı = KİŞİSEL
		## DÜZELTME (kullanıcı bildirimi: "bazı karakterler ve yetenekleri
		## multiplayerda çalışmıyor ve görünmüyor") - Matthew'in Vahşi Hız
		## (TEMEL) yeteneğindeki hız çizgisi izi eskiden diğer istemcilere HİÇ
		## yayınlanmıyordu (bkz. player.gd _spawn_matthew_speed_line). "muzzle_
		## flash" ile AYNI world-space spawn mantığı ama fx_speed_line.gd'nin
		## görünümü kendi `setup(direction, color)` çağrısına bağlı olduğu
		## için (sadece `rotation` set etmek hiçbir şey çizdirmez, bkz. o
		## script'in _draw()'ı) ayrı bir dal gerekti.
		"speed_line":
			var sl_scene_path: String = str(extra_data.get("scene_path", ""))
			if sl_scene_path.is_empty() or not _vfx_scene_ok(sl_scene_path):
				return
			var sl_scene: PackedScene = load(sl_scene_path) as PackedScene
			if not sl_scene:
				return
			var sl_fx: Node2D = sl_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(sl_fx)
			sl_fx.global_position = pos
			if sl_fx.has_method("setup"):
				sl_fx.setup(Vector2(extra_data.get("direction", Vector2.LEFT)), Color(extra_data.get("color", Color(1.0, 0.9, 0.2, 0.8))))
		"skill_burst":
			if rp.has_method("_spawn_burst_vfx"):
				rp._spawn_burst_vfx(float(extra_data.get("radius", 80.0)), Color(extra_data.get("color", Color.WHITE)))
		"skill_ring":
			if rp.has_method("_spawn_ring_vfx"):
				rp._spawn_ring_vfx(float(extra_data.get("radius", 120.0)), Color(extra_data.get("color", Color.WHITE)))
		"skill_scene":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var skill_scene: PackedScene = load(scene_path) as PackedScene
			if not skill_scene:
				return
			var skill_fx: Node = skill_scene.instantiate()
			## Yetenek evrimleri (2026-09-28): kasterin player.gd _play_and_broadcast_skill_fx(scene, props) ile AYNI props -
			## add_child'dan ÖNCE (sahnenin _ready'si evrim bilgisini görsün).
			var skill_props: Dictionary = extra_data.get("props", {})
			for prop_key in skill_props:
				skill_fx.set(prop_key, skill_props[prop_key])
			rp.add_child(skill_fx)
			if "position" in extra_data:
				skill_fx.set("position", Vector2(extra_data["position"]))
			if AllyFxDensity.is_personal_scene(scene_path): ## yalnız KİŞİSEL sahneler (tablo dışı = tam görünür; TAKIM/ÇAĞRILAN/FORM burada yok)
				AllyFxDensity.soften(skill_fx, rp)
		"kemik_charges":
			## Kemik Kolye (madde 742): kukladaki diş halkası (fx_item_bone_fangs.tscn, "skill_scene" ile açıldı) kalan diş sayısını alır.
			for c in rp.get_children():
				if c.has_method("set_charges"):
					c.call("set_charges", int(extra_data.get("n", 0)))
		"yinyang_idle":
			## Yin Yang Kitabı (madde 334): saldıracak düşman yokken yalnız ak küre (kalkan) - kaster YinYangBook.idle_shot; alıcı bu makinenin
			## oyuncusu ya da bir kukla (kalkanın kendisi kasterden _apply_shield_heal_to_ally RPC'siyle gelir, burası salt görsel).
			var yy: GDScript = preload("res://scripts/yinyang_book.gd")
			yy.spawn_idle_light(get_tree(), pos, yy.node_for_peer(get_tree(), int(extra_data.get("rcp", 0))), rp)
		"hitscan_impact":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var impact_scene: PackedScene = load(scene_path) as PackedScene
			if not impact_scene:
				return
			var impact_fx: Node2D = impact_scene.instantiate() as Node2D
			impact_fx.set_meta(&"cs_remote_copy", true) ## madde 711: başkasının yetenek kopyası bu ekranı sallamaz (camera_shake.gd add_at_fx)
			## Yetenek evrimi efektleri (player.gd _evo_world_fx): yön (rotation) - yarıçap setup(radius, color) ile aşağıda.
			if extra_data.has("rotation"):
				impact_fx.rotation = float(extra_data["rotation"])
			## İsteğe bağlı ölçek (Shaman "Dev Golem" evrimi: golem darbe/sarsıntı/iniş efektleri alanla birlikte büyür).
			if extra_data.has("fx_scale"):
				impact_fx.scale = Vector2.ONE * float(extra_data["fx_scale"])
			get_tree().current_scene.add_child(impact_fx)
			impact_fx.global_position = pos
			## DÜZELTME: bazı hitscan_impact fx'leri (örn. fx_meteor_strike,
			## fx_skill_ring) setup() çağrılmadan konum/yarıçap/renk bilgisini
			## kaybediyordu - fx_meteor_strike (0,0)'a düşüyor, fx_skill_ring
			## sabit 80px/beyaz kalıyordu. extra_data'daki alanlara göre doğru
			## setup() imzasını çağırıyoruz.
			## İsteğe bağlı renk tonu (Necromancer pet'lerinin mor/yeşil kıvılcımları - yerelde modulate ile boyanıyor).
			if extra_data.has("modulate"):
				impact_fx.modulate = Color(extra_data["modulate"])
			if impact_fx.has_method("setup"):
				if bool(extra_data.get("setup_pos", false)):
					impact_fx.call("setup", pos)
				elif extra_data.has("radius"):
					impact_fx.call("setup", float(extra_data.get("radius", 80.0)), Color(extra_data.get("color", Color.WHITE)))
			if AllyFxDensity.is_personal_scene(scene_path): ## golem darbesi/meteor/halka gibi tablo dışı etkiler tam kalır
				AllyFxDensity.soften(impact_fx, rp)
		## Oakley'in Çiçek yeteneği - bkz. player.gd _try_oakley_flower/
		## scripts/oakley_flower.gd. chain_lightning/arcane_skull_bounce ile
		## AYNI desen: uzak istemcide gerçek Oakley referansı olmadığı için
		## gerekli tüm veri (saldırı gücü snapshot'ı + benzersiz kimlik)
		## extra_data ile taşınıyor.
		"oakley_flower_spawn":
			var flower_scene: Script = load("res://scripts/oakley_flower.gd")
			if not flower_scene:
				return
			var flower := Node2D.new()
			flower.set_script(flower_scene)
			flower.set_meta(&"limbo_peer", player_id) ## ruh hâli (madde 438): sahibi menüdeyken donsun (limbo.gd)
			get_tree().current_scene.add_child(flower)
			flower.global_position = pos
			if flower.has_method("setup"):
				flower.call("setup", float(extra_data.get("caster_damage_bonus", 0.0)), str(extra_data.get("flower_id", "")), float(extra_data.get("caster_heal_mult", 1.0)))
		## Oakley'nin pasifinin çiçek bırakma anındaki anlık "sihirli bağ"
		## çizgisi (kullanıcı isteği: "çiçek bırakırken bıraktığı yere doğru
		## bıraktığı esnada ince bir sihirli bağ efekti oluşacak anlık") -
		## "oakley_flower_spawn" ile AYNI desen, pos=Oakley'nin konumu,
		## extra_data.end_pos=çiçeğin düştüğü nokta.
		"oakley_flower_bond":
			var bond_scene: Script = load("res://scripts/fx_oakley_flower_bond.gd")
			if not bond_scene:
				return
			var bond := Node2D.new()
			bond.set_script(bond_scene)
			get_tree().current_scene.add_child(bond)
			if bond.has_method("setup"):
				bond.call("setup", pos, Vector2(extra_data.get("end_pos", pos)))
		"chain_lightning":
			## Şimşek Asası'nın düşmandan düşmana sıçrama efekti (bkz.
			## weapon.gd _spawn_chain_lightning_fx) - uzak oyuncularda gerçek
			## Enemy node referansı olmadığı için iki sabit pozisyon (from_pos/
			## pos) kullanan setup_positions() ile kuruluyor.
			var chain_scene: PackedScene = load("res://scenes/fx_lightning_chain.tscn") as PackedScene
			if not chain_scene:
				return
			var chain_fx: Node2D = chain_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(chain_fx)
			if chain_fx.has_method("setup_positions"):
				chain_fx.setup_positions(Vector2(extra_data.get("from_pos", pos)), pos)
			AllyFxDensity.soften(chain_fx, rp)
		## Morgana birlik efektleri (kit 2026-11-16, bkz. necro_fx.gd): t = "arrow" (pos = çıkış, to = nişan, g = hayalet ok), "fire"
		## (Kemik Büyücüsü ateş sütunu, pos = hedef), "reborn" (diriltme oku). Kozmetik: hasar kasterin istemcisinden gelir. Güvenilmez
		## kanal (ok saniyede birkaç kez; kaybolan tek ok fark edilmez).
		"necro_fx":
			match str(extra_data.get("t", "")):
				"arrow":
					NecroFxScript.spawn_arrow(get_tree(), pos, Vector2(extra_data.get("to", pos)), bool(extra_data.get("g", false)))
				"fire":
					NecroFxScript.spawn_fire(get_tree(), pos)
				"reborn":
					NecroFxScript.spawn_reborn(get_tree(), pos)
		"arcane_skull_bounce":
			## Büyücü Kız'ın Arcane Lanet varyasyonu - "chain_lightning" ile
			## BİREBİR AYNI gerekçe (bkz. yukarısı): uzak oyuncularda gerçek
			## Enemy node referansı olmadığı için setup_positions() ile iki
			## sabit pozisyon arasında uçuruluyor.
			var skull_scene: PackedScene = load("res://scenes/fx_arcane_skull_bounce.tscn") as PackedScene
			if not skull_scene:
				return
			var skull_fx: Node2D = skull_scene.instantiate() as Node2D
			## Büyücü "Efsunlu Büyü" (Q finali): efsunlu Arcane Lanet'in kafatası %25 büyük (kasterle aynı ölçek).
			skull_fx.scale = Vector2.ONE * float(extra_data.get("fx_scale", 1.0))
			skull_fx.set("hop", int(extra_data.get("hop", 0))) ## kaçıncı sekme (lanet gözü boyu + ilk sekmede kalkış mührü, madde 188)
			skull_fx.set("blast", bool(extra_data.get("blast", false))) ## E1 Arcane Patlama: varışta lanet_burst yok (madde 563)
			get_tree().current_scene.add_child(skull_fx)
			if skull_fx.has_method("setup_positions"):
				skull_fx.setup_positions(Vector2(extra_data.get("from_pos", pos)), pos)
			AllyFxDensity.soften(skull_fx, rp)
		"melee_hit":
			var scene_path: String = str(extra_data.get("scene_path", ""))
			if scene_path.is_empty() or not _vfx_scene_ok(scene_path):
				return
			var hit_scene: PackedScene = load(scene_path) as PackedScene
			if not hit_scene:
				return
			var hit_fx: Node2D = hit_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(hit_fx)
			hit_fx.global_position = pos
			hit_fx.rotation = float(extra_data.get("rotation", 0.0))
			## DÜZELTME (kullanıcı bildirimi: "talon ultisini açınca... efektler
			## büyümediği için büyümemiş gibi görünüyor" + "bıçak kesme efekti
			## çok büyük görünüyor diğer oyunculara"): bu kopya eskiden hiçbir
			## ölçek uygulamıyordu - gönderen taraftaki hit_impact_scale_mult
			## VE Talon Devleşme'nin aoe_radius_multiplier'ı (bkz. weapon.gd
			## _spawn_melee_hit_fx, artık "scale_mult" alanıyla gönderiyor)
			## katılımcı ekranında tamamen yok sayılıyordu.
			var scale_mult: float = float(extra_data.get("scale_mult", 1.0))
			if scale_mult != 1.0:
				hit_fx.scale *= scale_mult
			AllyFxDensity.soften(hit_fx, rp) ## başkasının vuruş izi = KİŞİSEL
			## DÜZELTME (kullanıcı isteği: "her bir yaratığa vurduğunda vuruş
			## ses efekti... çıksın" - Assasin Çocuk'un Gölge Hücumu ultisi,
			## bkz. player.gd _spawn_assasin_dash_hit_fx): "melee_hit" eskiden
			## hiç ses taşımıyordu, sadece görsel efekt. İsteğe bağlı
			## "sound_path" alanı varsa isabet konumunda bir kerelik 2D ses
			## çalınıyor - weapon_sound broadcast'indeki AYNI kalıcı/tek
			## seferlik AudioStreamPlayer2D deseni.
			var hit_sound_path: String = str(extra_data.get("sound_path", ""))
			if not hit_sound_path.is_empty() and ResourceLoader.exists(hit_sound_path):
				var hit_sound_res: AudioStream = load(hit_sound_path) as AudioStream
				if hit_sound_res:
					var hit_asp: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
					get_tree().current_scene.add_child(hit_asp)
					hit_asp.global_position = pos
					hit_asp.stream = hit_sound_res
					hit_asp.pitch_scale = float(extra_data.get("pitch", 1.0))
					## bkz. "weapon_sound" case'indeki aynı düzeltme - eskiden 0dB
					## (tam ses) çalıyordu, mesafeyle de yeterince azalmıyordu.
					hit_asp.volume_db = float(extra_data.get("volume_db", -10.0)) + AudioBuses.remote_weapon_db() ## başkasının silahı %15 kısık (2026-10-19)
					hit_asp.max_distance = 900.0
					hit_asp.attenuation = 1.6
					hit_asp.finished.connect(hit_asp.queue_free)
					hit_asp.play()
		"beam_start":
			if rp.has_method("_start_beam_vfx"):
				rp._start_beam_vfx(str(extra_data.get("beam_type", "")), pos, extra_data)
		"beam_stop":
			if rp.has_method("_stop_beam_vfx"):
				rp._stop_beam_vfx()
		"beam_hit":
			## Yıldırım Asası vuruş tiki sesi (madde 294): extra_data = {crit, i (ses dosyası), p (perde), r (sıklık kısması dB)}.
			if rp.has_method("_beam_hit_sfx"):
				rp._beam_hit_sfx(pos, extra_data)
		"beam_update":
			if rp.has_method("_update_beam_vfx"):
				var origin_pos: Vector2 = Vector2(extra_data.get("from_pos", Vector2.ZERO))
				rp._update_beam_vfx(pos, origin_pos)
		## Gökkuşağı Asası ışını (madde 306; weapon.gd beam_net_kind "rbeam", remote_player.gd _start_rbeam_vfx...).
		"rbeam_start":
			rp._start_rbeam_vfx(pos, extra_data)
		"rbeam_update":
			rp._update_rbeam_vfx(pos, extra_data)
		"rbeam_hit":
			rp._rbeam_hit(extra_data)
		"rbeam_stop":
			rp._stop_rbeam_vfx(true)
		"weapon_sound":
			## Bıçak/Pençe/Mızrak kombo zinciri (madde 406, weapon.gd _broadcast_attack_chain): adımlar kendi gecikmeleriyle; en çok 4 adım.
			var chain: Variant = extra_data.get("chain", null)
			if chain is Array:
				var rim_c: bool = bool(extra_data.get("rim", false))
				for st: Variant in (chain as Array).slice(0, 4):
					if not st is Dictionary:
						continue
					var sd: Dictionary = st
					var args: Array = [rp, str(sd.get("sound_path", "")), float(sd.get("pitch", 1.0)), float(sd.get("volume_db", -10.0)), rim_c, pos]
					var delay: float = clampf(float(sd.get("delay", 0.0)), 0.0, 1.5)
					if delay <= 0.0:
						callv("_play_remote_weapon_sound", args)
					else:
						get_tree().create_timer(delay).timeout.connect(Callable(self, "_play_remote_weapon_sound").bindv(args))
			var snd_path: String = str(extra_data.get("sound_path", ""))
			if not snd_path.is_empty():
				_play_remote_weapon_sound(rp, snd_path, float(extra_data.get("pitch", 1.0)), float(extra_data.get("volume_db", -10.0)),
						bool(extra_data.get("rim", false)), pos)
		## Kalkan siper duruşu bloğu (madde 687, kalkan_guard.gd _broadcast_block): o oyuncu bir yaratık atışını bloklamış - kıvılcım + ses +
		## kalkanın geri tepmesi burada da. extra dx/dy = sahibten atışa yön. Güvenilmez (kozmetik).
		"kalkan_block":
			if rp.has_method("kalkan_block_remote"):
				rp.kalkan_block_remote(pos, Vector2(float(extra_data.get("dx", 0.0)), float(extra_data.get("dy", 0.0))))
		"weapon_recoil":
			## recoil_distance artık ağdan gelmiyor - _animate_weapon_recoil
			## bu silahın kendi sabit değerini yerel diziden okuyor.
			if rp.has_method("_animate_weapon_recoil"):
				rp._animate_weapon_recoil(int(extra_data.get("slot_index", 0)))
		## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu: "boomerang ve
		## fişek ... diğer oyunculara yeni bir projectile fırlatılıyormuş
		## gibi görünüyor") - bkz. weapon.gd _broadcast_weapon_icon_visibility
		## üstündeki notu. Tabanca'nın reload gizlemesi de AYNI kök nedene
		## sahipti, aynı kanaldan çözüldü.
		"weapon_icon_visibility":
			if rp.has_method("_set_weapon_icon_visible"):
				rp._set_weapon_icon_visible(int(extra_data.get("slot_index", -1)), bool(extra_data.get("visible", true)))
		## Tabanca/Tüfek/Pompalı şarjör doldurma (madde 296, weapon.gd _broadcast_reload): d = süre (0 = iptal), n = pompalıda
		## sürülecek fişek (eksik mermi; eski istemci yollamaz -> -1 = tam).
		"weapon_reload":
			if rp.has_method("_start_weapon_reload"):
				rp._start_weapon_reload(int(extra_data.get("slot_index", -1)), float(extra_data.get("d", 0.0)), int(extra_data.get("n", -1)))
		"weapon_fire":
			if rp.has_method("_animate_weapon_fire_full"):
				rp._animate_weapon_fire_full(extra_data)
			elif rp.has_method("_animate_weapon_fire"):
				var fire_dir: Vector2 = Vector2(float(extra_data.get("direction_x", 0.0)), float(extra_data.get("direction_y", -1.0)))
				rp._animate_weapon_fire(int(extra_data.get("slot_index", 0)), fire_dir, bool(extra_data.get("is_melee", false)), float(extra_data.get("attack_range", 100.0)))
		## Kullanıcı bildirimi: "Şovalye adamın kalkan baloncuğuna vurulduğu
		## andaki çatlama ve kalkanın hasar alma efekti şovalye adam
		## haricinde kimseye görünmüyor... bir oyuncu ne görüyorsa onu diğer
		## oyuncular da görmeli" - bkz. player.gd flash_paladin_barrier() ve
		## fx_paladin_barrier.gd flash_from_angle() üstündeki yorumlar.
		"paladin_barrier_flash":
			if rp._barrier_visual and is_instance_valid(rp._barrier_visual) and rp._barrier_visual.has_method("flash_from_angle"):
				rp._barrier_visual.flash_from_angle(float(extra_data.get("angle", 0.0)))
		## Şovalye E "Yankı Darbesi" (bkz. player.gd _sovalye_echo_fx): rp = hasarı alan dost, extra k = Şovalye'nin peer id'si
		## (bu istemcinin kendisi olabilir), a = darbe yönü, b = büyük darbe. Güvenilmez (sık, kozmetik).
		"sovalye_echo":
			var echo_k: int = int(extra_data.get("k", 0))
			var echo_knight: Node2D = null
			if echo_k > 0 and echo_k == multiplayer.get_unique_id():
				echo_knight = get_tree().get_first_node_in_group("player") as Node2D
			elif echo_k > 0:
				echo_knight = _find_remote_player(echo_k)
			if echo_knight == null:
				return
			var echo_fx := FxSovalyeEchoScript.new()
			get_tree().current_scene.add_child(echo_fx)
			echo_fx.setup(rp, echo_knight, float(extra_data.get("a", PI)), bool(extra_data.get("b", false)))
		## Aynı bildirim: Sihirli Kalkan/kalkan modu hasar aldığında oynayan
		## baloncuk parıldaması (+ isteğe bağlı halka efekti) da eskiden
		## sadece sahibinin kendi ekranında görünüyordu (bkz. player.gd
		## _broadcast_shield_visual_flash()).
		## 2026-10-14 (madde 148): with_ring = MANA KALKANI darbesi -> kuklanın mana_shield_fx.gd'si ("B - Mühür"; broke =
		## bu darbe kalkanı bitirdi, her taraftan kırılma). with_ring yoksa Şovalye R baloncuğunun parıltısı (is_shielded).
		"shield_hit_flash":
			var flash_angle: float = float(extra_data.get("angle", 0.0))
			if bool(extra_data.get("with_ring", false)):
				var mfx: Node = rp.get_node_or_null("ManaShieldFx")
				if mfx and mfx.has_method("hit"):
					mfx.hit(flash_angle, bool(extra_data.get("broke", false)))
				var ob: Variant = rp.get("overhead_bar")
				if ob is Node and is_instance_valid(ob) and (ob as Node).has_method("guard_hit"):
					(ob as Node).call("guard_hit") ## koruma konturu parlaması (madde 869)
			elif rp.shield_visual and rp.shield_visual.has_method("flash"):
				rp.shield_visual.flash(flash_angle)
		## Vampir Çocuk pixel FX'i (bkz. vampir_math.gd spawn_fx / vampir_fx.gd): kind = "hit" (vuruş
		## patlaması), "bat_in"/"bat_out" (Yarasa Formu girişi/dönüşü, madde 516 - efekt kuklayı izler), "drain" (Kan Emme - "points" kaynak konumları,
		## damlalar bu kukla'ya akar; "text" varsa "+1 Maks. Can" gibi kukla üstünde yazı).
		## Yarasa formunun kendisi/silahların çekilmesi bu kanaldan DEĞİL, animasyon adından gelir.
		## Genel pixel parçacık patlaması (pixel_draw.gd spawn_burst) - Korsan bomba tozu/duman/kıvılcımı vb.
		## Ruhani Yetenekler (bkz. spiritual_skills.gd, player.gd _spirit_* bloğu): "spirit_blink" = ışınlanma efekti
		## (kind "streak": Taktiksel, from=pos -> extra.to). Karakter-bağlı aura FX'leri (adc/tank/taktik) `skill_scene` ile,
		## Can'ın takım FX'i _rpc_spirit_team_buff ile gider. (Dükkan + "spirit_cancel" silindi, madde 543.)
		"spirit_blink":
			var blink := Node2D.new()
			blink.set_script(load("res://scripts/fx_spirit_blink.gd"))
			get_tree().current_scene.add_child(blink)
			blink.call("setup", str(extra_data.get("kind", "streak")), pos, Vector2(extra_data.get("to", pos)), rp)
		## Ruhani Tank "Rün Mührü" (madde 734): yansıyan vuruşta kuklanın altıgeninden saldırana altın çizgi (pos = saldıran).
		"spirit_tank_zap":
			for c: Node in rp.get_children():
				if c.has_method("zap"):
					c.call("zap", pos)
					break
		## Yetenek evrimi Assasin "Gölge Kopyası" (2026-09-30): kaster kopyasına ışınlandı - kukla normal konum yumuşatmasıyla
		## (lerp + hız tahmini) oraya KAYMASIN, kasterin ekranındaki gibi anında sıçrasın (bkz. remote_player.gd snap_to_network_position).
		"teleport_snap":
			if rp.has_method("snap_to_network_position"):
				rp.snap_to_network_position(pos)
		"pixel_burst":
			PixelDrawScript.spawn_burst(get_tree().current_scene, pos, str(extra_data.get("palette", "fire")), int(extra_data.get("count", 14)), float(extra_data.get("speed", 140.0)), float(extra_data.get("life", 0.5)))
		"vampir_fx":
			var vampir_kind: String = str(extra_data.get("kind", "hit"))
			var vampir_opts: Dictionary = {}
			if vampir_kind == "drain":
				vampir_opts["points"] = extra_data.get("points", PackedVector2Array())
				vampir_opts["sink"] = rp
			elif vampir_kind == "bat_in" or vampir_kind == "bat_out":
				vampir_opts["follow"] = rp
			VampirMathScript.spawn_fx(get_tree().current_scene, vampir_kind, pos, vampir_opts)
		## Cadı (bkz. cadi_math.gd - yerel oyuncu AYNI yardımcıları çağırır). Kozmetik kopyalar: hasar/etki sadece kasterde.
		##  "cadi_fx"   kind "smoke" (Q bulutu; life/size = evrimli ömür/boyut, vert = dikey bulut) | "poof" (biniş/iniş dumanı)
		##  "cadi_throw" R şişesi: pos = çıkış, to = hedef, potion, duration/size (alanın/patlamanın görseli şişe yere değince açılır)
		"cadi_fx":
			var cadi_kind: String = str(extra_data.get("kind", ""))
			if cadi_kind == "smoke":
				CadiMathScript.spawn_smoke(get_tree().current_scene, pos, false, {
					"life": float(extra_data.get("life", CadiMathScript.SMOKE_LIFE)),
					"size": float(extra_data.get("size", 1.0)),
					"owner_peer": player_id,
					"vert": bool(extra_data.get("vert", false)),
				})
			elif cadi_kind == "poof":
				CadiMathScript.spawn_poof(get_tree().current_scene, pos)
		## Oakley R Hayat Ağacı (madde 266, oakley_tree.gd): kaster gerçek kopyayı kurar; burada KOZMETİK kopya (caster yok - iyileştirme,
		## sabitleme, çiçek sadece kasterde). "oakley_tree_root": kök dalgasının yer altı izleri (pos = ağaç, to = hedef konumları).
		"oakley_tree":
			## Süre + alan (görsel) Oakley'nin evrimlerinden gelir (madde 348); eski paket/evrimsiz: 12 sn, x1.
			OakleyTree.spawn(get_tree().current_scene, pos, null, {
				"dur": float(extra_data.get("dur", OakleyTree.DURATION)),
				"zone": float(extra_data.get("zone", 1.0)),
			})
		## Kadim Diriliş (madde 348): Oakley'nin ağacı yere düşmüş bu makinenin oyuncusunu kaldırır (hedef peer = extra "target").
		"oakley_revive":
			if int(extra_data.get("target", 0)) == multiplayer.get_unique_id():
				var revive_me: Node = get_tree().get_first_node_in_group("player")
				if revive_me != null and revive_me.has_method("receive_oakley_revive"):
					revive_me.call("receive_oakley_revive")
		"oakley_tree_root":
			OakleyTree.spawn_root_visuals(get_tree().current_scene, pos, PackedVector2Array(extra_data.get("to", PackedVector2Array())))
		## Oakley Q sürü hücumu (2026-12-01, fx_oakley_bee_guard.gd): kukladaki sürünün AYNI arıları aynı yaratığa dalar (pos = yaratık,
		## "b" = arı sıraları, "e" = yaratığın ağ kimliği). Kozmetik - zehir/itme kasterden host'a gider. Güvenilmez (saniyede birkaç).
		"oakley_bee_charge":
			var bee_target: Node = find_enemy_by_net_id(int(extra_data.get("e", 0)))
			for c in rp.get_children():
				if c is OakleyBeeGuard and not c.is_queued_for_deletion():
					(c as OakleyBeeGuard).remote_charge(PackedInt32Array(extra_data.get("b", PackedInt32Array())), bee_target, pos)
		"cadi_throw":
			CadiMathScript.spawn_bottle(get_tree().current_scene, clampi(int(extra_data.get("potion", 0)), 0, CadiMathScript.POTION_COUNT - 1), pos,
					Vector2(extra_data.get("to", pos)), Callable(), {
				"duration": float(extra_data.get("duration", CadiMathScript.ZONE_DURATION)),
				"size": float(extra_data.get("size", 1.0)),
				"owner_peer": player_id, ## ruh hâli (madde 438): sahibi menüdeyken donsun (limbo.gd)
			})
		## Assasin ULTİ (Gölge Hücumu, bkz. assasin_ult_fx.gd - kaster player.gd _spawn_assasin_dash_*_fx / _spawn_assasin_ult_cut_fx
		## ile AYNI fonksiyonları çağırır). Kozmetik: hasar sadece kasterde.
		##  "assasin_fx"    kind "step" (pos = sıçrayış başı, to = sonu, t = sıçrayış süresi; hayalet karesi kukladan okunur)
		##                  | "cut" (pos = isabet, rot = hamle açısı, flip = ayna, snd = HIT_SOUNDS sırası)
		##  "assasin_blink" vanish = cast anı (sesli) / dönüş
		"assasin_fx":
			var af_kind: String = str(extra_data.get("kind", ""))
			if af_kind == "step":
				AssasinUltFxScript.spawn_step(get_tree().current_scene, rp, pos, Vector2(extra_data.get("to", pos)),
						clampf(float(extra_data.get("t", 0.09)), 0.02, 0.5))
			elif af_kind == "cut":
				AssasinUltFxScript.spawn_cut(get_tree().current_scene, pos, float(extra_data.get("rot", 0.0)),
						bool(extra_data.get("flip", false)), int(extra_data.get("snd", 0)), true)
		"assasin_blink":
			AssasinUltFxScript.spawn_blink(get_tree().current_scene, pos, bool(extra_data.get("vanish", true)))
		##  "assasin_passive" t = pasif süresi: kuklada "Gölge Yankısı" kırmızı silüet kopyaları (assasin_passive_fx.gd, madde 770)
		##  "cap" true: görseli en fazla t sn'ye indir (Kesintisiz Uzmanlık görünmezliği bitince, madde 775); t en çok 30 (Uzun Gölge 22 sn)
		"assasin_passive":
			var asa_t: float = clampf(float(extra_data.get("t", 3.0)), 0.1, 30.0)
			if bool(extra_data.get("cap", false)):
				AssasinUltFxScript.cap_passive(rp, asa_t)
			else:
				AssasinUltFxScript.trigger_passive(rp, asa_t)
		## Suriyeli Hadime (bkz. hadime_math.gd spawn_fx - yerel oyuncu AYNI fonksiyonu çağırır, iki taraf sapamaz).
		## Kozmetik: hasar/kalkan emme sadece kasterin kendi kopyasında (on_land burada yok).
		"hadime_fx":
			var hadime_kind: String = str(extra_data.get("kind", ""))
			if hadime_kind == "curse":
				HadimeMathScript.spawn_fx(get_tree().current_scene, "curse", {
					"from": pos,
					"to": Vector2(extra_data.get("to", pos)),
					"target": find_enemy_by_net_id(int(extra_data.get("net_id", 0))),
				})
			## extra_data "text" (Q'nun "+1 Maks. Can" yazısı) artık uzak ekranlarda GÖSTERİLMİYOR - kullanıcı isteği
			## (2026-09-25): başka oyuncuların can/hasar sayıları görünmemeli. Yazıyı sadece Vampir kendisi görür.


## DÜZELTME (kullanıcı bildirimi: "multiplayerda genel olarak bazı hosta
## görünüp diğer oyunculara görünmeyen efektler animasyonlar yaratıklar v.s
## olabiliyor" - derin araştırma sonucu): kök neden burasıydı. Eskiden
## main_node._get_remote_player() (SADECE var olanı döner, YARATMAZ)
## kullanılıyordu - transform senkronu (bkz. main.gd _rpc_update_player_
## transform, "unreliable") ile bu fonksiyonu çağıran her RPC (broadcast_
## player_vfx/broadcast_pet_spawn/broadcast_pet_despawn/broadcast_pet_state)
## TAMAMEN AYRI, sırasız (unreliable, ordering garantisi yok) kanallar -
## yani bir yeteneğin görsel efekti, o oyuncunun konumunu bildiren İLK paket
## bu istemciye ulaşmadan ÖNCE işlenirse (özellikle yüksek gecikmeli/paket
## kayıplı bir bağlantıda - bkz. Ziva Cloud notları - bu sadece bağlantının
## en başında değil, OTURUM BOYUNCA herhangi bir anda olabilir) RemotePlayer
## kuklası bu istemcide HENÜZ YOK demektir - efekt sessizce yok sayılırdı.
## "Bazı" efektlerin bazen host'ta görünüp katılımcılarda görünmemesinin,
## özellikle NADİR/tek seferlik olanların (ör. Şovalye ultisinin patlama
## efekti - ~180sn'de bir, "unreliable" bir paket kaybolursa BİR DAHA ASLA
## tekrar gelmez) neden özellikle etkilendiğinin kök nedeni budur. Artık
## main.gd _get_or_spawn_remote_player() kullanılıyor - kukla yoksa hemen
## (lobby_players'taki bilinen karakter/isimle) oluşturulup konumu bir
## sonraki transform paketiyle zaten düzeltilecek, efekt asla sessizce
## kaybolmaz.
func _find_remote_player(player_id: int) -> RemotePlayer:
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("_get_or_spawn_remote_player"):
		return main_node._get_or_spawn_remote_player(player_id)
	if main_node and main_node.has_method("_get_remote_player"):
		return main_node._get_remote_player(player_id)
	# Fallback: search by node name
	if main_node == null: ## sahne değişirken / lobideyken (geç katılım) host paketleri gelebilir
		return null
	for child: Node in main_node.get_children():
		if child is RemotePlayer and child.peer_id == player_id:
			return child
	return null


## Suriyeli Hadime E (Kara Delik, bkz. hadime_black_hole.gd): kasterin bıraktığı deliğin diğer oyunculardaki kopyası.
## broadcast_player_vfx'ten (unreliable) BİLEREK AYRI ve "reliable": host'taki kopya yaratıkları ÇEKEN kopya (yaratıklar
## host'ta simüle edilir) - paket kaybolursa o kullanımda çekim hiç olmazdı. Hasar/kalkan kasterin kendi kopyasında
## (burada on_tick yok), diğer istemcilerde sadece görsel.
## Yetenek evrimleri (2026-09-28): opts {"r": yarıçap çarpanı (Genişleyen Boşluk), "mv": hareketli mi (Gezgin Delik)} -
## kasterin kendi kopyasıyla AYNI HadimeMath.spawn_black_hole seçenekleri. Hareketli delikte kaster konumu
## broadcast_hadime_hole_pos ile yayınlar; kopya oyuncu kimliğiyle _hadime_holes'ta tutulur (aynı anda oyuncu başına tek
## delik: bekleme süresi ömründen uzun).
var _hadime_holes: Dictionary = {}


@rpc("any_peer", "call_remote", "reliable")
func broadcast_hadime_black_hole(player_id: int, pos: Vector2, opts: Dictionary = {}) -> void:
	var hole: Node2D = HadimeMathScript.spawn_black_hole(get_tree().current_scene, pos, false, is_host, Callable(), {
		"radius_mult": float(opts.get("r", 1.0)),
		"moving": bool(opts.get("mv", false)),
		"owner_peer": player_id,
	})
	if hole != null:
		_hadime_holes[player_id] = hole


## Gezgin Delik: kasterin yetkili deliğinin konumu (~10 Hz, kozmetik + host'taki çekim kopyasının yeri). Kaybolan paket
## sorun değil - bir sonraki konum gelir.
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_hadime_hole_pos(player_id: int, pos: Vector2) -> void:
	var hole: Variant = _hadime_holes.get(player_id)
	if hole == null or not is_instance_valid(hole):
		_hadime_holes.erase(player_id)
		return
	if (hole as Node).has_method("set_net_target"):
		(hole as Node).call("set_net_target", pos)


## player.gd _stop_and_broadcast_skill_fx: "skill_scene" ile açılmış, kendi süresi olmayan (stop() ile biten) bir FX'in
## bu oyuncunun kuklası üstündeki TÜM kopyalarını durdurur. "reliable": kaybolursa uzak kopya güvenlik süresine kadar
## sürerdi (Assasin hamle izi: E'den sonra 6 sn gölge).
@rpc("any_peer", "call_remote", "reliable")
func broadcast_player_fx_stop(player_id: int, scene_path: String) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if not rp:
		return
	for child in rp.get_children():
		if child.scene_file_path == scene_path and child.has_method("stop"):
			child.call("stop")


## Gold sharing: when any player picks up gold, all players receive the same amount.
@rpc("any_peer", "call_remote", "reliable")
func share_gold(_amount: int) -> void:
	## KULLANILMIYOR: altın KİŞİSELDİR (kill_gold.gd / gold_drop.gd / shop_panel.gd). İmza eski sürümlerle RPC dizilimi bozulmasın diye
	## duruyor; eskiden her yabancı peer bu çağrıyla başkasının altınını artırabiliyordu (2026-10-18 denetimi).
	return


## Gold spending: when a player spends gold in the shop, deduct from all peers.
@rpc("any_peer", "call_remote", "reliable")
func spend_gold(_amount: int) -> void:
	return ## KULLANILMIYOR (bkz. share_gold): uzaktan altın düşme kapısı kapalı


## Yaratık yetenekleri (2026-09-24, bkz. enemy_abilities.gd): host'taki yetkili lazer/diken/asit/ateş topu bir
## RemotePlayer kuklasına değince (remote_player.gd take_special_damage) hasar TÜRÜYLE birlikte gerçek oyuncuya
## iletilir - forward_damage_to_peer ile aynı mimari, türe özel kurallar (yanma, kalkana x2) player.gd
## take_special_damage'da o oyuncunun kendi makinesinde uygulanır.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_special_damage_to_peer(amount: float, enemy_net_id: int, kind: String) -> void:
	if not _from_host(): ## SADECE host (yaratık/boss yetenek hasarı); sahte RPC başkasına hasar yazamasın (2026-10-09)
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not is_instance_valid(local_player):
		return
	var enemy_node: Node2D = find_enemy_by_net_id(enemy_net_id) as Node2D
	if local_player.has_method("take_special_damage"):
		local_player.take_special_damage(amount, enemy_node, kind)
	elif local_player.has_method("take_damage"):
		local_player.take_damage(amount, enemy_node)


## Minotaur boynuz hücumu / boğa koşusu isabeti (bkz. minotaur_charge.gd _hit_player): host, vurulan GERÇEK uzak oyuncuya hasarın
## (forward_special_damage_to_peer, kind "minotaur") hemen ardından savrulmayı iletir. Savrulma o oyuncunun KENDİ makinesinde,
## kendi duvar haritasıyla kısaltılarak uygulanır (player.gd apply_boss_fling) - hasar gerçekten işlendiyse; kaçınan savrulmaz.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_player_fling_to_peer(dir: Vector2, distance: float) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and local_player.has_method("apply_boss_fling"):
		local_player.apply_boss_fling(dir, distance)


## Yaratık yeteneklerinin DÜNYADA duran etkileri (kind: "laser"/"thorns"/"acid"/"fireball", bkz. enemy_abilities.gd
## spawn_world_fx) - host yetkili (hasar veren) örneği kendisi doğurur, istemciler burada SADECE görsel kopyayı doğurur
## (authoritative=false: hasar vermez). Tek seferlik/seyrek olay olduğu için reliable (bkz. broadcast_enemy_vfx notu).
@rpc("any_peer", "call_remote", "reliable", CH_ENEMY_FX)
func broadcast_enemy_ability_fx(kind: String, pos: Vector2, data: Dictionary) -> void:
	if not _from_host():
		return
	var abilities_script: GDScript = load("res://scripts/enemy_abilities.gd")
	abilities_script.spawn_world_fx(get_tree(), kind, pos, data, false)


## Host bir yaratığın bir RemotePlayer kuklasına (=gerçek bir uzak client)
## vurduğunu tespit ettiğinde (bkz. remote_player.gd take_damage/
## take_paladin_barrier_damage) bu RPC ile GERÇEK client'a "sen hasar
## aldın" der - gerçek hasar hesaplaması (zırh/kalkan/can/ölüm) SADECE o
## client'ın kendi yetkili Player node'unda olur, host burada hiçbir şeyi
## kendi hesaplamaz. Bu, "yaratıklar katılımcıya saldırıyor ama katılımcı
## hasar almıyor" bug'ının kök nedenini (RemotePlayer'da take_damage hiç
## yoktu) düzeltir.
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func forward_damage_to_peer(amount: float, enemy_net_id: int, is_barrier_damage: bool) -> void:
	if not _from_host(): ## SADECE host (yaratık temas/mermi hasarı); sahte RPC başkasına hasar yazamasın (2026-10-09)
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not is_instance_valid(local_player):
		return
	var enemy_node: Node2D = find_enemy_by_net_id(enemy_net_id) as Node2D
	if is_barrier_damage:
		if local_player.has_method("take_paladin_barrier_damage"):
			local_player.take_paladin_barrier_damage(amount, enemy_node)
	else:
		if local_player.has_method("take_damage"):
			local_player.take_damage(amount, enemy_node)


## Host bir sandığı GERÇEK bir uzak client'ın topladığını tespit ettiğinde
## (bkz. chest_drop.gd _open_for_player) bu RPC ile o client'a "bu sandık
## senin" der - itemler SADECE o client'ın kendi GameManager'ına (kişisel
## envanterine) eklenir, host'a hiç dokunmaz. Kullanıcı isteği: "sandık
## alınca sol üstteki avatarın yanına simge görünsün, biriken sandıklar
## seviye atlayınca otomatik açılsın" - artık burada ANINDA menü AÇILMIYOR,
## sadece o client'ın kendi kuyruğuna ekleniyor (bkz. chest_drop.gd
## _open_chest_for'daki aynı değişiklik, main.gd _try_open_next_pending_chest).
@rpc("any_peer", "call_remote", "reliable")
func open_chest_for_peer(chest_tier: int) -> void:
	if not _from_host():
		return
	GameManager.add_pending_chest(chest_tier)


## ---------- Ortak ödül dağıtımı (kullanıcı isteği, 2026-09-21) ----------
## Sandık: "bir oyuncu sandığı alırsa o sandık RASTGELE birine verilir, herkesin eşit şansı vardır, sadece 1 kişi
## alabilir, her sandıkta yeniden hesaplanır". Boss altını: "biri aldığında diğer oyuncular arasında eşit paylaştırılır
## (herkesin payı kendisine doğru uçar)". İkisi de SADECE host'ta çalışır (gerçek drop host'ta yaşar, bkz. chest_drop.gd/
## gold_drop.gd) - tek oyunculuda hiçbir şey değişmez.
##
## Katılımcılar: host'un yerel oyuncusu + tüm uzak oyuncular; ölü (is_dead) olanlar varsayılan olarak dışarıda (destek
## sayacı). ALTIN, SİLAH PARÇACIĞI ve SANDIK (sıra + elit) paylaşımları include_dead = true geçer (madde 840, kullanıcı: ölen oyuncular da bu paylaşımlardan
## faydalansın). [{"peer_id": int, "node": Node}]
## 2v2 PvP (madde 617): `for_peer` verilirse yalnız o oyuncunun TAKIMI (sandık sırası / elit sandık / boss altını / takım payı kendi takımına gider,
## rakip takım paylaşıma girmez). Co-op'ta ya da for_peer 0 iken hepsi (eski davranış).
func get_reward_participants(for_peer: int = 0, include_dead: bool = false) -> Array:
	var all: Array = _all_reward_participants(include_dead)
	if for_peer <= 0 or not GameModeScript.is_pvp():
		return all
	return all.filter(func(e: Dictionary) -> bool: return TeamsScript.is_ally(int(e["peer_id"]), for_peer))


func _all_reward_participants(include_dead: bool = false) -> Array:
	var out: Array = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and (include_dead or local_p.get("is_dead") != true):
		out.append({"peer_id": multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1, "node": local_p})
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or (not include_dead and rp.get("is_dead") == true) or not ("peer_id" in rp) or int(rp.peer_id) <= 0:
			continue
		out.append({"peer_id": int(rp.peer_id), "node": rp})
	return out


## Normal sandığı SIRAYLA bir oyuncuya verir. Kullanıcı isteği (2026-10-07): "oyundaki normal sandıklar sırayla oyunculara
## verilecek. bir oyuncu normal sandığı aldığında sıra onda değilse sandık grup penceresinden o kişinin barına gidecek" -
## eski kurallar kalktı: 2026-09-24 "sandığı alan kişiye gider" ve 2026-09-21 "rastgele birine (1/N)". Sıra peer id'ye göre
## küçükten büyüğe döner (host = 1 önce), son sandığı alandan sonraki oyuncu alır (_chest_turn_last_peer; ölüler de
## sırada, madde 840); ayrılan atlanır, yeni katılan peer id'sine göre sıraya girer. Sandığı yerden alan (picker) sıradaki değilse
## herkesin ekranında bir sandık onun çubuğundan sıradakinin çubuğuna uçar (chest_pass_fx.gd). Elit sandık bundan ETKİLENMEZ
## (host_award_elite_chest herkese birer tane verir, sıra ilerlemez).
## Döner: kazanan peer id (0 = kimse yok, çağıran kendi yerel yoluna düşer). Kazanan host'sa yerel kuyruğa eklenir,
## uzak bir client ise open_chest_for_peer ile.
const ChestPassFxScript := preload("res://scripts/chest_pass_fx.gd")
var _chest_turn_last_peer: int = 0 ## host: sandığı en son alan peer (0 = henüz kimse, sıra en küçük peer id'den başlar)


func host_award_chest(chest_tier: int, picker_peer_id: int = 0) -> int:
	if not is_host:
		return 0
	var participants: Array = get_reward_participants(picker_peer_id, true) ## ölüler de sırada (madde 840)
	if participants.is_empty():
		return 0
	var candidate_ids: Array = []
	for p: Dictionary in participants:
		candidate_ids.append(int(p["peer_id"]))
	var winner_id: int = advance_chest_turn(candidate_ids)
	if winner_id == (multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1):
		GameManager.add_pending_chest(chest_tier)
	else:
		open_chest_for_peer.rpc_id(winner_id, chest_tier)
	_rpc_announce_chest_winner.rpc(picker_peer_id, winner_id)
	return winner_id


## Sırayı bir ilerletir, sandığı alacak peer'i döner (host_award_chest bunu kullanır; RPC içermediği için testler doğrudan çağırır).
func advance_chest_turn(candidate_ids: Array) -> int:
	var winner_id: int = next_chest_turn(candidate_ids, _chest_turn_last_peer)
	if winner_id != 0:
		_chest_turn_last_peer = winner_id
	return winner_id


## Sıradaki normal sandık sahibi: peer id'ler küçükten büyüğe sıralanır, last_peer_id'den BÜYÜK ilk id seçilir; yoksa başa
## sarılır (en küçük id). Saf fonksiyon (testler için). Boş liste: 0.
static func next_chest_turn(peer_ids: Array, last_peer_id: int) -> int:
	if peer_ids.is_empty():
		return 0
	var sorted_ids: Array = peer_ids.duplicate()
	sorted_ids.sort()
	for pid in sorted_ids:
		if int(pid) > last_peer_id:
			return int(pid)
	return int(sorted_ids[0])


## SİLAH PARÇACIĞI paylaşımı (kullanıcı isteği 2026-10-08: "bu silah parçacıkları oyunculara eşit miktarda gidecek, biri 5 tane alırsa 5 tane
## herkese"): toplayan kim olursa olsun HER katılımcıya (ölüler dahil, madde 840) aynı miktar gider - BÖLÜNMEZ (boss altını / sandık altın payının aksine).
## Host kendi sayacına ekler, uzak oyunculara grant_weapon_shards RPC'si. Döner: ödül verilen oyuncu sayısı (0 = kimse yok).
func host_award_weapon_shards(amount: int) -> int:
	if not is_host or amount <= 0:
		return 0
	var participants: Array = get_reward_participants(0, true)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for p: Dictionary in participants:
		var pid: int = int(p["peer_id"])
		if pid == local_id:
			GameManager.add_weapon_shards(amount)
			show_weapon_shard_text(amount)
		else:
			grant_weapon_shards.rpc_id(pid, amount)
	return participants.size()


## Host'un "sana N silah parçacığı" bildirimi (sadece host'tan kabul edilir - istemci kendine ödül atayamasın).
@rpc("any_peer", "call_remote", "reliable")
func grant_weapon_shards(amount: int) -> void:
	if not is_multiplayer_active or multiplayer.get_remote_sender_id() != _host_peer_id() or amount <= 0 or amount > 1000:
		return
	GameManager.add_weapon_shards(amount)
	show_weapon_shard_text(amount)


## Yerel oyuncunun üstünde "+N Silah Parçacığı" yazısı (her peer kendi ekranında, ödülü alan herkes görür).
func show_weapon_shard_text(amount: int) -> void:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p == null or not (local_p is Node2D) or get_tree().current_scene == null:
		return
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (local_p as Node2D).global_position + Vector2(14, -34)
	if ft.has_method("setup"):
		ft.call("setup", Loc.t("+%d Silah Parçacığı") % amount, preload("res://scripts/hud_theme.gd").SHARD)


## Elit sandık (kullanıcı isteği 2026-09-25: "normal sandıklar tek oyuncuya gider elit sandıklar ise paylaşılır"):
## toplayan kim olursa olsun ölüler dahil HER katılımcıya birer elit sandık (açılınca epik eşya kartı, bkz. main.gd
## _show_elite_chest; 2026-10-07'ye kadar efsun ekranıydı). Normal sandık sırası (_chest_turn_last_peer) ilerlemez. Host kendi kuyruğuna
## ekler, uzak oyunculara open_elite_chest_for_peer. Herkesin ekranında kendi oyuncusunun üstünde duyuru.
## Döner: sandık verilen oyuncu sayısı (0 = kimse yok, çağıran kendi yerel yoluna düşer).
func host_award_elite_chest(picker_peer_id: int = 0) -> int:
	if not is_host:
		return 0
	var participants: Array = get_reward_participants(picker_peer_id, true) ## ölüler de alır (madde 840)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for p: Dictionary in participants:
		var pid: int = int(p["peer_id"])
		if pid == local_id:
			GameManager.add_pending_elite_chest()
		else:
			open_elite_chest_for_peer.rpc_id(pid)
	if not participants.is_empty():
		_rpc_announce_elite_chest.rpc(picker_peer_id)
	return participants.size()


@rpc("any_peer", "call_remote", "reliable")
func open_elite_chest_for_peer() -> void:
	if not _from_host():
		return
	GameManager.add_pending_elite_chest()


## Yer sandığının bu oyuncuya düşen altın payı sandıkla birlikte bekler, sandık ekranında karttan uçar (bkz. chest_drop.gd
## _award_chest_gold, GameManager.add_pending_chest_gold).
@rpc("any_peer", "call_remote", "reliable")
func queue_chest_gold(elite: bool, amount: int) -> void:
	if not _from_host():
		return
	GameManager.add_pending_chest_gold(elite, amount)


@rpc("any_peer", "call_local", "reliable")
func _rpc_announce_elite_chest(picker_id: int) -> void:
	if not _from_host():
		return
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p == null or not (local_p is Node2D):
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var text: String = "+1 ELİT SANDIK" if picker_id == local_id or picker_id <= 0 else Loc.t("+1 ELİT SANDIK (%s)") % get_player_names([picker_id])
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null or get_tree().current_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (local_p as Node2D).global_position + Vector2(-20, -52)
	if ft.has_method("setup"):
		ft.call("setup", text, Color(0.85, 0.6, 1.0))


## Boss altını payları: amount, katılımcılara EŞİT bölünür; artan (amount % N) toplayana (yoksa ilk katılımcıya) gider.
## Toplam her zaman amount'a eşit kalır. Dönen: peer_id -> pay.
static func compute_gold_shares(amount: int, peer_ids: Array, picker_id: int) -> Dictionary:
	var shares: Dictionary = {}
	if peer_ids.is_empty() or amount <= 0:
		return shares
	var count: int = peer_ids.size()
	@warning_ignore("integer_division")
	var base_share: int = amount / count
	var remainder: int = amount - base_share * count
	for pid in peer_ids:
		shares[int(pid)] = base_share
	var remainder_to: int = picker_id if shares.has(picker_id) else int(peer_ids[0])
	shares[remainder_to] = int(shares[remainder_to]) + remainder
	return shares


## Sandığın kime düştüğü HERKESİN ekranında sıradakinin (winner) üstünde yazar (kendi ekranında "SANDIK SENİN!"); sandığı
## yerden alan (picker) sıradaki değilse ayrıca bir sandık onun çubuğundan sıradakinin çubuğuna uçar (chest_pass_fx.gd).
@rpc("any_peer", "call_local", "reliable")
func _rpc_announce_chest_winner(picker_id: int, winner_id: int) -> void:
	if not _from_host():
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if picker_id > 0 and picker_id != winner_id:
		ChestPassFxScript.play_between_peers(get_tree(), picker_id, winner_id, local_id)
	var node: Node = _find_player_by_peer_id(winner_id)
	if node == null or not is_instance_valid(node) or not (node is Node2D):
		return
	var passed: bool = picker_id > 0 and picker_id != winner_id ## sandık sıradakine devredildi
	var text: String
	if winner_id == local_id:
		text = "SANDIK SENİN! (sıra sende)" if passed else "SANDIK SENİN!"
	else:
		text = Loc.t("%s sandığı aldı (sıra onda)") % get_player_names([winner_id]) if passed else Loc.t("%s sandığı aldı") % get_player_names([winner_id])
	var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
	if ft_scene == null or get_tree().current_scene == null:
		return
	var ft: Node2D = ft_scene.instantiate() as Node2D
	get_tree().current_scene.add_child(ft)
	ft.global_position = (node as Node2D).global_position + Vector2(0, -52)
	if ft.has_method("setup"):
		ft.call("setup", text, Color(1.0, 0.85, 0.3))


## Ruhani Yetenek "Can" (bkz. player.gd _spirit_cast_can): kaster bunu çağırır, HER istemci (kaster dahil, call_local) kendi yerel
## oyuncusuna %8 can + %15 kalkan + 3sn dokunulmazlık uygular (apply_spirit_can_buff) ve herkesin üzerinde şifa/bariyer efektini gösterir.
## "Mesafe fark etmeksizin": RPC herkese gittiği için menzil kontrolü yok. Ölmüş oyuncular etkilenmez (apply_spirit_can_buff kendi içinde eler).
@rpc("any_peer", "call_local", "reliable")
func _rpc_spirit_team_buff(caster_id: int) -> void:
	if TeamsScript.is_enemy(caster_id, TeamsScript.local_peer()):
		return ## 2v2 PvP: RAKİP takımın ruhani "Can" büyüsü bana can / kalkan vermez (madde 617); co-op'ta hep aynı takım
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.has_method("apply_spirit_can_buff"):
		local_p.apply_spirit_can_buff()
	## Kaster BİZSEK arkadaşlara bastığımız can/kalkanı kuklalarının üstünde görelim (kullanıcı isteği 2026-09-25);
	## her hedef kendi miktarını apply_spirit_can_buff ile kendi ekranında zaten görüyor, üçüncü kişiler görmez.
	var is_caster: bool = multiplayer.has_multiplayer_peer() and caster_id == multiplayer.get_unique_id()
	if is_caster:
		report_support_all()
		for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true \
					or not rp.has_method("show_support_number"):
				continue
			rp.show_support_number(float(rp.get("max_health")) * SpiritualSkillsScript.CAN_HEAL_PERCENT, false)
			rp.show_support_number(float(rp.get("item_shield_max")) * SpiritualSkillsScript.CAN_SHIELD_PERCENT, true)
	## Efekt: yerelde apply_spirit_can_buff kendi oyuncumuza doğurdu; burada SADECE uzak kuklalara.
	var scene: PackedScene = load("res://scenes/fx_spirit_can.tscn") as PackedScene
	if scene == null:
		return
	for rp: Node in get_tree().get_nodes_in_group("remote_allies"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			rp.add_child(scene.instantiate())


## Boss altınını toplayan (picker) dahil tüm katılımcılar arasında EŞİT böler; artan (amount % N) toplayana gider.
## Her pay ilgili oyuncunun KİŞİSEL altınına eklenir (bkz. grant_personal_gold) ve HERKESİN ekranında toplanma noktasından
## payın sahibine doğru bir altın uçar (bkz. _rpc_gold_share_fx / fx_gold_share.gd). Döner: false = paylaşılacak kimse yok
## (tek katılımcı) - çağıran altını eskisi gibi doğrudan verir.
func host_share_boss_gold(amount: int, from_pos: Vector2, picker: Node) -> bool:
	if not is_host or amount <= 0:
		return false
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var picker_id: int = local_id
	if picker != null and is_instance_valid(picker) and not picker.is_in_group("player") and "peer_id" in picker:
		picker_id = int(picker.peer_id)
	var participants: Array = get_reward_participants(picker_id, true) ## ölüler de pay alır (madde 840)
	if participants.size() <= 1:
		return false
	var peer_ids: Array = []
	for p: Dictionary in participants:
		peer_ids.append(int(p["peer_id"]))
	var shares: Dictionary = compute_gold_shares(amount, peer_ids, picker_id)
	for pid in shares.keys():
		var share: int = int(shares[pid])
		if share <= 0:
			continue
		## 2026-10-02 (kullanıcı: "altınlar yerden alınıp karaktere gidince sonrasında altın barına gidiyor böyle olmasını
		## istemiyorum"): yerden toplanan boss altını panele ikinci kez uçmaz - pay dünyada sahibine uçar, doğrudan eklenir.
		if int(pid) == local_id:
			grant_personal_gold(share)
		else:
			grant_personal_gold.rpc_id(int(pid), share)
	var fx_shares: Dictionary = {}
	for pid in shares.keys():
		if int(shares[pid]) > 0:
			fx_shares[pid] = shares[pid]
	_rpc_gold_share_fx.rpc(from_pos, fx_shares)
	return true


## SIRADAN YARATIK ALTINI TAKIM PAYLAŞIMI (2026-11-15, kullanıcı: "öldüremeyenler fazla altın kasamıyor" + "toplayana azcık daha fazla versin";
## oran kill_gold.gd PICKER_SHARE_WEIGHT / split_shares). Host: yerden toplanan altını (gold_drop.gd, drop_merge.gd credit_gold) tüm
## katılımcılara (ölüler dahil, madde 840) böler. Döner: TOPLAYANIN payı - çağıran onu eskisi gibi hemen verir (yerel KillGold.credit, uzak collect_gold). Diğerlerinin
## payı _team_gold_pending'de birikir ve TEAM_GOLD_FLUSH_INTERVAL'de bir oyuncu başına TEK RPC ile gider (mıknatısla 40 altın birden
## toplanınca 160 RPC + 160 uçan para olmasın). Paylaşılacak kimse yoksa (host değil, tek katılımcı, toplayan katılımcı değil) amount aynen döner.
## 2v2'de yalnız toplayanın takımı bölüşür (get_reward_participants).
const GoldShareFxScript: GDScript = preload("res://scripts/fx_gold_share.gd")
const TEAM_GOLD_FLUSH_INTERVAL := 0.25
var _team_gold_pending: Dictionary = {} ## peer id -> [bekleyen altın, son toplanma noktası]
var _team_gold_flush_left: float = 0.0


func host_split_creature_gold(amount: int, from_pos: Vector2, picker: Node) -> int:
	if not is_host or not is_multiplayer_active or amount <= 0:
		return amount
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var picker_id: int = local_id
	if picker != null and is_instance_valid(picker) and not picker.is_in_group("player") and "peer_id" in picker:
		picker_id = int(picker.peer_id)
	var peer_ids: Array = []
	for p: Dictionary in get_reward_participants(picker_id, true):
		peer_ids.append(int(p["peer_id"]))
	if peer_ids.size() <= 1 or not peer_ids.has(picker_id):
		return amount
	var shares: Dictionary = KillGold.split_shares(amount, peer_ids, picker_id)
	for pid in shares.keys():
		var share: int = int(shares[pid])
		if int(pid) == picker_id or share <= 0:
			continue
		var row: Array = _team_gold_pending.get(int(pid), [0, from_pos])
		row[0] = int(row[0]) + share
		row[1] = from_pos
		_team_gold_pending[int(pid)] = row
	return int(shares.get(picker_id, 0))


## Host, her karede: biriken takım paylarını TEAM_GOLD_FLUSH_INTERVAL'de bir sahiplerine yollar. Host/çok oyunculu değilken bekleyen pay silinir
## (eski oturumun payı yeni oturuma taşınmasın).
func _process_team_gold(delta: float) -> void:
	if _team_gold_pending.is_empty():
		return
	if not (is_multiplayer_active and is_host):
		_team_gold_pending.clear()
		return
	_team_gold_flush_left -= delta
	if _team_gold_flush_left > 0.0:
		return
	_team_gold_flush_left = TEAM_GOLD_FLUSH_INTERVAL
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var connected: PackedInt32Array = multiplayer.get_peers() if multiplayer.has_multiplayer_peer() else PackedInt32Array()
	var pending: Dictionary = _team_gold_pending
	_team_gold_pending = {}
	for pid in pending.keys():
		var row: Array = pending[pid]
		if int(pid) == local_id:
			_receive_team_gold(int(row[0]), row[1])
		elif connected.has(int(pid)): ## bu arada ayrılan oyuncunun payı düşer
			grant_team_gold.rpc_id(int(pid), int(row[0]), row[1])


## Host -> pay sahibi: takım arkadaşının yerden topladığı yaratık altınından payın (bkz. host_split_creature_gold).
@rpc("any_peer", "call_remote", "reliable")
func grant_team_gold(amount: int, from_pos: Vector2) -> void:
	if not _from_host() or amount <= 0:
		return
	_receive_team_gold(amount, from_pos)


## Payı bu makinedeki oyuncunun KİŞİSEL altınına ekler. Yazı yok (kullanıcı 2026-11-06: karakterin üstünde "+N" çıkmasın); toplanma noktasından
## oyuncuya tek bir altın uçar ve varınca kısık toplama sesi çalar (fx_gold_share.gd). Balans kaydında takım payı (gold_assist "team").
func _receive_team_gold(amount: int, from_pos: Vector2) -> void:
	GameManager.gold += amount
	BalanceLogScript.on_kill_gold(amount, KillGold.TEAM_KIND)
	var lp: Node = get_tree().get_first_node_in_group("player")
	var root: Node = get_tree().current_scene
	if lp == null or not is_instance_valid(lp) or not (lp is Node2D) or root == null:
		return
	var fx := Node2D.new()
	fx.set_script(GoldShareFxScript)
	root.add_child(fx)
	fx.call("setup", from_pos, lp, 0, true)


## Herkesin ekranında: toplanma noktasından her payın sahibine doğru uçan altınlar (kozmetik, altın host'ta zaten verildi).
@rpc("any_peer", "call_local", "reliable")
func _rpc_gold_share_fx(from_pos: Vector2, shares: Dictionary) -> void:
	if not _from_host():
		return
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var index: int = 0
	for pid in shares.keys():
		## 2026-10-02: kendi payımız da dünyada bedenimize uçar (panele ikinci uçuş yok, bkz. host_share_boss_gold).
		var target: Node = _find_player_by_peer_id(int(pid))
		if target == null or not is_instance_valid(target) or not (target is Node2D):
			continue
		var fx := Node2D.new()
		fx.set_script(load("res://scripts/fx_gold_share.gd"))
		root.add_child(fx)
		fx.call("setup", from_pos, target, index, int(pid) == local_id)
		index += 1


## ---------------------------------------------------------------- Korsan pasifi: Papağan (2026-09-26)
## Papağan altını ALDIĞI an host'ta sahiplenilir (iki kişi/papağan aynı altını alamaz - request_drop_pickup ile aynı
## "claimed" işareti), altın ise papağan omza konunca hesaba eklenir (bkz. scripts/korsan_parrot.gd).

## Host: gerçek altını papağan için alır. -1 = başkası çoktan aldı. Boss altını her zamanki gibi tüm katılımcılara
## paylaştırılır (host_share_boss_gold) - o durumda 0 döner, papağan sadece bonusunu getirir.
func host_take_gold_for_parrot(real_drop: Node, picker: Node) -> int:
	if not is_instance_valid(real_drop) or real_drop.get_meta("claimed", false) or real_drop.is_queued_for_deletion():
		return -1
	real_drop.set_meta("claimed", true)
	var amount: int = int(real_drop.get("amount"))
	if bool(real_drop.get("is_boss_gold")) and host_share_boss_gold(amount, (real_drop as Node2D).global_position, picker):
		amount = 0
	var drop_id: int = int(real_drop.get_meta("drop_network_id", 0))
	if drop_id > 0:
		queue_remove_drop(drop_id)
	real_drop.queue_free()
	return amount


## İstemcideki Korsan'ın papağanı görsel kopyayı aldı -> host gerçek altını sahiplenir ve miktarı geri bildirir.
@rpc("any_peer", "call_remote", "reliable")
func request_parrot_gold(drop_network_id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var amount: int = -1
	for g: Node in get_tree().get_nodes_in_group("gold_drops"):
		if is_instance_valid(g) and not g.get_meta("network_spawned", false) and int(g.get_meta("drop_network_id", -1)) == drop_network_id:
			amount = host_take_gold_for_parrot(g, _find_player_by_peer_id(sender_id))
			break
	parrot_gold_result.rpc_id(sender_id, drop_network_id, amount)


## Host -> papağanın sahibi: istenen altının miktarı (-1 = başkası aldı).
@rpc("any_peer", "call_remote", "reliable")
func parrot_gold_result(drop_network_id: int, amount: int) -> void:
	if not _from_host():
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("korsan_parrot_gold_result"):
		local_player.korsan_parrot_gold_result(drop_network_id, amount)


## Papağan ağaç gagalama ödülü (madde 203): istemcinin papağanı ağaçta 3-4 sn gagalayınca host zarı atar ve ödülü ağacın dibine düşürür.
## Konum sahibin yakınında olmalı (hileli uzak spawn yok) ve istek sıklığı sınırlı.
@rpc("any_peer", "call_remote", "reliable")
func request_parrot_tree_drop(world_pos: Vector2) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if should_throttle("parrot_tree_%d" % sender_id, 2.0):
		return
	var sender: Node = _find_player_by_peer_id(sender_id)
	if sender == null or (sender as Node2D).global_position.distance_to(world_pos) > 900.0:
		return
	ParrotTreeLoot.spawn(get_tree(), world_pos, ParrotTreeLoot.roll())


## Papağanın durum değişikliği (uç / dön / kon + ayağındaki altın sayısı + hız) -> diğer oyuncuların ekranındaki kukla
## papağan aynı hareketi korsan_parrot.gd'nin AYNI koduyla oynatır. Seyrek (saniyede birkaç) olduğu için güvenilir kanal.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_korsan_parrot(player_id: int, state: int, target: Vector2, carry: int, speed: float) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("korsan_parrot_event"):
		rp.korsan_parrot_event(state, target, carry, speed)


## Kelebek Ruhu (evcil hayvan, scripts/kelebek_ruhu.gd): sahibinin ekranı "buradayım" (shot=false, seyrek) ya da "target noktasına
## lazer atışı yaptım" (shot=true, saniyede en çok ~8) der; diğer ekranlardaki kukla ilk olayda kurulur ve atışı hasarsız oynatır.
## Sadece görsel + sık olduğu için güvenilmez kanal (kaybolan bir atış görseli sorun değil).
@rpc("any_peer", "call_remote", "unreliable")
func broadcast_kelebek_ruhu(player_id: int, target: Vector2, shot: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("kelebek_ruhu_event"):
		rp.kelebek_ruhu_event(target, shot)


## Peri (evcil hayvan, scripts/peri_pet.gd): sahibinin ekranı "buradayım" (cast=false, 8 sn'de bir) ya da "can basma büyüsü
## yaptım" (cast=true, en sık 6 sn'de bir) der; diğer ekranlardaki kukla ilk olayda kurulur ve büyüyü cansız (sadece görsel) oynatır.
## Seyrek olduğu için güvenilir kanal.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_peri(player_id: int, cast: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("peri_event"):
		rp.peri_event(cast)


## Kirpi (evcil hayvan, scripts/kirpi_pet.gd): sahibinin ekranı dikenlerin durumunu (open = sahibin görüşünde yaratık var) değişince ve 8 sn'de
## bir "buradayım" diye bildirir; diğer ekranlardaki kukla ilk olayda kurulur. Seyrek + durum olduğu için güvenilir kanal.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_kirpi(player_id: int, open: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("kirpi_event"):
		rp.kirpi_event(open)


## Minik Cadı (evcil iyi slime, scripts/slime_pet.gd, madde 509): sahibinin ekranı "buradayım" (cast=false, 8 sn'de bir) ya da "ulti büyüsü
## yaptım" (cast=true, en sık 90 sn'de bir) der; kukla ilk olayda kurulur, büyüyü sadece görsel oynatır. Seyrek: güvenilir kanal.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_slime(player_id: int, cast: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("slime_event"):
		rp.slime_event(cast)


## Hayalet (evcil, scripts/hayalet_pet.gd, madde 509): sahibinin ekranı kaplama başlayınca/bitince + 8 sn'de bir durumu bildirir; kukla ilk
## olayda kurulur, kaplamayı sadece görsel oynatır (görünmezlik durum anlık görüntüsünde). Seyrek + durum: güvenilir kanal.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_hayalet(player_id: int, cover: bool) -> void:
	var rp: RemotePlayer = _find_remote_player(player_id)
	if rp and rp.has_method("hayalet_event"):
		rp.hayalet_event(cover)


## Şans faktörüyle her oyuncunun kişisel altınına doğrudan ekleme yapar -
## bkz. remote_player.gd collect_gold. Kullanıcı isteği: "oyundaki para
## ortak olmamalı herkesin parası kişisel olmalı" - eskiden share_gold TÜM
## peer'lere aynı miktarı ekliyordu (ortak havuz), artık SADECE ilgili
## client'a (rpc_id ile hedeflenmiş) uygulanıyor.
@rpc("any_peer", "call_remote", "reliable")
func grant_personal_gold(amount: int) -> void:
	if not _from_host():
		return
	if amount <= 0:
		return
	## 2026-10-24: yerden toplanan altın (host'un yakaladığı uzak oyuncu payı, boss payı) yerel toplamayla AYNI görünür: karakterin üstünde
	## simgeli "+N" + altın sesi (KillGold.credit). Oyuncu sahnede yoksa yalnız altın eklenir.
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and local_player is Node2D:
		KillGold.credit(get_tree(), amount, (local_player as Node2D).global_position)
	else:
		GameManager.gold += amount


## DESTEK sayacı (balans kaydı, hedef başına en çok saniyede 1): can/kalkan basan, buff veren, bağ kuran oyuncu çağırır. Eskiden host'a da
## gidip asist altını payına sayılıyordu (assist.gd); asist yolu 2026-11-15'te silindi, yalnız yerel sayaç kaldı (RPC yok). hold kullanılmıyor.
func report_support(target_peer_id: int, _hold: float = 0.0) -> void:
	if not is_multiplayer_active or target_peer_id <= 0 or not multiplayer.has_multiplayer_peer():
		return
	var me: int = multiplayer.get_unique_id()
	if target_peer_id == me or should_throttle("support_%d" % target_peer_id, 1.0):
		return
	BalanceLogScript.note_support_sent()


## Ruhani "Can" gibi herkese giden destek: her canlı katılımcıya bildirir.
func report_support_all(hold: float = 0.0) -> void:
	for p: Dictionary in get_reward_participants():
		report_support(int(p["peer_id"]), hold)


## Işığın Muhafızı Parşomeni (eşya, 2026-10-02): can/kalkan veren oyuncu bu RPC'yi SADECE hedefin peer'ine yollar
## (player.gd _item_light_guard_on_support); hedef kendi oyuncusunda 6 sn %15 saldırı hızı + 5 saldırı gücü alır, buff
## efekti oradan herkese yayınlanır (player.gd apply_light_guard_buff -> _item_fx).
@rpc("any_peer", "call_remote", "reliable")
func grant_light_guard_buff(duration: float) -> void:
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("apply_light_guard_buff"):
		local_player.apply_light_guard_buff(duration)


## Ödül altını (görev, boss payı): grant_personal_gold gibi SADECE hedef client'ın kişisel altınına eklenir, ama altın
## sol üstteki altın paneline slot makinesi gibi uçar (bkz. gold_reward_fx.gd). kind "mission": paralar "Görev
## Tamamlandı" penceresinden fırlar (GoldRewardFx.hold - pencereyi bu RPC'den hemen sonra gelen
## broadcast_world_event_completed açar, mission_complete_window.gd); diğerleri from_pos'tan uçar + "+X altın" yazısı.
## Düşman altınları grant_personal_gold'da kalır (onlar zaten dünyada oyuncuya uçuyor).
@rpc("any_peer", "call_remote", "reliable")
func grant_reward_gold(amount: int, from_pos: Vector2, kind: String) -> void:
	if not _from_host():
		return
	if amount <= 0:
		return
	if kind == "mission":
		GoldRewardFx.hold(get_tree(), amount, &"mission", from_pos)
		return
	GoldRewardFx.give(get_tree(), amount, from_pos)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and is_instance_valid(local_player) and get_tree().current_scene:
		var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
		if ft_scene:
			var ft = ft_scene.instantiate()
			get_tree().current_scene.add_child(ft)
			ft.global_position = local_player.global_position + Vector2(14, -34)
			if ft.has_method("setup"):
				ft.setup(Loc.t("+%d altın") % amount, Color(1.0, 0.85, 0.25))


## Parti panelindeki altın ikonu (bkz. party_panel.gd _on_gift_amount_pressed)
## bir müttefike altın göndermek için bunu ÇAĞIRIR (bu bir RPC DEĞİL, sadece
## GÖNDEREN tarafta yerel bir doğrulama+düşme fonksiyonu) - altın kişisel
## olduğu için (bkz. grant_personal_gold üstündeki yorum) burada SADECE
## gönderenin KENDİ GameManager.gold'undan düşülür, sonra hedeflenen client'a
## receive_gold_gift RPC'siyle haber verilir. is_multiplayer_active
## kontrolü zaten burada da var (party_panel.gd tarafında da kontrol
## ediliyor ama çift güvenlik için burada tekrar edildi).
func request_give_gold(to_player_id: int, amount: int) -> bool:
	if not is_multiplayer_active or amount <= 0 or to_player_id <= 0:
		return false
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if to_player_id == my_id:
		return false
	if GameManager.gold < amount:
		return false
	GameManager.gold -= amount
	receive_gold_gift.rpc_id(to_player_id, local_player_name, amount)
	## Madde 499 (kullanıcı: "biri birine altın gönderince chatte gözüksün kimin kime altın gönderdiği"): herkese duyuru (sohbet satırı).
	_rpc_announce_gold_gift.rpc(to_player_id, amount)
	gold_gift_announced.emit(my_id, to_player_id, amount)
	return true


## Madde 499: altın hediyesi duyurusu -> herkesin sohbetinde "Gönderen » Alan / N altın gönderdi" (main.gd _on_gold_gift_announced).
## Gönderen parametre DEĞİL, RPC'yi atan eş (başkası adına duyuru yapılamaz); altına dokunmaz, yalnız sohbet satırı.
signal gold_gift_announced(from_peer: int, to_peer: int, amount: int)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_announce_gold_gift(to_peer: int, amount: int) -> void:
	var from_peer: int = multiplayer.get_remote_sender_id()
	if from_peer <= 0 or to_peer <= 0 or from_peer == to_peer or amount <= 0 or amount > 100000000:
		return
	gold_gift_announced.emit(from_peer, to_peer, amount)


## request_give_gold()'un karşı ucu - SADECE hedeflenen client'ta çalışır
## (rpc_id ile gönderildi). grant_personal_gold'un "kişisel altına ekle +
## dalgalı yazı göster" desenini birebir izler, tek fark: mesaj metni normal
## bir altın toplamayla KARIŞMASIN diye kimden geldiğini belirtip "hediye"
## kelimesini açıkça kullanır (kullanıcı isteği: "bir HEDİYE olduğu belli
## olsun, normal toplama gibi görünmesin").
@rpc("any_peer", "call_remote", "reliable")
func receive_gold_gift(from_name: String, amount: int) -> void:
	if amount <= 0:
		return
	EventSfx.play(get_tree(), &"gold_gift")
	var local_player: Node = get_tree().get_first_node_in_group("player")
	## Kullanıcı isteği (2026-10-02): "takım arkadaşı altın verince ondan bana doğru altınlar gelsin" - paralar GÖNDERENİN
	## karakterinden (ekran dışındaysa ekranın o yöndeki kenarından) altın paneline uçar.
	var sender: Node = _find_player_by_peer_id(multiplayer.get_remote_sender_id())
	if sender is Node2D and sender != local_player:
		var view: Rect2 = get_viewport().get_visible_rect()
		var sp: Vector2 = get_viewport().get_canvas_transform() * ((sender as Node2D).global_position + Vector2(0.0, -14.0))
		sp = sp.clamp(view.position + Vector2(48.0, 48.0), view.end - Vector2(48.0, 48.0))
		GoldRewardFx.give_from_screen(get_tree(), amount, sp)
	else:
		GoldRewardFx.give(get_tree(), amount, (local_player as Node2D).global_position if local_player is Node2D else Vector2.ZERO)
	## Madde 493 (kullanıcı: "altın hediye edilen kişiye daha görünür ve daha dikkat çekici bir bildirim gitsin"): üst ortada gönderenin
	## portreli hediye levhası (main.gd show_gift_notice -> gift_notice.gd).
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("show_gift_notice"):
		var sender_char: int = int(sender.get("char_id")) if sender != null and is_instance_valid(sender) and "char_id" in sender else 0
		main_node.call("show_gift_notice", from_name, amount, sender_char)
	if local_player and is_instance_valid(local_player):
		if local_player.has_method("play_heart_fx"):
			local_player.play_heart_fx() ## kullanıcı isteği (2026-10-13): hediyeyi alanın üstünde diriltmedeki gibi kalp
		var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
		if ft_scene:
			var ft = ft_scene.instantiate()
			get_tree().current_scene.add_child(ft)
			ft.global_position = local_player.global_position + Vector2(14, -34)
			if ft.has_method("setup"):
				ft.setup(Loc.t("%s'ten +%d altın hediye!") % [from_name, amount], Color(1.0, 0.85, 0.25))


## Shared XP: the peer who picks up an orb awards the same amount to every from receiving the amount
## twice; Player.add_xp() already applies it locally.
@rpc("any_peer", "call_remote", "reliable")
func sync_ally_heal(target_peer_id: int, amount: float) -> void:
	if amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal"):
		local_player.heal(amount, false) ## veren zaten kendi İyileştirme Gücüyle büyüttü


## BUG DÜZELTMESİ (kullanıcı bildirimi: "oakley ve meleğin kalkan yenileme
## yeteneği takım arkadaşlarına kalkan vermiyor") - sync_ally_heal'in (can)
## BİREBİR AYNI deseni, sadece kalkan için. Eskiden player.gd
## _process_healer_shield_tick() müttefik hedefine DOĞRUDAN .heal_shield()
## çağırıyordu - hedef bir RemotePlayer (gerçek uzak oyuncu) ise bu SADECE
## caster'ın ekranındaki kozmetik kuklayı değiştiriyordu, gerçek oyuncunun
## kendi istemcisindeki kalkanı hiç artmıyordu (bkz. player.gd
## _apply_heal_to_ally üstündeki AYNI kök neden açıklaması, can için zaten
## bu RPC deseniyle çözülmüştü).
@rpc("any_peer", "call_remote", "reliable")
func sync_ally_shield_heal(target_peer_id: int, amount: float) -> void:
	if amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal_shield"):
		## Kullanıcı isteği (2026-09-25): arkadaşın bastığı kalkan hedefin KENDİ ekranında da üstünde yazsın
		## (kaster kendi ekranında kuklanın üstünde görüyor - bkz. player.gd _apply_shield_heal_to_ally).
		## heal_shield() genel yenilemede de (regen, toplama) çağrıldığı için sayı orada değil, burada.
		if local_player.has_method("show_received_shield_number"):
			local_player.show_received_shield_number(amount)
		local_player.heal_shield(amount, true, false) ## veren zaten kendi İyileştirme ve Kalkan Gücüyle büyüttü


## Şovalye Adam'ın Koruma Bariyeri (skill3, id 29) - sync_ally_heal ile AYNI
## "hedefin kendi peer_id'sine RPC" deseni, sadece bir sayı yerine hedefin
## KENDİ Player'ındaki damage_redirect_* alanlarını set ediyor (bkz.
## player.gd _apply_damage_redirect_to_ally/take_damage). percent<=0 buff'ı
## kaldırır (bkz. player.gd _end_paladin_barrier).
@rpc("any_peer", "call_remote", "reliable")
func sync_damage_redirect_buff(target_peer_id: int, source_peer_id: int, percent: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	## Hile koruması (madde 613): bağı kuran, "kaynak" olarak yazılan oyuncunun KENDİSİ olmalı (aksi hâlde biri başkasının hasarını üçüncü
	## kişiye yönlendirir); yüzde 0-1, süre 0-120 sn.
	var buff_sender: int = multiplayer.get_remote_sender_id()
	if buff_sender > 1 and buff_sender != source_peer_id:
		return
	percent = _sane_f(percent, 0.0, 1.0)
	duration = _sane_f(duration, 0.0, 120.0)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not ("damage_redirect_percent" in local_player):
		return
	if percent > 0.0:
		local_player.damage_redirect_percent = percent
		local_player.damage_redirect_peer_id = source_peer_id
		local_player.damage_redirect_timer = duration
	else:
		local_player.damage_redirect_percent = 0.0
		local_player.damage_redirect_peer_id = 0


## Oakley'nin YENİ R'si (Koruyucu Büyü, skill3 id 39) - sync_damage_redirect_
## buff ile AYNI "hedefin kendi peer_id'sine RPC, hedefin KENDİ Player'ındaki
## alanları set et" deseni (bkz. player.gd _apply_oakley_bond_to_target/
## take_damage/_process_oakley_bond). Heal/kalkan miktarları CAST ANINDA
## Oakley'nin saldırı gücünden sabitlenmiş halde geliyor - hedef bundan sonra
## tamamen yerel çalışır, Oakley'nin GÜNCEL statlarına bir daha erişmeye
## gerek yok.
## Yetenek evrimleri (2026-09-28): Melek'in bağlı dosta verdiği süreli etkiler ("knock" saldırılar geri iter, "absorb" kalkan
## soğurma, "dmg_red" hasar azaltma, "speed" hareket hızı) - hedefin KENDİ istemcisinde uygulanır (player.gd apply_evo_buff;
## hasar/hız/silah vuruşları orada hesaplanır). Melek her saniye tazeler, bu yüzden kaybolan paket kısa bir boşluktur.
@rpc("any_peer", "call_remote", "reliable")
func sync_evo_buff(target_peer_id: int, key: String, value: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("apply_evo_buff"):
		local_player.apply_evo_buff(key, value, duration)


## Yetenek evrimi alanları (evo_area.gd: Korsan ateş alanı / mayın): yetkili kopya kasterde, diğer oyuncularda AYNI
## spawn() görsel kopya kurar. Mayın patlayınca yetkili kopya broadcast_evo_area_end ile kopyaları da patlatır.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_evo_area(kind: String, pos: Vector2, params: Dictionary) -> void:
	if get_tree().current_scene == null:
		return
	EvoAreaScript.spawn(get_tree(), kind, pos, params, false)


@rpc("any_peer", "call_remote", "reliable")
func broadcast_evo_area_end(area_id: int, pos: Vector2) -> void:
	EvoAreaScript.end_remote(area_id, pos)


@rpc("any_peer", "call_remote", "reliable")
func sync_oakley_bond_buff(target_peer_id: int, heal_per_hit: float, shield_per_hit: float, reduction: float, duration: float) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if not local_player or not ("oakley_bond_active" in local_player):
		return
	local_player.oakley_bond_active = true
	local_player.oakley_bond_heal_per_hit = heal_per_hit
	local_player.oakley_bond_shield_per_hit = shield_per_hit
	local_player.oakley_bond_damage_reduction = reduction
	local_player.oakley_bond_timer = duration
	if local_player.has_method("ensure_oakley_leaf_barrier"):
		local_player.ensure_oakley_leaf_barrier()


## Koruma Bariyeri'nin gerçek etkisi - buflanmış dostun take_damage()'ı
## post-armor hasarının bir dilimini buraya gönderir (bkz. player.gd take_
## damage() içindeki yeni dal), Şovalye'nin KENDİ take_damage()'ından
## geçirir - kullanıcı isteği: "yansıyan hasar şovalye adamın zırhından
## sonra hesaplanır" DEĞİL, Şovalye'nin zırhı BU noktada normal şekilde
## uygulanacak (bypass YOK).
@rpc("any_peer", "call_remote", "reliable", CH_COMBAT)
func sync_redirected_damage(target_peer_id: int, amount: float) -> void:
	if is_nan(amount) or amount <= 0.0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	## Hile koruması (madde 613): hasarı yalnız BİZİM bağladığımız (note_redirect_bond) ve bağı süren dost aktarabilir; kimse bizi uzaktan
	## "1e9 hasar"la öldüremez. Gönderen host (1) ya da yerel (0) ise sıkılaştırma yok (relay göndericiyi koruyor mu doğrulanmadı).
	var redirect_sender: int = multiplayer.get_remote_sender_id()
	if redirect_sender > 1 and Time.get_ticks_msec() > int(_redirect_bonds.get(redirect_sender, 0)):
		return
	amount = _sane_f(amount, 0.0, MAX_REQUEST_DAMAGE)
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("take_redirected_damage"):
		local_player.take_redirected_damage(amount)
	elif local_player and local_player.has_method("take_damage"):
		local_player.take_damage(amount)


## Ruhani Yetenek "Kalkan Bağı" - iki oyuncu arasında BAĞIMSIZ, iki taraflı bir bağ (Oakley'nin Koruyucu
## Büyü'sünden farklı: TEK yönlü bir "hedef" YOK, ikisi de birbirine eşit şekilde bağlı). Bağı KURAN taraf
## kendi tarafını doğrudan yerel olarak set eder (bkz. player.gd _spirit_cast_kalkan_bagi), bu RPC SADECE
## PARTNERİN kendi client'ında AYNI bayrakları set etmesi için (active=false = bağ bitti, hem toggle-kapatma
## hem mesafe kopması BURADAN geçer, bkz. player.gd _end_kalkan_bagi).
@rpc("any_peer", "call_remote", "reliable")
func sync_kalkan_bagi_bond(target_peer_id: int, source_peer_id: int, active: bool) -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("receive_kalkan_bagi_bond"):
		local_player.receive_kalkan_bagi_bond(source_peer_id, active)


## Kalkan Bağı'nın gerçek mekaniği: bu oyuncunun kalkanında GERÇEKTEN işleyen (clamp sonrası) her
## artış/azalışın %50'si (bkz. spiritual_skills.gd KALKAN_BAGI_MIRROR_RATIO) partnerin kalkanına da uygulanır
## - "her türlü kalkan değişikliği" (hasar/yetenek bedeli/kalkan artışı) TEK bir yoldan geçtiği için (bkz.
## player.gd heal_shield/_spend_ability_shield_cost/take_damage - hepsi _kalkan_bagi_mirror() çağırır) burada
## ikinci bir kaynak YOK, sadece o TEK fonksiyonun sonucu iletiliyor.
@rpc("any_peer", "call_remote", "reliable")
func sync_kalkan_bagi_shield_delta(target_peer_id: int, delta_amount: float) -> void:
	kalkan_bagi_pulse_visual(multiplayer.get_remote_sender_id(), target_peer_id, delta_amount) ## görsel HERKESTE (madde 734)
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("receive_kalkan_bagi_shield_delta"):
		local_player.receive_kalkan_bagi_shield_delta(delta_amount)


## Kalkan Bağı görseli (madde 734, "A Ruh Işığı"): bağdan kalkan aktığında kaynaktan hedefe ışık boncuğu. Bu makinedeki iki ucun
## bağ efektine iletilir (kurdeleyi çizen kopya boncuğu alır, öteki yok sayar). Yansımayı gönderen istemci yerelde çağırır (RPC
## call_remote), diğerleri sync_kalkan_bagi_shield_delta'yı alınca - böylece kaster, partner ve üçüncü oyuncular aynısını görür.
## 1'in altındaki kırıntılar (yuvarlama) boncuk açmaz; sık yansımaları efektin kendi aralığı (PULSE_GAP) seyreltir.
func kalkan_bagi_pulse_visual(src_peer: int, dst_peer: int, amount: float) -> void:
	if absf(amount) < 1.0 or src_peer <= 0 or dst_peer <= 0:
		return
	for pid: int in [src_peer, dst_peer]:
		var n: Node = _kalkan_bagi_node_for(pid)
		if n == null:
			continue
		var fx: Variant = n.get("_kalkan_bagi_link_fx")
		if fx is Node and is_instance_valid(fx) and (fx as Node).has_method("pulse_from"):
			(fx as Node).call("pulse_from", src_peer)


func _kalkan_bagi_node_for(pid: int) -> Node:
	if multiplayer.has_multiplayer_peer() and pid == multiplayer.get_unique_id():
		return get_tree().get_first_node_in_group("player")
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.get("peer_id")) == pid:
			return rp
	return null


## Host otoritesinde ortak takım EXP toplama
func host_collect_xp(amount: float, collector_peer: int = 0) -> void:
	if not is_host:
		return
	if GameModeScript.is_pvp(): ## 2v2: takım başına ayrı XP / seviye (madde 617, pvp_net.gd)
		var net: Node = get_node_or_null("PvpNet")
		if net != null:
			net.host_collect_xp(amount, collector_peer)
			return
	var old_level: int = GameManager.team_level
	GameManager.add_team_xp(amount)
	# Seviye atlandıysa bekletmeden hemen sync gönder, aksi halde timer ile batchle
	if GameManager.team_level > old_level:
		_pending_xp_sync = false
		_xp_sync_timer = 0.0
		sync_team_xp.rpc(GameManager.team_xp, GameManager.team_xp_needed, GameManager.team_level)
	else:
		_pending_xp_sync = true


## Host'tan tüm istemcilere takım XP durumunu yayınlar
@rpc("any_peer", "call_remote", "reliable")
func sync_team_xp(current_xp: float, needed_xp: float, current_level: int) -> void:
	if not _from_host():
		return
	GameManager.set_team_xp_state(current_xp, needed_xp, current_level)


## DÜZELTME (kullanıcı isteği: "multiplayerda canların takım canı değil
## kişisel olmasını istiyorum") - eskiden TEK new_remaining tüm takıma
## uygulanıyordu. Artık HANGİ oyuncunun hakkının değiştiğini de taşıyor -
## bkz. GameManager.peer_revives. Her istemci kendi peer_revives kopyasını
## günceller ama revives_updated sinyalini (HUD'un dinlediği) SADECE
## KENDİ hakkı değiştiyse yayınlar - böylece herkes SADECE kendi kalan
## canını görür, başkasınınkini değil.
@rpc("any_peer", "call_local", "reliable")
func sync_revive_consumed(peer_id: int, new_remaining: int) -> void:
	if not _from_host():
		return ## HİLE KORUMASI (2026-11-12): dirilme hakkı kararı yalnız host'tan; istemci başkasının/kendi hakkını yazamaz
	GameManager.peer_revives[peer_id] = new_remaining
	if peer_id == multiplayer.get_unique_id():
		GameManager.revives_updated.emit(new_remaining)


## Dirilme hakkı yenilenme sayacı (bkz. GameManager._process_revive_regen) - host, bir oyuncunun hakkı 0'a düşüp
## 5 dakikalık sayaç başlayınca ve sonra periyodik olarak kalan süreyi yayınlar; istemciler kalbin altındaki geri
## sayımı buradan gösterir. seconds_left < 0: sayaç bitti/iptal.
## SAKLANMA ÇALILIĞI (2026-10-09, bkz. hide_brush_manager.gd): host bir oyuncunun çalı durumunu (0 değil / 1 saklı / 2 görülmüş) herkese bildirir; her peer
## karakterin (yerel Player ya da o peer'in kuklası) saydamlığını buna göre ayarlar. Karar host'ta, burası sadece görsel.
signal brush_state_received(peer_key: int, state: int)

@rpc("authority", "call_remote", "reliable")
func sync_brush_state(peer_key: int, state: int) -> void:
	if not _from_host():
		return
	brush_state_received.emit(peer_key, state)


## Saklı istemci hasar veren bir yetenekle vurdu (madde 283, hide_brush.gd note_skill_hit): host'a bildirir, host'ta hide_brush_manager.gd request_reveal(gönderen peer)
## saklılığı bozar. Anahtar HER ZAMAN gönderen peer (başkası adına açığa çıkarılamaz); host kendi oyuncusu için doğrudan yöneticiyi çağırır.
signal brush_reveal_requested(peer_key: int)

@rpc("any_peer", "call_remote", "reliable")
func request_brush_reveal() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	brush_reveal_requested.emit(sender)


## MADEN DAYANIKLILIĞI (bkz. mine_world.gd / mine_sites.gd): karar host'ta. İstemci kazma vuruşunu host'a bildirir (`request_mine_hit`), host dayanıklılığı düşürür;
## kırık maden listesi (indeksler) değişince ve 5 sn'de bir TÜM istemcilere gider (`sync_mine_state`) - geç katılan/kaçırılan güncelleme de böylece düzelir.
signal mine_state_received(broken: Array)
signal mine_hit_requested(site: int)

@rpc("authority", "call_remote", "reliable")
func sync_mine_state(broken: Array) -> void:
	if not _from_host():
		return
	mine_state_received.emit(broken)


@rpc("any_peer", "call_remote", "reliable")
func request_mine_hit(site: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	mine_hit_requested.emit(site)


@rpc("authority", "call_remote", "reliable")
func sync_revive_regen(peer_id: int, seconds_left: float, rate: float = 1.0) -> void:
	GameManager.apply_revive_regen_sync(peer_id, seconds_left, rate)


## Kullanıcı isteği: "birini diriltince 3 saniye boyunca ölümsüzlük veren bir
## buff olmalı dirilten ve diriltilen kişide" - dirilen kişi kendi
## player.gd'sinde YEREL olarak _complete_revive()'da halledebiliyor, ama
## dirilten (rescuer) BAŞKA bir peer'in kendi Player'ı olabileceği için
## (bu istemcide sadece onun RemotePlayer kuklası var) buff'ı GERÇEKTEN
## uygulayabilecek olan sadece kendi istemcisi - bu RPC hedefli (rpc_id) o
## peer'e "kendi local player'ına dokunulmazlık ver" der.
signal local_player_granted_revive_invulnerability(duration: float)

@rpc("any_peer", "reliable")
func grant_revive_invulnerability(duration: float) -> void:
	local_player_granted_revive_invulnerability.emit(duration)


## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu): eskiden her client
## kendi yerel GameManager.revives_remaining kopyasını OKUYUP azaltıp SONRA
## yayınlıyordu - iki oyuncu takımın son hakkını aynı ağ karesinde harcamaya
## çalışırsa (aynı anda ölmek/kanalı bitirmek gayet olağan bir co-op durumu)
## ikisi de "1 hak var" görüp ikisi de canlanabiliyordu. Artık TEK yetkili
## karar host'ta veriliyor: host kendi isteğini doğrudan, client'lar ise
## request_use_revive RPC'siyle host'a SORUP (aynı anda gelen istekler
## Godot'ta RPC'ler tek iş parçacığında sırayla işlendiği için birbirini
## ARTIK ezemiyor) yanıtı bekliyor - bkz. player.gd die()/_complete_revive()
## artık `await` ile çağırıyor.
var _pending_revive_responses: Dictionary = {} ## request_id (int) -> granted (bool)
var _revive_request_seq: int = 0

func try_use_revive() -> bool:
	if not is_multiplayer_active or is_host:
		return _consume_revive_authoritative(multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0)

	_revive_request_seq += 1
	var request_id: int = _revive_request_seq
	request_use_revive.rpc_id(_host_peer_id(), request_id)

	var waited: float = 0.0
	while not _pending_revive_responses.has(request_id) and waited < 3.0:
		await get_tree().process_frame
		waited += get_process_delta_time()

	if _pending_revive_responses.has(request_id):
		var granted: bool = _pending_revive_responses[request_id]
		_pending_revive_responses.erase(request_id)
		return granted

	## Host'tan zamanında yanıt gelmedi (ör. tam bu sırada host değişti) -
	## sonsuza dek beklemek yerine eski (iyimser/yerel) davranışa düşülüyor.
	push_warning("[NetworkManager] Revive isteğine host'tan yanıt gelmedi, yerel yedek kullanıldı.")
	return _consume_revive_authoritative(multiplayer.get_unique_id())


## Gerçek azaltma/yayın burada, TEK yerde yapılır - host kendi isteği için
## doğrudan, request_use_revive üzerinden client istekleri için de bunu
## çağırır, tekli oyuncuda da (is_multiplayer_active false) aynı fonksiyon.
## DÜZELTME (kullanıcı isteği: "multiplayerda canların takım canı değil
## kişisel olmasını istiyorum herkesin 3 canı olacak") - artık HANGİ
## oyuncunun (peer_id) hakkının tüketileceği parametre olarak alınıyor,
## GameManager.peer_revives üzerinden HER OYUNCUYA AYRI tutuluyor. Tekli
## oyunculuda (is_multiplayer_active false) eski paylaşılan/tek revives_
## remaining alanı hâlâ kullanılıyor (zaten tek oyuncu olduğu için "kişisel"
## davranışıyla birebir aynı sonucu veriyor).
func _consume_revive_authoritative(peer_id: int) -> bool:
	if not is_multiplayer_active:
		if GameManager.revives_remaining <= 0:
			return false
		GameManager.revives_remaining -= 1
		GameManager.revives_updated.emit(GameManager.revives_remaining)
		return true
	var remaining: int = GameManager.get_peer_revives(peer_id)
	if remaining <= 0:
		return false
	remaining -= 1
	GameManager.peer_revives[peer_id] = remaining
	sync_revive_consumed.rpc(peer_id, remaining)
	return true


## KALICI "Dirilme Hakkı" geliştirmesi (Ruh Mağazası, meta_upgrades.gd): dirilme hakları host'ta tutulduğu için, +1 hakkı olan oyuncu
## koşu başında bunu host'a bildirir (main.gd _ready). Host sadece o oyuncunun kaydı HENÜZ YOKSA (hiç ölmemiş / bildirmemiş) uygular ve
## en fazla MetaUpgrades.max_level("revive") kadar fazlalık kabul eder; istemci doğrulaması yok (kilitlerle aynı güven modeli).
func announce_meta_revive_bonus() -> void:
	if not is_multiplayer_active:
		return
	var bonus: int = GameManager.max_revives - GameManager.MetaUpgradesScript.BASE_REVIVES
	if bonus == 0: ## eksi de bildirilir: Ruh Ağacı "Ölümsüz İrade" -1 dirilme (madde 888)
		return
	if is_host:
		_host_apply_meta_revive_bonus(multiplayer.get_unique_id(), bonus)
	else:
		request_meta_revive_bonus.rpc_id(1, bonus)


@rpc("any_peer", "reliable")
func request_meta_revive_bonus(bonus: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_apply_meta_revive_bonus(multiplayer.get_remote_sender_id(), bonus)


func _host_apply_meta_revive_bonus(peer_id: int, bonus: int) -> void:
	## Üst sınır: Ruh Ağacı Dirilme Hakkı + Hadime'nin özel statı (madde 677); alt sınır: Ölümsüz İrade'nin -1'i (madde 888).
	var extra: int = clampi(bonus, -int(GameManager.MetaUpgradesScript.fx_value("olumsuz_irade", "revive")),
			int(GameManager.MetaUpgradesScript.max_bonus("revive")) + Characters.SIGNATURE_MAX_REVIVES)
	if extra == 0:
		return
	var cap: int = GameManager.MetaUpgradesScript.BASE_REVIVES + extra
	if GameManager.peer_revives.has(peer_id):
		## Kaydı olan (kalp harcamış / geri katılan) oyuncunun kalbi doldurulmaz, yalnız yenilenme tavanı hatırlanır (madde 872).
		GameManager._revive_peak[peer_id] = maxi(int(GameManager._revive_peak.get(peer_id, 0)), cap)
		return
	sync_revive_consumed.rpc(peer_id, cap)


@rpc("any_peer", "reliable")
func request_use_revive(request_id: int) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var granted: bool = _consume_revive_authoritative(sender_id)
	_respond_use_revive.rpc_id(sender_id, request_id, granted)


@rpc("any_peer", "reliable")
func _respond_use_revive(request_id: int, granted: bool) -> void:
	if not _from_host():
		return
	_pending_revive_responses[request_id] = granted



## BUG DÜZELTMESİ (kullanıcı bildirimi: "oyunda seçtiğin karakterde farklı
## bir karakter seçmişsin gibi gösteriyor sana ama diğer oyunculara normal
## gösteriyor") - kök neden: host'un peer id'si HER ZAMAN 1'dir (bkz.
## host_lan() - "_host_peer = 1", "lobby_players[1] = {...}"). Buradaki
## eski "my_id > 1" koşulu host'u BİLEREK dışarıda bırakıyordu - host
## lobide karakterini host_lan()'dan SONRA değiştirirse (ör. odayı açtıktan
## sonra fikrini değiştirip başka bir karakter kartına tıklarsa)
## lobby_players[1]["char_id"] hiç güncellenmiyor VE _rpc_update_character
## hiç yayınlanmıyordu - oyun başlayınca _rpc_start_game() hâlâ bu BAYAT
## (host_lan() anındaki İLK seçim) değeri lobby_players[my_id]["char_id"]'den
## okuyup GameManager.selected_char_id'ye atadığı için host'un KENDİ ekranı
## yanlış/eski karakteri gösteriyordu. Artık host da (my_id > 1 koşulu
## kaldırıldı) tıpkı diğer her peer gibi kendi sözlük girdisini günceller
## VE değişikliği yayınlar.
func update_local_character(char_id: int) -> void:
	local_char_id = char_id
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if lobby_players.has(my_id):
		lobby_players[my_id]["char_id"] = char_id
		lobby_updated.emit()
		_rpc_update_character.rpc(char_id)


@rpc("any_peer", "reliable")
func _rpc_update_character(char_id: int) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if lobby_players.has(sender_id):
		lobby_players[sender_id]["char_id"] = char_id
		lobby_updated.emit()


## LOBİDE SEÇİMLER (kullanıcı isteği 2026-10-03: "lobide karakter portrelerinde ... silah seçimleri falan da görünsün"):
## başlangıç silahı + ruhani yetenek eskiden sadece yereldi (oyunda herkes kendi seçimini kendisi uygular - bu değişmedi);
## artık lobideki diğer oyuncular da GÖRSÜN diye lobby_players[peer]["weapon"/"spirit"]'e yazılıp yayınlanır. Sadece
## gösterim: oyun mantığı bu alanları okumaz. Odaya girerken/yeni gelen birine ve lobi seçicileri değişince gönderilir.
## (2026-11-06: evcil hayvan da ["pet"] - eskiden hiç gönderilmiyordu, seçim ekranında başkasının evcili görünmüyordu.)
func update_local_loadout() -> void:
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if not lobby_players.has(my_id):
		return
	lobby_players[my_id]["weapon"] = GameManager.selected_start_weapon
	lobby_players[my_id]["spirit"] = GameManager.selected_spiritual
	lobby_players[my_id]["pet"] = _local_pet()
	lobby_updated.emit()
	_rpc_sync_player_loadout.rpc(GameManager.selected_start_weapon, GameManager.selected_spiritual, _local_pet())


const PetCatalogScript := preload("res://scripts/pet_catalog.gd")


## Yerel evcil seçimi (GameManager.selected_pet boş/bozuksa varsayılan).
func _local_pet() -> String:
	return PetCatalogScript.selected()


@rpc("any_peer", "reliable")
func _rpc_sync_player_loadout(weapon: String, spirit: String, pet: String) -> void:
	if _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var info: Dictionary = lobby_players.get(sender_id, {})
	info["weapon"] = weapon
	info["spirit"] = spirit
	info["pet"] = pet if PetCatalogScript.is_valid(pet) else PetCatalogScript.DEFAULT_KEY
	lobby_players[sender_id] = info
	lobby_updated.emit()


func start_multiplayer_game() -> void:
	if not is_host or not all_players_ready():
		return
	world_map_open = false
	_world_map_reset_votes()
	_rpc_start_game.rpc(GameManager.selected_map)


## DÜNYA HARİTASI (madde 606): host OYUNU BAŞLAT'a basınca dünya haritası ekranı (world_map_screen.gd) HERKESTE açılır. Açık/kapalı +
## ilk odak host'tan herkese; odada 2+ oyuncu varsa harita OYLA seçilir (aşağıdaki madde 620 bloğu), tek kişilik odada host kendi seçer.
## 2+ oyuncuda istemci ekranı hep oylama kipindedir (istemci varsa odada en az iki kişi vardır).
signal world_map_changed(open: bool, map_id: String)
var world_map_open: bool = false
var world_map_pick: String = ""


## host: dünya haritası açıldı / seçim değişti (open true) ya da kapandı (open false) - istemcilere yayınlar.
func broadcast_world_map(open: bool, map_id: String = "") -> void:
	if not is_host or not is_multiplayer_active:
		return
	if not open:
		_world_map_reset_votes()
	world_map_open = open
	world_map_pick = map_id
	_rpc_world_map.rpc(open, map_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_world_map(open: bool, map_id: String) -> void:
	if not _from_host():
		return
	if not open or not world_map_open: ## kapandı ya da yeni açıldı: önceki oylamanın artığı kalmasın
		_world_map_reset_votes()
	world_map_open = open
	world_map_pick = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	world_map_changed.emit(open, world_map_pick)


## ==============================================================================
## DÜNYA HARİTASI OYLAMASI (madde 620, 2026-11-12; kullanıcı: "multiplayerda harita seçme ekranını diğer oyuncular da görsün ve oylama ile
## seçilsin harita"). Odada 2+ oyuncu varsa harita host'un tek başına seçimi DEĞİL, herkesin (host dahil) oyudur: bir haritaya tıklamak =
## o haritaya oy (istediği kadar değiştirilir). Host yetkilidir: oyları o toplar (_rpc_cast_world_map_vote), her değişimde herkese
## yayınlar (_rpc_world_map_votes: kim hangi haritaya + kalan süre). Oylama WORLD_MAP_VOTE_TIMEOUT dolunca ya da odadaki HERKES oy verince
## biter: en çok oy alan kazanır; eşitlikte eşit olanlar arasından RASTGELE; hiç oy yoksa host'un son seçimi. Sonuç herkese gider
## (_rpc_world_map_vote_result, ekran kazananı gösterir), WORLD_MAP_RESULT_HOLD sonra host oyunu başlatır (world_map_vote_finished ->
## lobby_menu _on_world_map_chosen). Ayrılan oyuncunun oyu düşer. Tek kişilik odada oylama yok (host seçer, eski akış). Host ekranda GERİ
## derse oylama iptal olur (broadcast_world_map(false)).
## ==============================================================================
const WORLD_MAP_VOTE_TIMEOUT := 30.0
const WORLD_MAP_RESULT_HOLD := 2.5 ## kazanan gösterilir, sonra oyun başlar
const WORLD_MAP_VOTE_MAX := 16 ## istemcinin kabul ettiği en çok oy kaydı (bozuk paket sınırı)
var world_map_votes: Dictionary = {} ## peer_id -> harita kimliği; host'ta yetkili kayıt, istemcide son yayının kopyası (+ kendi bekleyen oyu)
var world_map_vote_time_left: float = 0.0
var world_map_vote_winner: String = "" ## "" = henüz sonuçlanmadı
var world_map_vote_tie: bool = false
var _world_map_vote_live: bool = false ## host: oylama sürüyor (sonuçlanmadı)
var _world_map_hold_left: float = -1.0 ## host: sonuç gösteriliyor, bu kadar sonra oyun başlar (<0 = yok)
var _world_map_my_vote: String = "" ## istemci: host yayını gecikirken kendi oyum ekrandan silinmesin

signal world_map_votes_changed ## oy geldi / değişti / liste yenilendi (ekran yeniden çizer)
signal world_map_vote_resolved(map_id: String, tie: bool) ## herkes (host dahil): kazanan belli
signal world_map_vote_finished(map_id: String) ## yalnız host: gösterim süresi doldu, oyunu başlat


## host: bu odada oylama gerekir mi (2+ oyuncu). Tek kişi eski akışla kendi seçer.
func world_map_vote_needed() -> bool:
	return is_host and is_multiplayer_active and lobby_players.size() >= 2


## Oyları sayar: harita kimliği -> oy sayısı.
static func world_map_tally(votes: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for pid in votes.keys():
		var id: String = str(votes[pid])
		out[id] = int(out.get(id, 0)) + 1
	return out


## Kazananı belirler -> [harita kimliği, eşitlik mi]. En çok oy alan kazanır; eşitlikte eşit olanlar profil sırasıyla dizilip
## `roll % eşit sayısı` ile seçilir (roll = rastgele sayı, testte sabit); hiç oy yoksa `fallback`.
static func world_map_decide(votes: Dictionary, fallback: String, roll: int) -> Array:
	var tally: Dictionary = world_map_tally(votes)
	if tally.is_empty():
		return [fallback, false]
	var best: int = 0
	for id: String in tally:
		best = maxi(best, int(tally[id]))
	var tied: Array[String] = []
	for id: String in MapProfilesScript.selectable_ids(): ## deterministik sıra (sözlük sırasına bağlı kalma)
		if int(tally.get(id, 0)) == best:
			tied.append(id)
	if tied.is_empty():
		return [fallback, false]
	if tied.size() == 1:
		return [tied[0], false]
	return [tied[absi(roll) % tied.size()], true]


## Bu eşin oyu (kendi bekleyen oyu dahil), "" = vermedi.
func my_world_map_vote() -> String:
	var me: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	return str(world_map_votes.get(me, _world_map_my_vote))


## host: oylamayı açar (ekranı herkeste açar + boş oy listesi + süre). Tek kişilikte hiçbir şey yapmaz (çağıran eski akışı kurar).
func host_begin_world_map_vote(initial_map: String) -> void:
	if not world_map_vote_needed():
		return
	_world_map_reset_votes()
	_world_map_vote_live = true
	world_map_vote_time_left = WORLD_MAP_VOTE_TIMEOUT
	broadcast_world_map(true, initial_map)
	_broadcast_world_map_votes()
	world_map_votes_changed.emit()


## Herkes (host dahil) çağırır: haritaya oy ver / oyunu değiştir.
func cast_world_map_vote(map_id: String) -> void:
	if not is_multiplayer_active or not world_map_open or world_map_vote_winner != "":
		return
	if not MapProfilesScript.selectable_ids().has(map_id):
		return
	var me: int = multiplayer.get_unique_id()
	if is_host:
		_host_record_world_map_vote(me, map_id)
		return
	_world_map_my_vote = map_id
	world_map_votes[me] = map_id
	world_map_votes_changed.emit()
	_rpc_cast_world_map_vote.rpc_id(_host_peer_id(), map_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_cast_world_map_vote(map_id: String) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_host_record_world_map_vote(multiplayer.get_remote_sender_id(), map_id)


func _host_record_world_map_vote(pid: int, map_id: String) -> void:
	if not is_host or not _world_map_vote_live or not lobby_players.has(pid):
		return
	if not MapProfilesScript.selectable_ids().has(map_id) or str(world_map_votes.get(pid, "")) == map_id:
		return
	world_map_votes[pid] = map_id
	world_map_votes_changed.emit()
	if not _check_world_map_vote_complete():
		_broadcast_world_map_votes()


## Odadaki HERKES oy verdiyse oylamayı bitirir. true = bitti.
func _check_world_map_vote_complete() -> bool:
	if not _world_map_vote_live or lobby_players.is_empty():
		return false
	for pid in lobby_players.keys():
		if not world_map_votes.has(pid):
			return false
	_finish_world_map_vote()
	return true


func _broadcast_world_map_votes() -> void:
	var pids := PackedInt32Array()
	var maps := PackedStringArray()
	for pid in world_map_votes.keys():
		pids.append(int(pid))
		maps.append(str(world_map_votes[pid]))
	_rpc_world_map_votes.rpc(pids, maps, world_map_vote_time_left)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_world_map_votes(pids: PackedInt32Array, maps: PackedStringArray, time_left: float) -> void:
	if not _from_host() or is_host or world_map_vote_winner != "":
		return
	world_map_votes.clear()
	for i in mini(mini(pids.size(), maps.size()), WORLD_MAP_VOTE_MAX):
		if MapProfilesScript.selectable_ids().has(maps[i]):
			world_map_votes[int(pids[i])] = maps[i]
	if _world_map_my_vote != "": ## host yayını benim son oyumdan önce üretilmiş olabilir
		world_map_votes[multiplayer.get_unique_id()] = _world_map_my_vote
	world_map_vote_time_left = maxf(time_left, 0.0)
	world_map_votes_changed.emit()


## host: oylamayı bitirir, kazananı herkese bildirir ve gösterim sayacını başlatır.
func _finish_world_map_vote() -> void:
	if not is_host or not _world_map_vote_live:
		return
	_world_map_vote_live = false
	var fallback: String = GameManager.selected_map if MapProfilesScript.selectable_ids().has(GameManager.selected_map) \
			else MapProfilesScript.DEFAULT_ID
	var res: Array = world_map_decide(world_map_votes, fallback, randi())
	_broadcast_world_map_votes() ## son oy dökümü herkesin ekranında kazananla birlikte görünsün
	_world_map_hold_left = WORLD_MAP_RESULT_HOLD
	_rpc_world_map_vote_result.rpc(str(res[0]), bool(res[1]))


@rpc("any_peer", "call_local", "reliable")
func _rpc_world_map_vote_result(map_id: String, tie: bool) -> void:
	if not _from_host():
		return
	world_map_vote_winner = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	world_map_vote_tie = tie
	world_map_vote_time_left = 0.0
	world_map_vote_resolved.emit(world_map_vote_winner, tie)


## Bir eş koptu (host): oyu düşer; geri kalan herkes oy vermişse oylama biter, değilse güncel liste yayınlanır.
func _on_world_map_voter_left(peer_id: int) -> void:
	if not is_host or not _world_map_vote_live:
		return
	world_map_votes.erase(peer_id)
	world_map_votes_changed.emit()
	if not _check_world_map_vote_complete():
		_broadcast_world_map_votes()


func _world_map_reset_votes() -> void:
	world_map_votes.clear()
	world_map_vote_time_left = 0.0
	world_map_vote_winner = ""
	world_map_vote_tie = false
	_world_map_vote_live = false
	_world_map_hold_left = -1.0
	_world_map_my_vote = ""


## _process'ten her karede (ALWAYS). Host oylama süresini ve sonuç gösterim sayacını işler; istemci yalnız kalan süreyi sayar.
func update_world_map_vote_timer(delta: float) -> void:
	if not is_multiplayer_active or not world_map_open:
		return
	if not is_host:
		if world_map_vote_winner == "":
			world_map_vote_time_left = maxf(0.0, world_map_vote_time_left - delta)
		return
	if _world_map_vote_live:
		world_map_vote_time_left -= delta
		if world_map_vote_time_left <= 0.0:
			_finish_world_map_vote()
	elif _world_map_hold_left >= 0.0:
		_world_map_hold_left -= delta
		if _world_map_hold_left < 0.0:
			_world_map_hold_left = -1.0
			world_map_vote_finished.emit(world_map_vote_winner)


const RandomCharacterScript := preload("res://scripts/random_character.gd")


## Oyun başlarken (HER eşte, aynı lobby_players verisiyle): "?" seçenlerin eksi kimliği gerçek karaktere döner. local_char_id de döner
## (host devri / geri katılım onu kullanır).
func _resolve_random_characters() -> void:
	for pid in lobby_players:
		var info: Dictionary = lobby_players[pid]
		if int(info.get("char_id", 1)) < 0:
			info["char_id"] = RandomCharacterScript.resolve(int(info["char_id"]))
	if local_char_id < 0:
		local_char_id = RandomCharacterScript.resolve(local_char_id)


## map_id (madde 444): host'un seçtiği harita - herkes yüklemeden önce kendi GameManager.selected_map'ine yazar (Main onu yükler).
@rpc("any_peer", "call_local", "reliable")
func _rpc_start_game(map_id: String = "ana") -> void:
	## Sadece host (bkz. _host_peer_id / _refresh_host) oyunu başlatabilir.
	## sender_id == 0, çağrının call_local ile YEREL olarak tetiklendiği
	## anlamına gelir (host kendi RPC'sini böyle alır).
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != _host_peer_id():
		return

	## Normal, TÜM grubun birlikte başladığı akış - bkz. _is_rejoining_midgame
	## üstündeki DÜZELTME notu. Bir önceki oturumda geç katılıp bu bayrağı
	## true bırakmış olabilir; burada sıfırlanmazsa sıradaki NORMAL/toplu
	## başlangıçta da yanlışlıkla "diğerlerini bekleme" moduna düşerdi.
	_is_rejoining_midgame = false
	## Harita oylaması bitti: istemcide de kapansın (host start_multiplayer_game'de kapatıyor ama istemci hiç kapatmıyordu -> yeniden
	## başlatılıp lobiye dönünce lobby_menu _ready bayat world_map_open ile oylama ekranını tekrar açıp karakter seçimini kapatıyordu).
	world_map_open = false
	_world_map_reset_votes()
	_resolve_random_characters()
	GameManager.reset()
	GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID
	# Set local player selected character from our lobby info
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if lobby_players.has(my_id):
		GameManager.set_run_character(lobby_players[my_id]["char_id"])
	else:
		GameManager.set_run_character(local_char_id)

	## Yükleme ekranı senkronizasyonu - bkz. yukarıdaki _loading_done notu.
	## Burada temizlemek (sahne değişiminden hemen önce, TÜM peer'lerde bu
	## RPC'nin kendi işlendiği anda) yarış durumunu pratikte imkansız hale
	## getiriyor: bir peer "yüklemem bitti" RPC'sini ancak KENDİSİ bu satırı
	## (dolayısıyla temizliği) zaten geçtikten SONRA gönderebilir.
	_loading_done.clear()
	_clear_life_states() ## önceki koşunun ölü / kalp kayıtları (istemcilerdeki kopya dahil)

	## Geri katılım listesi: oyun BAŞLARKEN odada olanlar (host'ta) - sonradan düşenler buradan tanınır.
	if is_host:
		_game_roster_uids.clear()
		_rejoin_snapshots.clear()
		_game_peers.clear()
		_main_ready_peers.clear()
		for pid in lobby_players:
			_game_peers[int(pid)] = true
			var uid_here: String = str(_peer_uid.get(int(pid), ""))
			if uid_here != "":
				_game_roster_uids[uid_here] = true
		_game_roster_uids[local_player_uid] = true ## host'un kendi kimliği de: düşüp yeniden açarsa (host devrinden sonra) geri katılabilsin
	_join_blocked_by_game = false
	_ready_roster = []
	_ready_roster_known = false
	_is_game_in_progress = true
	_last_host_msg_msec = Time.get_ticks_msec()
	if is_host:
		_roster_order.clear()
		_publish_migration_roster()
	_sync_online_lobby_state()
	game_started.emit()
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


## Kullanıcı isteği: "oyundan çıkmış biri tekrar oda kodunu girerek hazır
## olma tuşuyla oyuna katılabilmeli" - true iken lobide "HAZIRIM"a basmak
## (bkz. set_local_ready) doğrudan bu oyuncuyu oyuna sokar, host'un tekrar
## "OYUNU BAŞLAT"a basmasını beklemez (host zaten o ekranı çoktan geçti).
var _is_game_in_progress: bool = false
## _rpc_join_in_progress_game() ile ekrana giren oyuncu için true olur -
## loading_screen.gd bunu "tek oyunculu gibi davran, diğerlerini bekleme"
## sinyali olarak okur, çünkü diğer herkes zaten oyunun içinde, hiçbiri o an
## yükleme ekranından geçmiyor (bkz. all_players_loading_done).
var _is_rejoining_midgame: bool = false
## Geç katılan istemci Main hazır olunca yakalama gönderimini bir kez istedi mi (bkz. notify_main_ready_for_catchup).
var _catchup_requested: bool = false


## Zaten oyunu (main.tscn) başlatmış bir odaya SONRADAN katılan bir oyuncu
## için - normal _rpc_start_game() ile AYNI karakter kurulumu ama TÜM
## peer'lerin yükleme barını beklemesi (bkz. _loading_done/all_players_
## loading_done) atlanır, çünkü diğer herkes zaten çoktan oyunda.
@rpc("any_peer", "reliable")
func _rpc_join_in_progress_game(map_id: String = "ana") -> void:
	if not _from_host():
		return
	if not _migration.is_empty():
		_migration = {} ## devir tamamlandı: yeni host beni kabul etti
		GameManager.run_record_suppressed = true ## eski Main koşuyu kayda 'bitti' diye yazmasın (bkz. game_manager.gd)
		get_tree().paused = false
		host_migration_state.emit("", true)
	_last_host_msg_msec = Time.get_ticks_msec()
	GameManager.reset()
	GameManager.selected_map = map_id if MapProfilesScript.has_profile(map_id) else MapProfilesScript.DEFAULT_ID ## harita seçimi (madde 444)
	## Geç / geri katılırken "?" seçiliyse karakter şimdi belli olur ve herkese yayınlanır (diğerleri oyundaki kuklayı bundan kurar).
	if local_char_id < 0:
		update_local_character(RandomCharacterScript.resolve(local_char_id))
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if lobby_players.has(my_id):
		GameManager.set_run_character(lobby_players[my_id]["char_id"])
	else:
		GameManager.set_run_character(local_char_id)
	_apply_rejoin_game_state() ## set_run_character'dan SONRA: karakterin dolu haklarının üstüne kaydedilen değerler yazılır (madde 872)
	_is_rejoining_midgame = true
	_catchup_requested = false
	game_started.emit()
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


## ============================================================================
## HOST DEVRİ (2026-10-08, kullanıcı isteği: "host çıkınca host devri de olsun")
## ============================================================================
## Kurallar ve nedenleri scripts/net/host_migration.gd başında. Burası ağ/sahne tarafı:
##  - HOST (oyun sürerken): bağlı oyuncuların SIRA LİSTESİNİ (kimlik, ad, ENet adresi, Epic kimliği) her değişimde herkese yollar
##    (_publish_migration_roster), 1 sn'de bir kalp atışı (_rpc_host_heartbeat), spawner'ın "devir paketini" (hangi boss doğdu...) yayınlar
##    (publish_host_handover).
##  - İSTEMCİ: host düşünce (server_disconnected / kalp atışı sessizliği / _rpc_close_room) _try_begin_host_migration: kendi durumunu yakalar
##    (get_rejoin_snapshot), sıradaki aday kendisiyse sunucu kurar (_migration_host_start), değilse adaya bağlanır (_migration_try_connect) ve
##    BİLİNEN geri katılım akışından geçer: _rpc_game_in_progress_state -> otomatik HAZIR -> request_join_in_progress_game -> yükleme ekranı.
##    Host'un elinde bu istemcinin anlık görüntüsü olmadığı için (yeni host eski host'un kayıtlarını bilmez) istemcinin KENDİ yakaladığı görüntü
##    kullanılır (bkz. _rpc_receive_rejoin_snapshot).
##  - Hiçbir aday kurulamazsa ya da süre dolarsa eski davranışa düşer: host_left_game -> ana menü.
const HostMigrationScript := preload("res://scripts/net/host_migration.gd")

## UI: devir sürerken kısa bilgi metni (done = bitti/vazgeçildi, metin boş olabilir). main.gd bildirim olarak gösterir.
signal host_migration_state(text: String, done: bool)

var _roster_order: Array = [] ## host: kalıcı kimlik sırası (host İLK) - sonraki host'lar bu sırayla seçilir
var _peer_addr: Dictionary = {} ## host: peer -> ENet uzak adresi (devirde diğer istemciler yeni host'a buradan ulaşır)
var _peer_eos: Dictionary = {} ## host: peer -> Epic kimliği (internet odası)
var _migration_roster: Array = [] ## herkes: host'un son yayınladığı sıra listesi
var _migration_known_uids: Array = [] ## herkes: bu oyunun TÜM oyuncuları (düşenler dahil) - yeni host geri katılma hakkını korur
var _migration_known_ver: Dictionary = {} ## herkes: uid -> kimlik doğrulayıcı (madde 613) - yeni host başkasının kimliğini üstlenmeye karşı bunu da miras alır
var _migration_port: int = 0 ## herkes: oyunun portu (LAN)
var host_handover: Dictionary = {} ## herkes: host'un son "devir paketi" (spawner gizli sayaçları vb.)
var migration_handover: Dictionary = {} ## yeni host'un Main'i bunu okur (notify_main_ready_for_catchup'ta temizlenir)
var _last_atmosphere_state: Dictionary = {} ## istemci: son alınan atmosfer durumu (yeni host'ta gün/hava sürsün)
var _last_host_msg_msec: int = 0
var _heartbeat_timer: float = 0.0
var _last_process_msec: int = 0
var _migration: Dictionary = {} ## süren devir (boş = yok)
var _migration_resume_gm: Dictionary = {} ## devir sırasında yakalanan GameManager koşu bayrakları (yeni host için)


func is_host_migrating() -> bool:
	return not _migration.is_empty()


## HOST PENCERESİNİ KAPATIRSA (menüden çıkmadan, X / Alt+F4; 2026-10-10 ölçüm): LAN'da çıkış ENet bağlantılarını düzgün kapatır, istemciler ~0,5 sn'de fark eder; Epic'te ise süreç sessizce
## kaybolur ve istemciler 12 sn kalp atışı sessizliğini (HOST_SILENCE_LIMIT_MSEC) beklerdi (devir ~16 sn sürerdi, close_room ile ~4,5 sn). Oyun sürerken internet odasının host'u kapatılırken
## önce odayı kapat (istemcilere "oda kapandı" gider -> devir hemen başlar), paketlere gitmek için kısa süre tanı, sonra çık. Diğer her durumda (LAN, istemci, lobi, tekli oyun) dokunmaz.
const QUIT_GRACE_SEC := 0.6
var _closing_for_quit: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_graceful_quit_if_hosting()
		_flush_balance_then_quit_if_client()


## Balans kaydı (bkz. main.gd flush_run_record_before_leave): istemci oyundan çıkarken (menü ya da pencere kapatma) kaydını host'a
## bağlantı KESİLMEDEN yollar. Eskiden çıkışta önce bağlantı kapanıyor, kayıt sonra yollanmaya çalışılıp kayboluyordu.
const BALANCE_FLUSH_SEC := 0.35


func flush_balance_before_leave() -> void:
	if is_host:
		_flush_own_balance_record() ## host'un KENDİ kaydı da oda kapanmadan önce (bkz. altta)
		await collect_client_balance_records() ## host: istemcilerin kayıtları odayı kapatmadan önce toplanır
		return
	if not is_multiplayer_active or _peer == null:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave") and bool(main.call("flush_run_record_before_leave")):
		await get_tree().create_timer(BALANCE_FLUSH_SEC, true, false, true).timeout


## Host'un kendi koşu kaydı da odayı kapatmadan ÖNCE yazılır (2026-10-17, madde 223). Eskiden host menüye çıkarken önce close_room() oda durumunu
## siliyor (is_multiplayer_active=false, peer yok), kayıt sonra Main'in _exit_tree'sinde alınıyordu -> host'un kaydı HEP "solo=True, team=1"
## çıkıyor, çok oyunculu oyunun takım sayısı/solo bilgisi kayboluyordu (16 Ekim 00:48 oyunu: host team=1, istemciler team=3). Kayıt bir kez
## yazılır (_run_end_recorded): sonraki _exit_tree çağrısı hiçbir şey yapmaz.
func _flush_own_balance_record() -> void:
	if not is_host or not is_multiplayer_active:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave"):
		main.call("flush_run_record_before_leave")


## HOST ana menüye dönünce / pencereyi kapatınca oda kapanıyor ve istemciler kayıtlarını gönderemeden düşüyordu (2026-10-14: 3 kişilik
## maçta yalnız host'un kaydı kaldı). Odayı kapatmadan ÖNCE istemcilere "kaydını yolla" denir (_rpc_request_balance_flush); istemci kaydı
## yollar ve aynı güvenilir kanaldan onay verir (kayıt onaydan ÖNCE varır). Host onayları (en çok BALANCE_COLLECT_TIMEOUT_SEC) bekler.
const BALANCE_COLLECT_TIMEOUT_SEC := 2.0
const BALANCE_COLLECT_POLL_SEC := 0.05
var _balance_ack_pending: Dictionary = {}
var _balance_collecting: bool = false


func collect_client_balance_records() -> void:
	if _balance_collecting or not is_host or not is_multiplayer_active or _peer == null or not _is_game_in_progress:
		return
	_balance_ack_pending.clear()
	var connected: Array = multiplayer.get_peers()
	for pid in game_ready_peers():
		if connected.has(int(pid)):
			_balance_ack_pending[int(pid)] = true
	if _balance_ack_pending.is_empty():
		return
	_balance_collecting = true
	_rpc_request_balance_flush.rpc()
	var waited: float = 0.0
	while not _balance_ack_pending.is_empty() and waited < BALANCE_COLLECT_TIMEOUT_SEC:
		await get_tree().create_timer(BALANCE_COLLECT_POLL_SEC, true, false, true).timeout
		waited += BALANCE_COLLECT_POLL_SEC
		var still: Array = multiplayer.get_peers() if multiplayer.has_multiplayer_peer() else []
		for pid in _balance_ack_pending.keys():
			if not still.has(int(pid)):
				_balance_ack_pending.erase(pid) ## bu arada düşen peer'i bekleme
	_net_log("balans toplama bitti: bekleyen=%d, süre=%.2f sn" % [_balance_ack_pending.size(), waited])
	_balance_ack_pending.clear()
	_balance_collecting = false


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_balance_flush() -> void:
	if is_host or not _from_host() or multiplayer.get_remote_sender_id() == 0:
		return
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("flush_run_record_before_leave"):
		main.call("flush_run_record_before_leave") ## kaydı yazar + host'a yollar (zaten yazıldıysa hiçbir şey yapmaz)
	var host_id: int = _host_peer_id()
	if host_id > 0 and multiplayer.get_peers().has(host_id):
		_rpc_balance_flush_ack.rpc_id(host_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_balance_flush_ack() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_balance_ack_pending.erase(multiplayer.get_remote_sender_id())


func _flush_balance_then_quit_if_client() -> void:
	if _closing_for_quit or is_host or not is_multiplayer_active or _peer == null or not _is_game_in_progress:
		return
	var main: Node = get_tree().current_scene
	if main == null or not main.has_method("flush_run_record_before_leave"):
		return
	_closing_for_quit = true
	get_tree().auto_accept_quit = false
	if bool(main.call("flush_run_record_before_leave")):
		await get_tree().create_timer(BALANCE_FLUSH_SEC, true, false, true).timeout
	get_tree().quit()


## Sürmekte olan bir internet odasının host'u muyuz (pencere kapatılırken odayı kapatmaya değer mi)?
func _hosting_online_game() -> bool:
	return is_host and is_multiplayer_active and is_online_session and _is_game_in_progress and _peer != null


func _graceful_quit_if_hosting() -> void:
	if _closing_for_quit or not _hosting_online_game():
		return
	_closing_for_quit = true
	get_tree().auto_accept_quit = false ## pencere kapatma isteği bu bildirimden SONRA gelen sinyalle çıkışı başlatır; çıkışı biz tetikleriz
	_flush_own_balance_record() ## host'un kendi kaydı close_room()'dan ÖNCE (solo/team doğru çıksın)
	await collect_client_balance_records() ## istemci balans kayıtları odayla birlikte kaybolmasın
	close_room()
	await get_tree().create_timer(QUIT_GRACE_SEC, true, false, true).timeout
	get_tree().quit()


## Host: sıra listesini oluşturup oyundaki herkese yollar. Değişimlerde (oyun başı, geri katılım, ayrılma) çağrılır.
func _publish_migration_roster() -> void:
	if not is_host or not is_multiplayer_active or not multiplayer.has_multiplayer_peer() or not _is_game_in_progress or _peer == null:
		return
	var local_id: int = multiplayer.get_unique_id()
	_peer_uid[local_id] = local_player_uid
	_roster_order.erase(local_player_uid)
	_roster_order.insert(0, local_player_uid) ## host her zaman ilk
	var connected: Array = _game_peers.keys()
	for pid in connected:
		var uid: String = str(_peer_uid.get(int(pid), ""))
		if uid != "" and not _roster_order.has(uid):
			_roster_order.append(uid)
	_migration_roster = HostMigrationScript.build_roster(lobby_players, _peer_uid, _peer_addr, _peer_eos, _roster_order, connected)
	_migration_port = HostMigrationScript.parse_port(room_code)
	_migration_known_uids = _game_roster_uids.keys()
	_uid_verifier[local_player_uid] = local_player_proof().sha256_text()
	_migration_known_ver = _uid_verifier.duplicate()
	for pid in connected:
		if int(pid) != local_id:
			_rpc_migration_roster.rpc_id(int(pid), _migration_roster, _migration_port, _migration_known_uids, _migration_known_ver, _life_by_uid)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_migration_roster(entries: Array, port: int, known_uids: Array = [], known_ver: Dictionary = {}, life: Dictionary = {}) -> void:
	if is_host or not _from_host():
		return
	_life_by_uid = life ## ayrılmış oyuncuların durumu: sonraki host ben olabilirim (madde 872)
	_migration_roster = entries
	_migration_port = port
	_migration_known_uids = known_uids
	_migration_known_ver = known_ver


## Host: spawner (ve ileride başkaları) "devir paketi"ni buradan yayınlar; yeni host Main'inde bunu okur.
func publish_host_handover(data: Dictionary) -> void:
	if not is_host or not is_multiplayer_active:
		return
	host_handover = data.duplicate(true)
	for pid in game_ready_peers():
		_rpc_host_handover.rpc_id(int(pid), host_handover)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_host_handover(data: Dictionary) -> void:
	if is_host or not _from_host():
		return
	host_handover = data


## Host kalp atışı: istemci bu gelmezse (HOST_SILENCE_LIMIT_MSEC) host'u düşmüş sayar (ENet'in kendi zaman aşımı çok daha geç olabilir).
@rpc("any_peer", "call_remote", "unreliable")
func _rpc_host_heartbeat() -> void:
	if is_host or not _from_host():
		return
	_last_host_msg_msec = Time.get_ticks_msec()


func _process_host_heartbeat(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var stalled: bool = _last_process_msec > 0 and now - _last_process_msec > 3000 ## bizim kendi donmamız host'u suçlamasın
	_last_process_msec = now
	if not is_multiplayer_active or not _is_game_in_progress or not multiplayer.has_multiplayer_peer() or _peer == null:
		return
	if is_host:
		_heartbeat_timer += delta
		if _heartbeat_timer >= HostMigrationScript.HEARTBEAT_INTERVAL_SEC:
			_heartbeat_timer = 0.0
			var local_id: int = multiplayer.get_unique_id()
			for pid in _game_peers.keys():
				if int(pid) != local_id:
					_rpc_host_heartbeat.rpc_id(int(pid))
		return
	if not _migration.is_empty() or _last_host_msg_msec <= 0:
		return
	if stalled:
		_last_host_msg_msec = now
	elif now - _last_host_msg_msec > HostMigrationScript.HOST_SILENCE_LIMIT_MSEC:
		_net_log("KALP ATIŞI SESSİZLİĞİ: %d ms host'tan ses yok (limit %d) -> host düşmüş sayılıyor" % [now - _last_host_msg_msec, HostMigrationScript.HOST_SILENCE_LIMIT_MSEC])
		_last_host_msg_msec = now
		_on_server_disconnected() ## sessizlik: ENet henüz bildirmese de host düşmüş say


func _can_migrate() -> bool:
	if not is_multiplayer_active or is_host or not _is_game_in_progress or _migration_roster.is_empty():
		return false
	var scene: Node = get_tree().current_scene
	return scene != null and scene.name == "Main" and not GameManager.is_game_over


## Host düştü: devri başlat. true = devir başladı (çağıran normal "bağlantı koptu" akışını SÜRDÜRMEMELİ).
func _try_begin_host_migration() -> bool:
	if not _migration.is_empty():
		return true
	if not _can_migrate():
		return false
	var cands: Array = HostMigrationScript.candidates(_migration_roster, HostMigrationScript.host_uid(_migration_roster))
	if HostMigrationScript.index_of(cands, local_player_uid) < 0:
		return false
	_net_log("HOST DEVRİ BAŞLIYOR: aday sayısı %d, ben %d. sıradayım" % [cands.size(), HostMigrationScript.index_of(cands, local_player_uid)])
	_capture_migration_resume()
	_migration = {"cands": cands, "idx": 0, "t0": Time.get_ticks_msec(), "attempt_start": 0, "status": "idle", "last_try": 0, "failed": false,
		"online": is_online_session}
	## Ölü bağlantıyı bırak, eski odaya ait peer'e bağlı durumları temizle (oyuncu listesi yeni host'a bağlanınca yeniden dolar).
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_host = false
	lobby_players.clear()
	_loading_done.clear()
	_visual_drops.clear()
	_pending_removed_drops.clear()
	chest_busy_peers.clear()
	level_up_busy_peers.clear()
	mini_shop_pending_peers.clear()
	_confirmed_dead_peers.clear()
	_game_peers.clear()
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_is_rejoining_midgame = false
	_catchup_requested = false
	_join_blocked_by_game = false
	_denied_by_game = false
	## Dünya donar: yeni host'a bağlanana kadar silahlar/yaratıklar ağa istek yollamasın (bağlantı yokken RPC hatası yağar). NetworkManager
	## PROCESS_MODE_ALWAYS olduğundan devir kendisi duraksamaz; sahne değişmeden/vazgeçilmeden ÖNCE kaldırılır.
	get_tree().paused = true
	host_migration_state.emit("Host ayrıldı. Yeni host belirleniyor...", false)
	return true


## Kendi durumum: oyuncunun anlık görüntüsü (yeni host'a bağlanınca geri katılım akışı bunu kullanır) + takım ilerlemesi + koşu bayrakları.
func _capture_migration_resume() -> void:
	var snap: Dictionary = {}
	var pl: Node = get_tree().get_first_node_in_group("player")
	if pl != null and pl.has_method("get_rejoin_snapshot"):
		snap = pl.call("get_rejoin_snapshot")
	_pending_rejoin = {"snap": snap, "team_level": GameManager.team_level, "team_xp": GameManager.team_xp, "team_xp_needed": GameManager.team_xp_needed}
	## Yaşam durumu (madde 872): reset() kalp aynasını siler; ayna ve kuklalar hâlâ elimdeyken herkesinki kimlikle saklanır.
	for e in _migration_roster:
		var uid: String = str((e as Dictionary).get("uid", ""))
		var pid: int = int((e as Dictionary).get("peer", 0))
		if uid == "" or pid <= 0:
			continue
		var stored: Dictionary = _life_by_uid.get(uid, {})
		_life_by_uid[uid] = _capture_life(pid, uid == local_player_uid, str(stored.get("state", LIFE_ALIVE)))
	if _life_by_uid.has(local_player_uid):
		_pending_rejoin["life"] = _life_by_uid[local_player_uid]
	_migration_resume_gm = {"game_time": GameManager.game_time, "victory": GameManager.victory_reached, "endless": GameManager.endless_active,
		"layer": GameManager.endless_layer, "max_tier": GameManager.run_max_tier,
		## Ruh Kıymığı banka sayacı: reset() sıfırlıyordu, devirden sonra tüm koşu ikinci kez bankalanıyordu (bkz. main.gd _bank_meta).
		"banked": GameManager.run_shards_banked, "victory_given": GameManager.run_victory_shards_given,
		"earned": GameManager.run_shards_earned, "marks": GameManager.run_shard_marks.duplicate()}


func _apply_migration_resume_gm() -> void:
	if _migration_resume_gm.is_empty():
		return
	GameManager.game_time = float(_migration_resume_gm.get("game_time", 0.0))
	GameManager.victory_reached = bool(_migration_resume_gm.get("victory", false))
	GameManager.endless_active = bool(_migration_resume_gm.get("endless", false))
	GameManager.endless_layer = int(_migration_resume_gm.get("layer", 0))
	GameManager.run_max_tier = maxi(GameManager.run_max_tier, int(_migration_resume_gm.get("max_tier", 1)))
	GameManager.run_shards_banked = maxi(GameManager.run_shards_banked, int(_migration_resume_gm.get("banked", 0)))
	GameManager.run_victory_shards_given = GameManager.run_victory_shards_given or bool(_migration_resume_gm.get("victory_given", false))
	GameManager.run_shards_earned = maxi(GameManager.run_shards_earned, int(_migration_resume_gm.get("earned", 0)))
	var marks: Dictionary = _migration_resume_gm.get("marks", {})
	if not marks.is_empty() and int(marks.get("min", 0)) >= int(GameManager.run_shard_marks.get("min", 0)):
		GameManager.run_shard_marks = marks.duplicate()
	_migration_resume_gm = {}


## ============================================================================
## BAĞLANTI KALİTESİ (madde 419; madde 349 bulgu 1 "oyun bağlantı kalitesini hiç ölçmüyor"): saniyede bir host<->istemci güvenilmez
## ping/pong (taşıma katmanından bağımsız: ENet + Epic), Epic bağlantı olayları (doğrudan/relay, kesinti, kapanış) ve 30 sn'de bir özet
## user://net_log.txt'ye ("ağ:" satırları). "Bazı oyuncularda lag" şikayetinde önce o oyuncunun net_log'una bak: yüksek rtt/kayıp/jitter
## = hat (ya da Epic relay), düşük rtt ama düşük fps = bilgisayar.
## ============================================================================
const LinkQualityScript := preload("res://scripts/net/link_quality.gd")
const LINK_PING_INTERVAL := 1.0
const LINK_LOG_INTERVAL := 30.0
var _link = LinkQualityScript.new()
var _link_ping_timer: float = 0.0
var _link_log_timer: float = 0.0


## Epic P2P peer'ini FragmentPeer'e sarar + bağlantı olaylarını günlüğe bağlar (dört kurulum yolu: host/katıl/devir host/devir katıl).
func _wrap_eos_peer(eos_peer: MultiplayerPeer) -> MultiplayerPeer:
	for sig in ["peer_connection_established", "peer_connection_interrupted", "peer_connection_closed"]:
		if eos_peer.has_signal(sig):
			eos_peer.connect(sig, _on_eos_connection_event.bind(sig))
	return FragmentPeerScript.new(eos_peer)


## Epic olay sözlüğü (EOSG): established -> connection_type / network_type (doğrudan mı RELAY mi), closed -> reason. Kimlikler kısaltılır.
func _on_eos_connection_event(a: Variant = null, b: Variant = null) -> void:
	var sig: String = str(b) if b is String else str(a)
	var data: Variant = a if a is Dictionary else (b if b is Dictionary else {})
	var parts: PackedStringArray = []
	if data is Dictionary:
		for k in (data as Dictionary).keys():
			var v: String = str((data as Dictionary)[k])
			if str(k).ends_with("user_id") or str(k).ends_with("_id"):
				v = v.left(8)
			parts.append("%s=%s" % [str(k), v])
	_net_log("ağ: Epic %s %s" % [sig, ", ".join(parts)])


## ENet (LAN / devirde ENet) paket kısıcısı: ENet gidiş-dönüş süresi oynayınca (jitter) GÜVENİLMEZ paketlerin bir kısmını bilerek atar
## (packetThrottle). Ölçüldü (madde 419): %2 kayıplı hatta istemcinin konum paketlerinin %15'i, dar hatta %25'i bu yüzden düşüyordu.
## Yavaşlatma 0 = kısıcı hiç kısmaz (konum/yaratık senkronu zaten eskiyince değersiz; tıkanıklığı oyun kendi seyrek gönderimiyle önlüyor).
## ENet bu ayarı karşı tarafa da bildirir (her iki yönde geçerli).
func _tune_enet_peer(pid: int) -> void:
	if not (_peer is ENetMultiplayerPeer) or (not is_host and pid != 1): ## istemcinin tek ENet bağlantısı host'a (diğerleri relay)
		return
	var pp: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(pid)
	if pp != null:
		pp.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


## Her karede (_process): ping gönderimi + periyodik özet.
func _process_link_quality(delta: float) -> void:
	if not is_multiplayer_active or _peer == null or not multiplayer.has_multiplayer_peer() \
			or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or not _migration.is_empty():
		return
	_link_ping_timer += delta
	if _link_ping_timer >= LINK_PING_INTERVAL:
		_link_ping_timer = 0.0
		var now: int = Time.get_ticks_msec()
		var targets: Array = []
		if is_host:
			for pid in multiplayer.get_peers():
				if lobby_players.has(int(pid)):
					targets.append(int(pid))
		elif lobby_players.has(multiplayer.get_unique_id()):
			targets.append(_host_peer_id())
		for pid in targets:
			_rpc_net_ping.rpc_id(pid, _link.next_ping(pid, now), now)
	if not _is_game_in_progress:
		return
	_link_log_timer += delta
	if _link_log_timer >= LINK_LOG_INTERVAL:
		_link_log_timer = 0.0
		_log_link_summary()


func _log_link_summary() -> void:
	var now: int = Time.get_ticks_msec()
	var parts: PackedStringArray = []
	for pid in _link.peers():
		var s: Dictionary = _link.stats(int(pid), now)
		var line: String = "peer %d rtt=%.0f jitter=%.0f kayıp=%%%.0f" % [int(pid), float(s["rtt"]), float(s["jitter"]), float(s["loss"]) * 100.0]
		if _peer is ENetMultiplayerPeer:
			var pp: ENetPacketPeer = (_peer as ENetMultiplayerPeer).get_peer(int(pid))
			if pp != null:
				line += " (enet rtt=%d kayıp=%%%.1f)" % [int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)),
						pp.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / float(ENetPacketPeer.PACKET_LOSS_SCALE) * 100.0]
		parts.append(line)
	_net_log("ağ: fps=%d fizik=%.1fms | %s" % [int(Engine.get_frames_per_second()), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " | ".join(parts)])


## Bağlantı kalitesi: pid ile aramızdaki son ölçüm (bkz. scripts/net/link_quality.gd stats). İstemci için anlamlı peer = host.
func link_stats(pid: int) -> Dictionary:
	return _link.stats(pid, Time.get_ticks_msec())


## İstemcinin host'a ping'i (ms, yuvarlanmış); host / tek oyunculu / henüz ölçüm yoksa -1. (Telefon şeridi, hud.gd _ph_ping_ms.)
func host_rtt_ms() -> int:
	if not is_multiplayer_active or is_host:
		return -1
	var r: float = float(link_stats(_host_peer_id())["rtt"])
	return roundi(r) if r >= 0.0 else -1


## İstemci yalnız host'un pingine, host herkesinkine cevap verir (aynı zaman damgasıyla geri; ölçümü gönderen yapar).
@rpc("any_peer", "call_remote", "unreliable")
func _rpc_net_ping(seq: int, t_sent: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or (not is_host and not _from_host()) or (is_host and not lobby_players.has(sender)):
		return
	_rpc_net_pong.rpc_id(sender, seq, t_sent)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_net_pong(seq: int, t_sent: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		return
	_link.on_pong(sender, seq, t_sent, Time.get_ticks_msec())


## Her karede (_process): devir durum makinesi.
func _process_migration() -> void:
	if _migration.is_empty():
		return
	## Devir sürerken dünya donuk kalmalı: açık kalan bir seviye atlama / sandık ekranı kapanırken get_tree().paused = false yapar, silahlar bağlantısız eşe RPC atıp hata yağdırır ve
	## (host yolunda) yarım kurulmuş dünya oynamaya başlardı - her karede geri duraklat ("hosting" durumu kendi duraklamasını açıp sahneyi değiştirir). Epic'in tiki duraklamadan
	## etkilenmez (bkz. eos_online.gd _keep_eos_ticking), duraklı beklemek bağlantıyı bozmaz.
	if str(_migration.get("status", "")) != "hosting" and not get_tree().paused:
		get_tree().paused = true
	var now: int = Time.get_ticks_msec()
	var online: bool = bool(_migration.get("online", false))
	var total_sec: float = HostMigrationScript.TOTAL_TIMEOUT_ONLINE_SEC if online else HostMigrationScript.TOTAL_TIMEOUT_SEC
	var window_sec: float = HostMigrationScript.ATTEMPT_WINDOW_ONLINE_SEC if online else HostMigrationScript.ATTEMPT_WINDOW_SEC
	if now - int(_migration["t0"]) > int(total_sec * 1000.0):
		_abort_migration("zaman aşımı")
		return
	var cands: Array = _migration["cands"]
	var idx: int = int(_migration["idx"])
	if idx >= cands.size():
		_abort_migration("sıradaki aday kalmadı")
		return
	var cand: Dictionary = cands[idx]
	var status: String = str(_migration["status"])
	var window_over: bool = now - int(_migration["attempt_start"]) > int(window_sec * 1000.0)
	match status:
		"idle":
			_migration["attempt_start"] = now
			if str(cand.get("uid", "")) == local_player_uid:
				_migration["status"] = "hosting"
				_migration_host_start()
			else:
				_migration["status"] = "connecting"
				host_migration_state.emit(Loc.t("Yeni host: %s - bağlanılıyor...") % str(cand.get("name", "Oyuncu")), false)
				_migration_try_connect(cand)
		"connecting":
			if window_over:
				_migration_next_candidate()
			elif bool(_migration["failed"]) and now - int(_migration["last_try"]) >= int(HostMigrationScript.RETRY_INTERVAL_SEC * 1000.0):
				_migration_try_connect(cand)
			elif online and now - int(_migration["last_try"]) >= int(HostMigrationScript.ONLINE_RETRY_SEC * 1000.0):
				_migration_try_connect(cand) ## Epic: aday sunucuyu daha kurmadan istek gittiyse asılı kalır - yeni istek
		"joining":
			if window_over:
				_migration_next_candidate()
		"hosting":
			if window_over:
				_migration_next_candidate()


func _migration_next_candidate() -> void:
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_migration["idx"] = int(_migration["idx"]) + 1
	_migration["status"] = "idle"
	_migration["failed"] = false
	lobby_players.clear()


func _migration_try_connect(cand: Dictionary) -> void:
	if _peer:
		_peer.close()
		_peer = null
	_migration["last_try"] = Time.get_ticks_msec()
	_migration["failed"] = false
	var online: bool = bool(_migration.get("online", false))
	if online:
		var eos_id: String = str(cand.get("eos", ""))
		if eos_id == "":
			_migration["failed"] = true
			return
		var eos_peer := EOSGMultiplayerPeer.new()
		if eos_peer.create_client(EosOnline.SOCKET_ID, eos_id) != OK:
			_migration["failed"] = true
			return
		_peer = _wrap_eos_peer(eos_peer)
		is_online_session = true
	else:
		var addr: String = HostMigrationScript.usable_addr(str(cand.get("addr", "")))
		var enet := ENetMultiplayerPeer.new()
		if enet.create_client(addr, _migration_port if _migration_port > 0 else 7777) != OK:
			_migration["failed"] = true
			return
		_peer = enet
		room_code = "%s:%d" % [addr, _migration_port]
	is_multiplayer_active = true
	is_host = false
	_host_peer = 1
	multiplayer.multiplayer_peer = _peer


## Sıradaki aday BENİM: aynı portta (internet odasında Epic soketinde) sunucu kurar, host rolünü alır ve koşuyu yükleme ekranından yeniden açar.
func _migration_host_start() -> void:
	_net_log("YENİ HOST OLUYORUM (devir): sunucu kuruluyor")
	var online: bool = bool(_migration.get("online", false))
	var new_peer: MultiplayerPeer = null
	if online:
		var err: String = await EosOnline.ensure_ready_async(local_player_name)
		if _migration.is_empty():
			return
		var eos_peer := EOSGMultiplayerPeer.new()
		if not err.is_empty() or eos_peer.create_server(EosOnline.SOCKET_ID) != OK:
			_migration["status"] = "idle"
			_migration["idx"] = int(_migration["idx"]) + 1
			return
		new_peer = _wrap_eos_peer(eos_peer)
	else:
		var enet := ENetMultiplayerPeer.new()
		var port: int = _migration_port if _migration_port > 0 else 7777
		if enet.create_server(port, MAX_PLAYERS) != OK:
			_migration["status"] = "idle"
			_migration["idx"] = int(_migration["idx"]) + 1
			return
		new_peer = enet
	var cands: Array = _migration["cands"]
	_peer = new_peer
	multiplayer.multiplayer_peer = _peer
	is_multiplayer_active = true
	is_online_session = online
	is_host = true
	_host_peer = 1
	if not online:
		var ip: String = get_local_lan_ip()
		room_code = "%s:%d" % [ip, _migration_port] if ip != "" else "LAN:%d" % _migration_port
	else:
		room_code = Loc.t("İnternet (Epic) - %s") % local_player_name
	lobby_players = {1: {"name": local_player_name, "char_id": local_char_id, "is_ready": true, "is_host": true,
		"weapon": GameManager.selected_start_weapon, "spirit": GameManager.selected_spiritual, "pet": _local_pet()}}
	_peer_uid = {1: local_player_uid}
	_uid_verifier = _migration_known_ver.duplicate() ## eski host'un öğrendiği doğrulayıcılar: kimlik çalma devirde de kapalı kalır
	_peer_addr.clear()
	_peer_eos.clear()
	_game_roster_uids.clear()
	for known_uid in _migration_known_uids:
		_game_roster_uids[str(known_uid)] = true ## düşmüş oyuncular da (yeni host'a) geri katılabilsin
	_roster_order = [local_player_uid]
	for e in cands:
		var uid: String = str((e as Dictionary).get("uid", ""))
		_game_roster_uids[uid] = true
		if uid != local_player_uid:
			_roster_order.append(uid)
	_rejoin_snapshots.clear()
	_begin_awaiting_return(cands, online) ## _life_by_uid devirde yakalandı (_capture_migration_resume), SİLİNMEZ
	_game_peers = {1: true}
	_main_ready_peers.clear()
	_ready_roster = []
	_ready_roster_known = false
	_chest_turn_last_peer = 0
	_is_game_in_progress = true
	_is_rejoining_midgame = true ## yükleme ekranı diğerlerini beklemesin
	_catchup_requested = false
	migration_handover = {"migrated": true, "spawner": host_handover.get("spawner", {}), "atmosphere": _last_atmosphere_state.duplicate(true)}
	_migration = {}
	_admitted.clear()
	_auth_nonce.clear()
	if online:
		EosOnline.host_lobby_async(local_player_name, room_max_players, room_name, not room_password.is_empty(), GameManager.selected_map) ## arkada: yeni oda ilanı (geri katılacaklar listede görsün)
		_sync_online_lobby_state()
	else:
		_start_lan_beacon(_migration_port)
	## Koşuyu kendi durumumla yeniden aç: geri katılım akışının host için aynısı.
	get_tree().paused = false
	GameManager.run_record_suppressed = true ## eski Main koşuyu kayda 'bitti' diye yazmasın
	GameManager.reset()
	GameManager.set_run_character(local_char_id)
	_apply_rejoin_game_state() ## karakterden SONRA (madde 872); peer'im artık 1: kalbim bu anahtara yazılır
	_apply_migration_resume_gm()
	_last_host_msg_msec = Time.get_ticks_msec()
	host_migration_state.emit("Yeni host sensin! Oyun yeniden kuruluyor...", true)
	lobby_updated.emit()
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


## Devir olmadı: eski davranış (ana menüye dön).
func _abort_migration(reason: String) -> void:
	_net_log("HOST DEVRİ İPTAL: %s" % reason)
	_migration = {}
	_pending_rejoin = {}
	_migration_resume_gm = {}
	get_tree().paused = false
	_clear_peer_state()
	connection_status_changed.emit(Loc.t("Host ayrıldı ve yeni host kurulamadı (%s).") % reason)
	host_migration_state.emit("", true)
	host_left_game.emit()


## Yeni host'un Main'i devir paketini okur (peek: birden çok düğüm okuyabilir; temizlik notify_main_ready_for_catchup'ta).
func peek_migration_handover() -> Dictionary:
	return migration_handover


## ---------- GERİ KATILIM (oyundan düşen oyuncu, kaldığı haliyle) ----------
## Kural (kullanıcı isteği 2026-10-04): başlamış bir oyuna DIŞARIDAN yeni biri giremez; yalnızca o oyunda olup düşen (kimliği oyun
## başlarken host'a kayıtlı) oyuncu geri girebilir ve istemcinin periyodik gönderdiği anlık görüntüyle (seviye kartları, evrimler,
## silahlar, eşyalar, can...) kaldığı yerden devam eder. Host: kimlik listesi + son anlık görüntüler; istemci: kendi durumunu gönderir.
var _peer_uid: Dictionary = {} ## host: peer_id -> kalıcı kimlik
var _game_roster_uids: Dictionary = {} ## host: bu oyunun başında içinde olanların kimlikleri (düşenler dahil, oyun bitene kadar)
var _rejoin_snapshots: Dictionary = {} ## host: kimlik -> son anlık görüntü (player.gd get_rejoin_snapshot)
var _join_blocked_by_game: bool = false ## istemci: oda oyunda ve ben bu oyunun oyuncusu değilim
var _denied_by_game: bool = false ## istemci: host yabancıyı attıktan sonra "bağlantı koptu" yerine asıl nedeni göster
var _pending_rejoin: Dictionary = {} ## istemci: host'tan gelen, Main hazır olunca uygulanacak anlık görüntü
var _last_reported_snapshot_hash: int = 0
var _last_report_msec: int = 0


## ---------- YAŞAM DURUMU (madde 872) ----------
## Kalp, ölü / yerde olma ve kalp yenilenme sayacı host'ta peer id ile tutulur; geri katılan YENİ peer id alır. Host ayrılanınkini kalıcı
## kimlikle saklar (sıra listesiyle herkese de gider), geri girince yeni id'ye yazar. Devirde her istemci reset()'ten önce herkesinkini
## kendi aynasından / kuklalardan yakalar. İstemciden gelen anlık görüntüye GÜVENİLMEZ (bayat olabilir, ölüp hemen çıkmak diriltmesin).
const LIFE_ALIVE := "alive"
const LIFE_DOWNED := "downed"
const LIFE_DEAD := "dead"
var _life_by_uid: Dictionary = {} ## uid -> {"hearts", "state", "regen" (kalan sn, -1 yok), "peak"}
var _awaiting_return: Dictionary = {} ## yeni host: devirde beklenen, ölü OLMAYAN oyuncular (uid -> true)
var _awaiting_return_until_msec: int = 0


func _clear_life_states() -> void:
	_life_by_uid.clear()
	_awaiting_return.clear()


## peer_id'nin şu anki durumu. is_me: bu makinenin oyuncusu. Sahnede düğümü yoksa (henüz yükleniyor) `fallback_state` geçerli.
func _capture_life(peer_id: int, is_me: bool, fallback_state: String = LIFE_ALIVE) -> Dictionary:
	var node: Node = null
	if is_me:
		node = get_tree().get_first_node_in_group("player")
	else:
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and int(rp.get("peer_id")) == peer_id:
				node = rp
				break
	var state: String = fallback_state if node == null else LIFE_ALIVE
	if node != null and node.get("is_downed") == true:
		state = LIFE_DOWNED ## yerdeki oyuncuda is_dead de true olabilir: önce bu bakılır
	elif _confirmed_dead_peers.has(peer_id) or (node != null and node.get("is_dead") == true):
		state = LIFE_DEAD
	## get_peer_revives KULLANILMAZ: devirde bağlantı kopmuşken kendi peer id'm sorulamaz.
	var base: int = GameManager.max_revives if is_me else GameManager.MetaUpgradesScript.BASE_REVIVES
	return {"hearts": int(GameManager.peer_revives.get(peer_id, base)), "state": state,
		"regen": float(GameManager._revive_regen_left.get(peer_id, -1.0)), "peak": int(GameManager._revive_peak.get(peer_id, 0))}


## Host: oyundaki bir oyuncu ayrılırken. Main'ini kurmadan (yükleme ekranında) tekrar kopan geri katılanın saklı durumu korunur.
func _stash_leaver_life(peer_id: int) -> void:
	if not is_host or not _is_game_in_progress or not _game_peers.has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if uid == "" or not _game_roster_uids.has(uid):
		return
	if _life_by_uid.has(uid) and not _main_ready_peers.has(peer_id):
		return
	_life_by_uid[uid] = _capture_life(peer_id, false)


## Host: geri katılanın saklı kalp / ölü durumunu yeni peer id'sine yazar ve herkese bildirir.
func _host_apply_life(peer_id: int, uid: String) -> void:
	_awaiting_return.erase(uid)
	var life: Dictionary = _life_by_uid.get(uid, {})
	if life.is_empty():
		return
	if str(life.get("state", LIFE_ALIVE)) == LIFE_DEAD:
		_confirmed_dead_peers[peer_id] = true ## yüklenirken diğerleri ölürse oyun onu beklemesin; dirilirse kendisi bildirir
	if int(life.get("peak", 0)) > 0:
		GameManager._revive_peak[peer_id] = int(life["peak"])
	GameManager.apply_revive_regen_sync(peer_id, float(life.get("regen", -1.0)))
	sync_revive_consumed.rpc(peer_id, int(life.get("hearts", GameManager.MetaUpgradesScript.BASE_REVIVES)))


## Yeni host: eski sıra listesindeki ölü olmayanlar geri bağlanana (ya da devir süresi dolana) kadar "herkes öldü" kararı verilmez.
func _begin_awaiting_return(cands: Array, online: bool) -> void:
	_awaiting_return.clear()
	for e in cands:
		var uid: String = str((e as Dictionary).get("uid", ""))
		if uid != "" and uid != local_player_uid and str((_life_by_uid.get(uid, {}) as Dictionary).get("state", LIFE_ALIVE)) != LIFE_DEAD:
			_awaiting_return[uid] = true
	if _awaiting_return.is_empty():
		return
	var wait: float = HostMigrationScript.TOTAL_TIMEOUT_ONLINE_SEC if online else HostMigrationScript.TOTAL_TIMEOUT_SEC
	_awaiting_return_until_msec = Time.get_ticks_msec() + int(wait * 1000.0)
	get_tree().create_timer(wait + 0.1).timeout.connect(_on_awaiting_return_expired)


func _is_awaiting_return() -> bool:
	return not _awaiting_return.is_empty() and Time.get_ticks_msec() < _awaiting_return_until_msec


func _on_awaiting_return_expired() -> void:
	_awaiting_return.clear()
	_check_all_players_dead()


@rpc("any_peer", "reliable")
func _rpc_register_uid(uid: String, eos_id: String = "", proof: String = "") -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		return
	uid = uid.left(64)
	eos_id = eos_id.left(128)
	## KİMLİK KANITI (madde 613): uid herkese görünür, kanıt yalnız sahibinde. İlk kayıtta doğrulayıcı öğrenilir; sonraki aynı-uid kayıtları
	## (yeniden bağlanma / başkasının taklidi) AYNI kanıtı vermek zorunda - yoksa REDDEDİLİR ve gerçek sahibe/anlık görüntüsüne dokunulmaz.
	if uid != "":
		var expected: String = _expected_verifier(uid)
		if not identity_proof_ok(proof, expected):
			_net_log("kimlik REDDEDİLDİ: peer %d uid %s... kanıt %s" % [sender_id, uid.left(6), "yok" if proof.length() != 64 else "uyuşmuyor"])
			_reject_peer(sender_id, REJECT_IDENTITY)
			return
		if expected == "":
			_uid_verifier[uid] = proof.sha256_text()
	## Aynı oyuncu (kimlik) yeni bir peer id ile geri bağlandı: Epic'in kopma bildirimi geç gelebilir, eski kayıt (hayalet) kalmasın.
	if uid != "":
		for old_id in _peer_uid.keys():
			if int(old_id) != sender_id and str(_peer_uid[old_id]) == uid:
				_net_log("aynı kimlikle yeni bağlantı: eski peer %d temizleniyor (yeni %d)" % [int(old_id), sender_id])
				_stash_leaver_life(int(old_id)) ## kimlik silinmeden önce (madde 872)
				_peer_uid.erase(old_id)
				if _peer != null and multiplayer.get_peers().has(int(old_id)):
					_peer.disconnect_peer(int(old_id))
				elif lobby_players.has(int(old_id)) or _game_peers.has(int(old_id)):
					_on_peer_disconnected(int(old_id))
	_peer_uid[sender_id] = uid
	if eos_id != "":
		_peer_eos[sender_id] = eos_id
	if _is_game_in_progress:
		var allowed: bool = _game_roster_uids.has(uid)
		_rpc_game_in_progress_state.rpc_id(sender_id, true, allowed)
		if not allowed:
			_kick_stranger_later(sender_id)


## Başlamış bir odaya DIŞARIDAN bağlanan (oyunun oyuncusu olmayan) peer'e "Bu oyun başlamış" mesajı gittikten kısa süre sonra bağlantısı
## kesilir (2026-10-08): eskiden hayalet olarak lobide kalıyor, oda doluluğunu/oyuncu sayısını şişiriyor ve herkese açık Epic odasında
## yabancıya sürekli RPC yolu açık kalıyordu. Mesajın ulaşması için kısa bir gecikme; geri katılabilen biri (kimlik kayıtlı) atılmaz.
const STRANGER_KICK_DELAY := 2.0


func _kick_stranger_later(peer_id: int) -> void:
	await get_tree().create_timer(STRANGER_KICK_DELAY).timeout
	if not is_host or _peer == null or not multiplayer.get_peers().has(peer_id):
		return
	var uid: String = str(_peer_uid.get(peer_id, ""))
	if _is_game_in_progress and not _game_roster_uids.has(uid):
		_peer.disconnect_peer(peer_id)


## Host -> bağlanan peer: oda zaten oyunda. allowed = bu oyunun oyuncusuydun (düşmüştün) -> "HAZIRIM" oyuna sokar; değilse giremezsin.
@rpc("any_peer", "reliable")
func _rpc_game_in_progress_state(in_progress: bool, allowed: bool) -> void:
	var sender_id: int = multiplayer.get_remote_sender_id()
	if is_host or (sender_id != 0 and sender_id != _host_peer_id()):
		return
	_is_game_in_progress = in_progress and allowed
	_join_blocked_by_game = in_progress and not allowed
	_denied_by_game = _join_blocked_by_game
	lobby_updated.emit()
	if _join_blocked_by_game:
		if not _migration.is_empty():
			_migration_next_candidate() ## bu aday beni tanımıyor (yeni host'un listesinde değilim): sıradakini dene
			return
		connection_status_changed.emit("Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	if not _migration.is_empty() and _is_game_in_progress:
		set_local_ready(true) ## devir: otomatik HAZIR -> request_join_in_progress_game (aşağıdaki akış)
		return
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if _is_game_in_progress and not _is_rejoining_midgame and lobby_players.get(my_id, {}).get("is_ready", false):
		request_join_in_progress_game.rpc_id(_host_peer_id())


## Lobi arayüzü için: bu oda oyunda ve BEN geri katılabilirim (düğme "OYUNA KATIL" yazsın).
func is_room_game_in_progress() -> bool:
	return _is_game_in_progress and not is_host


## Lobi arayüzü için: oda oyunda ve ben bu oyunun oyuncusu değilim (düğme kapalı, "OYUN BAŞLAMIŞ").
func is_join_blocked_by_game() -> bool:
	return _join_blocked_by_game and not is_host


@rpc("any_peer", "reliable")
func _rpc_join_denied(message: String) -> void:
	if not _from_host():
		return
	if is_host:
		return
	_join_blocked_by_game = true
	connection_status_changed.emit(message)
	set_local_ready(false)
	lobby_updated.emit()


## İstemci -> host: kendi durumumun anlık görüntüsü (Main'den periyodik, değişince). Host kimliğime göre saklar.
func report_rejoin_snapshot(snapshot: Dictionary) -> void:
	if not is_multiplayer_active or is_host or snapshot.is_empty() or not multiplayer.has_multiplayer_peer():
		return
	var h: int = rejoin_snapshot_signature(snapshot)
	var now: int = Time.get_ticks_msec()
	if h == _last_reported_snapshot_hash and now - _last_report_msec < REJOIN_REPORT_REFRESH_MSEC:
		return
	_last_reported_snapshot_hash = h
	_last_report_msec = now
	_rpc_report_rejoin_snapshot.rpc_id(_host_peer_id(), snapshot)


## Anlık görüntü yeniden gönderilir: donanım/kart/evrim gibi KALICI parçası değişince (en çok 6 sn'de bir kontrol, bkz. main.gd) ya da
## bu süre dolunca (konum/can/altın bayatlamasın). 2026-10-05: eskiden hash tüm sözlüğü kapsıyordu; konum/can/altın/öldürme her
## saniye değiştiği için "değişmedi" kuralı hiç işlemiyor, ~4 KB'lık güvenilir RPC (Epic'te ~4 paket) her 6 sn'de gidiyordu.
const REJOIN_REPORT_REFRESH_MSEC := 30000
const REJOIN_VOLATILE_KEYS: Array[String] = ["pos", "hp", "shield", "indoors", "dmg_dealt", "dmg_taken"]
const REJOIN_VOLATILE_GM_KEYS: Array[String] = ["gold", "run_kills"]


## Anlık görüntünün "kalıcı içerik" imzası: sürekli değişen alanlar (konum, can, kalkan, altın, öldürme sayısı) hariç.
static func rejoin_snapshot_signature(snapshot: Dictionary) -> int:
	var stable: Dictionary = snapshot.duplicate()
	for k in REJOIN_VOLATILE_KEYS:
		stable.erase(k)
	if stable.get("gm") is Dictionary:
		var gm: Dictionary = (stable["gm"] as Dictionary).duplicate()
		for k in REJOIN_VOLATILE_GM_KEYS:
			gm.erase(k)
		stable["gm"] = gm
	return hash(stable)


@rpc("any_peer", "reliable")
func _rpc_report_rejoin_snapshot(snapshot: Dictionary) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var uid: String = str(_peer_uid.get(multiplayer.get_remote_sender_id(), ""))
	if uid != "" and _game_roster_uids.has(uid):
		_rejoin_snapshots[uid] = snapshot


## Host -> geri katılan: kaydedilmiş durum + güncel takım ilerlemesi. Katılma RPC'sinden ÖNCE gelir (aynı güvenilir kanal, sıralı):
## GameManager kısmı hemen (Player kurulmadan önce), oyuncu kısmı Main hazır olunca (main.gd) uygulanır.
@rpc("any_peer", "reliable")
func _rpc_receive_rejoin_snapshot(snapshot: Dictionary, team_level: int, team_xp: float, team_xp_needed: float, life: Dictionary = {}) -> void:
	if is_host or multiplayer.get_remote_sender_id() != _host_peer_id():
		return
	## Host devri: yeni host'un bu oyuncuya dair kaydı yok (boş gelir) - devirde yakaladığım KENDİ görüntümü koru, takım ilerlemesini
	## ve host'un bildirdiği yaşam durumunu (madde 872) al.
	if snapshot.is_empty() and not _pending_rejoin.is_empty():
		_pending_rejoin["team_level"] = team_level
		_pending_rejoin["team_xp"] = team_xp
		_pending_rejoin["team_xp_needed"] = team_xp_needed
		if not life.is_empty():
			_pending_rejoin["life"] = life
		return
	_pending_rejoin = {"snap": snapshot, "team_level": team_level, "team_xp": team_xp, "team_xp_needed": team_xp_needed, "life": life}


func has_pending_rejoin() -> bool:
	return not _pending_rejoin.is_empty()


func take_pending_rejoin() -> Dictionary:
	var out: Dictionary = _pending_rejoin
	_pending_rejoin = {}
	return out


## Geri katılan istemcide GameManager kısmını (altın, silahlar, eşyalar, kalkan/efsun durumu) ve takım ilerlemesini Player kurulmadan
## ÖNCE yazar: Player._ready owned_weapons'tan silahlarını kendisi kurar. Takım seviyesi SESSİZCE atanır (set_team_xp_state seviye
## atlama ekranlarını tetiklerdi) - seviye kazanımları oyuncu kısmında (player.gd restore_from_rejoin_snapshot) uygulanır.
func _apply_rejoin_game_state() -> void:
	if _pending_rejoin.is_empty():
		return
	GameManager.team_level = int(_pending_rejoin.get("team_level", 1))
	GameManager.team_xp = float(_pending_rejoin.get("team_xp", 0.0))
	GameManager.team_xp_needed = float(_pending_rejoin.get("team_xp_needed", GameManager.team_xp_needed))
	GameManager.team_xp_changed.emit(GameManager.team_xp, GameManager.team_xp_needed)
	var gm_state: Dictionary = (_pending_rejoin.get("snap", {}) as Dictionary).get("gm", {})
	GameManager.restore_run_state(gm_state)
	## Kalplerim (HUD Main kurulurken buradan okur). Ölü / yerde olma Main hazır olunca uygulanır (main.gd _restore_rejoined_player).
	var life: Dictionary = _pending_rejoin.get("life", {})
	if not life.is_empty():
		var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
		GameManager.peer_revives[my_id] = int(life.get("hearts", GameManager.max_revives))
		GameManager.apply_revive_regen_sync(my_id, float(life.get("regen", -1.0)))


## Client tarafı: lobide (oyun zaten başlamışken) "HAZIRIM"a basınca çağrılır
## (bkz. set_local_ready). Host'a "beni de oyuna al" isteği gönderir.
@rpc("any_peer", "reliable")
func request_join_in_progress_game() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		return
	## Sadece bu oyunun oyuncusu (kimliği oyun başında kayıtlı) geri girebilir - dışarıdan yeni biri giremez.
	var uid: String = str(_peer_uid.get(sender_id, ""))
	if uid == "" or not _game_roster_uids.has(uid):
		_rpc_join_denied.rpc_id(sender_id, "Bu oyun başlamış - sadece oyundan düşen oyuncular geri katılabilir.")
		return
	_game_peers[sender_id] = true
	_publish_migration_roster()
	var rejoin_xp: Array = [GameManager.team_level, GameManager.team_xp, GameManager.team_xp_needed]
	var pvp_xp_node: Node = get_node_or_null("PvpNet")
	if pvp_xp_node != null:
		var pvp_xp: Array = pvp_xp_node.xp_triplet_for(sender_id) ## 2v2: geri katılanın TAKIMININ seviyesi (madde 617)
		if not pvp_xp.is_empty():
			rejoin_xp = pvp_xp
	_host_apply_life(sender_id, uid)
	_rpc_receive_rejoin_snapshot.rpc_id(sender_id, _rejoin_snapshots.get(uid, {}), rejoin_xp[0], rejoin_xp[1], rejoin_xp[2], _life_by_uid.get(uid, {}))
	_rpc_join_in_progress_game.rpc_id(sender_id, GameManager.selected_map)
	## Diğerlerinin kalpleri: katılma RPC'sinden SONRA (istemcideki reset() aynayı siler). Sonra host olursa bunlardan yakalar.
	for pid in _game_peers:
		if int(pid) != sender_id and GameManager.peer_revives.has(int(pid)):
			sync_revive_consumed.rpc_id(sender_id, int(pid), int(GameManager.peer_revives[int(pid)]))
	## "Yakalama" gönderimi (hayattaki yaratıklar, atmosfer, satıcı) BURADA DEĞİL: istemci bu anda daha yükleme ekranına
	## geçiyor, Main yok - paketler "Node not found: Main/EnemySpawner" ile boşa gidiyordu (2026-10-04, iki süreçli testte
	## görüldü: host'ta 8 yaratık, geç katılanda 0). İstemci Main'i kurunca notify_main_ready_for_catchup ile ister.


## Main sahnesi hazır olunca (main.gd _ready sonu) HERKES çağırır. İstemci host'a "Main'im kurulu, bana sık yayınları gönderebilirsin"
## der (bkz. game_ready_peers); geç katılansa ayrıca yakalama gönderimini ister. Host kendi kaydını yerelde tutar.
func notify_main_ready_for_catchup() -> void:
	if not is_multiplayer_active or not multiplayer.has_multiplayer_peer():
		return
	if is_host:
		_main_ready_peers[multiplayer.get_unique_id()] = true
		_publish_ready_roster()
		migration_handover = {} ## Main'in tüm düğümleri _ready'de okudu (bu çağrı ertelenmiş)
		return
	_rpc_main_ready.rpc_id(_host_peer_id(), _is_rejoining_midgame)
	if _is_rejoining_midgame and not _catchup_requested:
		_catchup_requested = true
		request_game_catchup.rpc_id(_host_peer_id())


@rpc("any_peer", "reliable")
func _rpc_main_ready(rejoining: bool) -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0 or not _game_peers.has(sender_id):
		return
	_main_ready_peers[sender_id] = true
	_publish_ready_roster()
	## Normal başlangıçta bile bu peer'in Main'i host'unkinden sonra kurulmuş olabilir: o aralıkta doğan yaratıklar/düşen drop'lar ona
	## GİTMEDİ (artık hazır olmayan peer'e yayın yok) - yakalama gönderimi aynı yolla. Geri katılan ayrıca request_game_catchup ister.
	if not rejoining and GameManager.game_time > 1.0:
		peer_needs_game_catchup.emit(sender_id)
		_send_drop_catchup(sender_id)


@rpc("any_peer", "reliable")
func request_game_catchup() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id <= 0 or not _game_peers.has(sender_id):
		return
	_main_ready_peers[sender_id] = true
	_publish_ready_roster()
	## enemy_spawner.gd / atmosphere.gd / traveling_merchant.gd bunu dinleyip bu SPESİFİK oyuncuya mevcut durumu gönderir.
	peer_needs_game_catchup.emit(sender_id)
	_send_drop_catchup(sender_id)


## Yerdeki GERÇEK drop'lar yakalamada eksikti (MP denetimi bulgusu 1): geri katılan, yerde duran XP/altın/yemek/sandık/parçacığı hiç
## göremiyor, host'ta toplanınca da "remove" gelmiyordu. Her drop broadcast_drop'la AYNI alanlarla (tür, konum, miktar/kademe, kimlik,
## gerçek xp) küçük gruplar halinde güvenilir yollanır; istemci aynı kurulumu kullanır (_spawn_visual_drop, kimlik tekrarını yok sayar).
const DROP_CATCHUP_BATCH := 30
const DROP_CATCHUP_GROUPS := ["xp_orbs", "gold_drops", "food_drops", "magnet_drops", "chest_drops", "weapon_shard_drops", "shield_orb_drops"]


func _send_drop_catchup(peer_id: int) -> void:
	var entries: Array = collect_drop_catchup()
	for i in range(0, entries.size(), DROP_CATCHUP_BATCH):
		_rpc_drop_catchup.rpc_id(peer_id, entries.slice(i, i + DROP_CATCHUP_BATCH))


## Host: ağa duyurulmuş (kimlikli) gerçek drop'ların [tür, konum, miktar, kimlik, gerçek_xp] listesi (testler doğrudan çağırır).
func collect_drop_catchup() -> Array:
	var entries: Array = []
	for group_name in DROP_CATCHUP_GROUPS:
		for n: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(n) or n.is_queued_for_deletion() or bool(n.get_meta("network_spawned", false)):
				continue
			var drop_id: int = int(n.get_meta("drop_network_id", 0))
			if drop_id <= 0 or not (n is Node2D):
				continue
			var kind: String = ""
			var amount: int = 0
			var real_xp: float = -1.0
			match group_name:
				"xp_orbs":
					kind = "xp"
					amount = int(n.get("xp_tier"))
					real_xp = float(n.get("xp_value"))
				"gold_drops":
					kind = "gold"
					amount = int(n.get("amount"))
				"food_drops":
					kind = "food"
					amount = int(n.get("tier"))
				"magnet_drops":
					kind = "magnet"
				"chest_drops":
					kind = "elite_chest" if n.get("is_elite") == true else "chest"
					amount = int(n.get("chest_tier"))
				"weapon_shard_drops":
					kind = "weapon_shard"
					amount = int(n.get("amount"))
				"shield_orb_drops":
					kind = "shield_orb"
					amount = int(n.get("tier"))
			if kind != "":
				entries.append([kind, (n as Node2D).global_position, amount, drop_id, real_xp])
	return entries


@rpc("any_peer", "call_remote", "reliable")
func _rpc_drop_catchup(entries: Array) -> void:
	if not _from_host():
		return
	for e in entries:
		if e is Array and (e as Array).size() >= 5:
			_spawn_visual_drop(str(e[0]), e[1] as Vector2, int(e[2]), int(e[3]), float(e[4]))


# =============================================================================
# MULTIPLAYER SENKRONİZASYON — Eksiklerin kapatılması
# =============================================================================

## Düşman mermi broadcast: host bir düşman mermi spawn ettiğinde client'lara
## görsel kopya gönderir (hasarsız). Client'lar böylece düşman ateşini görür.
@rpc("any_peer", "call_remote", "unreliable")
## style = mermi görseli (lich_soul_flame.gd STYLE_*: 0 küre, 1/2 lich Ruh Alevi büyü/normal; madde 280, lobi-9).
## DÜZELTME (madde 280): kopya eskiden ÖNCE sahneye ekleniyor, yön/renk SONRA atanıyordu - _ready görseli varsayılan turuncu + sağa
## dönük izle kuruyordu (diğer oyuncuda Lich/Röntgen/Demon mermileri hep turuncu görünüyordu). Artık her alan add_child'dan ÖNCE.
func broadcast_enemy_projectile(spawn_pos: Vector2, direction: Vector2, is_homing: bool, proj_tint: Color, enemy_net_id: int, style: int = 0) -> void:
	if not _from_host():
		return
	var proj_scene: PackedScene = load("res://scenes/enemy_projectile.tscn") as PackedScene
	if not proj_scene or get_tree().current_scene == null:
		return
	var proj: Node2D = proj_scene.instantiate() as Node2D
	if "direction" in proj:
		proj.direction = direction
	if "homing" in proj:
		proj.homing = is_homing
	if "tint" in proj:
		proj.tint = proj_tint
	if "style" in proj:
		proj.style = style
	# Görsel kopya — hasar vermez
	proj.set_meta("network_spawned", true)
	proj.position = spawn_pos ## sahneye girmeden (fizik interpolasyonu orijinden kaymasın); kök dünya orijininde değilse aşağıda düzelir
	get_tree().current_scene.add_child(proj)
	proj.global_position = spawn_pos
	# Kaynak düşmanı bulup bağla (görsel amaçlı)
	if enemy_net_id > 0 and "source" in proj:
		var src: Node = find_enemy_by_net_id(enemy_net_id)
		if src:
			proj.source = src


## Client drop toplama isteği: client bir drop'un üzerine yürüdüğünde
## host'a "ben şu drop'u topladım" der. Host gerçek drop'u bulup işler.
@rpc("any_peer", "call_remote", "reliable")
func request_drop_pickup(drop_network_id: int, drop_type: String) -> void:
	## Kullanıcı bildirimi: "topladıkları şeyler kaybolmuyor, üstlerinde
	## birikiyor (exp, altın v.s) ve bu sadece diğer oyunculara görünüyor" -
	## kök neden: bu fonksiyon host'un ağacı DURAKLATILMIŞKEN (level-up
	## ekranı, duraklatma menüsü, dükkan/sandık menüsü) sessizce hiçbir şey
	## yapmadan geri dönüyordu. Toplayan client kendi görsel kopyasını ANINDA
	## ve koşulsuz sildiği için onun ekranı temiz kalıyor, ama host'un GERÇEK
	## drop'u (ve dolayısıyla diğer client'ların görsel kopyaları) hiç
	## silinmiyor, mıknatıslanmaya devam edip toplayanın üzerine sonsuza kadar
	## yığılıyordu. Toplama muhasebesinin (xp/altın toplamı, node silme)
	## fizik/duraklama durumuna bağımlı olmasına gerek yok - sadece host
	## kontrolü yeterli.
	if not is_host or _from_unadmitted_peer():
		return
	# Host kendi _visual_drops'unda gerçek drop'u arar (host da visual kopya tutar)
	# ama asıl drop enemy.gd tarafından spawn edilmiş gerçek drop'tur.
	# Host üzerinde gerçek drop'lar gruplara kayıtlıdır.
	var real_drop: Node = null
	match drop_type:
		"xp":
			for orb: Node in get_tree().get_nodes_in_group("xp_orbs"):
				if is_instance_valid(orb) and int(orb.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = orb
					break
		"gold":
			for g: Node in get_tree().get_nodes_in_group("gold_drops"):
				if is_instance_valid(g) and int(g.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = g
					break
		"food":
			for f: Node in get_tree().get_nodes_in_group("food_drops"):
				if is_instance_valid(f) and int(f.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = f
					break
		"magnet":
			for m: Node in get_tree().get_nodes_in_group("magnet_drops"):
				if is_instance_valid(m) and int(m.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = m
					break
		"chest":
			for c: Node in get_tree().get_nodes_in_group("chest_drops"):
				if is_instance_valid(c) and int(c.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = c
					break
		"weapon_shard":
			for ws: Node in get_tree().get_nodes_in_group("weapon_shard_drops"):
				if is_instance_valid(ws) and int(ws.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = ws
					break
		"shield_orb":
			for so: Node in get_tree().get_nodes_in_group("shield_orb_drops"):
				if is_instance_valid(so) and int(so.get_meta("drop_network_id", -1)) == drop_network_id:
					real_drop = so
					break
	
	if real_drop and is_instance_valid(real_drop):
		## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu): burada eskiden
		## "bu zaten alındı mı" diye bir işaret YOKTU. queue_free() deferred
		## olduğu için düğüm o an hâlâ grubun üyesi kalıyor - iki oyuncu aynı
		## yığına (özellikle aynı anda toplanan bir sandığa/altına) neredeyse
		## aynı anda basarsa, host'un aynı ağ karesinde işlediği iki
		## request_drop_pickup çağrısı da AYNI hâlâ-canlı düğümü bulup ödülü
		## İKİ KERE veriyordu. Artık herhangi bir ödül mantığı çalışmadan ÖNCE,
		## senkron olarak "alındı" işaretleniyor - ikinci istek burada durur.
		if real_drop.get_meta("claimed", false):
			return
		real_drop.set_meta("claimed", true)
		var sender_id: int = multiplayer.get_remote_sender_id()
		match drop_type:
			"food":
				# Yemek: host drop'u işler ve iyileşmeyi istek atan client'a senkronize eder
				## Yemek can yüzdesi yiyenin MAKSİMUM canına göre (bkz. food_drop.gd FOOD_TIER_HEAL_PERCENT): yiyen host'un kendisiyse
				## kendi max_health'i, uzak bir istemciyse host'taki kuklasının (state kanalından gelen) max_health'i.
				var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
				var eater_is_host: bool = sender_id == local_id or sender_id == 0
				var eater: Node = get_tree().get_first_node_in_group("player") if eater_is_host else _find_remote_player(sender_id)
				var eater_max: float = float(eater.max_health) if (eater != null and "max_health" in eater) else 100.0
				var heal_amount: float = real_drop.get_heal_amount(eater_max) if real_drop.has_method("get_heal_amount") else 0.16 * eater_max
				if eater_is_host:
					if eater and eater.has_method("heal"):
						eater.heal(heal_amount)
				else:
					sync_food_heal.rpc(heal_amount, sender_id) ## uzaktaki oyuncuya heal sync gönder
				real_drop.queue_free()
			"shield_orb":
				## Kalkan orbu: yüzde toplayanın AZAMİ kalkanına göre (bkz. shield_orb_drop.gd). Toplayan host'un kendisiyse doğrudan,
				## uzak bir istemciyse host'taki kuklasının (state kanalından gelen) item_shield_max'i üzerinden hesaplanıp ona yollanır.
				var orb_local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
				if sender_id == orb_local_id or sender_id == 0:
					if real_drop.has_method("apply_to_local_player"):
						real_drop.apply_to_local_player(get_tree().get_first_node_in_group("player"))
				else:
					var orb_puppet: Node = _find_remote_player(sender_id)
					var orb_max: float = float(orb_puppet.item_shield_max) if (orb_puppet != null and "item_shield_max" in orb_puppet) else 0.0
					var orb_amount: float = real_drop.get_shield_amount(orb_max) if real_drop.has_method("get_shield_amount") else 0.0
					if orb_amount > 0.0:
						sync_ally_shield_heal.rpc(sender_id, orb_amount)
				real_drop.queue_free()
			"magnet":
				## #32 DÜZELTME (kullanıcı bildirimi: "Mıknatısla çekilen
				## objeler her zaman mıknatısı tutana gitmeli"): bu istek,
				## mıknatısı GERÇEKTEN toplayan client'ın (sender_id) kendi
				## görsel kopyasından geliyor - yani hedef oyuncu tam olarak
				## sender_id. Eskiden buradan sync_magnet_pickup.rpc() hedefsiz
				## (-1) çağrılıyordu, bu da her istemcide objelerin "an
				## itibarıyla en yakın oyuncu"ya gitmesine yol açıyordu.
				## AYRICA: "call_remote" modundaki bu RPC host'ta YEREL
				## ÇALIŞMAZ, bu yüzden host'un kendi GERÇEK (yetkili) xp/altın
				## objeleri hiç mıknatıslanmıyordu - şimdi host'ta da
				## doğrudan call_group ile tetikleniyor.
				get_tree().call_group("xp_orbs", "attract_to_player", sender_id)
				get_tree().call_group("gold_drops", "attract_to_player", sender_id)
				sync_magnet_pickup.rpc(sender_id)
				real_drop.queue_free()
			"chest":
				# Sandık: istek atan oyuncu için aç
				var sender_player: Node = _find_player_by_peer_id(sender_id)
				if sender_player and is_instance_valid(sender_player):
					if real_drop.has_method("_open_for_player"):
						real_drop._open_for_player(sender_player)
					elif real_drop.has_method("_on_body_entered"):
						real_drop._on_body_entered(sender_player)
			"xp":
				## Ortak EXP: Host doğrudan GameManager'ın ortak havuzuna ekler ve herkese yayınlar
				if "merged_count" in real_drop:
					grant_orb_extra(sender_id, int(real_drop.merged_count) - 1) ## birleşen küre: küre başına eşya etkileri (bkz. drop_merge.gd)
				if "xp_value" in real_drop:
					## Tecrübe Kazanımı: toplayan oyuncunun bonusu (bkz. xp_orb.gd xp_gain_mult_for).
					var xp_local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
					var xp_collector: Node = get_tree().get_first_node_in_group("player") if (sender_id == xp_local_id or sender_id == 0) else _find_remote_player(sender_id)
					var xp_mult: float = real_drop.gain_mult_for(xp_collector) if real_drop.has_method("gain_mult_for") else 1.0 ## Toplayıcı çekişinde bonus yok (madde 625)
					host_collect_xp(real_drop.xp_value * xp_mult, sender_id if sender_id > 0 else xp_local_id)
				real_drop.queue_free()
			_:
				# Gold: host tarafında normal toplama işle
				if real_drop.has_method("_on_body_entered"):
					var sender_player: Node = _find_player_by_peer_id(sender_id)
					if sender_player and is_instance_valid(sender_player):
						real_drop._on_body_entered(sender_player)
				elif real_drop.has_method("_collect"):
					real_drop._collect()
	# Görsel kopyayı tüm client'larda temizle (batch ile)
	queue_remove_drop(drop_network_id)


## Birleşen XP küresi (bkz. drop_merge.gd) toplanınca toplayanın küre başına tetiklenen eşya etkileri (Ruhların Akışı, XP can şansı)
## `extra` kez daha işlenir. Toplayan host'sa doğrudan, uzak bir istemciyse ona RPC ile (SADECE extra > 0 iken gider).
func grant_orb_extra(collector_peer_id: int, extra: int) -> void:
	if extra <= 0:
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if collector_peer_id <= 0 or collector_peer_id == local_id:
		var lp: Node = get_tree().get_first_node_in_group("player")
		if lp != null and lp.has_method("on_xp_collected_extra"):
			lp.on_xp_collected_extra(extra)
	elif is_host:
		sync_orb_extra.rpc_id(collector_peer_id, extra)


@rpc("any_peer", "call_remote", "reliable")
func sync_orb_extra(extra: int) -> void:
	if not _from_host():
		return
	var lp: Node = get_tree().get_first_node_in_group("player")
	if lp != null and lp.has_method("on_xp_collected_extra"):
		lp.on_xp_collected_extra(clampi(extra, 0, 64))


## Yemek iyileştirmesi senkronizasyonu: bir oyuncu yemek topladığında
## iyileşme miktarı tüm peer'lere iletilir.
@rpc("any_peer", "call_remote", "reliable")
func sync_food_heal(heal_amount: float, target_peer_id: int) -> void:
	if not _from_host():
		return
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if local_id != target_peer_id:
		return
	var local_player: Node = get_tree().get_first_node_in_group("player")
	if local_player and local_player.has_method("heal"):
		local_player.heal(heal_amount)


## Mıknatıs senkronizasyonu: bir oyuncu mıknatıs topladığında
## tüm client'larda mıknatıs efekti tetiklenir.
## #32 DÜZELTME: artık hangi oyuncunun mıknatısı gerçekten aldığı
## (target_peer_id) da iletiliyor - xp_orb.gd/gold_drop.gd bu id ile
## objelerin HER ZAMAN o SPESİFİK oyuncuya gitmesini sağlıyor, eskisi gibi
## "an itibarıyla en yakın oyuncu"ya değil (bkz. attract_to_player).
@rpc("any_peer", "call_remote", "reliable")
func sync_magnet_pickup(target_peer_id: int = -1) -> void:
	if not _from_host():
		return
	get_tree().call_group("xp_orbs", "attract_to_player", target_peer_id)
	get_tree().call_group("gold_drops", "attract_to_player", target_peer_id)


## ---------------------------------------------------------------- TOPLAYICI ruhani çekişi (madde 625, kurallar scripts/toplayici.gd)
## Host yetkili: host görüşteki (2v2'de kendi takımının) GERÇEK XP kürelerini seçer, kendi kopyalarını çeker, kimlikleri herkese yollar,
## herkes kendi görsel kopyasını aynı oyuncuya çeker (diğer oyuncular da kürelerin uçtuğunu görür). Host ruhani seçimini bilmez -> hile
## koruması sıklık sınırı (çekiş aralığının %80'i): istek atan en fazla Toplayıcı kadar çekebilir.
const ToplayiciScript := preload("res://scripts/toplayici.gd")
const SpiritualForToplayici := preload("res://scripts/spiritual_skills.gd")
var _toplayici_last_msec: Dictionary = {} ## peer -> son çekiş (host)


## Sahibin makinesinden (player.gd _process_toplayici). Tek oyunculu: doğrudan; host: kendisi seçer; istemci: host'a istek.
func toplayici_pull_local(collector: Node2D) -> void:
	if collector == null or not is_instance_valid(collector):
		return
	if not is_multiplayer_active:
		ToplayiciScript.apply(ToplayiciScript.pick(get_tree(), collector.global_position, 0), -1)
		return
	if is_host:
		_toplayici_host_pull(multiplayer.get_unique_id(), collector.global_position)
	else:
		request_toplayici_pull.rpc_id(_host_peer_id())


## Sahibin makinesinden: 2v2'de rakipten hasar alınca çekişi kes.
func toplayici_cancel_local() -> void:
	if not is_multiplayer_active:
		return
	if is_host:
		_toplayici_host_cancel(multiplayer.get_unique_id())
	else:
		request_toplayici_cancel.rpc_id(_host_peer_id())


@rpc("any_peer", "call_remote", "reliable")
func request_toplayici_pull() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var rp: RemotePlayer = _find_remote_player(sender)
	if rp == null or rp.get("is_dead") == true:
		return
	_toplayici_host_pull(sender, rp.global_position)


@rpc("any_peer", "call_remote", "reliable")
func request_toplayici_cancel() -> void:
	if not is_host or _from_unadmitted_peer():
		return
	_toplayici_host_cancel(multiplayer.get_remote_sender_id())


func _toplayici_host_pull(collector_peer: int, center: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	var pvp: bool = GameModeScript.is_pvp()
	var min_gap: int = int(SpiritualForToplayici.toplayici_cooldown(pvp) * 800.0) ## F beklemesinin %80'i (ms)
	if _toplayici_last_msec.has(collector_peer) and now - int(_toplayici_last_msec[collector_peer]) < min_gap:
		return
	_toplayici_last_msec[collector_peer] = now
	var orbs: Array = ToplayiciScript.pick(get_tree(), center, TeamsScript.team_of(collector_peer))
	ToplayiciScript.apply(orbs, collector_peer)
	var ids: PackedInt32Array = ToplayiciScript.ids_of(orbs)
	if not ids.is_empty():
		sync_toplayici_pull.rpc(collector_peer, ids)


func _toplayici_host_cancel(collector_peer: int) -> void:
	if ToplayiciScript.release(get_tree(), collector_peer) > 0:
		sync_toplayici_cancel.rpc(collector_peer)


@rpc("any_peer", "call_remote", "reliable")
func sync_toplayici_pull(collector_peer: int, ids: PackedInt32Array) -> void:
	if not _from_host():
		return
	var orbs: Array = []
	for id in ids:
		var d: Variant = _visual_drops.get(id)
		if d != null and is_instance_valid(d) and (d as Node).is_in_group("xp_orbs"):
			orbs.append(d)
	ToplayiciScript.apply(orbs, collector_peer)


@rpc("any_peer", "call_remote", "reliable")
func sync_toplayici_cancel(collector_peer: int) -> void:
	if not _from_host():
		return
	ToplayiciScript.release(get_tree(), collector_peer)


## Oakley'nin Çiçek yeteneği (bkz. player.gd _try_oakley_flower/scripts/
## oakley_flower.gd) - her istemci çiçeği KENDİ bağımsız kopyası olarak
## oluşturduğu için (bkz. oakley_flower.gd dosya başı notu), biri alınca
## diğer istemcilerdeki kopyaların da kaldırılması gerekiyor. flower_id ile
## "oakley_flowers" grubunda eşleşen TEK kopya kaldırılıyor - network_id
## tabanlı remove_drop/remove_drops_batch ile AYNI desen, sadece anahtar
## sözlük değil grup+String kimlik.
@rpc("any_peer", "call_remote", "reliable")
func broadcast_flower_picked(flower_id: String) -> void:
	for f: Node in get_tree().get_nodes_in_group("oakley_flowers"):
		if is_instance_valid(f) and str(f.get("flower_id")) == flower_id:
			if f.has_method("remove_remotely"):
				f.call("remove_remotely")
			break


## Sandık açma isteği: client bir sandığa yaklaştığında host'a bildirir.
## Host sandığı açar ve itemleri ilgili oyuncuya verir.
@rpc("any_peer", "call_remote", "reliable")
func request_chest_open(drop_network_id: int, player_peer_id: int) -> void:
	if not is_host or get_tree().paused or _from_unadmitted_peer():
		return
	var real_chest: Node = null
	for c: Node in get_tree().get_nodes_in_group("chest_drops"):
		if is_instance_valid(c) and int(c.get_meta("drop_network_id", -1)) == drop_network_id:
			real_chest = c
			break
	if not real_chest or not is_instance_valid(real_chest):
		return
	## HİLE KORUMASI (2026-11-12): oyuncu = gönderen (argümandaki peer id'ye güvenilmez), "claimed" oyuncu doğrulanınca yazılır
	## (sahte id sandığı kalıcı yakamasın).
	var opener_id: int = multiplayer.get_remote_sender_id()
	if opener_id <= 0:
		opener_id = player_peer_id
	var player: Node = _find_player_by_peer_id(opener_id)
	if not player or not is_instance_valid(player):
		return
	## bkz. request_drop_pickup üstündeki aynı "claimed" DÜZELTME notu -
	## burada da aynı çift-ödül yarışı mümkündü.
	if real_chest.get_meta("claimed", false):
		return
	real_chest.set_meta("claimed", true)


	# Sandığı host tarafında aç
	if real_chest.has_method("_open_for_player"):
		real_chest._open_for_player(player)
	# Görsel kopyayı temizle
	remove_drop.rpc(drop_network_id)


## Peer ID'ye göre oyuncu node'unu bulur.
func _find_player_by_peer_id(peer_id: int) -> Node:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	if peer_id == local_id or peer_id == 0:
		return get_tree().get_first_node_in_group("player")
	# Remote player ara
	var main_node: Node = get_tree().current_scene
	if main_node and main_node.has_method("_get_remote_player"):
		return main_node._get_remote_player(peer_id)
	for child: Node in get_tree().current_scene.get_children():
		if child is RemotePlayer and child.peer_id == peer_id:
			return child
	return null

## Başkasının silah sesi (gelen "weapon_sound"; tek ses ya da madde 406 kombo zincirinin bir adımı). Tek yer: mesafe/kısma/kubbe kuralı.
## DÜZELTME (kullanıcı bildirimi: "silahların sesleri çok yüksek ve kafa ağrıtıyor" + "oyuncular uzakken bile diğer oyuncuların silah
## seslerini duyabiliyor"): gönderenin gerçek volume_db'si taşınır (yoksa -10 dB), max_distance düşük + attenuation üsteli yüksek.
func _play_remote_weapon_sound(rp: Node, snd_path: String, pitch: float, volume_db: float, rim: bool, pos: Vector2) -> void:
	if not is_instance_valid(rp) or snd_path.is_empty() or not ResourceLoader.exists(snd_path):
		return
	var snd_res: AudioStream = load(snd_path) as AudioStream
	if snd_res == null:
		return
	var asp: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	rp.add_child(asp)
	asp.stream = snd_res
	asp.volume_db = volume_db + AudioBuses.remote_weapon_db() ## başkasının silahı %15 kısık (2026-10-19)
	asp.max_distance = 900.0
	asp.attenuation = 1.6
	asp.pitch_scale = clampf(pitch, 0.5, 2.0)
	## Şovalye kubbesinin dış halkasından ateşlenen silah (bkz. dome_weapon_ring.gd): ses silahın konumunda çalar ki
	## kubbenin boğuk-ses halkasına (dome_sound_muffle.gd) düşsün; normalde kuklanın üstünde çalar.
	if rim:
		asp.global_position = pos
		AudioBuses.route_rim_sound(asp, true) ## yerel oyuncu kubbedeyse sert boğuk (halka silahı)
	asp.finished.connect(asp.queue_free)
	asp.play()
