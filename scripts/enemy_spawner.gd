extends Node2D

const EnemyPathingScript: GDScript = preload("res://scripts/enemy_pathing.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const BaseZonesScript := preload("res://scripts/pvp/base_zones.gd")
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const PvpNetScript := preload("res://scripts/pvp/pvp_net.gd")
const BASE_SPAWN_MARGIN := 300.0
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const SCENES := {
	"rat1": preload("res://scenes/creatures/enemy_rat1.tscn"),
	"rat2": preload("res://scenes/creatures/enemy_rat2.tscn"),
	"rat3": preload("res://scenes/creatures/enemy_rat3.tscn"),
	"slime1": preload("res://scenes/creatures/enemy_slime1.tscn"),
	"slime2": preload("res://scenes/creatures/enemy_slime2.tscn"),
	"slime3": preload("res://scenes/creatures/enemy_slime3.tscn"),
	"slime4": preload("res://scenes/creatures/enemy_slime4.tscn"),
	"slime5": preload("res://scenes/creatures/enemy_slime5.tscn"),
	"slime6": preload("res://scenes/creatures/enemy_slime6.tscn"),
	"slime7": preload("res://scenes/creatures/enemy_slime7.tscn"),
	"iskelet1": preload("res://scenes/creatures/enemy_iskelet1.tscn"),
	"iskelet2": preload("res://scenes/creatures/enemy_iskelet2.tscn"),
	"iskelet3": preload("res://scenes/creatures/enemy_iskelet3.tscn"),
	"zombie1": preload("res://scenes/creatures/enemy_zombie1.tscn"),
	"zombie2": preload("res://scenes/creatures/enemy_zombie2.tscn"),
	"zombie3": preload("res://scenes/creatures/enemy_zombie3.tscn"),
	"lich1": preload("res://scenes/creatures/enemy_lich1.tscn"),
	"lich2": preload("res://scenes/creatures/enemy_lich2.tscn"),
	"lich3": preload("res://scenes/creatures/enemy_lich3.tscn"),
	"ork1": preload("res://scenes/creatures/enemy_ork1.tscn"),
	"ork2": preload("res://scenes/creatures/enemy_ork2.tscn"),
	"ork3": preload("res://scenes/creatures/enemy_ork3.tscn"),
	"agac1": preload("res://scenes/creatures/enemy_agac1.tscn"),
	"agac2": preload("res://scenes/creatures/enemy_agac2.tscn"),
	"agac3": preload("res://scenes/creatures/enemy_agac3.tscn"),
	"bitki1": preload("res://scenes/creatures/enemy_bitki1.tscn"),
	"bitki2": preload("res://scenes/creatures/enemy_bitki2.tscn"),
	"bitki3": preload("res://scenes/creatures/enemy_bitki3.tscn"),
	"golem1": preload("res://scenes/creatures/enemy_golem1.tscn"),
	"golem2": preload("res://scenes/creatures/enemy_golem2.tscn"),
	"golem3": preload("res://scenes/creatures/enemy_golem3.tscn"),
	"mantar1": preload("res://scenes/creatures/enemy_mantar1.tscn"),
	"mantar2": preload("res://scenes/creatures/enemy_mantar2.tscn"),
	"mantar3": preload("res://scenes/creatures/enemy_mantar3.tscn"),
	"demon1": preload("res://scenes/creatures/enemy_demon1.tscn"),
	"demon2": preload("res://scenes/creatures/enemy_demon2.tscn"),
	"demon3": preload("res://scenes/creatures/enemy_demon3.tscn"),
	"hayalet1": preload("res://scenes/creatures/enemy_hayalet1.tscn"),
	"hayalet2": preload("res://scenes/creatures/enemy_hayalet2.tscn"),
	"hayalet3": preload("res://scenes/creatures/enemy_hayalet3.tscn"),
	"rontgen1": preload("res://scenes/creatures/enemy_rontgen1.tscn"),
	"rontgen2": preload("res://scenes/creatures/enemy_rontgen2.tscn"),
	"rontgen3": preload("res://scenes/creatures/enemy_rontgen3.tscn"),
	"vampire1": preload("res://scenes/creatures/enemy_vampire1.tscn"),
	"vampire2": preload("res://scenes/creatures/enemy_vampire2.tscn"),
	"vampire3": preload("res://scenes/creatures/enemy_vampire3.tscn"),
	"iblis1": preload("res://scenes/creatures/enemy_iblis1.tscn"),
	"iblis2": preload("res://scenes/creatures/enemy_iblis2.tscn"),
	"iblis3": preload("res://scenes/creatures/enemy_iblis3.tscn"),
	"minotaur1": preload("res://scenes/creatures/enemy_minotaur1.tscn"),
	"minotaur9": preload("res://scenes/creatures/enemy_minotaur1.tscn"),
	"underground1": preload("res://scenes/creatures/enemy_underground1.tscn"),
	"sandworm1": preload("res://scenes/creatures/enemy_sandworm1.tscn"),
	"balkabagi1": preload("res://scenes/creatures/enemy_balkabagi1.tscn"),
	"wendigo1": preload("res://scenes/creatures/enemy_wendigo1.tscn"),
	"banshee1": preload("res://scenes/creatures/enemy_banshee1.tscn"),
	"ucansetan1": preload("res://scenes/creatures/enemy_ucansetan1.tscn"),
	"kabak1": preload("res://scenes/creatures/enemy_kabak1.tscn"),
	"yarasa1": preload("res://scenes/creatures/enemy_yarasa1.tscn"),
	"gonca1": preload("res://scenes/creatures/enemy_gonca1.tscn"),
	"filiz1": preload("res://scenes/creatures/enemy_filiz1.tscn"),
	"medusa1": preload("res://scenes/creatures/enemy_medusa1.tscn"),
	"kardes_kilic1": preload("res://scenes/creatures/enemy_kardes_kilic1.tscn"),
	"kardes_ok1": preload("res://scenes/creatures/enemy_kardes_ok1.tscn"),
	"kardes_buyu1": preload("res://scenes/creatures/enemy_kardes_buyu1.tscn"),
	"goblin1": preload("res://scenes/creatures/enemy_goblin1.tscn"),
	"goblin2": preload("res://scenes/creatures/enemy_goblin2.tscn"),
	"goblin3": preload("res://scenes/creatures/enemy_goblin3.tscn"),
	"gnoll1": preload("res://scenes/creatures/enemy_gnoll1.tscn"),
	"gnoll2": preload("res://scenes/creatures/enemy_gnoll2.tscn"),
	"gnoll3": preload("res://scenes/creatures/enemy_gnoll3.tscn"),
	"kertenkele1": preload("res://scenes/creatures/enemy_kertenkele1.tscn"),
	"kertenkele2": preload("res://scenes/creatures/enemy_kertenkele2.tscn"),
	"kertenkele3": preload("res://scenes/creatures/enemy_kertenkele3.tscn"),
	"pelte1": preload("res://scenes/creatures/enemy_pelte1.tscn"),
	"pelte2": preload("res://scenes/creatures/enemy_pelte2.tscn"),
	"pelte3": preload("res://scenes/creatures/enemy_pelte3.tscn"),
}

const FAMILY_MULT := {
	"rat": {"hp": 0.5, "dmg": 0.6}, "slime": {"hp": 0.7, "dmg": 0.7},
	"iskelet": {"hp": 1.0, "dmg": 1.0}, "zombie": {"hp": 1.3, "dmg": 1.1},
	"ork": {"hp": 1.25, "dmg": 1.3}, "lich": {"hp": 1.1, "dmg": 1.1},
	"agac": {"hp": 1.8, "dmg": 1.4}, "bitki": {"hp": 1.2, "dmg": 1.0},
	"golem": {"hp": 2.3, "dmg": 1.6}, "mantar": {"hp": 1.3, "dmg": 1.1},
	"demon": {"hp": 1.6, "dmg": 1.3}, "hayalet": {"hp": 0.85, "dmg": 1.1},
	"rontgen": {"hp": 1.15, "dmg": 1.2}, "vampire": {"hp": 1.15, "dmg": 1.25},
	"iblis": {"hp": 0.8, "dmg": 1.0},
	"goblin": {"hp": 0.75, "dmg": 0.9}, "gnoll": {"hp": 1.15, "dmg": 1.2},
	"kertenkele": {"hp": 1.3, "dmg": 1.25}, "pelte": {"hp": 0.8, "dmg": 0.9},
	"filiz": {"hp": 1.2, "dmg": 1.0},
}

const ID_FAMILY := {
	"rat1": "rat", "rat2": "rat", "rat3": "rat",
	"slime1": "slime", "slime2": "slime", "slime3": "slime", "slime4": "slime",
	"slime5": "slime", "slime6": "slime", "slime7": "slime",
	"iskelet1": "iskelet", "iskelet2": "iskelet", "iskelet3": "iskelet",
	"zombie1": "zombie", "zombie2": "zombie", "zombie3": "zombie",
	"lich1": "lich", "lich2": "lich", "lich3": "lich",
	"ork1": "ork", "ork2": "ork", "ork3": "ork",
	"agac1": "agac", "agac2": "agac", "agac3": "agac",
	"bitki1": "bitki", "bitki2": "bitki", "bitki3": "bitki",
	"golem1": "golem", "golem2": "golem", "golem3": "golem",
	"mantar1": "mantar", "mantar2": "mantar", "mantar3": "mantar",
	"demon1": "demon", "demon2": "demon", "demon3": "demon",
	"hayalet1": "hayalet", "hayalet2": "hayalet", "hayalet3": "hayalet",
	"rontgen1": "rontgen", "rontgen2": "rontgen", "rontgen3": "rontgen",
	"vampire1": "vampire", "vampire2": "vampire", "vampire3": "vampire",
	"iblis1": "iblis", "iblis2": "iblis", "iblis3": "iblis",
	"minotaur1": "minotaur", "minotaur9": "minotaur",
	"underground1": "underground", "sandworm1": "sandworm",
	"goblin1": "goblin", "goblin2": "goblin", "goblin3": "goblin",
	"gnoll1": "gnoll", "gnoll2": "gnoll", "gnoll3": "gnoll",
	"kertenkele1": "kertenkele", "kertenkele2": "kertenkele", "kertenkele3": "kertenkele",
	"pelte1": "pelte", "pelte2": "pelte", "pelte3": "pelte",
	"balkabagi1": "balkabagi", "kabak1": "kabak", "yarasa1": "yarasa", "wendigo1": "wendigo", "banshee1": "banshee", "ucansetan1": "ucansetan",
	"gonca1": "gonca", "filiz1": "filiz", "medusa1": "medusa",
	"kardes_kilic1": "kardes_kilic", "kardes_ok1": "kardes_ok", "kardes_buyu1": "kardes_buyu",
}

const LAST_TIER := 10

const TIER_ROSTER := {
	1: ["slime1", "slime1", "iskelet1"],
	2: ["slime1", "iskelet1"],
	3: ["slime1", "zombie1", "iskelet1", "iskelet2"],
	4: ["slime1", "zombie1", "zombie2", "iskelet2"],
	5: ["lich1", "zombie2", "zombie3", "iskelet1", "iskelet2"],
	6: ["ork1", "slime1", "zombie3", "iskelet2"],
	7: ["lich1", "lich2", "ork1", "ork2", "iskelet2"],
	8: ["lich2", "ork2", "ork3", "slime2", "iskelet3"],
	9: ["agac1", "bitki1", "golem1", "mantar1"],
	10: ["agac2", "bitki2", "bitki3", "golem2", "golem3", "mantar2", "mantar3"],
}

const SLIME_START_DELAY := 0.0


func _spawnable_roster(tier: int) -> Array:
	var pool: Dictionary = roster_for_map(MapProfilesScript.current_id())
	var roster: Array = pool.get(tier, pool.get(1, []))
	if GameManager.game_time >= SLIME_START_DELAY:
		return roster
	return roster.filter(func(id: String) -> bool: return not id.begins_with("slime"))


static func last_tier_of(map_id: String) -> int:
	return CastleWavesScript.LAST_WAVE if MapProfilesScript.is_castle_mode_id(map_id) else LAST_TIER


static func last_tier() -> int:
	return last_tier_of(MapProfilesScript.current_id())


static func has_own_pool(map_id: String) -> bool:
	return MapProfilesScript.is_castle_mode_id(map_id) or MapProfilesScript.get_profile(map_id).has("yaratik_havuzu")


static func roster_for_map(map_id: String) -> Dictionary:
	if MapProfilesScript.is_castle_mode_id(map_id):
		return CastleWavesScript.roster_table()
	return MapProfilesScript.get_profile(map_id).get("yaratik_havuzu", TIER_ROSTER)


static func elites_for_map(map_id: String) -> Dictionary:
	if MapProfilesScript.is_castle_mode_id(map_id):
		return CastleWavesScript.elite_table()
	return MapProfilesScript.get_profile(map_id).get("elitler", ELITE_BY_TIER)


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
const KaleOrduScript := preload("res://scripts/kale_ordu.gd")
const KaleSaldiriScript := preload("res://scripts/kale_saldiri.gd")
const CastleCoreScript := preload("res://scripts/castle_core.gd")
const WeaponStandsScript := preload("res://scripts/weapon_stands.gd")
const RunePadsScript := preload("res://scripts/rune_pads.gd")
const KaleKampiScript := preload("res://scripts/kale_kampi.gd")
const ForestCratesScript := preload("res://scripts/forest_crates.gd")
const ForestTreesScript := preload("res://scripts/forest_trees.gd")
const BaseTowerScript := preload("res://scripts/base_tower.gd")
const BaseMarchScript := preload("res://scripts/base_march.gd")
const LaneWarScript := preload("res://scripts/koridor_savasi.gd")
const NEW_BOSS_TIERS := {
	5: ["minotaur1"],
	10: ["kardes_kilic1", "kardes_ok1", "kardes_buyu1"],
}

const NIGHT_BOSS_IDS := ["banshee1"]
const NO_BODY_BLOCK_BOSS_IDS := ["banshee1", "ucansetan1"]

const FIXED_BOSS_STATS := {
	"minotaur1": {"health": 11200.0, "shield": 12600.0,
	 "protection": 0.8, "damage": 100.0, "reward_ref": "iskelet3"},
	"minotaur9": {"health": 2500000.0, "shield": 3000000.0, "protection": 0.9, "damage": 450.0, "reward_ref": "rontgen3", "scale": 2.4},
	"underground1": {"health": 50000.0, "shield": 60000.0, "protection": 0.9, "damage": 0.0, "reward_ref": "iskelet3"},
	"balkabagi1": {"health": 100000.0, "shield": 120000.0, "protection": 0.85, "damage": 100.0, "reward_ref": "ork3", "scale": 1.4},
	"wendigo1": {"health": 200000.0, "shield": 280000.0, "protection": 0.85, "damage": 120.0, "reward_ref": "agac3", "scale": 3.0},
	"ucansetan1": {"health": 1000000.0, "shield": 1200000.0, "protection": 0.9, "damage": 150.0, "reward_ref": "rontgen3", "scale": 1.9},
	"banshee1": {"health": 300000.0, "shield": 480000.0, "protection": 0.9, "damage": 336.0, "reward_ref": "rontgen3", "scale": 1.47},
	"gonca1": {"health": 50000.0, "shield": 60000.0, "protection": 0.92, "damage": 90.0, "reward_ref": "iskelet3", "scale": 1.4},
	"medusa1": {"health": 360000.0, "shield": 480000.0, "protection": 0.9, "damage": 180.0, "reward_ref": "rontgen3", "scale": 1.9},
	"kardes_kilic1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 160.0, "reward_ref": "rontgen3", "scale": 1.75},
	"kardes_ok1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 120.0, "reward_ref": "rontgen3", "scale": 1.75},
	"kardes_buyu1": {"health": 140000.0, "shield": 180000.0, "protection": 0.75, "damage": 130.0, "reward_ref": "rontgen3", "scale": 1.75},
}

const BOSS_SLOT_STATS := {
	5: {"health": 50000.0, "shield": 60000.0},
	10: {"health": 300000.0, "shield": 400000.0},
}
const BOSS_SLOT_OVERRIDES := {
	"underground1": {5: {"health": 36000.0, "shield": 44000.0}},
	"medusa1": {10: {"health": 360000.0, "shield": 480000.0}},
	"kardes_kilic1": {10: {"health": 105000.0, "shield": 135000.0}},
	"kardes_ok1": {10: {"health": 105000.0, "shield": 135000.0}},
	"kardes_buyu1": {10: {"health": 105000.0, "shield": 135000.0}},
}
const BOSS_HOME_TIER := {
	"minotaur1": 3, "underground1": 5, "balkabagi1": 8, "wendigo1": 12, "banshee1": 15, "ucansetan1": 16,
	"gonca1": 5, "medusa1": 10,
	"kardes_kilic1": 10, "kardes_ok1": 10, "kardes_buyu1": 10,
}
const BOSS_SLOT_EXTRA_DAMAGE := {
	"underground1": {5: 0.8},
	"kardes_kilic1": {10: 0.75}, "kardes_ok1": {10: 0.75}, "kardes_buyu1": {10: 0.75},
}


static func boss_slot_damage_mult(id: String, slot_tier: int) -> float:
	if id == CastleWavesScript.FINAL_BOSS_ID:
		return 1.0
	if MapProfilesScript.castle_mode():
		return CastleWavesScript.boss_damage_mult(id, slot_tier, int(BOSS_HOME_TIER.get(id, 1)))
	if not BOSS_SLOT_STATS.has(slot_tier) or not BOSS_HOME_TIER.has(id):
		return 1.0
	var home: float = float(BOSS_HOME_TIER[id])
	var mult: float = (3.0 + 2.2 * float(slot_tier)) / (3.0 + 2.2 * home)
	return mult * float(BOSS_SLOT_EXTRA_DAMAGE.get(id, {}).get(slot_tier, 1.0))


static func boss_fixed_stats(id: String, slot_tier: int) -> Dictionary:
	var fixed: Dictionary = FIXED_BOSS_STATS.get(id, {}).duplicate()
	if id == CastleWavesScript.FINAL_BOSS_ID:
		return fixed
	if MapProfilesScript.castle_mode():
		return CastleWavesScript.boss_stats(id, slot_tier, fixed, int(BOSS_HOME_TIER.get(id, 1)))
	if fixed.is_empty() or not BOSS_SLOT_STATS.has(slot_tier):
		return fixed
	var slot: Dictionary = BOSS_SLOT_OVERRIDES.get(id, {}).get(slot_tier, BOSS_SLOT_STATS[slot_tier])
	fixed["health"] = float(slot["health"])
	fixed["shield"] = float(slot["shield"])
	fixed["damage"] = float(fixed["damage"]) * boss_slot_damage_mult(id, slot_tier)
	return fixed


const SUMMON_STATS := {
	"kabak1": {"hp": 1.4, "speed": 1.2, "reward": 0.3},
	"yarasa1": {"hp": 0.6, "speed": 1.3, "reward": 0.3, "damage": 4.0},
	"filiz1": {"hp": 1.6, "speed": 0.0, "reward": 0.25, "damage": 2.0},
}

const LIMB_IDS := ["sandworm1"]


@export var tier_duration: float = 150.0
@export var boss_trigger_fraction: float = 0.75

@export var base_interval: float = 0.9
@export var min_interval: float = 0.16
@export var difficulty_ramp: float = 0.0004
@export var max_concurrent_enemies: int = 120
const ENEMY_CAP_PER_EXTRA_PLAYER := 35
const EXTRA_PLAYER_SPAWN_RATE := 0.30
@export var min_spawn_distance: float = 480.0
@export var max_spawn_distance: float = 640.0

const DIRECTIONAL_SPAWN_CHANCE := 0.6
const DIRECTIONAL_SPAWN_ARC_DEG := 100.0

const SPAWN_RATE_MULT := 1.5

const AMBUSH_PACK_CHANCE := 0.45
const AMBUSH_PACK_MIN := 2
const AMBUSH_PACK_MAX := 4
const AMBUSH_ARC_DEG := 80.0
const AMBUSH_EXTRA_DISTANCE := 200.0
const AMBUSH_ATTEMPTS := 14


const POWER_LEVEL_PER_TIER := 4.0
const POWER_EXTRA_SPAWN_PER_LEVELS_OVER := 4.0
const POWER_MAX_EXTRA_SPAWNS := 4

const BOSS_HEALTH_MULT := 107.712
const BOSS_DAMAGE_MULT := 4.224
const BOSS_SCALE_MULT := 1.7

const REGULAR_SHIELD_MIN_TIER := 3
const SHIELD_PROTECTION := 0.6
const BOSS_SHIELD_PROTECTION := 0.90
const REGULAR_SHIELD_RATIO := 1.15


static func regular_shield_protection(tier: int) -> float:
	if tier < REGULAR_SHIELD_MIN_TIER:
		return 0.0
	return SHIELD_PROTECTION * clampf(float(tier - REGULAR_SHIELD_MIN_TIER + 1) / float(SHIELD_PHASE_IN_TIERS), 0.0, 1.0)


static func early_durability_cut(tier: int) -> float:
	if tier >= 1 and tier <= EARLY_TIER_MAX:
		return EARLY_TIER_DURABILITY_CUT
	return float(EARLY_CUT_TAPER.get(tier, 1.0))


static func early_damage_taper(tier: int) -> float:
	return float(EARLY_CUT_TAPER.get(tier, 1.0))


static func tier_damage_mult(tier: int, is_boss: bool) -> float:
	if tier < 1:
		return 1.0
	var m: float = 1.0 if is_boss else early_damage_taper(tier)
	if tier >= LATE_TIER_DAMAGE_MIN_TIER:
		m *= LATE_TIER_DAMAGE_MULT
	return m


static func late_durability_mult(tier: int) -> float:
	return LATE_TIER_DURABILITY_MULT if tier >= LATE_TIER_DAMAGE_MIN_TIER else 1.0


const TIER_TOUGHNESS_AT_LAST_TIER := 0.40

static func tier_toughness_mult(tier: int) -> float:
	if tier <= 1:
		return 1.0
	return 1.0 + TIER_TOUGHNESS_AT_LAST_TIER * clampf(float(tier - 1) / float(LAST_TIER - 1), 0.0, 1.0)


static func boss_health_pacing(tier: int) -> float:
	return float((BOSS_PACING.get(tier, [1.0, 1.0]) as Array)[0])


static func boss_damage_pacing(tier: int) -> float:
	return float((BOSS_PACING.get(tier, [1.0, 1.0]) as Array)[1])


static func boss_base_stats(id: String, tier: int) -> Dictionary:
	var family: String = ID_FAMILY.get(id, "")
	var mult: Dictionary = FAMILY_MULT.get(family, {"hp": 1.0, "dmg": 1.0})
	return {
		"health": (10.0 + tier * 9.0) * float(mult["hp"]) * BOSS_HEALTH_MULT * boss_health_pacing(tier),
		"damage": (3.0 + tier * 2.2) * float(mult["dmg"]) * BOSS_DAMAGE_MULT * boss_damage_pacing(tier),
	}


const LATE_PRESSURE := {
	6: {"hp": 1.0, "dmg": 1.0}, 7: {"hp": 1.0, "dmg": 1.0}, 8: {"hp": 1.0, "dmg": 1.0},
	9: {"hp": 1.0, "dmg": 1.0}, 10: {"hp": 1.0, "dmg": 1.0},
}


static func late_pressure(tier: int) -> Dictionary:
	return LATE_PRESSURE.get(tier, {"hp": 1.0, "dmg": 1.0})


func _apply_late_pressure(enemy: Node, tier: int) -> void:
	var lp: Dictionary = late_pressure(tier)
	var hp_mult: float = float(lp["hp"])
	var dmg_mult: float = float(lp["dmg"])
	if hp_mult == 1.0 and dmg_mult == 1.0:
		return
	if enemy.has_method("_ew_wake"):
		enemy._ew_wake()
	enemy.max_health *= hp_mult
	enemy.health = enemy.max_health
	enemy.contact_damage *= dmg_mult
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= dmg_mult
	enemy.health_changed.emit(enemy.health, enemy.max_health)


func _enable_regular_shield(enemy: Node, tier: int) -> void:
	_apply_late_pressure(enemy, tier)
	if tier >= REGULAR_SHIELD_MIN_TIER and enemy.has_method("enable_item_shield"):
		enemy.enable_item_shield(regular_shield_protection(tier), REGULAR_SHIELD_RATIO)
const BOSS_SHIELD_RATIO := 1.3 * 0.9 / 0.85

const GLOBAL_DEFENSE_BUFF := 1.2
const HEALTH_SHIELD_MULT := 2.0196
const BOSS_HEALTH_SHIELD_MULT := 2.244
const BOSS_DEFENSE_CUT_2026_12_13 := 0.8
const BOSS_EXTRA_PLAYER_DEFENSE_MULT := 0.35
const DURABILITY_CUT_2026_09_25 := 0.85
const BOSS_CUT_2026_09_25B := 0.85
const DURABILITY_CUT_2026_09_26 := 0.9
const EARLY_TIER_DURABILITY_CUT := 0.8
const EARLY_TIER_MAX := 2
const SHIELD_PHASE_IN_TIERS := 5
const EARLY_CUT_TAPER := {3: 0.85, 4: 0.90, 5: 0.95}
const LATE_TIER_DAMAGE_MIN_TIER := 3
const LATE_TIER_DAMAGE_MULT := 0.9
const LATE_TIER_DURABILITY_MULT := 0.9
const BOSS_PACING := {3: [0.6, 0.8], 6: [0.75, 0.9], 8: [0.85, 0.95]}
const GLOBAL_DAMAGE_BUFF := 1.8144
const CREATURE_STAT_BOOST := 1.7
const CREATURE_DAMAGE_CUT := 1.0

const GOLD_DROP_CHANCE_MULT := 0.9
const GOLD_DROP_AMOUNT_MULT := 1.5

const WAVE_INTERVAL := 30.0
const WAVE_CHECK_SECONDS := 0.25
const WAVE_MIN_TAIL := 10.0
const WAVE_REFILL_FRACTION := 0.5
const WAVE_CLUMP_SIZE := 14
const WAVE_MAX_CLUMPS := 3
const WAVE_CLUMP_SPACING := 20.0
const WAVE_SPAWN_PER_SECOND := 60.0
const WAVE_MAX_SPAWNS_PER_FRAME := 4

var _spawn_timer: float = 0.0
var _wave_pending: int = 0
var _wave_queue: Array[Dictionary] = []
var _road_rate: float = 0.0
var _road_bearer_window: int = -1
var _wave_check_accum: float = WAVE_CHECK_SECONDS
var _wave_spawn_accum: float = 0.0
var _elite_lookahead: float = 0.0
const DEBUG_RAMP_TEST_ENABLED := false
const DEBUG_RAMP_TEST_SECONDS := 60.0
const DEBUG_RAMP_TEST_TARGET := 200
var _debug_ramp_elapsed: float = 0.0
var _network_sync_timer: float = 0.0
var _next_network_enemy_id: int = 1
const ELITE_BY_TIER := {
	2: "iskelet3",
	4: "zombie3",
	6: "lich3",
	8: "ork3",
	10: "agac3",
}
var _boss_tiers_spawned: Dictionary = {}
var _final_spawned: bool = false

const EndlessMathScript: GDScript = preload("res://scripts/endless_math.gd")
const AdaptivePressureScript := preload("res://scripts/adaptive_pressure.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")
var _pressure: AdaptivePressureScript = AdaptivePressureScript.new()
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
enum RunPhase { NORMAL, VICTORY, ENDLESS }
var _run_phase: int = RunPhase.NORMAL
var _final_bosses: Array = []
var _endless_start_time: float = 0.0
var _endless_layer: int = 0
var _endless_bosses_spawned: Dictionary = {}
var _endless_elite_due: Dictionary = {}
var _endless_elite_spawned: Dictionary = {}

const ELITE_WINDOW_MIN := 0.1
const ELITE_WINDOW_MAX := 0.7
const ELITE_END_MARGIN := 10.0
var _elite_due_time: Dictionary = {}
var _elite_spawned_tiers: Dictionary = {}

const ENEMY_SYNC_NEAR_RADIUS := 1600.0
const ENEMY_SYNC_NEAR_RADIUS_SQ := ENEMY_SYNC_NEAR_RADIUS * ENEMY_SYNC_NEAR_RADIUS
const ENEMY_SYNC_FAR_TIER_SKIP := 4
const EnemySyncCodecScript := preload("res://scripts/enemy_sync_codec.gd")
const ENEMY_SYNC_BATCH := EnemySyncCodecScript.BATCH
var _enemy_sync_tick: int = 0
var _enemy_sync_last_tick: int = -1
var _handover_timer: float = 0.0
var _far_tier_tick: int = 0
var _last_dead_sent: Dictionary = {}
const HP_REPEAT_TICKS := 3
const HP_REFRESH_TICKS := 16
var _hp_sent: Dictionary = {}
var net_enemy_records: int = 0
var net_enemy_records_no_hp: int = 0


var _test_map: bool = false
const SiegeEventsScript := preload("res://scripts/siege_events.gd")
var _siege: Node = null


func _ready() -> void:
	add_to_group("enemy_spawner")
	Enemy._drop_spawn_queue.clear()
	_test_map = MapProfilesScript.is_test_map() or MapProfilesScript.is_showcase()
	if MapProfilesScript.castle_mode():
		tier_duration = CastleWavesScript.WAVE_SECONDS
		_announced_tier = 0
	_siege = SiegeEventsScript.new()
	_siege.name = "SiegeEvents"
	_siege.set("spawner", self)
	add_child(_siege)
	NetworkManager.became_host.connect(_on_became_host)
	NetworkManager.peer_needs_game_catchup.connect(_on_peer_needs_game_catchup)
	var migrated: Dictionary = NetworkManager.peek_migration_handover()
	if not migrated.is_empty() and NetworkManager.is_host:
		var saved: Dictionary = migrated.get("spawner", {})
		if saved.is_empty():
			_on_became_host.call_deferred()
		else:
			import_handover(saved)
	call_deferred("_prepare_enemy_pathing")
	call_deferred("_spawn_castle_core")


func _spawn_castle_core() -> void:
	if not is_inside_tree() or not get_tree().get_nodes_in_group("castle_core").is_empty():
		return
	var host: bool = not NetworkManager.net_active(self) or NetworkManager.is_host
	if not MapProfilesScript.final_boss_mode():
		CastleCoreScript.spawn_for_map(get_tree(), host)
		BaseTowerScript.spawn_for_map(get_tree(), host)
	BaseMarchScript.spawn_for_map(get_tree())
	LaneWarScript.spawn_for_map(get_tree())
	if WeaponStandsScript.get_mgr(get_tree()) == null:
		WeaponStandsScript.spawn_for_map(get_tree())
	RunePadsScript.spawn_for_map(get_tree())
	KaleKampiScript.spawn_for_map(get_tree())
	ForestCratesScript.spawn_for_map(get_tree())
	ForestTreesScript.spawn_for_map(get_tree())


func _prepare_enemy_pathing() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.get_node_or_null("Harita") == null:
		return
	EnemyPathingScript.prepare()


func export_handover() -> Dictionary:
	var done_boss_tiers: Array = []
	for t in _boss_tiers_spawned.keys():
		if not _tier_boss_alive(int(t)):
			done_boss_tiers.append(int(t))
	var done_elite_tiers: Array = []
	var living_elite_tiers: Dictionary = {}
	for enemy: Node in get_tree().get_nodes_in_group("elite_enemies"):
		if is_instance_valid(enemy) and enemy.get("is_dead") != true:
			living_elite_tiers[int(enemy.get_meta("spawn_tier", enemy.get("_current_tier")))] = true
	for t in _elite_spawned_tiers.keys():
		if not living_elite_tiers.has(int(t)):
			done_elite_tiers.append(int(t))
	return {"boss_tiers": done_boss_tiers, "elite_tiers": done_elite_tiers, "final_spawned": _final_spawned,
		"run_phase": _run_phase, "held_total": _held_total, "spawn_tier": _spawn_tier, "announced_tier": _announced_tier,
		"boss_skip": _boss_skip_total, "boss_skipped": _boss_skipped.keys(), "regular_xp_avg": _regular_xp_avg,
		"endless_start": _endless_start_time, "endless_layer": _endless_layer, "endless_bosses": _endless_bosses_spawned.keys(),
		"endless_elite": _endless_elite_spawned.keys(), "pressure": _pressure.value,
		"forest_next": _forest_next_at, "victory_at": _victory_at,
		"kamp": KaleKampiScript.get_mgr(get_tree()).call("state") if KaleKampiScript.get_mgr(get_tree()) != null else PackedFloat32Array(),
		"koridor": LaneWarScript.get_mgr(get_tree()).call("state") if LaneWarScript.get_mgr(get_tree()) != null else {}}


func import_handover(d: Dictionary) -> void:
	_restore_kamp(d.get("kamp", PackedFloat32Array()))
	_restore_lane_war(d.get("koridor", {}))
	for t in d.get("boss_tiers", []):
		_boss_tiers_spawned[int(t)] = true
	for t in d.get("elite_tiers", []):
		_elite_spawned_tiers[int(t)] = true
	_run_phase = int(d.get("run_phase", RunPhase.NORMAL))
	_final_spawned = bool(d.get("final_spawned", false)) and _run_phase != RunPhase.NORMAL
	_held_total = float(d.get("held_total", 0.0))
	_boss_skip_total = float(d.get("boss_skip", 0.0))
	for t in d.get("boss_skipped", []):
		_boss_skipped[int(t)] = true
	_regular_xp_avg = float(d.get("regular_xp_avg", -1.0))
	_spawn_tier = maxi(1, int(d["spawn_tier"])) if d.has("spawn_tier") else _current_tier()
	_announced_tier = maxi(1, int(d["announced_tier"])) if d.has("announced_tier") else _spawn_tier
	_forest_next_at = float(d.get("forest_next", 0.0))
	_victory_at = float(d.get("victory_at", GameManager.game_time))
	_endless_start_time = float(d.get("endless_start", 0.0))
	_endless_layer = int(d.get("endless_layer", 0))
	_pressure.restore(float(d.get("pressure", 1.0)))
	for k in d.get("endless_bosses", []):
		_endless_bosses_spawned[int(k)] = true
	for k in d.get("endless_elite", []):
		_endless_elite_spawned[int(k)] = true
	if _run_phase == RunPhase.VICTORY:
		_reopen_victory_window.call_deferred()


func _restore_kamp(data: Variant) -> void:
	if not (data is PackedFloat32Array) or (data as PackedFloat32Array).is_empty():
		return
	var kamp: Node = KaleKampiScript.get_mgr(get_tree())
	if kamp != null:
		kamp.call("apply_state", data, true)
	else:
		KaleKampiScript.pending = data


func _restore_lane_war(data: Variant) -> void:
	if not (data is Dictionary) or (data as Dictionary).is_empty():
		return
	var war: Node = LaneWarScript.get_mgr(get_tree())
	if war != null:
		war.call("apply_state", data)
	else:
		LaneWarScript.pending = data


func _reopen_victory_window() -> void:
	NetworkManager.victory_reached.emit(GameManager.game_time)


func _on_peer_needs_game_catchup(peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.get("is_dead") == true:
			continue
		var net_id: int = int(enemy.get_meta("network_enemy_id", 0))
		var creature_id: String = str(enemy.get_meta("creature_id", ""))
		if net_id <= 0 or creature_id == "":
			continue
		var is_boss_enemy: bool = enemy.is_in_group("boss") or enemy.get("is_boss") == true
		var enemy_tier: int = int(enemy.get("_current_tier")) if "_current_tier" in enemy else 1
		_rpc_client_spawn_creature.rpc_id(peer_id, creature_id, enemy.global_position, enemy_tier, is_boss_enemy, net_id, false,
				enemy.get("is_elite") == true, int(enemy.get_meta("mp_player_count", 0)), float(enemy.get_meta("pressure", 1.0)))
		_rpc_client_catchup_enemy_state.rpc_id(peer_id, net_id, float(enemy.max_health), float(enemy.item_shield_max),
				enemy.get("is_ability_invisible") == true)
		if enemy.has_method("send_catchup_to_peer"):
			enemy.send_catchup_to_peer(peer_id)
	NetworkManager.sync_run_phase_state.rpc_id(peer_id, _run_phase != RunPhase.NORMAL, _run_phase == RunPhase.ENDLESS,
			_endless_layer, mini(maxi(_announced_tier, 1), LAST_TIER))
	if MapProfilesScript.castle_mode():
		NetworkManager.broadcast_castle_wave.rpc_id(peer_id, maxi(_announced_tier, 1), _castle_wave_ends_at(), true)
	var war: Node = LaneWarScript.get_mgr(get_tree())
	if war != null:
		war.call("send_state_to", peer_id)


func _on_became_host() -> void:
	for core: Node in get_tree().get_nodes_in_group("castle_core"):
		core.call("take_host_role")
	for tower: Node in get_tree().get_nodes_in_group(BaseTowerScript.GROUP):
		tower.call("take_host_role")
	var war: Node = LaneWarScript.get_mgr(get_tree())
	if war != null:
		war.call("take_host_role")
	var max_enemy_id: int = 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_meta("network_enemy_id"):
			max_enemy_id = max(max_enemy_id, int(enemy.get_meta("network_enemy_id")))
	_next_network_enemy_id = max_enemy_id + 1

	var t: float = _tier_time()
	_announced_tier = mini(1 + int(t / tier_duration), last_tier())
	_spawn_tier = _current_tier()
	_adopt_living_bosses()
	for tier in _active_boss_tiers().keys():
		var trigger_time: float = float(int(tier) - 1) * tier_duration
		if t >= trigger_time and _spawn_tier >= int(tier):
			if int(tier) == LAST_TIER and not MapProfilesScript.castle_mode() and not (GameManager.victory_reached or GameManager.endless_active):
				var living: Array = _living_bosses_of(_active_boss_tiers()[tier])
				if not living.is_empty():
					_boss_tiers_spawned[tier] = true
					_final_spawned = true
					_final_bosses = living
					_tier_bosses[tier] = living
				continue
			_boss_tiers_spawned[tier] = true
			var living_tier: Array = _living_bosses_of(_active_boss_tiers()[tier])
			if not living_tier.is_empty():
				_tier_bosses[tier] = living_tier
	for enemy: Node in get_tree().get_nodes_in_group("elite_enemies"):
		if is_instance_valid(enemy):
			_elite_spawned_tiers[int(enemy.get_meta("spawn_tier", enemy.get("_current_tier")))] = true


func _process(delta: float) -> void:
	Enemy.drain_drop_spawn_queue()

	if GameManager.is_game_over:
		return
	if GameManager.invasion_pending:
		return

	if (not NetworkManager.net_active(self) or NetworkManager.is_host) and not _test_map:
		_check_tier_announcement()
		_boss_retreat_tick()
		_check_victory()
		_process_endless()

	if not _any_living_player_outdoors():
		return

	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return

	if NetworkManager.net_active(self):
		_network_sync_timer += delta
		if _network_sync_timer >= 0.15:
			_network_sync_timer = 0.0
			_far_tier_tick += 1
			_broadcast_enemy_states_with_interest_management()
			_handover_timer += 0.15
			if _handover_timer >= 2.0:
				_handover_timer = 0.0
				NetworkManager.publish_host_handover({"spawner": export_handover()})
			NetworkManager.sync_game_time.rpc(GameManager.game_time)

	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		_debug_ramp_elapsed += delta

	if GameManager.debug_enemy_spawns_enabled and _run_phase != RunPhase.VICTORY and not _test_map:
		_process_waves(delta)
		_process_water_ambush(delta)
		_siege.host_tick(delta)
		_pressure_tick(delta)

		_gate_check_accum += delta
		if _gate_check_accum >= GATE_CHECK_SECONDS:
			_gate_check_accum = 0.0
			_check_boss_tiers()
			_check_auto_endless()
			_check_endless_boss_wave()
			_check_forest_boss()
			_check_final_minotaur()


func _pressure_tick(delta: float) -> void:
	if not AdaptivePressureScript.ENABLED or GameModeScript.is_pvp_for(self) or not _pressure.due(delta):
		return
	var crowd: float = float(_regular_enemy_count()) / float(maxi(1, _scaled_enemy_cap()))
	_pressure.sample(_pressure_players(), crowd, _current_tier(), _run_phase == RunPhase.ENDLESS)


func _pressure_players() -> Array:
	var nodes: Array = [get_tree().get_first_node_in_group("player")]
	if NetworkManager.net_active(self):
		nodes.append_array(get_tree().get_nodes_in_group("remote_players"))
	var out: Array = []
	for p: Node in nodes:
		if p == null or not is_instance_valid(p) or not ("match_damage_taken" in p):
			continue
		out.append({
			"id": p.get_instance_id(),
			"hp": float(p.get("health")),
			"max_hp": float(p.get("max_health")),
			"taken": float(p.get("match_damage_taken")),
			"down": p.get("is_dead") == true or p.get("is_downed") == true,
		})
	return out


func _apply_pressure(enemy: Node) -> void:
	var m: float = float(enemy.get_meta("pressure", _pressure.value))
	enemy.set_meta("pressure", m)
	BalanceLogScript.note_pressure(m)
	var level: int = DifficultyScript.NORMAL if GameModeScript.is_pvp_for(self) else GameManager.difficulty
	var hp: float = m * DifficultyScript.hp_mult(level)
	var dmg: float = AdaptivePressureScript.damage_mult(m) * DifficultyScript.dmg_mult(level)
	if is_equal_approx(hp, 1.0) and is_equal_approx(dmg, 1.0):
		return
	enemy.max_health *= hp
	enemy.health = enemy.max_health
	enemy.contact_damage *= dmg
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= dmg
	if enemy.is_boss:
		enemy.set_meta("boss_damage_mult", float(enemy.get_meta("boss_damage_mult", 1.0)) * dmg)
	if enemy.item_shield_max > 0.0:
		enemy.item_shield_max *= hp
		enemy.item_shield_hp = enemy.item_shield_max
		enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	enemy.health_changed.emit(enemy.health, enemy.max_health)


func _broadcast_enemy_states_with_interest_management() -> void:
	var all_enemies: Array = []
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_meta("network_enemy_id"):
			all_enemies.append(enemy)
	if all_enemies.is_empty():
		return

	var main_node: Node = get_tree().current_scene
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	var is_far_tick: bool = (_far_tier_tick % ENEMY_SYNC_FAR_TIER_SKIP) == 0
	_enemy_sync_tick = (_enemy_sync_tick + 1) & 0xFFFF

	for pid in NetworkManager.game_ready_peers():
		var peer_id: int = int(pid)
		if peer_id == local_id or peer_id <= 0:
			continue
		var target_pos: Vector2 = Vector2.ZERO
		var has_target_pos: bool = false
		if main_node and main_node.has_method("_get_remote_player"):
			var rp: Node = main_node._get_remote_player(peer_id)
			if rp and is_instance_valid(rp):
				target_pos = rp.global_position
				has_target_pos = true

		var states: Array = []
		var hp_sent: Dictionary = _hp_sent.get(peer_id, {})
		_hp_sent[peer_id] = hp_sent
		for enemy in all_enemies:
			var net_id: int = int(enemy.get_meta("network_enemy_id"))
			var is_dead_now: bool = enemy.get("is_dead") == true
			var just_died: bool = is_dead_now and not _last_dead_sent.get(net_id, false)
			if has_target_pos and not just_died:
				var dist_sq: float = enemy.global_position.distance_squared_to(target_pos)
				var is_near: bool = dist_sq <= ENEMY_SYNC_NEAR_RADIUS_SQ
				if not is_near and not is_far_tick:
					continue
			var hp_now: float = float(enemy.get("health"))
			var shield_now: float = float(enemy.shield_now() if enemy.has_method("shield_now") else enemy.get("item_shield_hp"))
			states.append([
				net_id,
				enemy.global_position,
				is_dead_now,
				hp_now,
				shield_now,
				enemy.get("is_raging") == true,
				int(enemy.get("chill_stacks") if "chill_stacks" in enemy else 0),
				int(enemy.get("last_attacker_peer_id") if "last_attacker_peer_id" in enemy else 0),
				not hp_must_send(hp_sent, net_id, hp_now, shield_now),
			])
		for chunk: Array in EnemySyncCodecScript.split_by_bytes(states):
			_sync_enemy_positions.rpc_id(peer_id, _enemy_sync_tick, EnemySyncCodecScript.encode(_enemy_sync_tick, chunk))
		net_enemy_records += states.size()
		for st: Array in states:
			if st[8] == true:
				net_enemy_records_no_hp += 1

	var _next_last_dead_sent: Dictionary = {}
	for enemy in all_enemies:
		var net_id: int = int(enemy.get_meta("network_enemy_id"))
		_next_last_dead_sent[net_id] = enemy.get("is_dead") == true
	_last_dead_sent = _next_last_dead_sent
	if (_enemy_sync_tick % HP_REFRESH_TICKS) == 0:
		var ready_peers: Array = NetworkManager.game_ready_peers()
		for pid in _hp_sent.keys():
			if not ready_peers.has(pid):
				_hp_sent.erase(pid)
				continue
			var d: Dictionary = _hp_sent[pid]
			for nid in d.keys():
				if not _last_dead_sent.has(nid):
					d.erase(nid)


static func hp_must_send(sent: Dictionary, net_id: int, hp: float, shield: float) -> bool:
	var r: Array = sent.get(net_id, [])
	if r.is_empty():
		sent[net_id] = [hp, shield, HP_REPEAT_TICKS, 0]
		return true
	if float(r[0]) != hp or float(r[1]) != shield:
		r[0] = hp
		r[1] = shield
		r[2] = HP_REPEAT_TICKS
		r[3] = 0
		return true
	if int(r[2]) > 0:
		r[2] = int(r[2]) - 1
		r[3] = 0
		return true
	if int(r[3]) + 1 >= HP_REFRESH_TICKS:
		r[3] = 0
		return true
	r[3] = int(r[3]) + 1
	return false


func _current_tier() -> int:
	var tier: int = 1 + int(_tier_time() / tier_duration)
	return clampi(tier, 1, last_tier())


var _announced_tier: int = 1
var _announce_poll_msec: int = 0
const ANNOUNCE_POLL_MSEC := 250
const GATE_CHECK_SECONDS := 0.25
var _gate_check_accum: float = GATE_CHECK_SECONDS


static func lane_mode() -> bool:
	return MapProfilesScript.castle_mode() and MapProfilesScript.creatures_from_base()


func _castle_wave_ends_at() -> float:
	if not lane_mode() and _is_boss_slot_tier(_spawn_tier):
		return -1.0
	return GameManager.game_time + maxf(0.0, float(_spawn_tier) * tier_duration - _tier_time())


func _check_tier_announcement() -> void:
	var castle: bool = MapProfilesScript.castle_mode()
	if castle and _run_phase == RunPhase.VICTORY:
		return
	var time_tier: int = mini(1 + int(_tier_time() / tier_duration), last_tier())
	if time_tier < _announced_tier:
		_announced_tier = time_tier
		_spawn_tier = mini(_spawn_tier, _current_tier())
		_gate_wait_started_msec = 0
		return
	var now_msec: int = Time.get_ticks_msec()
	if _gate_wait_started_msec != 0 and now_msec - _announce_poll_msec < ANNOUNCE_POLL_MSEC:
		return
	_announce_poll_msec = now_msec
	_resolve_spawn_tier()
	_gate_rush_tick()
	_boss_hold_rescue_tick()
	var started: int = _spawn_tier
	if started > _announced_tier:
		_announced_tier = started
		if castle:
			NetworkManager.broadcast_castle_wave.rpc(started, _castle_wave_ends_at(), false)
		else:
			NetworkManager.broadcast_creature_tier_reached.rpc(started)


const TIER_HOLD_EPSILON := 0.001
var _tier_bosses: Dictionary = {}
var _held_total: float = 0.0


func _tier_boss_alive(tier: int) -> bool:
	for b in _tier_bosses.get(tier, []):
		if is_instance_valid(b) and b.get("is_dead") != true:
			return true
	return false


const EARLY_FAST_TIERS := 4
const EARLY_FAST_TIER_SEC := 110.0
const EARLY_TIER_SPAWN_MULT := 150.0 / 110.0


static func tier_clock_from_raw(raw: float, tier_dur: float, fast: bool) -> float:
	if not fast or tier_dur <= EARLY_FAST_TIER_SEC:
		return raw
	var fast_end: float = float(EARLY_FAST_TIERS) * EARLY_FAST_TIER_SEC
	if raw <= fast_end:
		return raw * tier_dur / EARLY_FAST_TIER_SEC
	return raw + float(EARLY_FAST_TIERS) * (tier_dur - EARLY_FAST_TIER_SEC)


func _tier_clock_rate() -> float:
	if not GameManager.fast_early_tiers or tier_duration <= EARLY_FAST_TIER_SEC:
		return 1.0
	return tier_duration / EARLY_FAST_TIER_SEC if _tier_time() < float(EARLY_FAST_TIERS) * tier_duration else 1.0


func _tier_time() -> float:
	var now: float = GameManager.game_time
	if _run_phase == RunPhase.VICTORY and MapProfilesScript.castle_mode():
		now = minf(now, _victory_at)
	var raw: float = now - _held_total
	if raw < 0.0:
		_held_total = 0.0
		_boss_skip_total = 0.0
		raw = now
	if lane_mode():
		return raw
	raw += _boss_skip_total
	var effective: float = tier_clock_from_raw(raw, tier_duration, GameManager.fast_early_tiers)
	for tier in _tier_bosses.keys():
		if not _tier_boss_alive(int(tier)):
			if not _boss_skipped.has(tier) and int(tier) < last_tier() and _run_phase != RunPhase.ENDLESS:
				_boss_skipped[tier] = true
				var end_t: float = float(tier) * tier_duration
				if effective < end_t and effective >= float(int(tier) - 1) * tier_duration:
					_boss_skip_total += end_t - effective
					effective = end_t
			continue
		var boundary: float = float(tier) * tier_duration - TIER_HOLD_EPSILON
		if effective > boundary:
			_held_total += effective - boundary
			effective = boundary
	return effective


func is_tier_held_by_boss() -> bool:
	var effective: float = _tier_time()
	for tier in _tier_bosses.keys():
		if _tier_boss_alive(int(tier)) and effective >= float(tier) * tier_duration - TIER_HOLD_EPSILON * 2.0:
			return true
	return false


const BOSS_RETREAT_MAX_SEC := 6.0
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const BOSS_SOLO_HEALTH_MULT := 1.2
const BOSS_SOLO_DAMAGE_MULT := 1.35
const BOSS_OWN_RAGE_PREFIX := "kardes_"
var _boss_retreat_tier: int = 0
var _boss_retreat_until_msec: int = 0
var _boss_skip_total: float = 0.0
var _boss_skipped: Dictionary = {}
var _regular_xp_avg: float = -1.0


func _is_boss_slot_tier(tier: int) -> bool:
	return tier >= 1 and tier <= last_tier() and _active_boss_tiers().has(tier)


func is_boss_tier_quiet() -> bool:
	if lane_mode() or _run_phase == RunPhase.ENDLESS or not _is_boss_slot_tier(_spawn_tier):
		return false
	return not _boss_tiers_spawned.has(_spawn_tier) or _tier_boss_alive(_spawn_tier)


func is_boss_retreat_active() -> bool:
	return _boss_retreat_until_msec != 0


func _start_boss_retreat(tier: int) -> void:
	_boss_retreat_tier = tier
	_boss_retreat_until_msec = maxi(1, Time.get_ticks_msec() + int(BOSS_RETREAT_MAX_SEC * 1000.0))
	_clear_wave()
	var rect: Rect2 = GameManager.get_map_world_rect()
	var center: Vector2 = rect.get_center()
	if not rect.has_area():
		var anchors: Array[Vector2] = _living_player_positions()
		center = anchors[0] if not anchors.is_empty() else Vector2.ZERO
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.is_in_group("boss") or not e.has_meta("spawn_tier") \
				or not e.has_method("begin_boss_retreat"):
			continue
		e.begin_boss_retreat(center)
	_boss_retreat_tick()


func _boss_retreat_tick() -> void:
	if _boss_retreat_until_msec == 0:
		return
	var timeout: bool = Time.get_ticks_msec() >= _boss_retreat_until_msec
	var anchors: Array[Vector2] = _living_player_positions()
	var vision_r: float = VisionFogScript.current_radius(get_tree())
	var gone := PackedInt32Array()
	var left: int = 0
	for e: Node in get_tree().get_nodes_in_group(&"boss_retreat"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var p: Vector2 = (e as Node2D).global_position
		var vanish: bool = timeout or TerrainCollisionScript.in_water(p)
		if not vanish:
			vanish = true
			for ap: Vector2 in anchors:
				if VisionFogScript.normalized_distance(p - ap, vision_r, VisionFogScript.VISION_WIDTH_SCALE) <= GATE_RUSH_VISION_MARGIN:
					vanish = false
					break
		if vanish:
			var nid: int = int(e.get_meta("network_enemy_id", 0))
			if nid > 0:
				gone.append(nid)
			e.finish_boss_retreat()
		else:
			left += 1
	if not gone.is_empty() and NetworkManager.net_active(self) and NetworkManager.is_host:
		for pid in NetworkManager.game_ready_peers():
			_rpc_boss_retreat_vanish.rpc_id(int(pid), gone)
	if left == 0:
		_boss_retreat_until_msec = 0


@rpc("any_peer", "call_remote", "reliable")
func _rpc_boss_retreat_vanish(nids: PackedInt32Array) -> void:
	if not NetworkManager._from_host():
		return
	for nid in nids:
		var e: Node = NetworkManager.find_enemy_by_net_id(int(nid))
		if e != null and is_instance_valid(e) and e.has_method("finish_boss_retreat"):
			e.finish_boss_retreat()


func _boss_tier_xp_bonus() -> float:
	if _regular_xp_avg <= 0.0:
		return 0.0
	return _regular_xp_avg * tier_duration / maxf(_current_interval(), 0.01)


func _apply_boss_solo_buff(enemy: Node, id: String, tier: int) -> void:
	if id == CastleWavesScript.FINAL_BOSS_ID:
		return
	if CastleWavesScript.is_forest_boss(id) if MapProfilesScript.castle_mode() else not BOSS_SLOT_STATS.has(tier):
		return
	enemy.max_health *= BOSS_SOLO_HEALTH_MULT
	enemy.health = enemy.max_health
	enemy.item_shield_max *= BOSS_SOLO_HEALTH_MULT
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.contact_damage *= BOSS_SOLO_DAMAGE_MULT
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= BOSS_SOLO_DAMAGE_MULT
	enemy.set_meta("boss_damage_mult", float(enemy.get_meta("boss_damage_mult", 1.0)) * BOSS_SOLO_DAMAGE_MULT)
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	if not id.begins_with(BOSS_OWN_RAGE_PREFIX) and enemy.has_method("enable_boss_rage"):
		enemy.enable_boss_rage()


func _player_count() -> int:
	return NetworkManager.game_player_count()


const TIER_1_CAP_SCALE := 0.25
const CROWD_FULL_TIER_SPANS := 14.0

func _tier_crowding_scale() -> float:
	return crowding_scale_at(_tier_time(), tier_duration)


static func crowding_scale_at(tier_time: float, tier_dur: float) -> float:
	var progress: float = clampf(tier_time / (CROWD_FULL_TIER_SPANS * maxf(tier_dur, 0.001)), 0.0, 1.0)
	return lerp(TIER_1_CAP_SCALE, 1.0, progress)

func _regular_enemy_count() -> int:
	return get_tree().get_nodes_in_group("enemies").size() - get_tree().get_nodes_in_group("guards").size() - get_tree().get_nodes_in_group("summons").size() \
			- get_tree().get_nodes_in_group("mission_copies").size() - get_tree().get_nodes_in_group(CastleWavesScript.FOREST_BOSS_GROUP).size()


func _scaled_enemy_cap() -> int:
	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		return DEBUG_RAMP_TEST_TARGET
	if KaleSaldiriScript.active():
		var war: Node = KaleSaldiriScript.get_mgr(get_tree()) if is_inside_tree() else null
		return CastleWavesScript.road_cap(_player_count(), _current_tier(), war != null and bool(war.get("assault")))
	var cap: int = max(1, int(round(player_enemy_cap(_player_count()) * _tier_crowding_scale())))
	if _run_phase == RunPhase.ENDLESS:
		cap += EndlessMathScript.extra_enemy_cap(_endless_layer)
	elif MapProfilesScript.castle_mode():
		cap += EndlessMathScript.extra_enemy_cap(maxi(_current_tier() - LAST_TIER, 0))
	return cap


func player_enemy_cap(players: int) -> int:
	return maxi(1, max_concurrent_enemies + (maxi(1, players) - 1) * ENEMY_CAP_PER_EXTRA_PLAYER)


func _current_interval() -> float:
	if DEBUG_RAMP_TEST_ENABLED and _debug_ramp_elapsed < DEBUG_RAMP_TEST_SECONDS:
		return DEBUG_RAMP_TEST_SECONDS / float(DEBUG_RAMP_TEST_TARGET)
	var t: float = GameManager.game_time
	var solo_interval: float = max(min_interval, base_interval - t * difficulty_ramp)
	var player_multiplier: float = 1.0 + float(_player_count() - 1) * EXTRA_PLAYER_SPAWN_RATE
	return max(min_interval * 0.65, solo_interval / player_multiplier) / SPAWN_RATE_MULT


func _any_living_player_outdoors() -> bool:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		var local_indoors: bool = local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
		var local_in_merchant_zone: bool = local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
		if not local_indoors and not local_in_merchant_zone and not _underground(local_p):
			return true
	if NetworkManager.net_active(self):
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_in_merchant_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_in_merchant_zone and not _underground(rp):
				return true
	return false


func _find_any_living_player_anchor() -> Node:
	var local_p: Node = get_tree().get_first_node_in_group("player")
	var local_alive: bool = local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true
	var local_indoors: bool = local_alive and local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
	var local_in_merchant_zone: bool = local_alive and local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
	if local_alive and not local_indoors and not local_in_merchant_zone and not _underground(local_p):
		return local_p
	var fallback: Node = null
	if NetworkManager.net_active(self):
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_in_merchant_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_in_merchant_zone and not _underground(rp):
				return rp
			if fallback == null:
				fallback = rp
	if local_alive:
		return local_p
	return fallback


func _find_any_living_player_position():
	var anchor: Node = _find_any_living_player_anchor()
	return anchor.global_position if anchor and is_instance_valid(anchor) else null


func _anchor_movement_direction(anchor: Node) -> Vector2:
	if not anchor or not is_instance_valid(anchor):
		return Vector2.ZERO
	var v: Vector2 = Vector2.ZERO
	if "_network_velocity" in anchor:
		v = anchor._network_velocity
	elif "velocity" in anchor:
		v = anchor.velocity
	if v.length() > 5.0:
		return v.normalized()
	return Vector2.ZERO


func _power_extra_spawn_count() -> int:
	var expected_level: float = float(_current_tier()) * POWER_LEVEL_PER_TIER
	var team_lvl: int = GameManager.team_level
	if GameModeScript.is_pvp_for(self):
		team_lvl = maxi(team_lvl, PvpNetScript.top_team_level())
	var levels_over: float = float(team_lvl) - expected_level
	if levels_over <= 0.0:
		return 0
	return clampi(int(levels_over / POWER_EXTRA_SPAWN_PER_LEVELS_OVER), 0, POWER_MAX_EXTRA_SPAWNS)


var _spawn_tier: int = 1

const GATE_SURVIVOR_RADIUS := 1600.0
const GATE_MAX_WAIT_MSEC := 90000
var _gate_wait_started_msec: int = 0

const VisionFogScript := preload("res://scripts/vision_fog.gd")
const GATE_RUSH_DELAY_MSEC := 1000
const GATE_RUSH_SPEED_MULT := 3.0
const GATE_RUSH_VISION_MARGIN := 1.3
var _gate_rush_active: bool = false

const GATE_RESCUE_DELAY_MSEC := 12000
const BOSS_HOLD_RESCUE_MSEC := 30000
var _boss_hold_started_msec: int = 0


func _rescue_stuck_enemy(e: Node, anchors: Array[Vector2]) -> void:
	if MapProfilesScript.creatures_from_base():
		return
	if anchors.is_empty() or not e.has_method("teleport_to"):
		return
	var from: Vector2 = (e as Node2D).global_position
	var nearest: Vector2 = anchors[0]
	for ap: Vector2 in anchors:
		if ap.distance_squared_to(from) < nearest.distance_squared_to(from):
			nearest = ap
	e.teleport_to(_spawn_position_for(str(e.get_meta("creature_id", "")), nearest, e.is_in_group("boss")))


func _boss_hold_rescue_tick() -> void:
	if _tier_bosses.is_empty() or not is_tier_held_by_boss():
		_boss_hold_started_msec = 0
		return
	var now_msec: int = Time.get_ticks_msec()
	if _boss_hold_started_msec == 0:
		_boss_hold_started_msec = now_msec
		return
	if now_msec - _boss_hold_started_msec < BOSS_HOLD_RESCUE_MSEC:
		return
	var anchors: Array[Vector2] = _living_player_positions()
	if anchors.is_empty():
		return
	var vision_r: float = VisionFogScript.current_radius(get_tree())
	for tier in _tier_bosses.keys():
		for b in _tier_bosses[tier]:
			if not is_instance_valid(b) or b.get("is_dead") == true or not (b is Node2D):
				continue
			var seen: bool = false
			for ap: Vector2 in anchors:
				if VisionFogScript.normalized_distance((b as Node2D).global_position - ap, vision_r, VisionFogScript.VISION_WIDTH_SCALE) <= GATE_RUSH_VISION_MARGIN:
					seen = true
					break
			if not seen:
				_rescue_stuck_enemy(b, anchors)
	_boss_hold_started_msec = now_msec


func _gate_rush_tick() -> void:
	var now_msec: int = Time.get_ticks_msec()
	var wait_started: int = _gate_wait_started_msec
	var waiting: bool = wait_started != 0 and now_msec - wait_started >= GATE_RUSH_DELAY_MSEC
	if not waiting and not _gate_rush_active:
		return
	var gate_tier: int = _current_tier()
	var anchors: Array[Vector2] = _living_player_positions()
	var vision_r: float = VisionFogScript.current_radius(get_tree())
	var any_rushed: bool = false
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.has_method("set_gate_rush"):
			continue
		if e.is_in_group("boss") or e.get("is_retreating") == true:
			continue
		var want: float = 1.0
		if waiting and e.get("is_dead") != true and not e.is_in_group("boss"):
			var t: int = int(e.get_meta("spawn_tier", 0))
			if t > 0 and t < gate_tier and not anchors.is_empty():
				var holds_gate: bool = false
				var in_sight: bool = false
				for ap: Vector2 in anchors:
					var off: Vector2 = (e as Node2D).global_position - ap
					if off.length_squared() <= GATE_SURVIVOR_RADIUS * GATE_SURVIVOR_RADIUS:
						holds_gate = true
					if VisionFogScript.normalized_distance(off, vision_r, VisionFogScript.VISION_WIDTH_SCALE) <= GATE_RUSH_VISION_MARGIN:
						in_sight = true
				if holds_gate and not in_sight:
					want = GATE_RUSH_SPEED_MULT
					any_rushed = true
					if now_msec - wait_started >= GATE_RESCUE_DELAY_MSEC and now_msec - int(e.get_meta("gate_rescue_msec", -GATE_RESCUE_DELAY_MSEC)) >= GATE_RESCUE_DELAY_MSEC:
						e.set_meta("gate_rescue_msec", now_msec)
						_rescue_stuck_enemy(e, anchors)
		e.set_gate_rush(want)
	_gate_rush_active = any_rushed


func _living_player_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		out.append((local_p as Node2D).global_position)
	if NetworkManager.net_active(self):
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and rp.get("is_dead") != true:
				out.append((rp as Node2D).global_position)
	return out


func _older_tier_survivor_count(time_tier: int) -> int:
	var n: int = 0
	var anchors: Array[Vector2] = _living_player_positions()
	var radius_sq: float = GATE_SURVIVOR_RADIUS * GATE_SURVIVOR_RADIUS
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.is_in_group("boss") or e.get("is_retreating") == true:
			continue
		var t: int = int(e.get_meta("spawn_tier", 0))
		if t > 0 and t < time_tier:
			if not anchors.is_empty():
				var near: bool = false
				for ap in anchors:
					if ap.distance_squared_to((e as Node2D).global_position) <= radius_sq:
						near = true
						break
				if not near:
					continue
			n += 1
	return n


func _resolve_spawn_tier() -> int:
	var time_tier: int = _current_tier()
	if _spawn_tier < time_tier:
		if MapProfilesScript.castle_mode() or (_run_phase != RunPhase.ENDLESS and _is_boss_slot_tier(time_tier)) or _older_tier_survivor_count(time_tier) == 0:
			_open_gate(time_tier)
		else:
			var now_msec: int = Time.get_ticks_msec()
			if _gate_wait_started_msec == 0:
				_gate_wait_started_msec = now_msec
			elif now_msec - _gate_wait_started_msec >= GATE_MAX_WAIT_MSEC:
				_open_gate(time_tier)
	else:
		_gate_wait_started_msec = 0
	return _spawn_tier if _spawn_tier >= time_tier else 0


func _open_gate(time_tier: int) -> void:
	_spawn_tier = time_tier
	_gate_wait_started_msec = 0
	if lane_mode():
		return
	if _run_phase != RunPhase.ENDLESS and _is_boss_slot_tier(time_tier) and _boss_retreat_tier != time_tier \
			and not _boss_tiers_spawned.has(time_tier):
		_start_boss_retreat(time_tier)
	if _spawn_timer <= WAVE_INTERVAL:
		_spawn_timer = 0.0


func is_tier_gate_waiting() -> bool:
	var time_tier: int = _current_tier()
	return _spawn_tier < time_tier and _older_tier_survivor_count(time_tier) > 0


func _outdoor_living_players() -> Array[Node]:
	var out: Array[Node] = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p and is_instance_valid(local_p) and local_p.get("is_dead") != true:
		var indoors: bool = local_p.has_method("is_indoors_now") and local_p.is_indoors_now()
		var in_zone: bool = local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()
		if not indoors and not in_zone and not _underground(local_p):
			out.append(local_p)
	if NetworkManager.net_active(self):
		for rp: Node in get_tree().get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
				continue
			var rp_indoors: bool = rp.get("is_indoors") if "is_indoors" in rp else false
			var rp_zone: bool = rp.get("is_in_merchant_zone") if "is_in_merchant_zone" in rp else false
			if not rp_indoors and not rp_zone and not _underground(rp):
				out.append(rp)
	return out


static func _underground(n: Node) -> bool:
	if n.get("in_limbo") == true:
		return true
	if n is Node2D and BaseZonesScript.shelters((n as Node2D).global_position):
		return true
	var v: Variant = n.get("in_dungeon")
	return v != null and str(v) != ""


func _wave_anchors() -> Array[Node]:
	var out: Array[Node] = _outdoor_living_players()
	if out.is_empty():
		var fallback: Node = _find_any_living_player_anchor()
		if fallback:
			out.append(fallback)
	return out


func _ambush_spawn_position(center: Vector2, bias_dir: Vector2) -> Variant:
	if MapProfilesScript.creatures_from_base():
		return null
	var half_arc: float = deg_to_rad(AMBUSH_ARC_DEG) * 0.5
	for _attempt in range(AMBUSH_ATTEMPTS):
		var angle: float = bias_dir.angle() + randf_range(-half_arc, half_arc)
		var dist: float = randf_range(min_spawn_distance, max_spawn_distance + AMBUSH_EXTRA_DISTANCE)
		var pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * dist
		if _spawn_point_invalid(pos):
			continue
		if EnemyPathingScript.line_blocked(center, pos):
			return pos
	return null


func _process_waves(delta: float) -> void:
	if lane_mode():
		_process_lane_waves(delta)
		return
	var before: float = _spawn_timer
	_spawn_timer -= delta
	_wave_check_accum += delta
	if _wave_check_accum >= WAVE_CHECK_SECONDS or (before > 0.0 and _spawn_timer <= 0.0):
		_wave_check_accum = 0.0
		_wave_tick()
	_drain_wave_queue(delta)


func _process_lane_waves(delta: float) -> void:
	var war: Node = LaneWarScript.get_mgr(get_tree())
	if war != null and float(war.get("calm")) > 0.0:
		_clear_wave()
		_spawn_timer = 0.0
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_queue_lane_wave()
	_drain_wave_queue(delta)


func _queue_lane_wave() -> bool:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0 or _spawnable_roster(tier).is_empty():
		return false
	_spawn_timer = CastleWavesScript.ROAD_WAVE_SECONDS if MapProfilesScript.single_road() else CastleWavesScript.LANE_WAVE_SECONDS
	_elite_lookahead = 0.0
	_clear_wave()
	var lanes: int = maxi(MapProfilesScript.creature_lanes().size(), 1)
	var count: int = CastleWavesScript.road_wave_count(tier, _player_count()) if MapProfilesScript.single_road() else CastleWavesScript.lane_wave_count(tier)
	var base: Vector2 = MapProfilesScript.creature_base_rect().get_center()
	var bearer: bool = false
	if MapProfilesScript.single_road():
		var war: Node = KaleSaldiriScript.get_mgr(get_tree())
		var span: float = CastleWavesScript.ROAD_WAVE_SECONDS
		var density: float = KaleSaldiriScript.road_density(_tier_time(), span, tier_duration, _player_count(), war != null and bool(war.call("has_column")))
		var adapt: float = 1.0 if war == null else KaleSaldiriScript.count_mult(float(war.get("adapt")), _pressure.value)
		count = maxi(1, roundi(CastleWavesScript.road_total(tier, _player_count()) * density * adapt / float(lanes)))
		_road_rate = float(count * lanes) / span
		bearer = tier >= KaleSaldiriScript.COLUMN_MIN_TIER and density > 1.0 and _road_bearer_window != floori(_tier_time() / tier_duration)
		if bearer:
			_road_bearer_window = floori(_tier_time() / tier_duration)
	for i in range(count):
		for lane in range(lanes):
			_wave_queue.append({"center": base, "anchor": base, "index": i, "size": count, "tier": tier, "lane": lane})
	if bearer and not _wave_queue.is_empty():
		_wave_queue[_wave_queue.size() / 2]["sancak"] = true
	if MapProfilesScript.single_road():
		var army: Node = KaleOrduScript.get_mgr(get_tree())
		if army != null:
			army.call("road_wave")
	return true


func _wave_tick() -> void:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0 or is_boss_tier_quiet():
		_clear_wave()
		return
	if _spawn_timer <= 0.0 and _start_wave(tier):
		return
	_release_wave_group(tier, false)


static func wave_window(tier_time: float, tier: int, tier_dur: float, held: bool, last: int = LAST_TIER) -> float:
	if held or tier >= last:
		return WAVE_INTERVAL
	var left: float = float(tier) * tier_dur - tier_time
	if left < WAVE_MIN_TAIL:
		return 0.0
	return left if left < WAVE_INTERVAL + WAVE_MIN_TAIL else WAVE_INTERVAL


func _start_wave(tier: int) -> bool:
	var held: bool = is_tier_held_by_boss()
	var now: float = _tier_time()
	var window: float = wave_window(now, tier, tier_duration, held, last_tier())
	if window <= 0.0 or _spawnable_roster(tier).is_empty():
		return false
	var anchors: Array[Node] = _wave_anchors()
	if anchors.is_empty():
		return false
	_clear_wave()
	_spawn_timer = WAVE_INTERVAL / _tier_clock_rate()
	var last_of_tier: bool = not held and tier < last_tier() and now + window >= float(tier) * tier_duration - 0.01
	_elite_lookahead = window if last_of_tier else 0.0
	_wave_pending = _wave_size(window, anchors)
	_release_wave_group(tier, true)
	return true


func _wave_size(window: float, anchors: Array[Node]) -> int:
	var ticks: float = window / _current_interval()
	var total: float = ticks * float(1 + _power_extra_spawn_count())
	var pack_extra: float = float(AMBUSH_PACK_MIN + AMBUSH_PACK_MAX) * 0.5 - 1.0
	for anchor: Node in anchors:
		var dir: Vector2 = _anchor_movement_direction(anchor)
		if dir != Vector2.ZERO and _ambush_spawn_position((anchor as Node2D).global_position, dir) != null:
			total += ticks / float(anchors.size()) * AMBUSH_PACK_CHANCE * pack_extra
	if _tier_time() < float(EARLY_FAST_TIERS) * tier_duration:
		total *= EARLY_TIER_SPAWN_MULT
	if _run_phase != RunPhase.ENDLESS and _tier_boss_alive(last_tier()):
		total *= FINAL_BOSS_WAVE_MULT
	return maxi(1, roundi(total))


const FINAL_BOSS_WAVE_MULT := 0.5


func _release_wave_group(tier: int, first: bool) -> void:
	if _wave_pending <= 0 or not _wave_queue.is_empty():
		return
	var cap: int = _scaled_enemy_cap()
	var room: int = cap - _regular_enemy_count()
	if room <= 0 or (not first and room < mini(_wave_pending, ceili(float(cap) * WAVE_REFILL_FRACTION))):
		return
	var anchors: Array[Node] = _wave_anchors()
	if anchors.is_empty():
		return
	var count: int = mini(_wave_pending, room)
	_wave_pending -= count
	_queue_clumps(count, tier, anchors)


func _queue_clumps(count: int, tier: int, anchors: Array[Node]) -> void:
	anchors.shuffle()
	for a in range(anchors.size()):
		var share: int = count / anchors.size() + (1 if a < count % anchors.size() else 0)
		if share <= 0:
			continue
		var anchor_pos: Vector2 = (anchors[a] as Node2D).global_position
		var bias_dir: Vector2 = _anchor_movement_direction(anchors[a])
		var clumps: int = clampi(ceili(float(share) / float(WAVE_CLUMP_SIZE)), 1, WAVE_MAX_CLUMPS)
		for c in range(clumps):
			var size: int = share / clumps + (1 if c < share % clumps else 0)
			var center: Variant = null
			if bias_dir != Vector2.ZERO and randf() < AMBUSH_PACK_CHANCE:
				center = _ambush_spawn_position(anchor_pos, bias_dir)
			if center == null:
				center = _random_spawn_position(anchor_pos, false, bias_dir)
			for i in range(size):
				_wave_queue.append({"center": center, "anchor": anchor_pos, "index": i, "size": size, "tier": tier})


func _wave_member_position(center: Vector2, anchor_pos: Vector2, index: int, size: int) -> Vector2:
	if index == 0:
		return center
	if MapProfilesScript.creatures_from_base():
		return base_spawn_point()
	var radius: float = WAVE_CLUMP_SPACING * sqrt(float(size))
	var keep: float = minf(center.distance_to(anchor_pos), min_spawn_distance)
	for _attempt in range(8):
		var candidate: Vector2 = center + Vector2.from_angle(randf() * TAU) * radius * sqrt(randf())
		if candidate.distance_to(anchor_pos) >= keep and not _spawn_point_invalid(candidate) \
				and not BaseZonesScript.near_any(candidate, BASE_SPAWN_MARGIN):
			return candidate
	return center


func _drain_wave_queue(delta: float) -> void:
	if _wave_queue.is_empty():
		_wave_spawn_accum = 0.0
		return
	var road: bool = MapProfilesScript.single_road() and lane_mode()
	_wave_spawn_accum = minf(_wave_spawn_accum + delta * (_road_rate if road else WAVE_SPAWN_PER_SECOND), float(WAVE_MAX_SPAWNS_PER_FRAME))
	if _wave_spawn_accum < 1.0:
		return
	var room: int = _scaled_enemy_cap() - _regular_enemy_count()
	while _wave_spawn_accum >= 1.0 and not _wave_queue.is_empty():
		if room <= 0:
			if road:
				_wave_spawn_accum = 1.0
				return
			_wave_pending += _wave_queue.size()
			_wave_queue.clear()
			return
		_spawn_wave_member(_wave_queue.pop_front())
		_wave_spawn_accum -= 1.0
		room -= 1


func _spawn_wave_member(entry: Dictionary) -> void:
	var tier: int = int(entry["tier"])
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return
	var extra: bool = entry.has("sancak")
	var elite: bool = extra or _roll_elite_for(tier)
	var id: String = (_pick_elite_id(tier) if elite else roster[randi() % roster.size()])
	var lane: int = int(entry.get("lane", -1))
	var spawn_pos: Vector2 = base_spawn_point() if lane >= 0 \
			else _wave_member_position(entry["center"], entry["anchor"], int(entry["index"]), int(entry["size"]))
	var back_id: String = "" if elite else back_line_id(MapProfilesScript.current(), tier, randf())
	if back_id != "":
		id = back_id
		if lane < 0:
			spawn_pos = _back_line_position(spawn_pos, entry["anchor"])
	var sneak: bool = false
	if not elite and KaleSaldiriScript.active():
		var sneak_id: String = sneak_line_id(tier, randf())
		if sneak_id != "":
			id = sneak_id
			sneak = true
			back_id = ""
	var enemy: Node = _spawn_regular_at(id, spawn_pos, tier, _scale_tier_for(tier), elite)
	if enemy != null and KaleSaldiriScript.active():
		KaleSaldiriScript.assign_role(enemy, id, sneak)
		if extra:
			enemy.set_meta("kale_ek_sancak", true)
	if enemy == null and elite:
		if not extra:
			_unroll_elite(tier)
	elif enemy != null and back_id != "":
		enemy.set_meta("arka_saf", true)
	if enemy != null and lane >= 0:
		_enlist_on_lane(enemy, lane)


func _enlist_on_lane(enemy: Node, lane: int) -> void:
	enemy.set_meta("lane", lane)
	var march: Node = get_tree().get_first_node_in_group(BaseMarchScript.GROUP)
	if march != null and march.has_method("enlist"):
		march.call("enlist", enemy)


static func sneak_line_id(tier: int, roll: float) -> String:
	var line: Dictionary = CastleWavesScript.sneak_line(tier)
	if line.is_empty() or roll >= float(line["share"]):
		return ""
	var ids: Array = line["ids"]
	return str(ids[randi() % ids.size()])


func spawn_column_member(tier: int, pos: Vector2, lane: int) -> Node:
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty() or GameManager.is_game_over:
		return null
	var id: String = roster[randi() % roster.size()]
	var sneak_id: String = sneak_line_id(tier, randf())
	if sneak_id != "":
		id = sneak_id
	var enemy: Node = _spawn_regular_at(id, pos, tier, _scale_tier_for(tier), false)
	if enemy == null:
		return null
	KaleSaldiriScript.assign_role(enemy, id, sneak_id != "")
	_enlist_on_lane(enemy, lane)
	return enemy


const BACK_LINE_EXTRA := 110.0


static func back_line_id(profile: Dictionary, tier: int, roll: float) -> String:
	var back: Dictionary = CastleWavesScript.back_line(tier) if bool(profile.get("kale_modu", false)) else profile.get("arka_saf", {})
	if back.is_empty() or tier < int(back.get("tier_from", 99)) or roll >= float(back.get("share", 0.0)):
		return ""
	var ids: Array = back.get("ids", [])
	return "" if ids.is_empty() else str(ids[randi() % ids.size()])


func _back_line_position(pos: Vector2, anchor_pos: Vector2) -> Vector2:
	var away: Vector2 = pos - anchor_pos
	if away.length() < 1.0:
		return pos
	var back: Vector2 = pos + away.normalized() * BACK_LINE_EXTRA + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	if _spawn_point_invalid(back) or BaseZonesScript.near_any(back, BASE_SPAWN_MARGIN):
		return pos
	return back


func _clear_wave() -> void:
	_wave_pending = 0
	_wave_queue.clear()


func _spawn_regular_at(id: String, spawn_pos: Vector2, tier: int, scale_tier: int, elite: bool) -> Node:
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, spawn_pos, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	_apply_spawn_base(enemy, id, scale_tier, elite)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	if elite:
		_apply_elite(enemy)
	else:
		var xp: float = float(enemy.xp_value)
		if KaleSaldiriScript.active():
			_apply_road_loot(enemy, tier)
		_regular_xp_avg = xp if _regular_xp_avg < 0.0 else lerpf(_regular_xp_avg, xp, 0.05)

	if NetworkManager.net_active(self) and NetworkManager.is_host:
		_announce_spawn(enemy, id, spawn_pos, scale_tier, false, network_id, false, elite)
	return enemy


func _apply_road_loot(enemy: Node, tier: int) -> void:
	var share: float = CastleWavesScript.road_loot_share(tier, _player_count())
	enemy.set_meta("loot_share", share)
	enemy.xp_value = float(enemy.xp_value) * share
	enemy.gold_chance = float(enemy.gold_chance) * share
	enemy.orb_count = maxi(1, roundi(float(enemy.orb_count) * share))


const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
const FxSuPusuScript := preload("res://scripts/fx_su_pusu.gd")
var _water_ambush_on: int = -1
var _water_ambush_accum: float = 0.0
var _water_wade_time: Dictionary = {}
var _water_ambush_cd: Dictionary = {}


func _process_water_ambush(delta: float) -> void:
	if _water_ambush_on < 0:
		_water_ambush_on = 1 if BataklikTehlike.enabled() else 0
	if _water_ambush_on == 0:
		return
	_water_ambush_accum += delta
	if _water_ambush_accum < BataklikTehlike.PUSU_CHECK:
		return
	var step: float = _water_ambush_accum
	_water_ambush_accum = 0.0
	var main_node: Node = get_tree().current_scene
	var wade: Node = main_node.get_node_or_null("WadeFx") if main_node else null
	if wade == null or not wade.has_method("is_wading"):
		return
	var seen := {}
	for p: Node in _outdoor_living_players():
		if not (p is Node2D):
			continue
		var key: int = p.get_instance_id()
		seen[key] = true
		var cd: float = maxf(float(_water_ambush_cd.get(key, 0.0)) - step, 0.0)
		_water_ambush_cd[key] = cd
		if not bool(wade.call("is_wading", p)):
			_water_wade_time[key] = 0.0
			continue
		var wt: float = float(_water_wade_time.get(key, 0.0)) + step
		_water_wade_time[key] = wt
		if BataklikTehlike.pusu_ready(wt, cd) and randf() < BataklikTehlike.PUSU_CHANCE:
			if _start_water_ambush((p as Node2D).global_position, wade):
				_water_ambush_cd[key] = BataklikTehlike.PUSU_COOLDOWN
				_water_wade_time[key] = 0.0
	for key in _water_wade_time.keys():
		if not seen.has(key):
			_water_wade_time.erase(key)
			_water_ambush_cd.erase(key)


func _start_water_ambush(center: Vector2, wade: Node) -> bool:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0 or is_boss_tier_quiet():
		return false
	var roster: Array = _spawnable_roster(tier).filter(func(i: String) -> bool: return BataklikTehlike.pusu_id_ok(i))
	if roster.is_empty():
		return false
	var n: int = mini(randi_range(BataklikTehlike.PUSU_PACK_MIN, BataklikTehlike.PUSU_PACK_MAX), _scaled_enemy_cap() - _regular_enemy_count())
	if n <= 0:
		return false
	var spots: PackedVector2Array = _water_ambush_spots(center, n, wade)
	if spots.is_empty():
		return false
	var ids: Array = []
	for i in range(spots.size()):
		ids.append(roster[randi() % roster.size()])
	_spawn_water_ambush_fx(spots)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		for pid in NetworkManager.game_ready_peers():
			_rpc_water_ambush_fx.rpc_id(int(pid), spots)
	get_tree().create_timer(BataklikTehlike.PUSU_WARN, false).timeout.connect(_finish_water_ambush.bind(spots, ids, tier))
	return true


func _water_ambush_spots(center: Vector2, n: int, wade: Node) -> PackedVector2Array:
	var out := PackedVector2Array()
	for _i in range(n):
		for _attempt in range(BataklikTehlike.PUSU_ATTEMPTS):
			var pos: Vector2 = (center + Vector2.from_angle(randf() * TAU) * randf_range(BataklikTehlike.PUSU_DIST_MIN, BataklikTehlike.PUSU_DIST_MAX)).floor()
			if float(wade.call("water_at", pos)) <= 0.0 or _spawn_point_invalid(pos):
				continue
			var crowded: bool = false
			for q in out:
				if q.distance_to(pos) < 16.0:
					crowded = true
					break
			if not crowded:
				out.append(pos)
				break
	return out


func _finish_water_ambush(spots: PackedVector2Array, ids: Array, tier: int) -> void:
	if GameManager.is_game_over or (NetworkManager.net_active(self) and not NetworkManager.is_host):
		return
	var scale_tier: int = _scale_tier_for(tier)
	for i in range(mini(spots.size(), ids.size())):
		if _regular_enemy_count() >= _scaled_enemy_cap():
			return
		var enemy: Node = _spawn_regular_at(str(ids[i]), spots[i], tier, scale_tier, false)
		if enemy:
			enemy.set_meta("water_ambush", true)


func _spawn_water_ambush_fx(spots: PackedVector2Array) -> void:
	var main_node: Node = get_tree().current_scene
	if main_node == null:
		return
	for p in spots:
		var fx: Node2D = FxSuPusuScript.new()
		fx.position = p.floor()
		main_node.add_child(fx)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_water_ambush_fx(spots: PackedVector2Array) -> void:
	if not NetworkManager._from_host():
		return
	_spawn_water_ambush_fx(spots)


var _boss_table: Dictionary = {}
var _boss_table_map: String = ""


func _active_boss_tiers() -> Dictionary:
	var map_id: String = MapProfilesScript.current_id()
	if map_id != _boss_table_map:
		_boss_table_map = map_id
		_boss_table = {}
		var options: Dictionary = boss_options_for_map(map_id)
		for tier in options.keys():
			_boss_table[tier] = (options[tier] as Array).pick_random()
	return _boss_table


static func boss_options_for_map(map_id: String) -> Dictionary:
	if MapProfilesScript.is_castle_mode_id(map_id):
		var waves: Dictionary = {}
		var table: Dictionary = CastleWavesScript.boss_table()
		for w in table.keys():
			waves[w] = [table[w]]
		return waves
	var main: Dictionary = boss_tiers_for_map(map_id)
	var extra: Dictionary = MapProfilesScript.get_profile(map_id).get("boss_secenekleri", {})
	var out: Dictionary = {}
	for tier in main.keys():
		out[tier] = [main[tier]] + (extra.get(tier, []) as Array)
	return out


func _adopt_living_bosses() -> void:
	var table: Dictionary = _active_boss_tiers()
	var options: Dictionary = boss_options_for_map(_boss_table_map)
	for tier in options.keys():
		for group: Array in options[tier]:
			if not _living_bosses_of(group).is_empty():
				table[tier] = group


static func boss_tiers_for_map(map_id: String) -> Dictionary:
	if MapProfilesScript.is_test_map_id(map_id):
		return {}
	var t: Variant = MapProfilesScript.get_profile(map_id).get("bosslar", null)
	return t if t is Dictionary and not (t as Dictionary).is_empty() else NEW_BOSS_TIERS


static func needs_night(ids: Array) -> bool:
	for id in ids:
		if NIGHT_BOSS_IDS.has(str(id)):
			return true
	return false


func _living_bosses_of(ids: Array) -> Array:
	var out: Array = []
	for b: Node in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and b.get("is_dead") != true and ids.has(str(b.get_meta("creature_id", ""))):
			out.append(b)
	return out


func _check_boss_tiers() -> void:
	var boss_tiers: Dictionary = _active_boss_tiers()
	if boss_tiers.is_empty():
		return
	var t: float = _tier_time()
	_resolve_spawn_tier()
	for tier in boss_tiers.keys():
		if _boss_tiers_spawned.has(tier) or _spawn_tier < int(tier):
			continue
		if t >= float(int(tier) - 1) * tier_duration and not is_boss_retreat_active():
			if needs_night(boss_tiers[tier]) and not _night_ready_for_boss():
				continue
			_boss_tiers_spawned[tier] = true
			var spawned: Array = _spawn_boss_group(boss_tiers[tier], tier)
			if not spawned.is_empty():
				var bonus: float = _boss_tier_xp_bonus() / float(spawned.size())
				for b: Node in spawned:
					b.set("xp_value", round(float(b.get("xp_value")) + bonus))
			if spawned.is_empty():
				_boss_tiers_spawned.erase(tier)
			elif int(tier) == LAST_TIER and not MapProfilesScript.castle_mode():
				_final_spawned = true
				_final_bosses = spawned


func seconds_until_next_boss() -> float:
	var best: float = INF
	if _run_phase == RunPhase.ENDLESS:
		if not GameManager.endless_has_boss_waves():
			return best
		var elapsed: float = GameManager.game_time - _endless_start_time
		for layer in [_endless_layer, _endless_layer + 1]:
			if EndlessMathScript.is_boss_wave_layer(layer) and not _endless_bosses_spawned.has(layer):
				best = minf(best, maxf(0.0, EndlessMathScript.boss_trigger_elapsed(layer, tier_duration) - elapsed))
		return best
	var t: float = _tier_time()
	var rate: float = maxf(_tier_clock_rate(), 1.0)
	var tiers: Dictionary = _active_boss_tiers()
	for tier in tiers.keys():
		if _boss_tiers_spawned.has(tier):
			continue
		best = minf(best, maxf(0.0, float(int(tier) - 1) * tier_duration - t) / rate)
	return best


func _night_ready_for_boss() -> bool:
	var atmo: Node = get_tree().get_first_node_in_group("atmosphere")
	if atmo == null or not atmo.has_method("set_night_lock"):
		return true
	atmo.call("set_night_lock", true)
	return bool(atmo.call("is_deep_night"))


func _spawn_boss_group(ids: Array, tier: int) -> Array:
	var anchor_pos = _find_any_living_player_position()
	if anchor_pos == null:
		return []
	var spawned_bosses: Array = []
	for id in ids:
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, _spawn_position_for(str(id), anchor_pos, true), network_id)
		if not enemy:
			continue
		spawned_bosses.append(enemy)
		enemy.add_to_group("boss")
		_setup_boss_enemy(enemy, id, tier)
		if NetworkManager.net_active(self) and NetworkManager.is_host:
			_announce_spawn(enemy, id, enemy.global_position, tier, true, network_id, true, false)
	if _active_boss_tiers().has(tier) and not spawned_bosses.is_empty():
		_tier_bosses[tier] = spawned_bosses
	if not spawned_bosses.is_empty():
		_play_boss_arrival(ids)
	return spawned_bosses


func _announce_spawn(enemy: Node, id: String, pos: Vector2, tier: int, is_boss: bool, network_id: int, announce: bool, is_elite: bool) -> void:
	var player_count: int = int(enemy.get_meta("mp_player_count", 0))
	var pressure: float = float(enemy.get_meta("pressure", 1.0))
	for pid in NetworkManager.game_ready_peers():
		_rpc_client_spawn_creature.rpc_id(int(pid), id, pos, tier, is_boss, network_id, announce, is_elite, player_count, pressure)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_catchup_enemy_state(network_id: int, max_hp: float, shield_max: float, invisible: bool) -> void:
	if not NetworkManager._from_host():
		return
	var enemy: Node = NetworkManager.find_enemy_by_net_id(network_id)
	if enemy == null or not is_instance_valid(enemy):
		return
	enemy.max_health = max_hp
	enemy.health = minf(float(enemy.health), max_hp)
	enemy.item_shield_max = shield_max
	enemy.item_shield_hp = minf(float(enemy.item_shield_hp), shield_max)
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	if invisible and enemy.has_method("set_ability_invisible"):
		enemy.set_ability_invisible(true)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_spawn_creature(id: String, pos: Vector2, tier: int, is_boss: bool, network_id: int, announce: bool = false, is_elite: bool = false, player_count: int = 0, pressure: float = 1.0) -> void:
	if not NetworkManager._from_host():
		return
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return
	enemy.set_meta("pressure", pressure)
	if is_boss and announce:
		_play_boss_arrival([id])
	if is_boss:
		enemy.add_to_group(_boss_group_of(id))
		_setup_boss_enemy(enemy, id, tier, player_count)
	elif LIMB_IDS.has(id):
		return
	elif SUMMON_STATS.has(id):
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy, player_count)
		_apply_summon_stats(enemy, SUMMON_STATS[id])
	else:
		_apply_spawn_base(enemy, id, tier, is_elite)
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy, player_count)
		if is_elite:
			_apply_elite(enemy)


