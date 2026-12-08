extends RefCounted


const BOMBARDMENT_RADIUS := 380.0
const BOMBARDMENT_DURATION := 8.0
const STRIKE_FALL_TIME := 0.34
const STRIKE_RADIUS := 68.0
const STRIKES_PER_TICK := 3
const CHAIN_WAVE_SPEED := 650.0
const CHAIN_MIN_GAP := 0.08
const CHAIN_MIN_GAP_FLOOR := 0.04
const CHAIN_MAX_TOTAL := 3.0
const BOMB_RADIUS := 150.0
const BOMB_ARM_TIME := 0.5
const BOMB_TRIGGER_RADIUS := 34.0
const BOMB_FUSE_TIME := 0.3
const BOMB_CHECK_INTERVAL := 0.1

const PLACE_PREFIX := "place_"
const PLACE_FACINGS: Array[String] = ["down", "left", "right", "up"]
const PLACE_MID_TIME := 0.12
const PLACE_GROUND_TIME := 0.2
const PLACE_BLEND := 0.05
const PLACE_OVERHEAD := Vector2(0.0, -21.5)
const PLACE_MID := {"down": Vector2(0.0, -1.5), "left": Vector2(-6.5, -2.5), "right": Vector2(6.5, -2.5), "up": Vector2(0.0, -10.5)}
const PLACE_GROUND := {"down": Vector2(0.0, 10.0), "left": Vector2(-8.0, 9.0), "right": Vector2(8.0, 9.0), "up": Vector2(0.0, -3.0)}
const PLACE_FEET_Y := 14.0
const BOMB_BOTTOM_Y := 8.0


static func place_facing(index: int) -> String:
	return PLACE_FACINGS[clampi(index, 0, PLACE_FACINGS.size() - 1)]


static func place_carry_offset(facing: String, t: float) -> Vector2:
	var mid: Vector2 = PLACE_MID[facing]
	var ground: Vector2 = PLACE_GROUND[facing]
	if t < PLACE_MID_TIME:
		return PLACE_OVERHEAD - ground
	if t < PLACE_GROUND_TIME:
		return PLACE_OVERHEAD.lerp(mid, clampf((t - PLACE_MID_TIME) / PLACE_BLEND, 0.0, 1.0)) - ground
	return mid.lerp(ground, clampf((t - PLACE_GROUND_TIME) / PLACE_BLEND, 0.0, 1.0)) - ground


static func place_in_front(facing: String, t: float) -> bool:
	return facing != "up" and t >= PLACE_MID_TIME
