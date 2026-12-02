extends RefCounted
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

## RUHANİ YETENEKLER (kullanıcı isteği, 2026-09-21): oyun başında karakter seçim ekranında (tek oyunculu: character_select.gd,
## çok oyunculu: lobby_menu.gd) HER oyuncu, hangi karakteri seçmiş olursa olsun bu 6 yetenekten BİRİNİ seçer. F tuşuyla
## kullanılır (action "skill4"); HUD'da 3. yetenek butonunun sağında, farklı çerçeve renginde ve %20 büyük bir butonda görünür.
## Bekleme süreleri "Bekleme Süresi Azaltma" statından ETKİLENMEZ (bkz. player.gd _spirit_* bloğu). Pasif olanın (Para) HUD'da
## sadece ikonu vardır.
##
## Bu dosya SADECE tanımları (ad, açıklama, sayılar, ikon/ses yolu) tutar - çalışma zamanı mantığı player.gd sonundaki
## "Ruhani Yetenekler" bloğunda. Sayılar TEK yerde (burada): player.gd, tooltip, seçim ekranı hepsi buradan okur.

const NONE := ""
const PARA := "para"
const CAN := "can"
const ADC := "adc"
const TANK := "tank"
const TAKTIK := "taktik"
const SAVAS_SEVKI := "savas_sevki"
const KALKAN_BAGI := "kalkan_bagi"
const TOPLAYICI := "toplayici" ## 2026-11-12 (madde 625)
## 2026-11-09: "Dükkan" (seyyar satıcıya ışınlanma, eski kimlik "dukkan") kullanıcı isteğiyle SİLİNDİ (madde 543).
## Kayıtlı/eski seçim "dukkan" artık is_valid değil -> çağıranlar DEFAULT_ID'ye düşer.

## Seçim ekranındaki sıra.
const ORDER := [PARA, CAN, ADC, TANK, TAKTIK, SAVAS_SEVKI, KALKAN_BAGI, TOPLAYICI]
## Seçim yapılmamışsa (ör. editörden doğrudan sahne açılırsa) kullanılan varsayılan.
const DEFAULT_ID := PARA

## --- Sayılar (kullanıcı isteğindeki değerlerin birebir karşılığı) ---
const PARA_INTERVAL := 10.0 ## Para: her 10sn ...
const PARA_GOLD := 5 ## ... 5 altın
const PARA_SHOP_DISCOUNT := 0.10 ## dükkandaki altın bedelleri %10 azalır

const CAN_HEAL_PERCENT := 0.08 ## maksimum canın %8'i
const CAN_SHIELD_PERCENT := 0.15 ## maksimum kalkanın %15'i
const CAN_INVULN_TIME := 3.0
const CAN_COOLDOWN := 90.0

const ADC_DURATION := 10.0
const ADC_ATTACK_SPEED := 0.30 ## +%30 saldırı hızı
const ADC_AP_PERCENT := 0.15 ## +%15 saldırı gücü (2026-11-17: kalkan delme -> saldırı gücü, kullanıcı isteği)
const ADC_LIFESTEAL := 0.02 ## +%2 can emme (2026-11-09: %1 -> %2, kullanıcı isteği)
const ADC_COOLDOWN := 75.0 ## 2026-11-14 denge turu: 120 -> 75 (10 sn güçlenme = %8 çalışma süresi yerine %13)

const TANK_DURATION := 10.0
const TANK_REFLECT := 2.0 ## alınan hasarın %200'ü hasarı verene yansır (2026-10-10: %60 -> %200, kullanıcı isteği)
const TANK_SHIELD_REGEN := 0.03 ## her hasarda eksik kalkanın %3'ü yenilenir
const TANK_COOLDOWN := 100.0

const TAKTIK_DISTANCE := 230.0 ## ileriye ışınlanma mesafesi
const TAKTIK_SPEED_BONUS := 0.30 ## +%30 hareket hızı
const TAKTIK_SPEED_TIME := 3.0
const TAKTIK_COOLDOWN := 30.0

