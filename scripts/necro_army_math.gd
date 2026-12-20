extends RefCounted


const STATS := {
	"warrior": {"hp_base": 80.0, "hp_ap": 8.0, "shield_ap": 2.4, "dmg_ap": 0.52, "interval": 0.75, "speed": 0.90, "hit_cap": 0.11},
	"archer": {"hp_base": 40.0, "hp_ap": 4.0, "shield_ap": 1.6, "dmg_ap": 0.40, "interval": 1.2, "speed": 0.95, "hit_cap": 0.18},
	"soldier": {"hp_base": 64.0, "hp_ap": 6.4, "shield_ap": 0.0, "dmg_ap": 0.40, "interval": 0.9, "speed": 1.0, "hit_cap": 0.12},
	"commander": {"hp_base": 64.0, "hp_ap": 8.0, "shield_ap": 3.2, "dmg_ap": 0.48, "interval": 0.9, "speed": 1.0, "hit_cap": 0.18},
	"army_mage": {"hp_base": 24.0, "hp_ap": 2.4, "shield_ap": 0.0, "dmg_ap": 0.28, "interval": 1.4, "speed": 0.95, "hit_cap": 0.30},
}

const AS_SHARE := 0.5
const AS_CAP_PERCENT := 200.0

const SHIELD_REGEN_DELAY := 5.0
const SHIELD_REGEN_RATE := 0.10

const ORDER_COOLDOWN := 10.0
const SQUAD_SUMMON_COOLDOWN := 2.0
const CHARGE_AP := 1.60
const CHARGE_DIST := 200.0
const CHARGE_SPEED := 540.0
const CHARGE_RADIUS := 30.0
const BARRAGE_SHOTS := 3
const BARRAGE_GAP := 0.13
const BARRAGE_PIERCE := 2
const BARRAGE_FAN_DEG := 7.0

## Boss vuruşu hit_cap'e takılmaz: boss'un hasarı bu çarpanla uygulanır (kalkan önce emer, blok geçerli).
const BOSS_HIT_MULT := 1.5
## Boss, gövde yarıçapı + bu pay içindeki TÜM iskeletleri süpürür.
const BOSS_SWING_REACH := 30.0

const WARRIOR_SOUL_COST := 10
const WARRIOR_MAX := 3
const WARRIOR_BLOCK_CHANCE_ARMORED := 0.20
const WARRIOR_BLOCK_CHANCE_CAPTAIN := 0.30
const WARRIOR_CLEAVE_ARC_DEG := 100.0
const WARRIOR_CLEAVE_RANGE := 58.0
const EVO_WARRIOR_MAX := 5
const EVO_WARRIOR_COST := 7
const EVO_WARRIOR_HP_MULT := 1.30
const EVO_CHARGE_HEAL := 0.25
const EVO_RIPOSTE_BLOCK_CHANCE := 0.40
const EVO_RIPOSTE_AP := 0.80
const EVO_RIPOSTE_COOLDOWN := 1.0

const ARCHER_SOUL_COST := 6
const ARCHER_MAX := 3
const ARCHER_RANGE := 280.0
const ARCHER_APPROACH_RATIO := 0.85
const ARROW_SPEED := 520.0
const ARCHER_PIERCE_MIN_EVOS := 2
const ARCHER_EVO_PIERCE := 1
const CAPTAIN_RANK_MIN_EVOS := 3
const EVO_ARCHER_MAX := 5
const EVO_ARCHER_COST := 4
const EVO_ARCHER_AS_PERCENT := 30.0
const EVO_ARCHER_RANGE_MULT := 1.25
const EVO_ARCHER_DMG_MULT := 1.15
const EVO_VOLLEY_EVERY := 3
const EVO_VOLLEY_ARROWS := 3
const EVO_VOLLEY_SPREAD_DEG := 20.0

const ARMY_COOLDOWN := 60.0
const ARMY_DURATION := 20.0
const ARMY_SIZE := 6
const ARMY_ARMORED_RATIO := 0.25
const ARMY_RING_RADIUS := 70.0
const EVO_ARMY_SIZE := 8
const EVO_ARMY_DURATION := 25.0
const ARMY_MAGE_COUNT := 2
const ARMY_MAGE_RANGE := 260.0
const ARMY_MAGE_FIRE_RADIUS := 40.0
const ARMY_MAGE_REBORN_COOLDOWN := 8.0
const ARMY_MAGE_REBORN_RADIUS := 320.0
const KNIGHT_COMBO := 3
const KNIGHT_SUPER_RADIUS := 60.0
const KNIGHT_SUPER_AP := 0.64
const KNIGHT_SUPER_STUN := 1.0
const EVO_COMMANDER_DMG_MULT := 1.25
const EVO_COMMANDER_SOUL_PER_SURVIVOR := 1


