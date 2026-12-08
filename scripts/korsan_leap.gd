extends RefCounted


const OverheadBarScript := preload("res://scripts/overhead_bar.gd")

const CHAR_ID := 9
const SKILL_ID := 18
const COOLDOWN := 12.0
const MAX_CHARGES := 1
const EVO_MAX_CHARGES := 2
const EVO_COOLDOWN_MULT := 0.85

const SIT_TIME := 0.35
const FLIGHT_TIME := 0.75
const BOUNCE_TIME := 0.5
const LAND_TIME := 0.25

const DISTANCE := 220.0
const EVO_DISTANCE_MULT := 1.4
const EVO_PUSH := 110.0
const BOUNCES := 2
const BOUNCE_DISTANCE_MULT := 0.6
const BOUNCE_DAMAGE_MULT := 0.6

const SIT_PREFIX := "leapsit_"
const LAND_PREFIX := "leapland_"
const FLIGHT_PREFIXES: Array[String] = ["leap0_", "leap1_", "leap2_"]

const TELEPORT_GAP := 60.0

const SEAT_LIFT_ART := 8.0
const FLIGHT_LIFT_ART := 46.0
const BOUNCE_LIFT_ART := 28.0
const SHADOW_MIN := 0.55
const SEAT_FEET := Vector2(0.0, 15.0)
const SEAT_POS := {"down": Vector2(0.0, 6.0), "left": Vector2(4.5, 6.0), "right": Vector2(-4.5, 6.0), "up": Vector2(0.0, 6.0)}
const AIR_Z := 13


static func flight_index(anim_name: String) -> int:
	for i in range(FLIGHT_PREFIXES.size()):
		if anim_name.begins_with(FLIGHT_PREFIXES[i]):
			return i
	return -1


static func is_air_anim(anim_name: String) -> bool:
	return flight_index(anim_name) >= 0


static func is_leap_anim(anim_name: String) -> bool:
	return anim_name.begins_with("leap")


static func flight_time(index: int) -> float:
	return FLIGHT_TIME if index <= 0 else BOUNCE_TIME


static func flight_distance(index: int, far: bool) -> float:
	return DISTANCE * (EVO_DISTANCE_MULT if far else 1.0) * (1.0 if index <= 0 else BOUNCE_DISTANCE_MULT)


static func height(index: int, t: float) -> float:
	var u: float = clampf(t, 0.0, 1.0)
	if index <= 0:
		return FLIGHT_LIFT_ART * 4.0 * u * (1.0 - u) + SEAT_LIFT_ART * (1.0 - u)
	return BOUNCE_LIFT_ART * 4.0 * u * (1.0 - u)


static func clip_fraction(anim: AnimatedSprite2D) -> float:
	var frames: SpriteFrames = anim.sprite_frames
	if frames == null or not frames.has_animation(anim.animation):
		return 0.0
	var total: float = 0.0
	var done: float = 0.0
	for i in range(frames.get_frame_count(anim.animation)):
		var d: float = frames.get_frame_duration(anim.animation, i)
		total += d
		if i < anim.frame:
			done += d
		elif i == anim.frame:
			done += d * anim.frame_progress
	return clampf(done / total, 0.0, 1.0) if total > 0.0 else 0.0


static func lift_art(anim: AnimatedSprite2D) -> float:
	if anim == null or not is_instance_valid(anim):
		return 0.0
	var clip: String = String(anim.animation)
	if clip.begins_with(SIT_PREFIX):
		return SEAT_LIFT_ART
	var i: int = flight_index(clip)
	return height(i, clip_fraction(anim)) if i >= 0 else 0.0


static func shadow_scale(anim: AnimatedSprite2D) -> float:
	if anim == null:
		return 1.0
	if String(anim.animation).begins_with(SIT_PREFIX):
		return SHADOW_MIN
	if not is_air_anim(String(anim.animation)):
		return 1.0
	return lerpf(1.0, SHADOW_MIN, clampf(lift_art(anim) / FLIGHT_LIFT_ART, 0.0, 1.0))


static func body_z(anim_name: String) -> int:
	return AIR_Z if is_air_anim(anim_name) or anim_name.begins_with(LAND_PREFIX) else 0


static func host_lift(host: Node) -> float:
	var v: Variant = host.get("leap_lift") if host != null else null
	return float(v) if v is float else 0.0


static func snap_dir(v: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf(v.angle(), PI / 4.0))


static func safe_end(start: Vector2, dir: Vector2, distance: float) -> Vector2:
	var steps: int = maxi(1, int(ceilf(distance / 12.0)))
	var last: Vector2 = start
	for i in range(1, steps + 1):
		var p: Vector2 = start + dir * distance * float(i) / float(steps)
		if GameManager.is_position_blocked_by_walls(p):
			break
		last = p
	return last


static func spawn_seat(root: Node, pos: Vector2, facing: String) -> void:
	if root == null or not is_instance_valid(root):
		return
	var seat: Node2D = (load("res://scenes/korsan_bomb.tscn") as PackedScene).instantiate() as Node2D
	seat.set("seat_time", SIT_TIME)
	root.add_child(seat)
	seat.global_position = pos
	if facing == "right":
		seat.scale.x = -1.0


static func apply_lift(host: Node, anim: AnimatedSprite2D, base_offset: Vector2, applied: float) -> float:
	var z: int = body_z(String(anim.animation))
	if anim.z_index != z:
		anim.z_index = z
	var art: float = roundf(lift_art(anim))
	var lift: float = -art * absf(anim.scale.y)
	if is_zero_approx(lift) and is_zero_approx(applied):
		return 0.0
	anim.offset = base_offset + Vector2(0.0, -art)
	if is_equal_approx(lift, applied):
		return lift
	var bar: Node = host.get_node_or_null("OverheadBar")
	if bar != null and bar.has_method("set_offset"):
		bar.call("set_offset", OverheadBarScript.CHARACTER_Y_OFFSET + lift)
	var label: Control = host.get_node_or_null("NameLabel") as Control
	if label != null:
		if not label.has_meta(&"leap_base_y"):
			label.set_meta(&"leap_base_y", label.position.y)
		label.position.y = float(label.get_meta(&"leap_base_y")) + lift
	return lift