## Kullanıcı isteği (2026-09-23): "Savaş şevki (Pasif)". PARA gibi "active": false - F tuşuna basmaya gerek yok, sürekli işler.
const SAVAS_SEVKI_KILL_STACK := 1 ## normal düşman öldürünce
const SAVAS_SEVKI_BOSS_KILL_STACK := 25 ## boss öldürünce
const SAVAS_SEVKI_STACKS_FOR_AP := 50 ## ilk dönüşüm için gereken şevk (sonrakiler savas_sevki_threshold)
## 2026-11-14 denge turu: eşik her dönüşümde SAVAS_SEVKI_STACKS_STEP artar (50, 55, 60 ...; 3500 öldürmede +70 yerine +29 saldırı gücü).
## (Asist şevki 2026-11-15'te kaldırıldı: asist altını yolu ölüydü, kanca hiç çalışmıyordu.)
const SAVAS_SEVKI_STACKS_STEP := 5
const SAVAS_SEVKI_AP_PER_THRESHOLD := 1.0 ## ... kalıcı +1 saldırı gücüne
const SAVAS_SEVKI_EXECUTE_PERCENT := 0.06 ## normal düşman: canı bunun altındaysa anında ölür
const SAVAS_SEVKI_EXECUTE_PERCENT_BOSS := 0.03 ## boss: daha düşük eşik

## Kullanıcı isteği (2026-09-23): "Kalkan bağı" - açılıp kapanan (toggle) bir bağ, sabit bir aktif süresi YOK
## (Paladin ultisi/Vampir R gibi "active": true ama güvenlik tavanı sonsuza yakın, bkz. player.gd KALKAN_BAGI_ACTIVE_CAP).
const KALKAN_BAGI_RANGE := 400.0 ## bağ kurulabilecek/bağın kopmadan kalabileceği azami mesafe (Oakley Koruyucu Büyü/Paladin bariyeriyle AYNI mertebe)
const KALKAN_BAGI_MIRROR_RATIO := 0.50 ## hasar/bedel/artış her türlü kalkan değişikliğinin yansıyan payı
## Kullanıcı isteği (2026-09-25): "kalkanı az olan kişi kalkanı çok olan kişiden %30 daha fazla paylaşım alacak (%80)" -
## partnerin kalkan ARTIŞLARINDAN, o an kalkanı daha AZ olan taraf %50 yerine %80 pay alır (Claude'un yorumu: "paylaşım
## almak" = kazanç payı; hasar yansıması iki tarafta da %50 kalır ki zayıf taraf daha çok hasar yemesin).
const KALKAN_BAGI_WEAKER_GAIN_RATIO := 0.80
## Aynı istek: "kalkan bağı aktifken kalkanı olmayan kişi kalkanı olan kişinin kalkanını kullanabilir" - kalkanı biten
## tarafın aldığı hasarın bu payı (kendi soğurması 0 ise) partnerin kalkanından düşer.
const KALKAN_BAGI_BORROW_PROTECTION := 0.50
## 2026-09-25: "kalkan yenilenmesini %1'den %0.5'e düşür".
const KALKAN_BAGI_REGEN_PERCENT_PER_SEC := 0.005 ## aktifken ikisinin de saniyede yenilenen maksimum kalkan payı
const KALKAN_BAGI_ABSORPTION_BONUS := 0.05 ## aktifken ikisinin de kazandığı ekstra kalkan hasar soğurması
const KALKAN_BAGI_COOLDOWN := 60.0 ## bağ koparsa/kapatılırsa
## "active" fazının güvenlik tavanı - Paladin ultisi/Vampir R toggle'larıyla AYNI desen (bkz. o SKILL_TIMING
## kayıtlarının "9999.0" notları): gerçek süre YOK, tekrar kapatılana/bağ koparana kadar sürer.
const KALKAN_BAGI_ACTIVE_CAP := 99999.0