static func _boss_group_of(id: String) -> StringName:
	return CastleWavesScript.FOREST_BOSS_GROUP if MapProfilesScript.castle_mode() and CastleWavesScript.is_forest_boss(id) else &"boss"


func _setup_boss_enemy(enemy: Node, id: String, tier: int, player_count: int = 0) -> void:
	var fixed: Dictionary = boss_fixed_stats(id, tier)
	enemy.set_meta("boss_id", id)
	enemy.set_meta("boss_damage_mult", boss_slot_damage_mult(id, tier))
	if NO_BODY_BLOCK_BOSS_IDS.has(id):
		enemy.set("no_body_block", true)
	BalanceLogScript.note_boss_spawn(id, player_count if player_count > 0 else _player_count())
	var base_stats: Dictionary = boss_base_stats(str(fixed.get("reward_ref", id)), tier)
	if enemy.has_method("apply_boss_stats"):
		enemy.apply_boss_stats(float(base_stats["health"]), float(base_stats["damage"]), float(fixed.get("scale", BOSS_SCALE_MULT)), tier)
	if enemy.has_method("enable_item_shield"):
		enemy.enable_item_shield(BOSS_SHIELD_PROTECTION, BOSS_SHIELD_RATIO)
	_apply_global_buff(enemy, player_count)
	if not fixed.is_empty():
		_apply_fixed_boss_stats(enemy, fixed)
		if not MapProfilesScript.castle_mode():
			_apply_endless_boss_wave_mult(enemy, tier)
	_apply_boss_solo_buff(enemy, id, tier)
	_apply_boss_defense_cut(enemy)
	_apply_pressure(enemy)
	_attach_boss_bar(enemy)


