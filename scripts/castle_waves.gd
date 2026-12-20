extends RefCounted


const TierSystem := preload("res://scripts/tier_system.gd")
const MapMeta := preload("res://scripts/kale_vadisi_meta.gd")

const WAVE_SECONDS := 180.0
const LANE_WAVE_SECONDS := 30.0
const LANE_BASE_COUNT := 6
const LANE_COUNT_PER_TIER := 2
const LANE_HEALTH_MULT := 3.5
const LANE_DAMAGE_MULT := 1.5
const LANE_REWARD_MULT := 4.0
const LANE_ELITE_HEALTH_MULT := 2.0
const BOSS_EVERY := 5
const LAST_WAVE := 100
const REWARD_MULT := 1.25
const BACK_SHARE := 0.10

const WAVES := {
	1: {"ad": "SLIME SÜRÜSÜ", "ids": ["slime1", "slime1", "slime4"], "elit": "slime5"},
	2: {"ad": "FARE SÜRÜSÜ", "ids": ["rat1", "rat1", "rat2"], "elit": "rat3"},
	3: {"ad": "GOBLİN BASKINI", "ids": ["goblin1", "goblin1", "goblin2"], "arka": ["goblin3"], "elit": "goblin2"},
	4: {"ad": "İSKELET ORDUSU", "ids": ["iskelet1", "iskelet1", "iskelet2"], "arka": ["lich1"], "elit": "iskelet3"},
	6: {"ad": "ZOMBİ AKINI", "ids": ["zombie1", "zombie1", "zombie2"], "elit": "zombie3"},
	7: {"ad": "GNOLL AVCILARI", "ids": ["gnoll1", "gnoll2"], "elit": "gnoll3"},
	8: {"ad": "KERTENKELE SAVAŞÇILARI", "ids": ["kertenkele1", "kertenkele2"], "elit": "kertenkele3"},
	9: {"ad": "ORK ORDUSU", "ids": ["ork1", "ork2"], "elit": "ork3"},
	11: {"ad": "MANTAR VE BİTKİLER", "ids": ["mantar2", "mantar3", "bitki1", "bitki2"], "elit": "bitki3"},
	12: {"ad": "PELTE İSTİLASI", "ids": ["pelte2", "slime3", "slime7"], "arka": ["pelte1"], "elit": "pelte3"},
	13: {"ad": "HAYALETLER", "ids": ["hayalet1", "hayalet2"], "elit": "hayalet3"},
	14: {"ad": "KARANLIK BÜYÜCÜLER", "ids": ["vampire2", "vampire2", "lich1", "lich2"], "elit": "lich3"},
	16: {"ad": "YÜRÜYEN AĞAÇLAR", "ids": ["agac1", "agac2"], "elit": "agac3"},
	17: {"ad": "İBLİSLER", "ids": ["iblis1", "iblis2"], "elit": "iblis3"},
	18: {"ad": "GOLEMLER", "ids": ["golem1", "golem2"], "elit": "golem3"},
	19: {"ad": "ŞEYTAN LEJYONU", "ids": ["demon1", "demon2"], "arka": ["rontgen1"], "elit": "demon3"},
}

const LATE_WAVES := [
	{"ad": "KAS GÜCÜ", "ids": ["ork2", "golem2"], "elit": "golem3"},
	{"ad": "GECE AVCILARI", "ids": ["vampire2", "hayalet2"], "elit": "vampire3"},
	{"ad": "LANETLİ ORMAN", "ids": ["agac2", "bitki2", "mantar3"], "elit": "agac3"},
	{"ad": "CEHENNEM KAPISI", "ids": ["iblis2", "demon2"], "arka": ["rontgen1"], "elit": "demon3"},
]

const BOSS_ORDER: Array = [
	["minotaur1"], ["underground1"], ["wendigo1"], ["balkabagi1"], ["medusa1"], ["banshee1"],
]
const BOSS_POWER: Array = [
	[40000.0, 48000.0], [220000.0, 290000.0], [500000.0, 640000.0], [950000.0, 1200000.0],
	[1600000.0, 2000000.0], [2500000.0, 3100000.0], [3700000.0, 4600000.0],
]
const BOSS_POWER_GROWTH := 1.3
const BOSS_DAMAGE_MULT_MAX := 3.0

const FOREST_BOSS_ID := "ucansetan1"
const FOREST_BOSS_GROUP := &"forest_boss"
const FOREST_ISLAND: Array[Vector2] = MapMeta.BOSS_INI
const FOREST_BURN_FULL_HIT := 200.0 * (3.0 + 2.2 * 8.0) / (3.0 + 2.2 * 16.0)
const SIBLING_BLEED_FULL_HIT := 120.0
const FOREST_POWER := 1.1
const FOREST_EARLY_POWER := Vector2(6000.0, 7200.0)
const FOREST_FULL_WAVE := 15
const FOREST_RESPAWN := 360.0

const BOON_TIER := 4
const BOON_TIMES := 2
const BOONS := {
	"damage": {"ad": "Güç", "base": 6.0},
	"max_health": {"ad": "Can"},
	"fire_rate": {"ad": "Silah Hızı", "base": 6.0, "pct": true},
	"crit_damage": {"ad": "Kritik Hasar", "base": 6.0, "pct": true},
	"cooldown_reduction": {"ad": "Bekleme Süresi Azaltma", "base": 4.0, "pct": true},
	"shield_amount": {"ad": "Mana Kalkanı Miktarı", "base": 4.5, "pct": true},
	"speed": {"ad": "Hız", "base": 4.0, "pct": true},
	"lifesteal": {"ad": "Can Çalma", "pct": true},
	"health_regen": {"ad": "Can Yenilenmesi"},
}

