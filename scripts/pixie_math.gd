extends RefCounted


const OverheadBarScript := preload("res://scripts/overhead_bar.gd")

const CHAR_ID := 19
const Q_SKILL_ID := 63
const E_SKILL_ID := 64
const R_SKILL_ID := 65

const Q := 0
const E := 1
const WISH_POWER := 2
const WISH_HEAL := 3
const KINDS := 4

const Q_DURATION := 8.0
const Q_COOLDOWN := 18.0
const Q_SPEED := 0.30
const Q_SPEED_PER_POWER := 0.01 / 40.0
const Q_HIT_AP := 0.05

const E_DURATION := 5.0
const E_COOLDOWN := 14.0
const E_MOVE := 0.25
const E_SHIELD_AP := 0.25

const R_DURATION := 12.0
const R_COOLDOWN := 110.0
const R_CHOICE_TIME := 5.0
const R_DEMO_PICK := 0.8
const RQ_DAMAGE := 0.20
const RQ_DAMAGE_PER_POWER := 0.01 / 80.0
const RE_HEAL_AP := 0.06
const RE_SHIELD_AP := 0.12
const RE_TICK := 1.0

const PASSIVE_POWER := 0.05
const PASSIVE_TIME := 6.0
const PASSIVE_SOLO_DURATION := 1.25

const FLY_PREFIX := "fly_"
const CAST_PREFIX := "power_"
const HOVER_ART := 5.0
const HOVER_BOB_ART := 3.5
const HOVER_PERIOD := 1.5
const HOVER_RISE_TIME := 0.3
const HOVER_LAND_TIME := 0.25
const HOVER_SHADOW := Vector2(0.62, 0.62)
const SELF_SOURCES: Array[String] = ["s:pixie_q", "s:pixie_e", "s:pixie_rq", "s:pixie_re"]
const ALLY_SOURCE := "s:dost_pixie"
const SOUNDS: Array[String] = ["res://assets/audio/level_guclenme.wav", "res://assets/audio/skills/elara_evasion.wav",
	"res://assets/audio/skills/melek_ulti.wav", "res://assets/audio/skills/oakley_bond.wav"]
const STATUS: Array[String] = ["pixie_q", "pixie_e", "pixie_rq", "pixie_re"]
const ICONS: Array[String] = ["res://assets/skills/pixie_isilti_icon.png", "res://assets/skills/pixie_kanat_icon.png",
	"res://assets/skills/pixie_dilek_guc_icon.png", "res://assets/skills/pixie_dilek_sifa_icon.png"]

static var _team_damage: Dictionary = {}


static func is_pixie(char_id: int) -> bool:
	return char_id == CHAR_ID


static func attack_speed(power: float) -> float:
	return Q_SPEED + maxf(0.0, power) * Q_SPEED_PER_POWER


static func hit_bonus(power: float) -> float:
	return maxf(0.0, power) * Q_HIT_AP


static func team_damage(power: float) -> float:
	return RQ_DAMAGE + maxf(0.0, power) * RQ_DAMAGE_PER_POWER


static func note_team_damage(peer: int, bonus: float, duration: float) -> void:
	_team_damage[peer] = [bonus, Time.get_ticks_msec() + int(duration * 1000.0)]


static func peer_damage(peer: int) -> float:
	if _team_damage.is_empty():
		return 0.0
	var row: Array = _team_damage.get(peer, [])
	if row.is_empty():
		return 0.0
	if Time.get_ticks_msec() >= int(row[1]):
		_team_damage.erase(peer)
		return 0.0
	return float(row[0])


static func hover_art(air: Vector2) -> float:
	return smoothstep(0.0, 1.0, air.x) * (HOVER_ART + HOVER_BOB_ART * sin(TAU * air.y / HOVER_PERIOD))


static func hover_lift(host: Node) -> float:
	var v: Variant = host.get("pixie_hover") if host != null else null
	return float(v) if v is float else 0.0


static func apply_hover(host: Node, anim: AnimatedSprite2D, base_offset: Vector2, air: Vector2, riding: bool, delta: float) -> Vector2:
	var flying: bool = not riding and String(anim.animation).begins_with(FLY_PREFIX)
	if not flying and air.x <= 0.0:
		return Vector2.ZERO
	if flying:
		air = Vector2(minf(1.0, air.x + delta / HOVER_RISE_TIME), air.y + delta)
	else:
		air = Vector2(maxf(0.0, air.x - delta / HOVER_LAND_TIME), air.y + delta)
	var art: float = hover_art(air)
	anim.offset = base_offset + Vector2(0.0, -art)
	host.set("pixie_hover", -art * absf(anim.scale.y))
	var shift: float = -smoothstep(0.0, 1.0, air.x) * HOVER_ART * absf(anim.scale.y)
	var bar: Node = host.get_node_or_null("OverheadBar")
	if bar != null and bar.has_method("set_offset") and not is_equal_approx(float(bar.get("y_offset")), OverheadBarScript.CHARACTER_Y_OFFSET + shift):
		bar.call("set_offset", OverheadBarScript.CHARACTER_Y_OFFSET + shift)
	var label: Control = host.get_node_or_null("NameLabel") as Control
	if label != null:
		if not label.has_meta(&"leap_base_y"):
			label.set_meta(&"leap_base_y", label.position.y)
		label.position.y = float(label.get_meta(&"leap_base_y")) + shift
	var ground: Node = host.get_node_or_null("Shadow")
	if ground != null and ground.has_method("set_fly"):
		ground.call("set_fly", snappedf(clampf(art / (HOVER_ART + HOVER_BOB_ART), 0.0, 1.0), 0.1), HOVER_SHADOW, 0.0)
	return air if air.x > 0.0 else Vector2.ZERO