func _apply_boss_defense_cut(enemy: Node) -> void:
	enemy.max_health *= BOSS_DEFENSE_CUT_2026_12_13
	enemy.health = enemy.max_health
	enemy.item_shield_max *= BOSS_DEFENSE_CUT_2026_12_13
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


func _apply_fixed_boss_stats(enemy: Node, fixed: Dictionary) -> void:
	var extra_players: int = maxi(0, int(enemy.get_meta("mp_player_count", 1)) - 1)
	var defense_mult: float = 1.0 + float(extra_players) * BOSS_EXTRA_PLAYER_DEFENSE_MULT
	enemy.max_health = float(fixed["health"]) * defense_mult
	enemy.health = enemy.max_health
	enemy.item_shield_max = float(fixed["shield"]) * defense_mult
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.shield_protection = float(fixed["protection"])
	enemy.contact_damage = float(fixed["damage"]) * CREATURE_DAMAGE_CUT
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage = float(fixed["damage"]) * CREATURE_DAMAGE_CUT
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


func _apply_endless_boss_wave_mult(enemy: Node, scale_tier: int) -> void:
	var hp_mult: float = EndlessMathScript.boss_health_mult(scale_tier)
	var dmg_mult: float = EndlessMathScript.boss_damage_mult(scale_tier)
	if hp_mult == 1.0 and dmg_mult == 1.0:
		return
	enemy.max_health *= hp_mult
	enemy.health = enemy.max_health
	enemy.item_shield_max *= hp_mult
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.contact_damage *= dmg_mult
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= dmg_mult
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


