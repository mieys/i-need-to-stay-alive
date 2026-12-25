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
const WISH_FORM := 4
const KINDS := 5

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
const R_COOLDOWN := 90.0
const RANGE := 560.0
const R_CHOICE_TIME := 5.0
const R_DEMO_PICK := 0.8
const RQ_DAMAGE := 0.20
const RQ_DAMAGE_PER_POWER := 0.01 / 80.0
const RE_HEAL_AP := 0.06
const RE_SHIELD_AP := 0.12
const RE_TICK := 1.0
const FORM_DURATION := 10.0
const FORM_STATS := 1.0
const FORM_STATS_PER_POWER := 0.01 / 20.0
const FORM_MOVE := 0.25
const FORM_SIZE := 1.22
const FORM_CAST_TIME := 0.42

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
const FOOT_ART := 15.0
const BODY_ART := 34.0
const SELF_SOURCES: Array[String] = ["s:pixie_q", "s:pixie_e", "s:pixie_rq", "s:pixie_re", "s:pixie_rr"]
const ALLY_SOURCE := "s:dost_pixie"
const SOUNDS: Array[String] = ["res://assets/audio/skills/pixie/q_peri_isiltisi/cartoon-wink-sparkle.wav", "res://assets/audio/skills/pixie/e_kanat_ruzgari/swoosh 8.wav",
	"res://assets/audio/skills/pixie/r_q_guc_dilegi/summoning-spell.wav", "res://assets/audio/skills/pixie/r_e_sifa_dilegi/healing-spell.wav",
	"res://assets/audio/skills/pixie/r_q_guc_dilegi/summoning-spell.wav"]
const SOUND_DB: Array[float] = [-2.0, -4.0, -5.0, -6.0, -5.0]
const WISH_SOUND := "res://assets/audio/skills/pixie/r_dilek_acilis/cartoon-wink-sparkle.wav"
const WISH_SOUND_DB := -5.0
const STATUS: Array[String] = ["pixie_q", "pixie_e", "pixie_rq", "pixie_re", "pixie_rr"]
const ICONS: Array[String] = ["res://assets/skills/pixie_isilti_icon.png", "res://assets/skills/pixie_kanat_icon.png",
	"res://assets/skills/pixie_dilek_guc_icon.png", "res://assets/skills/pixie_dilek_sifa_icon.png",
	"res://assets/skills/pixie_dilek_form_icon.png"]

static var _team_damage: Dictionary = {}


static func is_pixie(char_id: int) -> bool:
	return char_id == CHAR_ID


static func in_range(from: Vector2, to: Vector2) -> bool:
	return from.distance_squared_to(to) <= RANGE * RANGE


static func attack_speed(power: float) -> float:
	return Q_SPEED + maxf(0.0, power) * Q_SPEED_PER_POWER


static func hit_bonus(power: float) -> float:
	return maxf(0.0, power) * Q_HIT_AP


static func team_damage(power: float) -> float:
	return RQ_DAMAGE + maxf(0.0, power) * RQ_DAMAGE_PER_POWER


static func form_stats(power: float) -> float:
	return FORM_STATS + maxf(0.0, power) * FORM_STATS_PER_POWER


static func body_size(host: Node) -> float:
	var v: Variant = host.get("pixie_size") if host != null else null
	return maxf(0.1, float(v)) if v is float else 1.0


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
	var size: float = body_size(host)
	if not flying and air.x <= 0.0 and is_equal_approx(size, 1.0) and is_zero_approx(hover_lift(host)):
		return Vector2.ZERO
	if flying:
		air = Vector2(minf(1.0, air.x + delta / HOVER_RISE_TIME), air.y + delta)
	else:
		air = Vector2(maxf(0.0, air.x - delta / HOVER_LAND_TIME), air.y + delta)
	var hover: float = hover_art(air)
	var art: float = hover + FOOT_ART * (size - 1.0) / size
	anim.offset = base_offset + Vector2(0.0, -art)
	host.set("pixie_hover", -art * absf(anim.scale.y))
	var shift: float = -(smoothstep(0.0, 1.0, air.x) * HOVER_ART + BODY_ART * (size - 1.0) / size) * absf(anim.scale.y)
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
		ground.call("set_fly", snappedf(clampf(hover / (HOVER_ART + HOVER_BOB_ART), 0.0, 1.0), 0.1), HOVER_SHADOW, 0.0)
	return air if air.x > 0.0 else Vector2.ZERO
