extends RefCounted


const TierSystem := preload("res://scripts/tier_system.gd")
const MapMeta := preload("res://scripts/kale_vadisi_meta.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const WAVE_SECONDS := 180.0
const LANE_WAVE_SECONDS := 30.0
const ROAD_WAVE_SECONDS := 20.0
const ROAD_EXTRA_PLAYER_COUNT := 0.58
const LANE_BASE_COUNT := 6
const LANE_COUNT_PER_TIER := 2
const ROAD_BASE_COUNT := 36.0
const ROAD_COUNT_PER_TIER := 3.0
const ROAD_COUNT_TIER_MAX := 10
const ROAD_HEALTH_MULT := 1.26
const ROAD_HEALTH_GROWTH := 0.1
const ROAD_HEALTH_GROWTH_MAX := 1.6
const ROAD_DAMAGE_MULT := 1.35
const ROAD_OLD_BASE_COUNT := 12.0
const ROAD_OLD_COUNT_PER_TIER := 4.0
const ROAD_OLD_EXTRA_PLAYER_COUNT := 0.3
const ROAD_INCOME_MULT := 1.25
const ROAD_CAP_BASE := 100
const ROAD_CAP_PER_PLAYER := 30
const ROAD_CAP_PER_TIER := 6
const ROAD_CAP_MAX := 220
const ROAD_CAP_ASSAULT := 30
const ASSAULT_SECONDS := 40.0
const ASSAULT_DENSITY := 3.0
const LANE_HEALTH_MULT := 1.8
const LANE_DAMAGE_MULT := 1.0
const LANE_REWARD_MULT := 1.5
const LANE_ELITE_HEALTH_MULT := 2.0
const BOSS_EVERY := 5
const LAST_WAVE := 100
const REWARD_MULT := 1.25
const BACK_SHARE := 0.10

const WAVES := {
	1: {"ad": "İSKELET DEVRİYESİ", "ids": ["iskelet1"], "elit": "iskelet2"},
	2: {"ad": "FARE SÜRÜSÜ", "ids": ["rat1", "rat1", "rat2"], "elit": "rat3"},
	3: {"ad": "GOBLİN BASKINI", "ids": ["goblin1", "goblin1", "goblin2"], "arka": ["goblin3"], "elit": "goblin2"},
	4: {"ad": "İSKELET ORDUSU", "ids": ["iskelet1", "iskelet1", "iskelet2"], "arka": ["lich1"], "elit": "iskelet3"},
	6: {"ad": "ZOMBİ AKINI", "ids": ["zombie1", "zombie1", "zombie2"], "elit": "zombie3"},
	7: {"ad": "GNOLL AVCILARI", "ids": ["gnoll1", "gnoll2"], "elit": "gnoll3"},
	8: {"ad": "KERTENKELE SAVAŞÇILARI", "ids": ["kertenkele1", "kertenkele2"], "elit": "kertenkele3"},
	9: {"ad": "ORK ORDUSU", "ids": ["ork1", "ork2"], "elit": "ork3"},
	11: {"ad": "MANTAR VE BİTKİLER", "ids": ["mantar2", "mantar3", "bitki1", "bitki2"], "elit": "bitki3"},
	12: {"ad": "ÖLÜ ORDUSU", "ids": ["zombie3", "iskelet3"], "arka": ["lich2"], "elit": "zombie3"},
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

const ROAD_WAVES := {
	1: {"ad": "İSKELET DEVRİYESİ", "ids": ["iskelet1"], "elit": "iskelet2"},
	2: {"ad": "GOBLİN BASKINI", "ids": ["goblin1", "goblin1", "goblin2"], "elit": "goblin3"},
	3: {"ad": "GNOLL AVCILARI", "ids": ["gnoll1", "gnoll2"], "sinsi": ["gnoll1"], "sinsi_pay": 0.20, "elit": "gnoll3"},
	4: {"ad": "İSKELET ORDUSU", "ids": ["iskelet1", "iskelet1", "iskelet2"], "arka": ["lich1"], "sinsi": ["gnoll1"], "sinsi_pay": 0.08, "elit": "iskelet3"},
	6: {"ad": "ZOMBİ AKINI", "ids": ["zombie1", "zombie1", "zombie2"], "sinsi": ["gnoll1"], "sinsi_pay": 0.08, "elit": "zombie3"},
	7: {"ad": "ORK ORDUSU", "ids": ["ork1", "ork2"], "sinsi": ["gnoll2"], "sinsi_pay": 0.10, "elit": "ork3"},
	8: {"ad": "GECE AVCILARI", "ids": ["hayalet1", "hayalet2", "vampire1", "vampire2"], "sinsi": ["hayalet1"], "sinsi_pay": 0.15, "elit": "vampire3"},
	9: {"ad": "GOLEMLER", "ids": ["golem1", "golem2"], "arka": ["iblis1"], "arka_pay": 0.20, "sinsi": ["hayalet2"], "sinsi_pay": 0.08, "elit": "golem3"},
	10: {"ad": "ŞEYTAN LEJYONU", "ids": ["demon1", "demon2"], "sinsi": ["hayalet2"], "sinsi_pay": 0.08, "elit": "demon3"},
	11: {"ad": "ÖLÜ ORDUSU", "ids": ["zombie3", "iskelet3"], "arka": ["lich2"], "sinsi": ["hayalet2"], "sinsi_pay": 0.10, "elit": "zombie3"},
	12: {"ad": "ORK ORDUSU", "ids": ["ork2", "ork3"], "sinsi": ["gnoll3"], "sinsi_pay": 0.10, "elit": "ork3"},
	13: {"ad": "HAYALETLER", "ids": ["hayalet2", "vampire2", "vampire3"], "sinsi": ["hayalet2"], "sinsi_pay": 0.15, "elit": "hayalet3"},
	14: {"ad": "KARANLIK BÜYÜCÜLER", "ids": ["vampire2", "hayalet3"], "arka": ["lich2", "lich3"], "arka_pay": 0.20, "sinsi": ["hayalet2"], "sinsi_pay": 0.10, "elit": "lich3"},
	16: {"ad": "GOLEMLER", "ids": ["golem2", "golem3"], "arka": ["iblis2"], "arka_pay": 0.20, "sinsi": ["gnoll3"], "sinsi_pay": 0.10, "elit": "golem3"},
	17: {"ad": "İBLİSLER", "ids": ["demon2", "demon3"], "arka": ["iblis2", "iblis3"], "sinsi": ["hayalet2"], "sinsi_pay": 0.10, "elit": "iblis3"},
	18: {"ad": "KAS GÜCÜ", "ids": ["ork3", "golem2"], "sinsi": ["gnoll3"], "sinsi_pay": 0.10, "elit": "golem3"},
	19: {"ad": "ŞEYTAN LEJYONU", "ids": ["demon2", "demon3"], "sinsi": ["hayalet3"], "sinsi_pay": 0.10, "elit": "demon3"},
}

const ROAD_LATE_WAVES := [
	{"ad": "KAS GÜCÜ", "ids": ["ork2", "golem2"], "sinsi": ["gnoll3"], "sinsi_pay": 0.10, "elit": "golem3"},
	{"ad": "GECE AVCILARI", "ids": ["vampire2", "hayalet2"], "sinsi": ["hayalet2"], "sinsi_pay": 0.10, "elit": "vampire3"},
	{"ad": "ÖLÜ ORDUSU", "ids": ["zombie3", "iskelet3"], "arka": ["lich2"], "sinsi": ["hayalet2"], "sinsi_pay": 0.10, "elit": "lich3"},
	{"ad": "CEHENNEM KAPISI", "ids": ["demon2", "demon3"], "arka": ["iblis2"], "sinsi": ["hayalet3"], "sinsi_pay": 0.10, "elit": "demon3"},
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

const FINAL_BOSS_ID := "minotaur9"
const FINAL_SECONDS := 1800.0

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


static func road_health_mult(tier: int) -> float:
	return ROAD_HEALTH_MULT * minf(1.0 + ROAD_HEALTH_GROWTH * float(maxi(tier, 1) - 1), ROAD_HEALTH_GROWTH_MAX)


static func is_boss_wave(wave: int) -> bool:
	return wave > 0 and wave % BOSS_EVERY == 0


@warning_ignore("integer_division")
static func boss_index(wave: int) -> int:
	return maxi(wave / BOSS_EVERY - 1, 0)


static func boss_ids(wave: int) -> Array:
	return BOSS_ORDER[boss_index(wave) % BOSS_ORDER.size()] if is_boss_wave(wave) else []


@warning_ignore("integer_division")
static func info(wave: int) -> Dictionary:
	var road: bool = MapProfilesScript.single_road()
	var table: Dictionary = ROAD_WAVES if road else WAVES
	var late: Array = ROAD_LATE_WAVES if road else LATE_WAVES
	var w: int = clampi(wave, 1, LAST_WAVE)
	if is_boss_wave(w) and not table.has(w):
		w -= 1
	if table.has(w):
		return table[w]
	var normal_index: int = w - 21 - (w - 21) / BOSS_EVERY
	return late[normal_index % late.size()]


static func roster(wave: int) -> Array:
	return info(wave)["ids"]


static func back_line(wave: int) -> Dictionary:
	var row: Dictionary = info(wave)
	var ids: Array = row.get("arka", [])
	return {} if ids.is_empty() else {"tier_from": 1, "ids": ids, "share": float(row.get("arka_pay", BACK_SHARE))}


static func sneak_line(wave: int) -> Dictionary:
	var row: Dictionary = info(wave)
	var ids: Array = row.get("sinsi", [])
	return {} if ids.is_empty() else {"ids": ids, "share": float(row.get("sinsi_pay", 0.0))}


static func roster_table() -> Dictionary:
	var road: bool = MapProfilesScript.single_road()
	if not _rosters.has(road):
		var table: Dictionary = {}
		for w in range(1, LAST_WAVE + 1):
			table[w] = roster(w)
		_rosters[road] = table
	return _rosters[road]


static func elite_table() -> Dictionary:
	var road: bool = MapProfilesScript.single_road()
	if not _elites.has(road):
		var table: Dictionary = {}
		for w in range(1, LAST_WAVE + 1):
			table[w] = str(info(w)["elit"])
		_elites[road] = table
	return _elites[road]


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


static func road_total(tier: int, players: int = 1) -> float:
	var count: float = ROAD_BASE_COUNT + ROAD_COUNT_PER_TIER * float(clampi(tier, 1, ROAD_COUNT_TIER_MAX) - 1)
	return count * (1.0 + ROAD_EXTRA_PLAYER_COUNT * float(maxi(players, 1) - 1))


static func road_wave_count(tier: int, players: int = 1) -> int:
	return maxi(1, roundi(road_total(tier, players) / 2.0))


static func assault_at(tier_time: float, tier_dur: float) -> bool:
	return tier_dur > ASSAULT_SECONDS and fposmod(tier_time, tier_dur) >= tier_dur - ASSAULT_SECONDS


static func assault_overlap(tier_time: float, span: float, tier_dur: float) -> float:
	if span <= 0.0 or tier_dur <= ASSAULT_SECONDS:
		return 0.0
	var at: float = fposmod(tier_time, tier_dur)
	var from: float = tier_dur - ASSAULT_SECONDS
	var inside: float = maxf(0.0, minf(at + span, tier_dur) - maxf(at, from))
	inside += maxf(0.0, at + span - tier_dur - from)
	return clampf(inside / span, 0.0, 1.0)


static func road_cap(players: int, tier: int, assault: bool = false) -> int:
	var cap: int = mini(ROAD_CAP_MAX, ROAD_CAP_BASE + ROAD_CAP_PER_PLAYER * (maxi(players, 1) - 1) + ROAD_CAP_PER_TIER * (maxi(tier, 1) - 1))
	return cap + (ROAD_CAP_ASSAULT if assault else 0)


static func road_loot_share(tier: int, players: int = 1) -> float:
	var t: int = maxi(tier, 1)
	var p: int = maxi(players, 1)
	var old_wave: float = 2.0 * roundf((ROAD_OLD_BASE_COUNT + ROAD_OLD_COUNT_PER_TIER * float(t - 1)) * ROAD_WAVE_SECONDS / LANE_WAVE_SECONDS
			* (1.0 + ROAD_OLD_EXTRA_PLAYER_COUNT * float(p - 1)))
	var waves: float = floorf(WAVE_SECONDS / ROAD_WAVE_SECONDS)
	var dense: float = waves + ASSAULT_SECONDS / ROAD_WAVE_SECONDS * (ASSAULT_DENSITY - 1.0)
	var new_wave: float = road_total(t, p) * dense / waves
	return clampf(ROAD_INCOME_MULT * old_wave / maxf(new_wave, 1.0), 0.2, 1.0)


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