func _pick_elite_id(roster_tier: int) -> String:
	if _run_phase == RunPhase.ENDLESS:
		var all_ids: Array = elites_for_map(MapProfilesScript.current_id()).values()
		return str(all_ids[randi() % all_ids.size()])
	return str(elite_candidates(roster_tier)[0])


const ELITE_POWER_OFFSET := 2
static func pool_stats(id: String, tier: int, elite: bool) -> Dictionary:
	if not elite:
		return {}
	var power: float = float(mini(maxi(tier, 1), LAST_TIER) + ELITE_POWER_OFFSET)
	var mult: Dictionary = FAMILY_MULT.get(ID_FAMILY.get(id, ""), {"hp": 1.0, "dmg": 1.0})
	return {
		"health": (10.0 + 9.0 * power) * maxf(1.0, float(mult["hp"])),
		"damage": (3.0 + 2.2 * power) * float(mult["dmg"]),
		"xp": 2.0 + 2.0 * power,
	}


const SCENE_STATS := ["max_health", "contact_damage", "speed", "xp_value", "orb_count", "gold_chance", "gold_min", "gold_max"]
static var _scene_stats_cache: Dictionary = {}
static var _pool_curve_cache: Dictionary = {}


static func scene_stats(id: String) -> Dictionary:
	if _scene_stats_cache.has(id):
		return _scene_stats_cache[id]
	var out: Dictionary = {}
	var state: SceneState = (SCENES[id] as PackedScene).get_state()
	for i in range(state.get_node_property_count(0)):
		var prop: String = String(state.get_node_property_name(0, i))
		if SCENE_STATS.has(prop):
			out[prop] = float(state.get_node_property_value(0, i))
	_scene_stats_cache[id] = out
	return out


