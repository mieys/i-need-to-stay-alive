extends RefCounted


const CLIP := "command_"
const THROW_CLIP := "throw_"
const TIME := 0.65
const RELEASE := 0.25
const FADE := 0.16

const THROW_RELEASE := 0.2
const THROW_HAND_PX := {
	"down": [Vector2(14.0, 27.0)],
	"left": [Vector2(16.0, 25.0)],
	"right": [Vector2(31.0, 25.0)],
	"up": [Vector2(34.0, 20.0)],
}

const FRAME_COL: Array[int] = [0, 1, 2, 3, 4, 3, 4]
const PALM_PX := {
	"down": [Vector2(12.0, 15.0), Vector2(15.0, 15.0), Vector2(11.0, 22.0), Vector2(13.0, 26.0), Vector2(13.0, 27.0)],
	"left": [Vector2(14.0, 15.0), Vector2(16.0, 15.0), Vector2(15.0, 25.0), Vector2(15.0, 25.0), Vector2(14.0, 25.0)],
	"right": [Vector2(33.0, 15.0), Vector2(31.0, 15.0), Vector2(32.0, 25.0), Vector2(32.0, 25.0), Vector2(33.0, 25.0)],
	"up": [Vector2(34.0, 15.0), Vector2(32.0, 14.0), Vector2(35.0, 20.0), Vector2(34.0, 14.0), Vector2(34.0, 13.0)],
}
const FLAME_CORE_PX := Vector2(0.0, -5.0)


static func is_command_anim(anim_name: String) -> bool:
	return anim_name.begins_with(CLIP)


static func sprite_of(caster: Node) -> AnimatedSprite2D:
	if caster == null or not is_instance_valid(caster):
		return null
	return caster.get("anim") as AnimatedSprite2D


static func palm_px(anim_name: String, frame: int) -> Vector2:
	var col: int = FRAME_COL[clampi(frame, 0, FRAME_COL.size() - 1)]
	return PALM_PX.get(anim_name.trim_prefix(CLIP), PALM_PX["down"])[col]


static func grid_origin(spr: AnimatedSprite2D) -> Vector2:
	return spr.to_global(spr.offset - Vector2(24.0, 24.0))


static func pose_dir(dir: Vector2, facing_vec: Vector2) -> Vector2:
	return facing_vec if facing_vec.dot(dir) > 0.6 else dir