## TOPLAYICI (pasif, 2026-11-12, madde 625; kullanıcı: "toplayıcı iyi ama diğer oyunculara haksızlık olmaz mı"): YALNIZ XP kristali.
## XP takım havuzuna gider (kimin topladığı fark etmez), altın/yiyecek ise toplayanın - onlar çekilmez. Çekilen kristalde toplayanın
## XP bonusu İŞLEMEZ (xp_orb.gd PULLED_META), yoksa +EXP eşyasıyla birleşip bütün XP'yi şişirirdi.
## 2v2 (GameMode.is_pvp): XP toplayanın TAKIMINA gider -> yalnız kendi takımının öldürmesinden düşen kristal çekilir (xp_orb.gd
## KILL_TEAM_META, host'ta), menzil/aralık kısık, çekiş sırasında rakipten hasar alırsan yarıda kalır (kristaller düştüğü yerde kalır).
## Çekiş host yetkili: player.gd _toplayici_* -> NetworkManager.request_toplayici_pull (host seçer) -> sync_toplayici_pull (herkes çeker).
const TOPLAYICI_XP_RANGE_BONUS := 0.40 ## XP toplama menzili +%40 (altın/yiyecek menzili aynı)
const TOPLAYICI_PULL_INTERVAL := 60.0 ## bu kadar saniyede bir görüşteki XP kristalleri çekilir
const TOPLAYICI_PVP_XP_RANGE_BONUS := 0.20
const TOPLAYICI_PVP_PULL_INTERVAL := 90.0
const TOPLAYICI_COOLDOWN := 20.0 ## F ile elle çekiş bekleme süresi (otomatik çekiş de bunu başlatır; host sıklık sınırı bunun %80'i)
const TOPLAYICI_PVP_COOLDOWN := 30.0
const TOPLAYICI_PULL_WINDOW := 2.5 ## 2v2: çekişten sonra bu kadar saniye içinde rakipten hasar alırsan çekiş kesilir


## `conversions` kez dönüşmüş oyuncunun bir sonraki dönüşüm için gereken şevki.
static func savas_sevki_threshold(conversions: int) -> int:
	return SAVAS_SEVKI_STACKS_FOR_AP + SAVAS_SEVKI_STACKS_STEP * maxi(conversions, 0)


static func toplayici_range_bonus(pvp: bool) -> float:
	return TOPLAYICI_PVP_XP_RANGE_BONUS if pvp else TOPLAYICI_XP_RANGE_BONUS


static func toplayici_cooldown(pvp: bool) -> float:
	return TOPLAYICI_PVP_COOLDOWN if pvp else TOPLAYICI_COOLDOWN


static func toplayici_interval(pvp: bool) -> float:
	return TOPLAYICI_PVP_PULL_INTERVAL if pvp else TOPLAYICI_PULL_INTERVAL


