class_name TalonFormationMath
extends RefCounted

const SALVO_RADIUS: float = 90.0
const SALVO_WARD_RADIUS: float = 130.0
const SALVO_DURATION: float = 3.0
const SALVO_ROTATIONS: float = 2.0
const SALVO_SPIN_DIR: float = -1.0
const MIRROR_RADIUS: float = 110.0
const SALVO_OUTER_RADIUS: float = 130.0

const DASH_TIME: float = 0.3
const FORM_SCALE_MULT: float = 1.1


static func compute_slot(i: int, count: int, radius: float, angle_offset: float) -> Dictionary:
	if count <= 0:
		return {"angle": angle_offset, "offset": Vector2.ZERO}
	var angle: float = angle_offset + (TAU / count) * i
	return {
		"angle": angle,
		"offset": Vector2(cos(angle), sin(angle)) * radius,
	}


static func salvo_slot(i: int, count: int, copies: int, angle_offset: float) -> Dictionary:
	var inner: int = count - copies
	if copies <= 0 or inner <= 0:
		return compute_slot(i, count, SALVO_RADIUS, angle_offset)
	if i < inner:
		return compute_slot(i, inner, SALVO_RADIUS, angle_offset)
	return compute_slot(i - inner, copies, SALVO_OUTER_RADIUS, PI / copies - angle_offset)


static func compute_icon_pose(angle: float, forward_rad: float, mirror_when_left: bool) -> Dictionary:
	if not mirror_when_left:
		return {"rotation": angle - forward_rad, "flip_h": false}
	var flip: bool = cos(angle) < 0.0
	return {
		"rotation": (angle - PI + forward_rad) if flip else (angle - forward_rad),
		"flip_h": flip,
	}


const EVO_SALVO_SPIN_MULT: float = 1.2

const SALVO_FIRE_BONUS: float = 4.0
const EVO_SALVO_FIRE_BONUS: float = 5.0
const DOME_SPIN_ADVANTAGE: float = 0.5
const DOME_SPIN_SPEED_MULT: float = 0.5
const SALVO_DAMAGE_PENALTY: float = 0.25

const SALVO_MELEE_REACH: float = 40.0
const SALVO_MELEE_BACK: float = 12.0
const SALVO_MELEE_MARGIN: float = 14.0
const SALVO_MELEE_JAB: float = 6.0
const SALVO_MELEE_JAB_TIME: float = 0.12


static func salvo_fire_mult(evo_fire: bool, advantage: float = 1.0) -> float:
	return 1.0 / (1.0 + (EVO_SALVO_FIRE_BONUS if evo_fire else SALVO_FIRE_BONUS) * advantage)


static func advance_salvo_angle(angle_in: float, delta: float, spin_mult: float = 1.0) -> float:
	var rotation_speed: float = (TAU * SALVO_ROTATIONS) / SALVO_DURATION * spin_mult * SALVO_SPIN_DIR
	return angle_in + delta * rotation_speed
