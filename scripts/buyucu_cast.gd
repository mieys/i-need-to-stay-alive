extends RefCounted


const CURSE_PREFIX := "lanet_"
const WIND_PREFIX := "hortum_"
const NOVA_PREFIX := "donnova_"

const CURSE_RELEASE := 0.32
const CURSE_TIME := 0.55
const CURSE_EYE_AT := 0.22
const WIND_GROW_FROM := 0.08
const WIND_FIRST := 0.34
const WIND_LAST := 0.66
const WIND_TIME := 0.8
const WIND_FLIGHT := 0.32
const WIND_STEP_OUT := 46.0
const WIND_ARC := 5.0
const WIND_SPREAD_Y: Array[float] = [-8.0, 8.0, 16.0, -18.0, 4.0]
const NOVA_FOCUS := 0.5
const NOVA_TIME := 0.72

const FRAME := 48.0
const FEET_ART_Y := 41.0

const CURSE_POSE: Array[int] = [0, 0, 1, 2, 2]
const CURSE_HAND := {
	"down": [Vector2(12.0, 15.5), Vector2(10.0, 9.0), Vector2(12.5, 34.5)],
	"left": [Vector2(11.5, 26.0), Vector2(12.5, 26.0), Vector2(6.0, 25.5)],
	"right": [Vector2(36.5, 26.0), Vector2(35.5, 26.0), Vector2(42.0, 25.5)],
	"up": [Vector2(36.5, 16.0), Vector2(36.5, 17.0), Vector2(37.0, 8.5)],
}
const WIND_PALM_Y: Array[float] = [18.0, 17.0, 18.0, 16.0, 17.0, 18.0]
const NOVA_ORB := {"down": Vector2(24.0, 26.5), "left": Vector2(15.5, 26.0), "right": Vector2(32.5, 26.0), "up": Vector2(24.0, 23.0)}
const NOVA_ORB_DY: Array[float] = [0.0, 1.0, 0.0, 1.0, 0.0, 0.0]
const NOVA_PALM_Y: Array[float] = [27.0, 27.0, 27.0, 27.0, 26.0, 27.0]


static func is_cast_anim(clip: String) -> bool:
	return clip.begins_with(CURSE_PREFIX) or clip.begins_with(WIND_PREFIX) or clip.begins_with(NOVA_PREFIX)


static func _dir_of(clip: String) -> String:
	return clip.get_slice("_", 1)


static func _mirror(p: Vector2) -> Vector2:
	return Vector2(FRAME - p.x, p.y)


static func curse_hand(clip: String, frame: int) -> Vector2:
	var poses: Array = CURSE_HAND.get(_dir_of(clip), CURSE_HAND["down"])
	return poses[CURSE_POSE[clampi(frame, 0, CURSE_POSE.size() - 1)]]


static func curse_launch(dir: String) -> Vector2:
	return (CURSE_HAND.get(dir, CURSE_HAND["down"]) as Array)[2]


static func wind_palm(clip: String, frame: int, side: int) -> Vector2:
	var d: String = _dir_of(clip)
	var left := Vector2(10.0 if d == "left" or d == "right" else 9.0, WIND_PALM_Y[clampi(frame, 0, WIND_PALM_Y.size() - 1)])
	return left if side == 0 else _mirror(left)


static func nova_orb(clip: String, frame: int) -> Vector2:
	var p: Vector2 = NOVA_ORB.get(_dir_of(clip), NOVA_ORB["down"])
	return p + Vector2(0.0, NOVA_ORB_DY[clampi(frame, 0, NOVA_ORB_DY.size() - 1)])


static func nova_palm(clip: String, frame: int, side: int) -> Vector2:
	var d: String = _dir_of(clip)
	var left := Vector2(9.5 if d == "left" or d == "right" else 8.5, NOVA_PALM_Y[clampi(frame, 0, NOVA_PALM_Y.size() - 1)])
	return left if side == 0 else _mirror(left)


static func wind_release_at(i: int, count: int) -> float:
	if count <= 1:
		return WIND_FIRST
	return lerpf(WIND_FIRST, WIND_LAST, float(i) / float(count - 1))


static func wind_growth(side: int, t: float, count: int) -> float:
	var from: float = WIND_GROW_FROM
	for i in range(side, count, 2):
		var at: float = wind_release_at(i, count)
		if t < at:
			return clampf((t - from) / maxf(at - from, 0.01), 0.0, 1.0) if t >= from else -1.0
		from = at
	return -1.0


static func wind_out(i: int) -> Vector2:
	var dir: float = -1.0 if i % 2 == 0 else 1.0
	return Vector2(dir * (WIND_STEP_OUT + 14.0 * float(i / 2)), WIND_SPREAD_Y[i % WIND_SPREAD_Y.size()])


static func feet(anim: AnimatedSprite2D) -> Vector2:
	return art_to_global(anim, Vector2(FRAME * 0.5, FEET_ART_Y))


static func art_to_global(anim: AnimatedSprite2D, art: Vector2) -> Vector2:
	return anim.to_global(anim.offset + art - Vector2(FRAME, FRAME) * 0.5)
