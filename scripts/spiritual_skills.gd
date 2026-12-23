extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const NONE := ""
const PARA := "para"
const CAN := "can"
const ADC := "adc"
const TANK := "tank"
const TAKTIK := "taktik"
const SAVAS_SEVKI := "savas_sevki"
const KALKAN_BAGI := "kalkan_bagi"
const TOPLAYICI := "toplayici"
const HUCUM := "hucum"
const ZAMAN := "zaman"

const ORDER := [PARA, CAN, ADC, TANK, TAKTIK, SAVAS_SEVKI, KALKAN_BAGI, TOPLAYICI, HUCUM, ZAMAN]
const DEFAULT_ID := PARA
const MULTIPLAYER_ONLY := [KALKAN_BAGI]
const SOLO_LOCK_TEXT := "Yalnız çok oyunculuda çalışır."

static var parked_id: String = ""

const PARA_INTERVAL := 10.0
const PARA_GOLD := 5
const PARA_SHOP_DISCOUNT := 0.10

const CAN_HEAL_PERCENT := 0.08
const CAN_SHIELD_PERCENT := 0.15
const CAN_INVULN_TIME := 3.0
const CAN_COOLDOWN := 90.0

const ADC_DURATION := 10.0
const ADC_ATTACK_SPEED := 0.30
const ADC_AP_PERCENT := 0.15
const ADC_LIFESTEAL := 0.02
const ADC_COOLDOWN := 75.0

const TANK_DURATION := 10.0
const TANK_REFLECT := 2.0
const TANK_SHIELD_REGEN := 0.03
const TANK_COOLDOWN := 100.0

const TAKTIK_DISTANCE := 230.0
const TAKTIK_SPEED_BONUS := 0.30
const TAKTIK_SPEED_TIME := 3.0
const TAKTIK_COOLDOWN := 30.0

const SAVAS_SEVKI_KILL_STACK := 1
const SAVAS_SEVKI_BOSS_KILL_STACK := 25
const SAVAS_SEVKI_STACKS_FOR_AP := 50
const SAVAS_SEVKI_STACKS_STEP := 5
const SAVAS_SEVKI_AP_PER_THRESHOLD := 1.0
const SAVAS_SEVKI_EXECUTE_PERCENT := 0.06
const SAVAS_SEVKI_EXECUTE_PERCENT_BOSS := 0.03

const KALKAN_BAGI_RANGE := 400.0
const KALKAN_BAGI_MIRROR_RATIO := 0.50
const KALKAN_BAGI_WEAKER_GAIN_RATIO := 0.80
const KALKAN_BAGI_BORROW_PROTECTION := 0.50
const KALKAN_BAGI_REGEN_PERCENT_PER_SEC := 0.005
const KALKAN_BAGI_ABSORPTION_BONUS := 0.05
const KALKAN_BAGI_COOLDOWN := 60.0
const KALKAN_BAGI_ACTIVE_CAP := 99999.0

const TOPLAYICI_XP_RANGE_BONUS := 0.40
const TOPLAYICI_PULL_INTERVAL := 60.0
const TOPLAYICI_PVP_XP_RANGE_BONUS := 0.20
const TOPLAYICI_PVP_PULL_INTERVAL := 90.0
const TOPLAYICI_COOLDOWN := 20.0
const TOPLAYICI_PVP_COOLDOWN := 30.0
const TOPLAYICI_PULL_WINDOW := 2.5

const HUCUM_DURATION := 10.0
const HUCUM_ATTACK_SPEED := 0.30
const HUCUM_MOVE_SPEED := 0.15
const HUCUM_COOLDOWN := 90.0

