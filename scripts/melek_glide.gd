extends RefCounted


const OverheadBarScript := preload("res://scripts/overhead_bar.gd")

const CHAR_ID := 10
const GLIDE_PREFIX := "glide_"
const TAKEOFF_PREFIX := "takeoff_"
const LANDING_PREFIX := "landing_"
const SPEED_MULT := 1.5
const ALLY_HP_RATIO := 0.30
const START_DISTANCE := 70.0
const STOP_DISTANCE := 45.0
const START_DOT := 0.5
const HOLD_DOT := 0.25
const TAKEOFF_TIME := 0.2
const LIFT_ART := 6.0
const LIFT_TIME := 0.24
const SHADOW_SCALE := Vector2(0.8, 0.8)
const ASCEND_META := &"melek_ascend"


static func is_air_clip(clip: String) -> bool:
	return clip.begins_with(GLIDE_PREFIX) or clip.begins_with(TAKEOFF_PREFIX)


static func needs_help(ally: Node) -> bool:
	if ally.get("is_dead") == true or ally.get("in_limbo") == true or ally.get("castle_respawning") == true:
		return false
	if ally.get("is_downed") == true:
		return true
	var hp: Variant = ally.get("health")
	var hp_max: Variant = ally.get("max_health")
	if hp == null or hp_max == null or float(hp_max) <= 0.0:
		return false
	return float(hp) / float(hp_max) < ALLY_HP_RATIO


static func same_space(host: Node, ally: Node) -> bool:
	if (ally.get("is_indoors") == true) != (host.get("is_indoors") == true):
		return false
	var there: Variant = ally.get("in_dungeon")
	return not (there is String) or String(there) == String(host.get("in_dungeon"))


static func heading_to(from: Vector2, dir: Vector2, to: Vector2, gliding: bool) -> bool:
	var gap: Vector2 = to - from
	var dist: float = gap.length()
	if dist <= (STOP_DISTANCE if gliding else START_DISTANCE):
		return false
	return dir.normalized().dot(gap / dist) >= (HOLD_DOT if gliding else START_DOT)


static func play(anim: AnimatedSprite2D, clip: String, time: float = -1.0) -> void:
	var cur: String = String(anim.animation)
	if cur == clip and anim.is_playing():
		return
	var keep: bool = is_air_clip(clip) and cur.get_slice("_", 0) == clip.get_slice("_", 0)
	var f: int = anim.frame
	var p: float = anim.frame_progress
	anim.play(clip)
	if keep:
		anim.set_frame_and_progress(f, p)
	elif time > 0.0:
		var at: float = fposmod(time * anim.sprite_frames.get_animation_speed(clip), float(anim.sprite_frames.get_frame_count(clip)))
		anim.set_frame_and_progress(int(at), at - floorf(at))


static func apply_lift(host: Node, anim: AnimatedSprite2D, base_offset: Vector2, air: float, riding: bool, delta: float) -> float:
	if host.has_meta(ASCEND_META):
		return 0.0
	var flying: bool = not riding and is_air_clip(String(anim.animation))
	if not flying and air <= 0.0:
		return 0.0
	air = move_toward(air, 1.0 if flying else 0.0, delta / LIFT_TIME)
	place(host, anim, base_offset, air)
	return air


static func place(host: Node, anim: AnimatedSprite2D, base_offset: Vector2, air: float) -> void:
	var art: float = roundf(LIFT_ART * air)
	var shift: float = -art * absf(anim.scale.y)
	anim.offset = base_offset + Vector2(0.0, -art)
	host.set("pixie_hover", shift)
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
		ground.call("set_fly", snappedf(air, 0.1), SHADOW_SCALE, 0.0)