static func _family_weight(id: String, stat: String) -> float:
	return float((FAMILY_MULT.get(ID_FAMILY.get(id, ""), {}) as Dictionary).get(stat, 1.0))


static func _family_trait(id: String, stat: String) -> float:
	return float((FAMILY_TRAITS.get(ID_FAMILY.get(id, ""), {}) as Dictionary).get(stat, 1.0))


static func _reward_refs(ref_ids: Array, ids: Array) -> Dictionary:
	var refs: Array = ref_ids.duplicate()
	refs.sort_custom(func(a: String, b: String) -> bool:
		var xa: float = float(scene_stats(a)["xp_value"])
		var xb: float = float(scene_stats(b)["xp_value"])
		return xa < xb if xa != xb else a < b)
	var own: Array = ids.duplicate()
	own.sort_custom(func(a: String, b: String) -> bool:
		var ha: float = _family_weight(a, "hp")
		var hb: float = _family_weight(b, "hp")
		return ha < hb if ha != hb else a < b)
	var out: Dictionary = {"": refs[refs.size() / 2]}
	for i in range(own.size()):
		out[own[i]] = refs[int((float(i) + 0.5) / float(own.size()) * float(refs.size()))]
	return out


static func _pool_curve(map_id: String, tier: int) -> Dictionary:
	var key: String = "%s|%d|%s" % [map_id, tier, MapProfilesScript.single_road()]
	if _pool_curve_cache.has(key):
		return _pool_curve_cache[key]
	var ref: Dictionary = {}
	var ref_ids: Array = TIER_ROSTER[mini(tier, LAST_TIER)]
	for stat: String in ["max_health", "contact_damage", "speed", "xp_value"]:
		var total: float = 0.0
		for id: String in ref_ids:
			var v: float = float(scene_stats(id)[stat])
			if stat == "max_health":
				v *= _family_trait(id, "health")
			elif stat == "speed":
				v *= _family_trait(id, "speed")
			total += v
		ref[stat] = total / float(ref_ids.size())
	var ids: Array = roster_for_map(map_id)[tier]
	var hp: float = 0.0
	var dmg: float = 0.0
	var spd: float = 0.0
	for id: String in ids:
		hp += _family_weight(id, "hp") * _family_trait(id, "health")
		dmg += _family_weight(id, "dmg")
		spd += float(scene_stats(id)["speed"]) * _family_trait(id, "speed")
	var n: float = float(ids.size())
	var curve: Dictionary = {
		"hp": float(ref["max_health"]) * n / hp,
		"dmg": float(ref["contact_damage"]) * n / dmg,
		"speed": float(ref["speed"]) * n / spd,
		"xp": float(ref["xp_value"]),
		"reward_ref": _reward_refs(ref_ids, ids),
	}
	_pool_curve_cache[key] = curve
	return curve


