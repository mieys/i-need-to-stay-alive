extends RefCounted


const CLIP := "raise_"
const TIME := 0.8
const RELEASE := 0.7
const FADE := 0.16
const HOVER := 4.0

const LIFT_T: Array[float] = [0.11, 0.195, 0.285, 0.375, 0.465, 0.555, 0.64]
const PALM_PX := {
	"down": [[Vector2(18.0, 37.0), Vector2(29.0, 37.0)], [Vector2(19.0, 33.0), Vector2(28.0, 33.0)], [Vector2(15.0, 26.0), Vector2(32.0, 26.0)],
		[Vector2(15.0, 23.0), Vector2(32.0, 23.0)], [Vector2(15.0, 20.0), Vector2(32.0, 20.0)], [Vector2(18.0, 15.0), Vector2(29.0, 15.0)],
		[Vector2(18.0, 9.0), Vector2(29.0, 9.0)]],
	"left": [[Vector2(19.0, 35.0), Vector2(23.0, 35.0)], [Vector2(18.0, 32.0), Vector2(22.0, 31.0)], [Vector2(16.0, 26.0), Vector2(32.0, 26.0)],
		[Vector2(15.0, 23.0), Vector2(33.0, 23.0)], [Vector2(17.0, 20.0), Vector2(32.0, 19.0)], [Vector2(20.0, 16.0), Vector2(24.0, 16.0)],
		[Vector2(23.0, 9.0), Vector2(27.0, 9.0)]],
	"right": [[Vector2(28.0, 35.0), Vector2(24.0, 35.0)], [Vector2(29.0, 32.0), Vector2(25.0, 31.0)], [Vector2(31.0, 26.0), Vector2(15.0, 26.0)],
		[Vector2(32.0, 23.0), Vector2(14.0, 23.0)], [Vector2(30.0, 20.0), Vector2(15.0, 19.0)], [Vector2(27.0, 16.0), Vector2(23.0, 16.0)],
		[Vector2(24.0, 9.0), Vector2(20.0, 9.0)]],
	"up": [[Vector2(18.0, 36.0), Vector2(29.0, 36.0)], [Vector2(17.0, 33.0), Vector2(30.0, 33.0)], [Vector2(15.0, 27.0), Vector2(32.0, 27.0)],
		[Vector2(14.0, 23.0), Vector2(33.0, 23.0)], [Vector2(14.0, 20.0), Vector2(33.0, 20.0)], [Vector2(16.0, 15.0), Vector2(31.0, 15.0)],
		[Vector2(17.0, 4.0), Vector2(30.0, 4.0)]],
}


static func is_raise_anim(anim_name: String) -> bool:
	return anim_name.begins_with(CLIP)


static func palms(anim_name: String, frame: int) -> Array:
	var rows: Array = PALM_PX.get(anim_name.trim_prefix(CLIP), PALM_PX["down"])
	return rows[clampi(frame, 0, rows.size() - 1)]


static func hand_lift(frame: int) -> float:
	var rows: Array = PALM_PX["down"]
	var low: float = (rows[0][0] as Vector2).y
	var top: float = (rows[rows.size() - 1][0] as Vector2).y
	return (low - (rows[clampi(frame, 0, rows.size() - 1)][0] as Vector2).y) / (low - top)


static func lift(t: float) -> float:
	if t <= LIFT_T[0]:
		return 0.0
	for i in range(1, LIFT_T.size()):
		if t < LIFT_T[i]:
			return lerpf(hand_lift(i - 1), hand_lift(i), (t - LIFT_T[i - 1]) / (LIFT_T[i] - LIFT_T[i - 1]))
	return 1.0
