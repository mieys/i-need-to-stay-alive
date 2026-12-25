extends RefCounted


const ACTION_PREFIXES: Array[String] = ["attack", "spellcast", "shrug_", "hurt_", "eat_", "ghostrise_", "golem_slam", "golem_jump_", "pickup_", "place_", "throw_", "push_", "leap", "drain_", "ritual_", "bond_", "lanet_", "hortum_", "donnova_", "command_", "raise_", "roar_", "power_", "slam_", "punchr_", "punchl_", "clap_", "flip_", "kick_", "spink_", "bomb_", "kesis_"]

const CAST_PREFIXES: Array[String] = ["shrug_", "spellcast_"]

const CHOP_PREFIX := "chop_"
const CHOP_SPEED := 0.7

const DIRECTIONS: Array[String] = ["down", "left", "right", "up"]

const HAND_ART_PX := {
	"down": [Vector2(14.0, 20.0), Vector2(33.0, 20.0)],
	"up": [Vector2(14.0, 20.0), Vector2(33.0, 20.0)],
	"left": [Vector2(16.0, 20.0)],
	"right": [Vector2(31.0, 20.0)],
}


const METEOR_PREFIX := "meteor_"
const METEOR_WALK_PREFIX := "meteorwalk_"
const METEOR_RAISE_FRAME := 3
const METEOR_HAND_Y: Array[float] = [10.0, 10.0, 9.0, 9.0]
const METEOR_WALK_HAND_Y: Array[float] = [13.0, 11.0, 10.0, 13.0, 11.0, 10.0]


static func is_meteor_anim(anim_name: String) -> bool:
	return anim_name.begins_with(METEOR_PREFIX) or anim_name.begins_with(METEOR_WALK_PREFIX)


static func meteor_hands(anim_name: String, frame: int) -> PackedVector2Array:
	if not is_meteor_anim(anim_name):
		return PackedVector2Array()
	var ys: Array[float] = METEOR_WALK_HAND_Y if anim_name.begins_with(METEOR_WALK_PREFIX) else METEOR_HAND_Y
	var y: float = ys[clampi(frame, 0, ys.size() - 1)]
	var dir: String = dir_of(anim_name)
	var x: float = 12.5 if dir == "left" or dir == "right" else 11.5
	return PackedVector2Array([Vector2(x, y), Vector2(48.0 - x, y)])


static func hand_art_px(facing_dir: String, dx: float, table: Dictionary = HAND_ART_PX) -> Vector2:
	var hands: Array = table.get(facing_dir, table["down"])
	if hands.size() == 1:
		return hands[0]
	return hands[0] if dx < 0.0 else hands[1]


static func facing_of(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right" if v.x >= 0.0 else "left"
	return "down" if v.y >= 0.0 else "up"


const FACING_HYSTERESIS := 1.3


static func steer_facing(cur: String, v: Vector2) -> String:
	if v.length() < 0.1:
		return cur
	var ax: float = absf(v.x)
	var ay: float = absf(v.y)
	var h: String = "right" if v.x > 0.0 else "left"
	var vert: String = "up" if v.y < 0.0 else "down"
	if ax > ay * FACING_HYSTERESIS:
		return h
	if ay > ax * FACING_HYSTERESIS:
		return vert
	if (cur == h and ax > 0.01) or (cur == vert and ay > 0.01):
		return cur
	return h if ax >= ay else vert

const DASH_POSE_PREFIX := "dash_"
const DASH_POSE_RUN_FRAME := 2

const MINE_ANIM_PREFIX := "strike_"
const MINE_ANIM_SPEED := 0.5
const MINE_HIT_FRAME := 2


static func is_mine_anim(anim_name: String) -> bool:
	return anim_name.begins_with(MINE_ANIM_PREFIX)


static func is_action_anim(anim_name: String) -> bool:
	for p in ACTION_PREFIXES:
		if anim_name.begins_with(p):
			return true
	return false


static func is_cast_anim(anim_name: String) -> bool:
	for p in CAST_PREFIXES:
		if anim_name.begins_with(p):
			return true
	return false


static func cast_candidates(facing: String) -> Array[String]:
	var out: Array[String] = []
	for p in CAST_PREFIXES:
		out.append(p + facing)
	return out


static func pick(frames: SpriteFrames, candidates: Array) -> String:
	if frames == null:
		return ""
	for c in candidates:
		if frames.has_animation(c):
			return c
	return ""


static func dir_of(anim_name: String) -> String:
	for d in DIRECTIONS:
		if anim_name.ends_with("_" + d):
			return d
	return "down"


static func dir_from_vector(v: Vector2) -> String:
	if v.length() < 0.001:
		return "down"
	if absf(v.x) >= absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"