static func map_stats(map_id: String, id: String, tier: int) -> Dictionary:
	if not has_own_pool(map_id) or not FAMILY_MULT.has(ID_FAMILY.get(id, "")):
		return {}
	var curve: Dictionary = _pool_curve(map_id, clampi(tier, 1, last_tier_of(map_id)))
	var base: Dictionary = scene_stats(id)
	var refs: Dictionary = curve["reward_ref"]
	var reward: Dictionary = scene_stats(str(refs.get(id, refs[""])))
	var castle: bool = MapProfilesScript.is_castle_mode_id(map_id)
	var bonus: float = CastleWavesScript.REWARD_MULT if castle else 1.0
	var lane_hp: float = (CastleWavesScript.road_health_mult(tier) if MapProfilesScript.single_road() else CastleWavesScript.LANE_HEALTH_MULT) if castle else 1.0
	var lane_dmg: float = (CastleWavesScript.ROAD_DAMAGE_MULT if MapProfilesScript.single_road() else CastleWavesScript.LANE_DAMAGE_MULT) if castle else 1.0
	var lane_reward: float = CastleWavesScript.LANE_REWARD_MULT if castle else 1.0
	return {
		"health_mult": float(curve["hp"]) * _family_weight(id, "hp") / float(base["max_health"]) * lane_hp,
		"damage_mult": float(curve["dmg"]) * _family_weight(id, "dmg") / float(base["contact_damage"]) * lane_dmg,
		"speed_mult": float(curve["speed"]),
		"xp": float(curve["xp"]) * bonus * lane_reward,
		"orbs": reward["orb_count"],
		"gold_chance": float(reward["gold_chance"]) * bonus,
		"gold_min": int(round(float(reward["gold_min"]) * lane_reward)),
		"gold_max": int(round(float(reward["gold_max"]) * lane_reward)),
	}


func _apply_spawn_base(enemy: Node, id: String, scale_tier: int, elite: bool) -> void:
	if elite:
		_apply_base_stats(enemy, pool_stats(id, scale_tier, true))
		if lane_mode():
			enemy.max_health *= CastleWavesScript.LANE_ELITE_HEALTH_MULT
			enemy.health = enemy.max_health
		return
	var stats: Dictionary = map_stats(MapProfilesScript.current_id(), id, scale_tier)
	if stats.is_empty():
		return
	if enemy.has_method("_ew_wake"):
		enemy._ew_wake()
	enemy.max_health *= float(stats["health_mult"])
	enemy.health = enemy.max_health
	enemy.contact_damage *= float(stats["damage_mult"])
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= float(stats["damage_mult"])
	enemy.speed *= float(stats["speed_mult"])
	enemy.xp_value = float(stats["xp"])
	enemy.orb_count = int(stats["orbs"])
	enemy.gold_chance = float(stats["gold_chance"])
	enemy.gold_min = int(stats["gold_min"])
	enemy.gold_max = int(stats["gold_max"])


func _apply_base_stats(enemy: Node, stats: Dictionary) -> void:
	if stats.is_empty():
		return
	if enemy.has_method("_ew_wake"):
		enemy._ew_wake()
	var old_contact: float = float(enemy.contact_damage)
	var new_contact: float = float(stats["damage"])
	if enemy.ranged_damage > 0.0 and old_contact > 0.0:
		enemy.ranged_damage *= new_contact / old_contact
	enemy.contact_damage = new_contact
	enemy.max_health = float(stats["health"])
	enemy.health = enemy.max_health
	enemy.xp_value = float(stats["xp"])


func _apply_elite(enemy: Node) -> void:
	if enemy.has_method("make_elite"):
		enemy.make_elite()
		if KaleSaldiriScript.active():
			KaleSaldiriScript.raise_banner(enemy)


static func elite_candidates(roster_tier: int) -> Array:
	var elites: Dictionary = elites_for_map(MapProfilesScript.current_id())
	if elites.has(roster_tier):
		return [elites[roster_tier]]
	if elites.has(roster_tier + 1):
		return [elites[roster_tier + 1]]
	var tiers: Array = elites.keys()
	tiers.sort()
	var pick: int = int(tiers[0])
	for t in tiers:
		if int(t) <= roster_tier:
			pick = int(t)
	return [elites[pick]]


static func elite_tier(roster_tier: int) -> bool:
	return roster_tier >= 1 and roster_tier <= last_tier()


func _unroll_elite(roster_tier: int) -> void:
	if _run_phase == RunPhase.ENDLESS:
		_endless_elite_spawned.erase(_endless_layer)
	else:
		_elite_spawned_tiers.erase(roster_tier)


func _roll_elite(tier: int) -> bool:
	if not elite_tier(tier) or _elite_spawned_tiers.has(tier):
		return false
	var now: float = _tier_time()
	if not _elite_due_time.has(tier):
		var latest: float = float(tier) * tier_duration - ELITE_END_MARGIN
		if _active_boss_tiers().has(tier):
			latest = minf(latest, float(tier - 1) * tier_duration + 0.5 * tier_duration)
		_elite_due_time[tier] = minf(now + randf_range(ELITE_WINDOW_MIN, ELITE_WINDOW_MAX) * tier_duration, latest)
	if now + _elite_lookahead < float(_elite_due_time[tier]):
		return false
	_elite_spawned_tiers[tier] = true
	return true


func _scale_tier_for(roster_tier: int) -> int:
	if _run_phase == RunPhase.ENDLESS:
		return EndlessMathScript.scale_tier(_endless_layer)
	return roster_tier


func _roll_elite_for(roster_tier: int) -> bool:
	if _run_phase == RunPhase.ENDLESS:
		return _roll_endless_elite()
	return _roll_elite(roster_tier)


func _roll_endless_elite() -> bool:
	var layer: int = _endless_layer
	if _endless_elite_spawned.has(layer):
		return false
	var elapsed: float = GameManager.game_time - _endless_start_time
	if not _endless_elite_due.has(layer):
		_endless_elite_due[layer] = EndlessMathScript.layer_start_elapsed(layer, tier_duration) \
				+ randf_range(ELITE_WINDOW_MIN, ELITE_WINDOW_MAX) * tier_duration
	if elapsed < float(_endless_elite_due[layer]):
		return false
	_endless_elite_spawned[layer] = true
	return true


func _final_boss_last_attacker() -> int:
	var attacker: int = 0
	for boss in _final_bosses:
		if is_instance_valid(boss) and int(boss.get("last_attacker_peer_id")) > 0:
			attacker = int(boss.get("last_attacker_peer_id"))
	return attacker


func _check_victory() -> void:
	if _run_phase != RunPhase.NORMAL or GameManager.victory_reached or not _final_spawned or _final_bosses.is_empty():
		return
	for boss in _final_bosses:
		if is_instance_valid(boss) and boss.get("is_dead") != true:
			return
	_begin_victory()


func _check_final_minotaur() -> void:
	if not MapProfilesScript.final_boss_mode() or _final_spawned or _run_phase != RunPhase.NORMAL or GameManager.victory_reached:
		return
	if GameManager.game_time < CastleWavesScript.FINAL_SECONDS:
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	var spawned: Array = _spawn_boss_group([CastleWavesScript.FINAL_BOSS_ID], 1)
	if spawned.is_empty():
		return
	_final_spawned = true
	_final_bosses = spawned


func castle_destroyed() -> void:
	if _run_phase == RunPhase.VICTORY or MapProfilesScript.final_boss_mode():
		return
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	_begin_victory()


func _begin_victory() -> void:
	_run_phase = RunPhase.VICTORY
	_victory_at = GameManager.game_time
	if GameModeScript.is_pvp_for(self):
		var pvp_net: Node = NetworkManager.get_node_or_null("PvpNet")
		if pvp_net != null:
			pvp_net.host_final_boss_killed(_final_boss_last_attacker())
			_rpc_victory_dissolve.rpc()
			return
	NetworkManager.broadcast_victory.rpc(GameManager.game_time)
	_rpc_victory_dissolve.rpc()


@rpc("any_peer", "call_local", "reliable")
func _rpc_victory_dissolve() -> void:
	if not NetworkManager._from_host():
		return
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.has_method("dismiss_without_reward"):
			enemy.dismiss_without_reward()


func begin_endless() -> bool:
	if _run_phase != RunPhase.VICTORY:
		return false
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return false
	_enter_endless()
	return true


func _check_auto_endless() -> void:
	if MapProfilesScript.castle_mode() or _run_phase != RunPhase.NORMAL:
		return
	if _active_boss_tiers().has(LAST_TIER):
		return
	if _tier_time() < float(LAST_TIER) * tier_duration:
		return
	_enter_endless()


func _resume_castle_waves() -> void:
	_run_phase = RunPhase.NORMAL
	_held_total += maxf(0.0, GameManager.game_time - _victory_at)
	_forest_next_at = maxf(_forest_next_at, GameManager.game_time + CastleWavesScript.FOREST_RESPAWN)
	_clear_wave()
	_spawn_timer = 0.0
	NetworkManager.broadcast_endless_started.rpc()
	NetworkManager.broadcast_castle_wave.rpc(maxi(_announced_tier, 1), _castle_wave_ends_at(), true)


func _enter_endless() -> void:
	if MapProfilesScript.castle_mode():
		_resume_castle_waves()
		return
	_run_phase = RunPhase.ENDLESS
	_endless_start_time = GameManager.game_time
	_endless_layer = 1
	_endless_bosses_spawned.clear()
	_endless_elite_due.clear()
	_endless_elite_spawned.clear()
	_clear_wave()
	_elite_lookahead = 0.0
	_spawn_timer = 0.0
	NetworkManager.broadcast_endless_started.rpc()


func _process_endless() -> void:
	if _run_phase != RunPhase.ENDLESS:
		return
	var layer: int = EndlessMathScript.layer_for_elapsed(GameManager.game_time - _endless_start_time, tier_duration)
	if layer > _endless_layer:
		_endless_layer = layer
		NetworkManager.broadcast_endless_layer.rpc(layer)


func _check_endless_boss_wave() -> void:
	if not GameManager.endless_has_boss_waves():
		return
	if _run_phase != RunPhase.ENDLESS or _endless_bosses_spawned.has(_endless_layer):
		return
	if not EndlessMathScript.is_boss_wave_layer(_endless_layer):
		return
	var elapsed: float = GameManager.game_time - _endless_start_time
	if elapsed < EndlessMathScript.boss_trigger_elapsed(_endless_layer, tier_duration):
		return
	var pool: Array = _collapse_trio(_endless_wave_pool())
	var ids: Array = EndlessMathScript.pick_wave_ids(pool, clampi(EndlessMathScript.pool_wave_size(_endless_layer), 1, pool.size()))
	ids = with_whole_trio(ids)
	var spawned: Array = _spawn_boss_group(ids, EndlessMathScript.scale_tier(_endless_layer))
	if not spawned.is_empty():
		_endless_bosses_spawned[_endless_layer] = true


static func with_whole_trio(ids: Array) -> Array:
	var trio: Array = preload("res://scripts/boss_bar_art.gd").TRIO_IDS
	var out: Array = ids.duplicate()
	for id in ids:
		if trio.has(id):
			for t in trio:
				if not out.has(t):
					out.append(t)
			break
	return out


static func _collapse_trio(pool: Array) -> Array:
	var trio: Array = preload("res://scripts/boss_bar_art.gd").TRIO_IDS
	var out: Array = []
	var trio_in: bool = false
	for id in pool:
		if trio.has(id):
			if trio_in:
				continue
			trio_in = true
		out.append(id)
	return out


func _endless_wave_pool() -> Array:
	var out: Array = []
	var options: Dictionary = boss_options_for_map(MapProfilesScript.current_id())
	for tier in options.keys():
		for group: Array in options[tier]:
			for id in group:
				if not out.has(id):
					out.append(id)
	return out if not out.is_empty() else EndlessMathScript.WAVE_POOL.duplicate()


var _forest_next_at: float = 0.0
var _victory_at: float = 0.0


func _living_forest_boss() -> Node:
	for b: Node in get_tree().get_nodes_in_group(CastleWavesScript.FOREST_BOSS_GROUP):
		if is_instance_valid(b) and b.get("is_dead") != true:
			return b
	return null