static func max_hp(kind: String, ap: float) -> float:
	var s: Dictionary = STATS[kind]
	return maxf(1.0, float(s["hp_base"]) + maxf(ap, 0.0) * float(s["hp_ap"]))


static func max_shield(kind: String, ap: float) -> float:
	return maxf(0.0, maxf(ap, 0.0) * float(STATS[kind]["shield_ap"]))


static func hit_damage(kind: String, ap: float) -> float:
	return maxf(1.0, maxf(ap, 0.0) * float(STATS[kind]["dmg_ap"]))


static func base_range(kind: String) -> float:
	return ARMY_MAGE_RANGE if kind == "army_mage" else ARCHER_RANGE


static func attack_speed_bonus(owner_as_percent: float, extra_percent: float = 0.0) -> float:
	return clampf(maxf(owner_as_percent, 0.0) * AS_SHARE + extra_percent, 0.0, AS_CAP_PERCENT)


static func attack_interval(kind: String, owner_as_percent: float, extra_percent: float = 0.0) -> float:
	return float(STATS[kind]["interval"]) / (1.0 + attack_speed_bonus(owner_as_percent, extra_percent) / 100.0)


static func capped_hit(kind: String, hp_max: float, amount: float) -> float:
	return minf(amount, hp_max * float(STATS[kind]["hit_cap"]))


static func warrior_unit(has_final: bool) -> String:
	return "armored" if has_final else "common"


static func warrior_rank(evo_count: int, has_final: bool) -> String:
	if has_final or evo_count >= CAPTAIN_RANK_MIN_EVOS:
		return "captain"
	if evo_count >= 1:
		return "armored"
	return "common"


static func archer_pierce(evo_count: int, has_final: bool) -> int:
	return ARCHER_EVO_PIERCE if has_final or evo_count >= ARCHER_PIERCE_MIN_EVOS else 0


static func warrior_block_chance(unit: String) -> float:
	match unit:
		"armored", "ghost_armored":
			return WARRIOR_BLOCK_CHANCE_ARMORED
		"captain", "ghost_captain", "knight", "ghost_knight":
			return WARRIOR_BLOCK_CHANCE_CAPTAIN
	return 0.0


static func warrior_cleaves(unit: String) -> bool:
	return unit in ["captain", "ghost_captain", "knight", "ghost_knight"]


static func army_units(count: int) -> Array[String]:
	var out: Array[String] = []
	if count <= 0:
		return out
	out.append("captain")
	var armored: int = int(round(float(count) * ARMY_ARMORED_RATIO))
	for i in range(1, count):
		out.append("armored" if i <= armored else "common")
	return out


static func army_slot(i: int, count: int) -> Vector2:
	var inner: int = mini(count, 8)
	if i < inner:
		return Vector2.from_angle(TAU * float(i) / float(inner)) * ARMY_RING_RADIUS
	var outer: int = maxi(count - inner, 1)
	return Vector2.from_angle(TAU * (float(i - inner) + 0.5) / float(outer)) * ARMY_RING_RADIUS * 1.7


static func army_mage_slot(i: int) -> Vector2:
	return Vector2(-34.0 if i % 2 == 0 else 34.0, 16.0 + 14.0 * floorf(float(i) * 0.5))


const SQUAD_ROW := 5
const SQUAD_ROW_RADIUS := 76.0
const SQUAD_ROW_GAP := 36.0
const SQUAD_STEP_DEG := 26.0


static func squad_slot(i: int, count: int, dir: Vector2) -> Vector2:
	var row: int = i / SQUAD_ROW
	var in_row: int = mini(count - row * SQUAD_ROW, SQUAD_ROW)
	var a: float = (float(i % SQUAD_ROW) - float(in_row - 1) * 0.5) * deg_to_rad(SQUAD_STEP_DEG)
	return dir.rotated(a) * (SQUAD_ROW_RADIUS + SQUAD_ROW_GAP * float(row))


static func barrage_dir(dir: Vector2, shot: int) -> Vector2:
	return dir.rotated(deg_to_rad(BARRAGE_FAN_DEG) * float(shot - 1))


static func charge_time(from: Vector2, to: Vector2) -> float:
	return maxf(0.08, from.distance_to(to) / CHARGE_SPEED)