const DEFS := {
	PARA: {
		"name": "Para",
		"active": false,
		"cooldown": 0.0,
		"icon": "res://assets/skills/spirit_para_icon.png",
		"desc": "PASİF: Her 10 saniyede 5 altın kazandırır ve dükkandaki altın bedelleri %10 azalır.",
	},
	CAN: {
		"name": "Can",
		"active": true,
		"cooldown": CAN_COOLDOWN,
		"duration": CAN_INVULN_TIME,
		"icon": "res://assets/skills/spirit_can_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_can.wav",
		"desc": "Sana ve tüm takım arkadaşlarına mesafe fark etmeksizin anında %8 can ve %15 mana kalkanı kazandırır ve 3 saniyeliğine hasar görmez hale getirir. (90sn bekleme)",
		"short_desc": "Sana ve tüm takıma anında %8 can, %15 mana kalkanı ve 3sn hasarsızlık verir.",
	},
	ADC: {
		"name": "Adc",
		"active": true,
		"cooldown": ADC_COOLDOWN,
		"duration": ADC_DURATION,
		"icon": "res://assets/skills/spirit_adc_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_adc.wav",
		"desc": "10 saniyeliğine %30 saldırı hızı ve %15 saldırı gücü kazanırsın, ayrıca %2 can emme kazanırsın. (75sn bekleme)",
		"short_desc": "10sn boyunca %30 saldırı hızı, %15 saldırı gücü ve %2 can emme kazanırsın.",
	},
	TANK: {
		"name": "Tank",
		"active": true,
		"cooldown": TANK_COOLDOWN,
		"duration": TANK_DURATION,
		"icon": "res://assets/skills/spirit_tank_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_tank.wav",
		"desc": "10 saniye boyunca aldığın hasarın %200'ünü hasarı verene yansıtırsın ve her hasar aldığında eksik mana kalkanının %3'ü yenilenir. (100sn bekleme)",
		"short_desc": "10sn aldığın hasarın %200'ünü saldırana yansıtırsın; her vuruş eksik mana kalkanının bir kısmını yeniler.",
	},
	TAKTIK: {
		"name": "Taktiksel",
		"active": true,
		"cooldown": TAKTIK_COOLDOWN,
		"duration": TAKTIK_SPEED_TIME,
		"icon": "res://assets/skills/spirit_taktik_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_taktik.wav",
		"desc": "İleriye doğru ışınlanırsın ve hareket hızın 3 saniyeliğine %30 artar. (30sn bekleme)",
	},
	SAVAS_SEVKI: {
		"name": "Savaş Şevki",
		"active": false,
		"cooldown": 0.0,
		"icon": "res://assets/skills/spirit_savas_sevki_icon.png",
		"desc": "PASİF: Her düşman öldürmede 1 savaş şevki kazanırsın (bosslar 25 verir). 50 savaş şevkine ulaşınca maç boyunca kalıcı +1 saldırı gücü kazanırsın; her dönüşümde gereken şevk 5 artar (50, 55, 60...). Ayrıca canı %6'dan az olan düşmanları (bosslarda %3) anında katledersin.",
		"short_desc": "PASİF: Öldürmeler şevk biriktirir, 50 şevkte kalıcı +1 saldırı gücü. Canı %6'nın altındaki düşmanları anında öldürürsün.",
	},
	KALKAN_BAGI: {
		"name": "Kalkan Bağı",
		"active": true,
		"cooldown": KALKAN_BAGI_COOLDOWN,
		"icon": "res://assets/skills/spirit_kalkan_bagi_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_kalkan_bagi.wav",
		"desc": "En yakın arkadaşınla kalkan bağı kurarsın: hasarlar, yetenek bedelinden giden mana kalkanları ve mana kalkanı artışları gibi her türlü mana kalkanı değişikliği %50 birbirinize yansır; mana kalkanı daha az olan, arkadaşının mana kalkanı artışlarından %80 pay alır. Mana kalkanı biten, arkadaşının mana kalkanını kullanır. Aktifken ikinizin de mana kalkanı saniyede %0.5 yenilenir ve %5 mana kalkanı hasar soğurması kazanırsınız. Tekrar kullanana ya da uzaklaşıp bağ kopana kadar sürer. (60sn bekleme)",
		"short_desc": "En yakın arkadaşınla bağ kurarsın: mana kalkanı değişimleri paylaşılır, ikiniz de kalkan yenilemesi ve hasar soğurması kazanırsınız.",
	},
	TOPLAYICI: {
		"name": "Toplayıcı",
		"active": true,
		"cooldown": TOPLAYICI_COOLDOWN,
		"icon": "res://assets/skills/spirit_toplayici_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_teleport.wav", ## 2026-11-15: ruhani paketinin kullanılmayan sesi; yalnız F ile çekişte (otomatik çekiş sessiz)
		"desc": "XP toplama menzilin %40 artar. F'ye basınca haritadaki TÜM XP kristalleri mıknatıs gibi sana çekilir (20sn bekleme); ayrıca 60 saniyede bir bu çekiş kendiliğinden yapılır. Altın ve yiyecek çekilmez, çekilen kristallerde XP bonusun işlemez. 2v2'de: menzil %20, 30sn bekleme, 90 saniyede bir otomatik, yalnız kendi takımının düşürdüğü kristaller; çekiş sırasında rakipten hasar alırsan yarıda kalır.",
		"short_desc": "XP toplama menzilin %40 artar; F'ye basınca (ve 60sn'de bir kendiliğinden) XP kristalleri sana çekilir.",
	},
}


static func get_def(id: String) -> Dictionary:
	return Loc.localized("sp:" + id, DEFS.get(id, {})) ## madde 446


## Kısa açıklama (madde 756): "short_desc" yoksa uzun "desc". Uzun metin ayrıntı (Shift / AYRINTILI).
static func short_desc(id: String) -> String:
	var d: Dictionary = get_def(id)
	var s: String = str(d.get("short_desc", ""))
	return s if s != "" else str(d.get("desc", ""))


static func is_valid(id: String) -> bool:
	return DEFS.has(id)


static func is_active_skill(id: String) -> bool:
	return bool(get_def(id).get("active", false))


static func skill_name(id: String) -> String:
	return str(get_def(id).get("name", ""))


static func base_cooldown(id: String) -> float:
	return float(get_def(id).get("cooldown", 0.0))