func _check_forest_boss() -> void:
	if not MapProfilesScript.castle_mode() or _run_phase != RunPhase.NORMAL:
		return
	var boss: Node = _living_forest_boss()
	if boss == null:
		if GameManager.game_time >= _forest_next_at:
			spawn_forest_boss()
		return
	var wave: int = CastleWavesScript.forest_wave(maxi(_spawn_tier, 1))
	if int(boss.get("_current_tier")) < wave and boss.get("_abilities") != null and boss.get("_abilities").has_method("lair_calm") \
			and bool(boss.get("_abilities").call("lair_calm")):
		_strengthen_forest_boss(boss, wave)


func _strengthen_forest_boss(boss: Node, wave: int) -> void:
	var old_wave: int = int(boss.get("_current_tier"))
	var ratio: Vector2 = CastleWavesScript.forest_power(wave) / CastleWavesScript.forest_power(old_wave)
	var old_dmg: float = boss_slot_damage_mult(CastleWavesScript.FOREST_BOSS_ID, old_wave)
	var new_dmg: float = boss_slot_damage_mult(CastleWavesScript.FOREST_BOSS_ID, wave)
	boss.call("emit_ability_vfx", "boss_event", {"k": "lair_power", "w": wave, "hp": float(boss.get("max_health")) * ratio.x,
			"sh": float(boss.get("item_shield_max")) * ratio.y, "dm": float(boss.get_meta("boss_damage_mult", 1.0)) * new_dmg / maxf(old_dmg, 0.001)})


func spawn_forest_boss() -> Node:
	var spots: Array = MapProfilesScript.current().get("orman_boss_alanlari", [])
	if spots.is_empty():
		return null
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var id: String = CastleWavesScript.FOREST_BOSS_ID
	var tier: int = CastleWavesScript.forest_wave(maxi(_spawn_tier, 1))
	var enemy: Node = _spawn_creature(id, spots[0], network_id)
	if enemy == null:
		return null
	enemy.add_to_group(CastleWavesScript.FOREST_BOSS_GROUP)
	_setup_boss_enemy(enemy, id, tier)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		_announce_spawn(enemy, id, spots[0], tier, true, network_id, false, false)
	return enemy


func forest_boss_killed() -> void:
	_forest_next_at = GameManager.game_time + CastleWavesScript.FOREST_RESPAWN
	var ids: Array = CastleWavesScript.BOONS.keys()
	NetworkManager.broadcast_team_boon.rpc(str(ids.pick_random()), CastleWavesScript.BOON_TIER, CastleWavesScript.BOON_TIMES)


func get_run_phase() -> int:
	return _run_phase


func get_endless_layer() -> int:
	return _endless_layer


func _attach_boss_bar(enemy: Node) -> void:
	if enemy.has_method("set_overhead_bar_always_visible"):
		enemy.set_overhead_bar_always_visible()


func spawn_summon(kind: String, pos: Vector2, boss: Node) -> Node:
	var stats: Dictionary = SUMMON_STATS.get(kind, {})
	if stats.is_empty():
		return null
	var tier: int = _current_tier()
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(kind, pos, network_id)
	if not enemy:
		return null
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	_apply_summon_stats(enemy, stats)
	enemy.add_to_group("summons")
	enemy.set_meta("summoner", boss)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		_announce_spawn(enemy, kind, pos, scale_tier, false, network_id, false, false)
	return enemy


func _apply_summon_stats(enemy: Node, stats: Dictionary) -> void:
	var hp: float = float(stats["hp"])
	enemy.max_health *= hp
	enemy.health = enemy.max_health
	enemy.item_shield_max *= hp
	enemy.item_shield_hp = enemy.item_shield_max
	enemy.speed *= float(stats["speed"])
	var dmg_mult: float = float(stats.get("damage", 1.0))
	if dmg_mult != 1.0:
		enemy.contact_damage *= dmg_mult
		if enemy.ranged_damage > 0.0:
			enemy.ranged_damage *= dmg_mult
	var reward: float = float(stats["reward"])
	enemy.xp_value *= reward
	enemy.gold_chance *= reward
	if enemy.has_signal("health_changed"):
		enemy.health_changed.emit(enemy.health, enemy.max_health)
		enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)


func spawn_guard(pos: Vector2, tiers_ahead: int = 0) -> Node:
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	tier = mini(tier + maxi(tiers_ahead, 0), last_tier())
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return null
	var scale_tier: int = _scale_tier_for(tier)
	var id: String = roster[randi() % roster.size()]
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	_apply_spawn_base(enemy, id, scale_tier, false)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	enemy.add_to_group("guards")
	enemy.set_meta("guard", true)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		_announce_spawn(enemy, id, pos, scale_tier, false, network_id, false, false)
	return enemy


func spawn_dungeon_creature(id: String, pos: Vector2, tiers_ahead: int = 0, elite: bool = false, dungeon_id: String = "") -> Node:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return null
	if not SCENES.has(id):
		return null
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	tier = mini(tier + maxi(tiers_ahead, 0), last_tier())
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	if elite:
		_apply_elite(enemy)
	enemy.add_to_group("guards")
	enemy.set_meta("guard", true)
	enemy.set_meta("dungeon", dungeon_id)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		_announce_spawn(enemy, id, pos, scale_tier, false, network_id, false, elite)
	return enemy


func spawn_besieger(pos: Vector2) -> Node:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return null
	var tier: int = _resolve_spawn_tier()
	if tier <= 0:
		tier = _current_tier()
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return null
	var id: String = roster[randi() % roster.size()]
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	_apply_spawn_base(enemy, id, tier, false)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	enemy.add_to_group("besiegers")
	if NetworkManager.net_active(self):
		_announce_spawn(enemy, id, pos, tier, false, network_id, false, false)
	return enemy


const CreatureGibFxScript := preload("res://scripts/creature_gib_fx.gd")


func _spawn_creature(id: String, pos: Vector2, network_id: int = 0) -> Node:
	var scene: PackedScene = SCENES.get(id)
	if not scene:
		return null
	var enemy = scene.instantiate()
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = pos
	if network_id > 0:
		enemy.set_meta("network_enemy_id", network_id)
		NetworkManager.register_enemy_net_id(enemy, network_id)
	enemy.set_meta("creature_id", id)
	CreatureGibFxScript.warm(id)
	enemy.set("anchored", ROOTED_IDS.has(id))
	return enemy


var debug_last_error: String = ""


func spawn_one(id: String, pos: Vector2, tier: int) -> Node:
	if not SCENES.has(id):
		return null
	var network_id: int = 0
	if NetworkManager.net_active(self):
		network_id = _next_network_enemy_id
		_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, pos, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	_apply_spawn_base(enemy, id, tier, false)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	if network_id > 0:
		_announce_spawn(enemy, id, pos, tier, false, network_id, false, false)
	return enemy


func debug_spawn_creature(id: String, tier: int, count: int, around_pos: Vector2) -> int:
	debug_last_error = ""
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		debug_last_error = "Sadece host yaratık doğurabilir."
		return 0
	if not SCENES.has(id):
		debug_last_error = "Bilinmeyen yaratık: %s" % id
		return 0
	if MapProfilesScript.castle_mode() and CastleWavesScript.is_forest_boss(id):
		if _living_forest_boss() != null or spawn_forest_boss() == null:
			debug_last_error = "Uçan Şeytan zaten orman adasında."
			return 0
		return 1
	if debug_trio_ids().has(id):
		return _debug_spawn_trio(tier, around_pos)
	var is_boss: bool = FIXED_BOSS_STATS.has(id)
	if is_boss and needs_night([id]):
		_night_ready_for_boss()
	var spawned := 0
	for i in range(max(1, count)):
		var spawn_pos: Vector2 = rooted_spawn_point(around_pos, 160.0, 260.0) if ROOTED_IDS.has(id) else Vector2.INF
		if not spawn_pos.is_finite():
			spawn_pos = debug_spawn_spot(around_pos, is_boss)
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		if LIMB_IDS.has(id):
			if NetworkManager.net_active(self):
				_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
			enemy.begin_limb(null, randi() % 2, 0, 14.0)
			spawned += 1
			continue
		if is_boss:
			enemy.add_to_group("boss")
			_setup_boss_enemy(enemy, id, tier)
			if NetworkManager.net_active(self):
				_announce_spawn(enemy, id, spawn_pos, tier, true, network_id, true, false)
			spawned += 1
			continue
		if SUMMON_STATS.has(id):
			if enemy.has_method("apply_tier_scaling"):
				enemy.apply_tier_scaling(tier)
			_enable_regular_shield(enemy, tier)
			_apply_global_buff(enemy)
			_apply_summon_stats(enemy, SUMMON_STATS[id])
			enemy.add_to_group("summons")
			if NetworkManager.net_active(self):
				_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
			spawned += 1
			continue
		enemy.set_meta("spawn_tier", tier)
		_apply_spawn_base(enemy, id, tier, false)
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy)
		if NetworkManager.net_active(self):
			_announce_spawn(enemy, id, spawn_pos, tier, false, network_id, false, false)
		spawned += 1
	if is_boss and spawned > 0:
		_play_boss_arrival([id])
	return spawned


static func debug_trio_ids() -> Array:
	return preload("res://scripts/boss_bar_art.gd").TRIO_IDS


func debug_trio_alive() -> bool:
	return not _living_bosses_of(debug_trio_ids()).is_empty()


func _debug_spawn_trio(tier: int, around_pos: Vector2) -> int:
	if debug_trio_alive():
		debug_last_error = "Üç Kardeş zaten sahada - önce 'Sahayı temizle' ya da hepsini öldür."
		return 0
	var ids: Array = debug_trio_ids()
	var base_angle: float = randf() * TAU
	var spawned := 0
	for i in range(ids.size()):
		var id: String = str(ids[i])
		var spawn_pos: Vector2 = debug_spawn_spot(around_pos, true, base_angle + TAU * float(i) / float(ids.size()))
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		enemy.add_to_group("boss")
		_setup_boss_enemy(enemy, id, tier)
		if NetworkManager.net_active(self):
			_announce_spawn(enemy, id, spawn_pos, tier, true, network_id, true, false)
		spawned += 1
	if spawned > 0:
		_play_boss_arrival(ids)
	if spawned < ids.size():
		debug_last_error = "Üç Kardeş'ten yalnız %d kardeş doğabildi." % spawned
	return spawned


func debug_spawn_spot(center: Vector2, is_boss: bool, angle: float = NAN) -> Vector2:
	var lo: float = 160.0 if is_boss else 60.0
	var hi: float = 260.0 if is_boss else 220.0
	var pos: Vector2 = center
	for attempt in range(16):
		var a: float = randf() * TAU if is_nan(angle) else angle + randf_range(-0.45, 0.45) * (1.0 + float(attempt) * 0.2)
		pos = center + Vector2.from_angle(a) * randf_range(lo, hi)
		## _spawn_point_invalid DEĞİL: o adada deniz / bataklıkta orman ister; debug doğuşu oyuncunun yanında, karada olur
		if not GameManager.is_position_blocked_by_terrain(pos) and not GameManager.is_position_blocked_by_walls(pos) 				and not (MissionSpotsScript.active() and not MissionSpotsScript.is_reachable_world(pos)):
			return pos
	return pos


func _play_boss_arrival(ids: Array) -> void:
	EventSfx.play(get_tree(), &"boss")
	if ids.has("minotaur1") or ids.has(CastleWavesScript.FINAL_BOSS_ID):
		EventSfx.play(get_tree(), &"minotaur_birth")
	if ids.has("balkabagi1"):
		EventSfx.play(get_tree(), &"balkabagi_birth")
	CameraShakeScript.add_limited("boss_spawn", 0.45, 3.0)


func debug_clear_creatures() -> int:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		debug_last_error = "Sadece host sahayı temizleyebilir."
		return 0
	var n := 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.get("is_dead") != true and enemy.has_method("dismiss_without_reward"):
			n += 1
	_clear_wave()
	_rpc_victory_dissolve.rpc()
	return n


func debug_kill_all() -> int:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		debug_last_error = "Sadece host yaratıkları öldürebilir."
		return 0
	var n := 0
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.get("is_dead") == true or enemy.get("is_retreating") == true or not enemy.has_method("die"):
			continue
		if NetworkManager.net_active(self):
			enemy.set("last_attacker_peer_id", multiplayer.get_unique_id())
		enemy.call("die")
		n += 1
	return n


static func raw_from_tier_clock(effective: float, tier_dur: float, fast: bool) -> float:
	if not fast or tier_dur <= EARLY_FAST_TIER_SEC:
		return effective
	if effective <= float(EARLY_FAST_TIERS) * tier_dur:
		return effective * EARLY_FAST_TIER_SEC / tier_dur
	return effective - float(EARLY_FAST_TIERS) * (tier_dur - EARLY_FAST_TIER_SEC)


func debug_current_tier() -> int:
	return 0 if _test_map or _run_phase != RunPhase.NORMAL else _current_tier()


func debug_jump_to_tier(target: int) -> bool:
	debug_last_error = ""
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		debug_last_error = "Sadece host kademe atlayabilir."
	elif _test_map:
		debug_last_error = "Test haritasında kademe yok."
	elif _run_phase != RunPhase.NORMAL:
		debug_last_error = "Zaferden sonra kademe atlanmaz."
	elif target <= _current_tier() or target > last_tier():
		debug_last_error = "Yalnız ileri kademeye atlanır."
	if debug_last_error != "":
		return false
	for tier in _active_boss_tiers().keys():
		if int(tier) < target:
			_boss_tiers_spawned[tier] = true
	for t in range(1, target):
		_elite_spawned_tiers[t] = true
	debug_clear_creatures()
	_tier_time()
	var goal: float = raw_from_tier_clock(float(target - 1) * tier_duration, tier_duration, GameManager.fast_early_tiers)
	GameManager.game_time += maxf(0.0, goal - (GameManager.game_time - _held_total + _boss_skip_total)) + 0.05
	return _current_tier() == target


func spawn_mission_wave(center: Vector2, ring_radius: float, count: int) -> int:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return 0
	if _run_phase == RunPhase.VICTORY:
		return 0
	var tier: int = max(1, _current_tier())
	var roster: Array = _spawnable_roster(tier)
	if roster.is_empty():
		return 0
	var scale_tier: int = _scale_tier_for(tier)
	var spawned := 0
	for i in range(count):
		if _regular_enemy_count() >= _scaled_enemy_cap():
			break
		var id: String = roster[randi() % roster.size()]
		var spawn_pos: Vector2 = _mission_wave_spot(center, ring_radius)
		if spawn_pos == Vector2.INF:
			continue
		var network_id: int = _next_network_enemy_id
		_next_network_enemy_id += 1
		var enemy = _spawn_creature(id, spawn_pos, network_id)
		if not enemy:
			continue
		enemy.set_meta("spawn_tier", tier)
		_apply_spawn_base(enemy, id, scale_tier, false)
		if enemy.has_method("apply_tier_scaling"):
			enemy.apply_tier_scaling(scale_tier)
		_enable_regular_shield(enemy, tier)
		_apply_global_buff(enemy)
		if NetworkManager.net_active(self):
			_announce_spawn(enemy, id, spawn_pos, scale_tier, false, network_id, false, false)
		spawned += 1
	return spawned


const MissionSpotsScript := preload("res://scripts/mission_spots.gd")

func _mission_wave_spot(center: Vector2, ring_radius: float) -> Vector2:
	if MapProfilesScript.creatures_from_outside():
		return outside_spawn_point(center, ring_radius, ring_radius + 320.0)
	var dungeon: bool = MissionSpotsScript.active()
	for _try in range(5):
		var angle: float = randf() * TAU
		var r: float = ring_radius * (1.0 if _try < 3 else 0.6)
		var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * r
		if GameManager.is_position_blocked_by_terrain(p) or GameManager.is_position_blocked_by_walls(p):
			continue
		if dungeon and not MissionSpotsScript.is_reachable_world(p):
			continue
		return p
	return Vector2.INF


func spawn_mission_elite(pos: Vector2) -> Node:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return null
	if _run_phase == RunPhase.VICTORY:
		return null
	var tier: int = maxi(1, _current_tier())
	var pool: Array = elite_candidates(tier).filter(func(cid: String) -> bool: return SCENES.has(cid))
	if pool.is_empty():
		return null
	var spot: Vector2 = _mission_wave_spot(pos, 40.0)
	if spot == Vector2.INF:
		spot = pos
	var id: String = pool[randi() % pool.size()]
	var scale_tier: int = _scale_tier_for(tier)
	var network_id: int = _next_network_enemy_id
	_next_network_enemy_id += 1
	var enemy = _spawn_creature(id, spot, network_id)
	if not enemy:
		return null
	enemy.set_meta("spawn_tier", tier)
	_apply_spawn_base(enemy, id, scale_tier, true)
	if enemy.has_method("apply_tier_scaling"):
		enemy.apply_tier_scaling(scale_tier)
	_enable_regular_shield(enemy, tier)
	_apply_global_buff(enemy)
	_apply_elite(enemy)
	enemy.set_meta(&"mission_elite", true)
	if NetworkManager.net_active(self):
		_announce_spawn(enemy, id, spot, scale_tier, false, network_id, false, true)
	return enemy


func get_debug_creature_ids() -> Array:
	return SCENES.keys()


static func debug_boss_ids() -> Array:
	return FIXED_BOSS_STATS.keys()


static func debug_boss_tier(id: String) -> int:
	var tables: Array = [NEW_BOSS_TIERS]
	for map_id: String in MapProfilesScript.ids():
		tables.append(boss_tiers_for_map(map_id))
	for t: Dictionary in tables:
		for tier in t.keys():
			if (t[tier] as Array).has(id):
				return int(tier)
	## yalnız "boss_secenekleri"nde duran boss (ör. adadaki Balkabağı)
	for map_id: String in MapProfilesScript.ids():
		var extra: Dictionary = MapProfilesScript.get_profile(map_id).get("boss_secenekleri", {})
		for tier in extra.keys():
			for group: Array in extra[tier]:
				if group.has(id):
					return int(tier)
	return int(BOSS_HOME_TIER.get(id, 1))


var _sync_enemy_map: Dictionary = {}
var _sync_enemy_map_frame: int = -1