static var _rosters: Dictionary = {}
static var _elites: Dictionary = {}
static var _bosses: Dictionary = {}


static func is_boss_wave(wave: int) -> bool:
	return wave > 0 and wave % BOSS_EVERY == 0


@warning_ignore("integer_division")
static func boss_index(wave: int) -> int:
	return maxi(wave / BOSS_EVERY - 1, 0)


static func boss_ids(wave: int) -> Array:
	return BOSS_ORDER[boss_index(wave) % BOSS_ORDER.size()] if is_boss_wave(wave) else []


@warning_ignore("integer_division")
static func info(wave: int) -> Dictionary:
	var w: int = clampi(wave, 1, LAST_WAVE)
	if is_boss_wave(w):
		w -= 1
	if WAVES.has(w):
		return WAVES[w]
	var normal_index: int = w - 21 - (w - 21) / BOSS_EVERY
	return LATE_WAVES[normal_index % LATE_WAVES.size()]


static func roster(wave: int) -> Array:
	return info(wave)["ids"]


static func back_line(wave: int) -> Dictionary:
	var ids: Array = info(wave).get("arka", [])
	return {} if ids.is_empty() else {"tier_from": 1, "ids": ids, "share": BACK_SHARE}


static func roster_table() -> Dictionary:
	if _rosters.is_empty():
		for w in range(1, LAST_WAVE + 1):
			_rosters[w] = roster(w)
	return _rosters


static func elite_table() -> Dictionary:
	if _elites.is_empty():
		for w in range(1, LAST_WAVE + 1):
			_elites[w] = str(info(w)["elit"])
	return _elites


static func boss_table() -> Dictionary:
	if _bosses.is_empty():
		for w in range(BOSS_EVERY, LAST_WAVE + 1, BOSS_EVERY):
			_bosses[w] = boss_ids(w)
	return _bosses


static func boss_power_at(index: int) -> Vector2:
	var i: int = maxi(index, 0)
	var last: int = BOSS_POWER.size() - 1
	var row: Array = BOSS_POWER[mini(i, last)]
	var grow: float = pow(BOSS_POWER_GROWTH, float(maxi(i - last, 0)))
	return Vector2(float(row[0]), float(row[1])) * grow


static func power_between(wave: int) -> Vector2:
	var pos: float = maxf(float(wave) / float(BOSS_EVERY) - 1.0, 0.0)
	var lo: Vector2 = boss_power_at(floori(pos))
	var hi: Vector2 = boss_power_at(floori(pos) + 1)
	var t: float = pos - floorf(pos)
	return Vector2(lo.x * pow(hi.x / lo.x, t), lo.y * pow(hi.y / lo.y, t))


static func is_forest_boss(id: String) -> bool:
	return id == FOREST_BOSS_ID


static func on_forest_island(pos: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(pos, PackedVector2Array(FOREST_ISLAND))


static func forest_wave(wave: int) -> int:
	return clampi(wave, 1, LAST_WAVE)


static func forest_power(wave: int) -> Vector2:
	var w: int = forest_wave(wave)
	if w >= FOREST_FULL_WAVE:
		return power_between(w) * FOREST_POWER
	var full: Vector2 = power_between(FOREST_FULL_WAVE) * FOREST_POWER
	var t: float = float(w - 1) / float(FOREST_FULL_WAVE - 1)
	return Vector2(FOREST_EARLY_POWER.x * pow(full.x / FOREST_EARLY_POWER.x, t), FOREST_EARLY_POWER.y * pow(full.y / FOREST_EARLY_POWER.y, t))


static func boss_damage_mult(id: String, wave: int, home_tier: int) -> float:
	var w: int = forest_wave(wave) if is_forest_boss(id) else wave
	var m: float = (3.0 + 2.2 * float(w)) / (3.0 + 2.2 * float(maxi(home_tier, 1)))
	return minf(m, BOSS_DAMAGE_MULT_MAX)


static func boss_stats(id: String, wave: int, base: Dictionary, home_tier: int) -> Dictionary:
	var out: Dictionary = base.duplicate()
	if out.is_empty():
		return out
	var power: Vector2 = forest_power(wave) if is_forest_boss(id) else power_between(wave)
	out["health"] = power.x
	out["shield"] = power.y
	out["damage"] = float(out["damage"]) * boss_damage_mult(id, wave, home_tier)
	return out


static func title(wave: int) -> String:
	return "KADEME %d" % wave


static func lane_wave_count(tier: int) -> int:
	return LANE_BASE_COUNT + LANE_COUNT_PER_TIER * (maxi(tier, 1) - 1)


static func boon_value(id: String, tier: int = BOON_TIER, times: int = BOON_TIMES) -> float:
	var v: float = float((BOONS[id] as Dictionary).get("base", 0.0)) * (1.0 + float(tier - 1) * 0.3)
	match id:
		"max_health":
			v = TierSystem.health_card_for_tier(tier)
		"health_regen":
			v = TierSystem.regen_card_for_tier(tier)
		"lifesteal":
			v = TierSystem.lifesteal_percent_for_tier(tier) * 100.0
	return v * float(times)


static func boon_amount_text(id: String, tier: int = BOON_TIER, times: int = BOON_TIMES) -> String:
	return boon_text(id, boon_value(id, tier, times))


static func boon_text(id: String, v: float) -> String:
	var num: String = str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v
	return ("-" if id == "cooldown_reduction" else "+") + ("%" if bool((BOONS[id] as Dictionary).get("pct", false)) else "") + num
