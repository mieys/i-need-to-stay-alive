extends RefCounted


const ACTION_PREFIXES: Array[String] = ["attack", "spellcast", "shrug_", "hurt_", "eat_", "ghostrise_", "golem_slam", "golem_jump_", "pickup_", "throw_", "push_"]

const CAST_PREFIXES: Array[String] = ["shrug_", "spellcast_"]

const DIRECTIONS: Array[String] = ["down", "left", "right", "up"]

const HAND_ART_PX := {
	"down": [Vector2(14.0, 20.0), Vector2(33.0, 20.0)],
	"up": [Vector2(14.0, 20.0), Vector2(33.0, 20.0)],
	"left": [Vector2(16.0, 20.0)],
	"right": [Vector2(31.0, 20.0)],
}


static func hand_art_px(facing_dir: String, dx: float, table: Dictionary = HAND_ART_PX) -> Vector2:
	var hands: Array = table.get(facing_dir, table["down"])
	if hands.size() == 1:
		return hands[0]
	return hands[0] if dx < 0.0 else hands[1]


static func facing_of(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right" if v.x >= 0.0 else "left"
	return "down" if v.y >= 0.0 else "up"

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