@rpc("any_peer", "call_remote", "unreliable")
func _sync_enemy_positions(tick: int, data: PackedByteArray) -> void:
	if not NetworkManager.net_active(self):
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != NetworkManager._host_peer_id():
		return
	if EnemySyncCodecScript.is_stale(tick, _enemy_sync_last_tick):
		return
	var tick_diff: int = (tick - _enemy_sync_last_tick) & 0xFFFF
	if _enemy_sync_last_tick < 0 or (tick_diff > 0 and tick_diff <= 0x8000):
		_enemy_sync_last_tick = tick
	var enemy_states: Array = EnemySyncCodecScript.decode(data)["states"]

	var frame: int = Engine.get_process_frames()
	if frame != _sync_enemy_map_frame:
		_sync_enemy_map_frame = frame
		_sync_enemy_map.clear()
		for enemy: Node in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(enemy):
				var nid: int = int(enemy.get_meta("network_enemy_id", 0))
				if nid > 0:
					_sync_enemy_map[nid] = enemy
	var enemy_map: Dictionary = _sync_enemy_map

	for state: Array in enemy_states:
		if state.size() < 2:
			continue
		var network_id: int = int(state[0])
		var enemy: Node = enemy_map.get(network_id, null)
		if enemy and is_instance_valid(enemy) and enemy.has_method("update_network_state"):
			var net_pos: Vector2 = state[1] as Vector2
			var net_dead: bool = state.size() > 2 and state[2] == true
			var net_health: float = state[3] as float if state.size() > 3 else -1.0
			var net_shield: float = state[4] as float if state.size() > 4 else -1.0
			var net_raging: bool = state.size() > 5 and state[5] == true
			var net_chill: int = int(state[6]) if state.size() > 6 else 0
			var net_attacker_id: int = int(state[7]) if state.size() > 7 else 0
			enemy.update_network_state(net_pos, net_dead, net_health, net_shield, net_raging, net_chill, net_attacker_id)


const DUNGEON_SPAWN_ATTEMPTS := 24
var _spawn_rng := RandomNumberGenerator.new()


func _spawn_point_invalid(p: Vector2) -> bool:
	if MapProfilesScript.creatures_from_base():
		return not base_spawn_ok(p)
	if MapProfilesScript.creatures_from_sea():
		return not sea_spawn_ok(p)
	if MapProfilesScript.creatures_from_forest():
		return not forest_spawn_ok(p)
	if GameManager.is_position_blocked_by_terrain(p):
		return true
	return MissionSpotsScript.active() and not MissionSpotsScript.is_reachable_world(p)


func sea_spawn_ok(p: Vector2) -> bool:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	if harita == null:
		return false
	var su := harita.get_node_or_null("Su/Su") as TileMapLayer
	var kiyi := harita.get_node_or_null("Su/Su ayrıntılar 2") as TileMapLayer
	var orman := harita.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	if su == null:
		return false
	var c: Vector2i = su.local_to_map(su.to_local(p))
	if su.get_cell_source_id(c) == -1:
		return false
	if kiyi != null and kiyi.get_cell_source_id(kiyi.local_to_map(kiyi.to_local(p))) != -1:
		return false
	var kopru := harita.get_node_or_null("Köprü/Köprü alt") as TileMapLayer
	if kopru != null and kopru.get_cell_source_id(kopru.local_to_map(kopru.to_local(p))) != -1:
		return false
	return orman == null or orman.get_cell_source_id(orman.local_to_map(orman.to_local(p))) == -1


var _sea_cells_layer_id: int = 0
var _sea_points: PackedVector2Array = PackedVector2Array()


func sea_spawn_point(center: Vector2, lo: float, hi: float) -> Vector2:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	var su := harita.get_node_or_null("Su/Su") as TileMapLayer if harita != null else null
	if su == null:
		return Vector2.INF
	_ensure_sea_points(su)
	if _sea_points.is_empty():
		return Vector2.INF
	var band: PackedVector2Array = PackedVector2Array()
	var best: Vector2 = Vector2.INF
	var best_d: float = INF
	for w: Vector2 in _sea_points:
		var d: float = w.distance_to(center)
		if d >= lo and d <= hi:
			band.append(w)
		elif d < best_d:
			best_d = d
			best = w
	if not band.is_empty():
		return band[randi() % band.size()] + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0))
	var near: PackedVector2Array = PackedVector2Array()
	for w: Vector2 in _sea_points:
		if w.distance_to(center) <= best_d + 120.0:
			near.append(w)
	return near[randi() % near.size()] if not near.is_empty() else best


func _ensure_sea_points(su: TileMapLayer) -> void:
	if su.get_instance_id() == _sea_cells_layer_id:
		return
	_sea_cells_layer_id = su.get_instance_id()
	_sea_points = PackedVector2Array()
	for c: Vector2i in su.get_used_cells():
		var w: Vector2 = su.to_global(su.map_to_local(c))
		if sea_spawn_ok(w):
			_sea_points.append(w)


func outside_points() -> PackedVector2Array:
	if MapProfilesScript.creatures_from_base():
		_ensure_base_points()
		return _base_points
	if MapProfilesScript.creatures_from_forest():
		_ensure_forest_points()
		return _forest_points
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	var su := harita.get_node_or_null("Su/Su") as TileMapLayer if harita != null else null
	if su == null:
		return PackedVector2Array()
	_ensure_sea_points(su)
	return _sea_points


func siege_announce(kind: String, spots: PackedVector2Array, lane: PackedVector2Array, warn: float) -> void:
	_siege.call("show_start", kind, spots, lane, warn)
	if NetworkManager.net_active(self) and NetworkManager.is_host:
		for pid in NetworkManager.game_ready_peers():
			_rpc_siege_start.rpc_id(int(pid), kind, spots, lane, warn)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_siege_start(kind: String, spots: PackedVector2Array, lane: PackedVector2Array, warn: float) -> void:
	if not NetworkManager._from_host():
		return
	_siege.call("show_start", kind, spots, lane, warn)


func spawn_minion(id: String, pos: Vector2, owner: Node, reward: float) -> Node:
	if GameManager.is_game_over or (NetworkManager.net_active(self) and not NetworkManager.is_host):
		return null
	var tier: int = maxi(int(owner.get_meta("spawn_tier", 1)) if owner != null else _resolve_spawn_tier(), 1)
	var enemy: Node = _spawn_regular_at(id, pos, tier, _scale_tier_for(tier), false)
	if enemy == null:
		return null
	enemy.set_meta("minion_of", owner.get_instance_id() if owner != null else 0)
	enemy.set("xp_value", float(enemy.get("xp_value")) * reward)
	enemy.set("gold_chance", float(enemy.get("gold_chance")) * reward)
	return enemy


func base_spawn_ok(p: Vector2) -> bool:
	if not MapProfilesScript.creature_base_rect().has_point(p):
		return false
	var forest: TileMapLayer = GameManager.get_forest_layer()
	if forest != null and TerrainCollisionScript.is_blocked_for_creatures(forest, p):
		return false
	return not GameManager.is_position_blocked_by_forest(p)


func base_spawn_point() -> Vector2:
	var r: Rect2 = MapProfilesScript.creature_base_rect()
	for _i in range(12):
		var p: Vector2 = r.position + Vector2(randf() * r.size.x, randf() * r.size.y)
		if base_spawn_ok(p):
			return p
	return r.get_center()


var _base_points: PackedVector2Array = PackedVector2Array()
var _base_points_rect := Rect2()


func _ensure_base_points() -> void:
	var r: Rect2 = MapProfilesScript.creature_base_rect()
	if r == _base_points_rect and not _base_points.is_empty():
		return
	_base_points_rect = r
	_base_points = PackedVector2Array()
	var y: float = r.position.y + 8.0
	while y < r.end.y:
		var x: float = r.position.x + 8.0
		while x < r.end.x:
			if base_spawn_ok(Vector2(x, y)):
				_base_points.append(Vector2(x, y))
			x += 16.0
		y += 16.0


func outside_spawn_point(center: Vector2, lo: float, hi: float) -> Vector2:
	if MapProfilesScript.creatures_from_base():
		return base_spawn_point()
	if MapProfilesScript.creatures_from_forest():
		return forest_spawn_point(center, lo, hi)
	return sea_spawn_point(center, lo, hi)


var _forest_points_layer_id: int = 0
var _forest_points: PackedVector2Array = PackedVector2Array()
var _forest_spawn_cells: Dictionary = {}


func _sis_layer() -> TileMapLayer:
	var harita: Node = get_tree().current_scene.get_node_or_null("Harita") if get_tree().current_scene != null else null
	return harita.get_node_or_null(TerrainCollisionScript.FOREST_PLAYER_ONLY_LAYER) as TileMapLayer if harita != null else null


func _ensure_forest_points() -> void:
	var sis: TileMapLayer = _sis_layer()
	if sis == null:
		_forest_points_layer_id = 0
		_forest_points = PackedVector2Array()
		_forest_spawn_cells = {}
		return
	if sis.get_instance_id() == _forest_points_layer_id:
		return
	_forest_points_layer_id = sis.get_instance_id()
	_forest_points = PackedVector2Array()
	_forest_spawn_cells = {}
	var harita: Node = sis.get_parent().get_parent()
	var orman := harita.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	var cit := harita.get_node_or_null("Çit/Çit") as TileMapLayer
	if orman != null:
		TerrainCollisionScript.ensure(orman)
	var depth: Vector2i = MapProfilesScript.current().get("orman_dogus_geri", Vector2i(3, 7))
	var band: Dictionary = {}
	for c: Vector2i in sis.get_used_cells():
		band[c] = true
	var dist: Dictionary = {}
	var frontier: Array[Vector2i] = []
	if cit != null:
		for c: Vector2i in cit.get_used_cells():
			dist[c] = 0
			frontier.append(c)
	for c: Vector2i in band:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector2i(dx, dy)
				if not band.has(n) and not dist.has(n) and (orman == null or orman.get_cell_source_id(n) == -1):
					dist[n] = 0
					frontier.append(n)
	var d: int = 0
	while not frontier.is_empty() and d < depth.y:
		d += 1
		var nxt: Array[Vector2i] = []
		for c: Vector2i in frontier:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var n := c + Vector2i(dx, dy)
					if band.has(n) and not dist.has(n):
						dist[n] = d
						nxt.append(n)
		frontier = nxt
	for c: Vector2i in band:
		var k: int = int(dist.get(c, 999))
		if k < depth.x or k > depth.y or TerrainCollisionScript._cells.has(c):
			continue
		_forest_spawn_cells[c] = true
		_forest_points.append(sis.to_global(sis.map_to_local(c)))


func forest_spawn_ok(p: Vector2) -> bool:
	_ensure_forest_points()
	var sis: TileMapLayer = _sis_layer()
	return sis != null and _forest_spawn_cells.has(sis.local_to_map(sis.to_local(p)))


func forest_spawn_point(center: Vector2, lo: float, hi: float) -> Vector2:
	_ensure_forest_points()
	if _forest_points.is_empty():
		return Vector2.INF
	var band: PackedVector2Array = PackedVector2Array()
	var best_d: float = INF
	for w: Vector2 in _forest_points:
		var dd: float = w.distance_to(center)
		if dd >= lo and dd <= hi:
			band.append(w)
		best_d = minf(best_d, dd)
	if not band.is_empty():
		return band[randi() % band.size()] + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
	var near: PackedVector2Array = PackedVector2Array()
	for w: Vector2 in _forest_points:
		if w.distance_to(center) <= best_d + 120.0:
			near.append(w)
	return near[randi() % near.size()] if not near.is_empty() else Vector2.INF


const IslandSafetyScript := preload("res://scripts/island_safety.gd")
const ROOTED_IDS := ["gonca1", "filiz1"]
const ROOTED_CLEARANCES := [4, 2, 0]


func _spawn_position_for(id: String, center: Vector2, is_boss: bool) -> Vector2:
	if MapProfilesScript.creatures_from_base():
		return base_spawn_point()
	if ROOTED_IDS.has(id):
		var p: Vector2 = rooted_spawn_point(center, min_spawn_distance, max_spawn_distance)
		if p.is_finite():
			return p
	return _random_spawn_position(center, is_boss)


func rooted_spawn_point(center: Vector2, lo: float, hi: float) -> Vector2:
	if not MapProfilesScript.creatures_from_outside():
		return Vector2.INF
	for clearance: int in ROOTED_CLEARANCES:
		var points := PackedVector2Array()
		var gaps := PackedFloat32Array()
		var best: float = INF
		for p: Vector2 in IslandSafetyScript.land_points(clearance):
			if GameManager.is_position_blocked_by_terrain(p) or BaseZonesScript.near_any(p, BASE_SPAWN_MARGIN):
				continue
			var d: float = p.distance_to(center)
			var gap: float = maxf(maxf(lo - d, d - hi), 0.0)
			points.append(p)
			gaps.append(gap)
			best = minf(best, gap)
		var pool := PackedVector2Array()
		for i in range(points.size()):
			if gaps[i] <= (0.0 if best <= 0.0 else best + 60.0):
				pool.append(points[i])
		if not pool.is_empty():
			return pool[randi() % pool.size()]
	return Vector2.INF


func _random_spawn_position(center: Vector2, is_boss: bool = false, bias_dir: Vector2 = Vector2.ZERO) -> Vector2:
	if MapProfilesScript.creatures_from_base():
		return base_spawn_point()
	var pos: Vector2 = center
	var dungeon_map: bool = MissionSpotsScript.active()
	for _attempt in range(DUNGEON_SPAWN_ATTEMPTS if dungeon_map else 10):
		var angle: float
		if bias_dir != Vector2.ZERO and randf() < DIRECTIONAL_SPAWN_CHANCE:
			var half_arc: float = deg_to_rad(DIRECTIONAL_SPAWN_ARC_DEG) * 0.5
			angle = bias_dir.angle() + randf_range(-half_arc, half_arc)
		else:
			angle = randf() * TAU
		var dist: float = randf_range(min_spawn_distance, max_spawn_distance)
		if is_boss:
			dist += 120.0
		pos = center + Vector2(cos(angle), sin(angle)) * dist
		if not _spawn_point_invalid(pos) and not BaseZonesScript.near_any(pos, BASE_SPAWN_MARGIN):
			return pos
	if MapProfilesScript.creatures_from_outside():
		var sea: Vector2 = outside_spawn_point(center, min_spawn_distance, max_spawn_distance + (120.0 if is_boss else 0.0))
		if sea.is_finite():
			return sea
	if dungeon_map:
		var walk: PackedVector2Array = MissionSpotsScript.spots_around(_spawn_rng, center, 1, min_spawn_distance * 0.6, max_spawn_distance + (120.0 if is_boss else 0.0), 8.0, 0.0)
		if not walk.is_empty():
			return walk[0]
	for bz: Dictionary in BaseZonesScript.active:
		var c: Vector2 = bz["center"]
		var keep: float = BaseZonesScript.radius + BASE_SPAWN_MARGIN
		if pos.distance_to(c) < keep:
			pos = c + ((pos - c).normalized() if pos.distance_squared_to(c) > 1.0 else Vector2.RIGHT) * (keep + 8.0)
	return pos


const EXTRA_PLAYER_DEFENSE_MULT := 0.50
const EXTRA_PLAYER_CREATURE_DEFENSE_BONUS := 0.05

const FAMILY_TRAITS := {
	"golem": {"health": 1.3, "shield": 1.3, "speed": 0.8},
	"zombie": {"health": 1.3},
	"rat": {"health": 0.5, "shield": 0.5},
}

func _apply_global_buff(enemy: Node, player_count: int = 0) -> void:
	var counted_players: int = player_count if player_count > 0 else _player_count()
	enemy.set_meta("mp_player_count", counted_players)
	var extra_players: int = max(0, counted_players - 1)
	var per_player_defense: float = EXTRA_PLAYER_DEFENSE_MULT + (0.0 if enemy.is_boss else EXTRA_PLAYER_CREATURE_DEFENSE_BONUS)
	var multiplayer_defense_mult: float = 1.0 + float(extra_players) * per_player_defense
	var health_shield_mult: float = BOSS_HEALTH_SHIELD_MULT if enemy.is_boss else HEALTH_SHIELD_MULT
	var boss_cut: float = BOSS_CUT_2026_09_25B if enemy.is_boss else 1.0
	var enemy_tier: int = int(enemy.get("_current_tier")) if "_current_tier" in enemy else 0
	var early_cut: float = early_durability_cut(enemy_tier) if (not enemy.is_boss and enemy_tier >= 1) else 1.0
	var dmg_taper: float = tier_damage_mult(enemy_tier, bool(enemy.is_boss))
	var late_cut: float = late_durability_mult(enemy_tier)
	if not enemy.is_boss:
		late_cut *= tier_toughness_mult(enemy_tier)
	var fam_trait: Dictionary = FAMILY_TRAITS.get(Enemy.family_of_id(str(enemy.get_meta("creature_id", ""))), {})
	var trait_health: float = float(fam_trait.get("health", 1.0))
	var trait_shield: float = float(fam_trait.get("shield", 1.0))
	enemy.speed *= float(fam_trait.get("speed", 1.0))
	var boost: float = 1.0 if enemy.is_boss else CREATURE_STAT_BOOST
	enemy.max_health *= GLOBAL_DEFENSE_BUFF * multiplayer_defense_mult * health_shield_mult * trait_health * boss_cut * DURABILITY_CUT_2026_09_26 * early_cut * late_cut * boost
	enemy.health = enemy.max_health
	enemy.contact_damage *= GLOBAL_DAMAGE_BUFF * boss_cut * dmg_taper * boost * CREATURE_DAMAGE_CUT
	if enemy.ranged_damage > 0.0:
		enemy.ranged_damage *= GLOBAL_DAMAGE_BUFF * boss_cut * dmg_taper * boost * CREATURE_DAMAGE_CUT
	if enemy.item_shield_max > 0.0:
		enemy.item_shield_max *= GLOBAL_DEFENSE_BUFF * multiplayer_defense_mult * health_shield_mult * trait_shield * boss_cut * DURABILITY_CUT_2026_09_26 * early_cut * late_cut * boost
		enemy.item_shield_hp = enemy.item_shield_max
		enemy.item_shield_changed.emit(enemy.item_shield_hp, enemy.item_shield_max)
	enemy.health_changed.emit(enemy.health, enemy.max_health)
	enemy.gold_chance = clamp(enemy.gold_chance * GOLD_DROP_CHANCE_MULT, 0.0, 1.0)
	enemy.gold_min = max(1, int(round(enemy.gold_min * GOLD_DROP_AMOUNT_MULT)))
	enemy.gold_max = max(enemy.gold_min, int(round(enemy.gold_max * GOLD_DROP_AMOUNT_MULT)))
	if enemy.is_boss:
		var reward_health: float = enemy.max_health / DURABILITY_CUT_2026_09_25 / BOSS_CUT_2026_09_25B / DURABILITY_CUT_2026_09_26
		reward_health /= boss_health_pacing(enemy_tier)
		reward_health /= late_cut
		enemy.xp_value = round(reward_health * Enemy.BOSS_XP_HEALTH_RATIO)
		enemy.gold_min = max(1, int(reward_health * Enemy.BOSS_GOLD_MIN_HEALTH_RATIO))
		enemy.gold_max = max(enemy.gold_min + 1, int(reward_health * Enemy.BOSS_GOLD_MAX_HEALTH_RATIO))
		enemy.gold_chance = 1.0
	else:
		_apply_pressure(enemy)