const ZAMAN_DURATION := 6.0
const ZAMAN_SLOW := 0.80
const ZAMAN_COOLDOWN := 90.0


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
		"desc": "10 saniyeliğine %30 silah hızı ve %15 güç kazanırsın, ayrıca %2 can emme kazanırsın. (75sn bekleme)",
		"short_desc": "10sn boyunca %30 silah hızı, %15 güç ve %2 can emme kazanırsın.",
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
		"desc": "PASİF: Her düşman öldürmede 1 savaş şevki kazanırsın (bosslar 25 verir). 50 savaş şevkine ulaşınca maç boyunca kalıcı +1 güç kazanırsın; her dönüşümde gereken şevk 5 artar (50, 55, 60...). Ayrıca canı %6'dan az olan düşmanları (bosslarda %3) anında katledersin.",
		"short_desc": "PASİF: Öldürmeler şevk biriktirir, 50 şevkte kalıcı +1 güç. Canı %6'nın altındaki düşmanları anında öldürürsün.",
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
		"sound": "res://assets/audio/spiritual/spirit_teleport.wav",
		"desc": "XP toplama menzilin %40 artar. F'ye basınca haritadaki TÜM XP kristalleri mıknatıs gibi sana çekilir (20sn bekleme); ayrıca 60 saniyede bir bu çekiş kendiliğinden yapılır. Altın ve yiyecek çekilmez, çekilen kristallerde XP bonusun işlemez. 2v2'de: menzil %20, 30sn bekleme, 90 saniyede bir otomatik, yalnız kendi takımının düşürdüğü kristaller; çekiş sırasında rakipten hasar alırsan yarıda kalır.",
		"short_desc": "XP toplama menzilin %40 artar; F'ye basınca (ve 60sn'de bir kendiliğinden) XP kristalleri sana çekilir.",
	},
	HUCUM: {
		"name": "Hücum Çağrısı",
		"active": true,
		"cooldown": HUCUM_COOLDOWN,
		"duration": HUCUM_DURATION,
		"icon": "res://assets/skills/spirit_hucum_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_hucum.wav",
		"desc": "10 saniye boyunca sana ve tüm takım arkadaşlarına mesafe fark etmeksizin %30 silah hızı ve %15 hareket hızı kazandırır. (90sn bekleme)",
		"short_desc": "10sn boyunca sana ve tüm takıma %30 silah hızı ve %15 hareket hızı verir.",
	},
	ZAMAN: {
		"name": "Zaman Kırılması",
		"active": true,
		"cooldown": ZAMAN_COOLDOWN,
		"duration": ZAMAN_DURATION,
		"icon": "res://assets/skills/spirit_zaman_icon.png",
		"sound": "res://assets/audio/spiritual/spirit_zaman.wav",
		"desc": "6 saniye boyunca haritadaki ve bu sürede doğan HER yaratığın hareketi, saldırıları, yetenekleri ve atışları %80 yavaşlar; bosslar da etkilenir. (90sn bekleme)",
		"short_desc": "6sn boyunca haritadaki tüm yaratıkların hareketi, saldırıları ve atışları %80 yavaşlar.",
	},
}


static func get_def(id: String) -> Dictionary:
	return Loc.localized("sp:" + id, DEFS.get(id, {}))


static func short_desc(id: String) -> String:
	var d: Dictionary = get_def(id)
	var s: String = str(d.get("short_desc", ""))
	return s if s != "" else str(d.get("desc", ""))


static func is_valid(id: String) -> bool:
	return DEFS.has(id)


static func forget_parked() -> void:
	parked_id = ""


static func solo_blocked(id: String, solo: bool) -> bool:
	return solo and MULTIPLAYER_ONLY.has(id)


static func resolve_for_mode(id: String, solo: bool) -> String:
	if solo_blocked(id, solo):
		parked_id = id
		return DEFAULT_ID
	if not solo and id == DEFAULT_ID and parked_id != "":
		var back: String = parked_id
		parked_id = ""
		return back
	return id


static func is_active_skill(id: String) -> bool:
	return bool(get_def(id).get("active", false))


static func skill_name(id: String) -> String:
	return str(get_def(id).get("name", ""))


static func base_cooldown(id: String) -> float:
	return float(get_def(id).get("cooldown", 0.0))
