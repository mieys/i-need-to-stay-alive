extends RefCounted


const CHAR_ID := 13
const PULL_TIME := 0.35
const BODY_CENTER := Vector2(0, -6)
const BAT_COUNT := 6
const BAT_CAP := 24
const KILLS_PER_BAT := 4
const BAT_PX := 0.847
const CHEST := Vector2(0, -3)
const ULT_CAST_TIME := 0.45
const ULT_OPEN_AT := 0.25
const GATHER_TIME := 0.45
const BIRTH_TIME := 0.42
const BIRTH_RISE := Vector2(0, -13)
const BLOOD_RAMP: Array[Color] = [Color8(255, 176, 150), Color8(255, 84, 84), Color8(216, 32, 52), Color8(150, 16, 36), Color8(86, 8, 26)]
const HOME_RADII: Array[float] = [30.0, 43.0, 56.0]
const HOME_SPEEDS: Array[float] = [2.3, -1.9, 1.6]
const HOME_LIFTS: Array[float] = [2.0, 9.0, -5.0]
const TEXEL := 1.212

const BAT_ANIM_PREFIX := "bat_"

const BAT_FORM_SCALE_MULT := 0.7

const DRAIN_PREFIX := "drain_"
const DRAIN_TIME := 0.7
const DRAIN_LEAN_FRAMES: Array[int] = [1, 3, 5, 6]
const DRAIN_HAND := {"down": Vector2(33.0, 22.5), "left": Vector2(18.0, 26.0), "right": Vector2(30.0, 26.0), "up": Vector2(34.5, 16.0)}
const DRAIN_LEAN := {"down": Vector2(0, -1), "left": Vector2(1, 0), "right": Vector2(-1, 0), "up": Vector2(0, 1)}
const DRAIN_ORB := {"down": Vector2(6, 5), "left": Vector2(-9, 0), "right": Vector2(9, 0), "up": Vector2(3, -8)}


static func is_drain_anim(anim_name: String) -> bool:
	return anim_name.begins_with(DRAIN_PREFIX)


static func is_bat_anim(anim_name: String) -> bool:
	return anim_name.begins_with(BAT_ANIM_PREFIX)


static func step_pull(pull: float, absorbed: bool, delta: float) -> float:
	return move_toward(pull, 1.0 if absorbed else 0.0, delta / PULL_TIME)


static func eased(pull: float) -> float:
	var t: float = clampf(pull, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func icon_offset(slot: Vector2, pull: float) -> Vector2:
	return slot.lerp(BODY_CENTER, eased(pull))


static func icon_alpha(pull: float) -> float:
	return 1.0 - smoothstep(0.5, 1.0, clampf(pull, 0.0, 1.0))


static func bat_home_offset(index: int, count: int, time: float) -> Vector2:
	var ring: int = index % 3
	var in_ring: int = maxi(1, ceili(float(count - ring) / 3.0))
	var a: float = TAU * float(index / 3) / float(in_ring) + time * HOME_SPEEDS[ring] + float(ring) * 0.9
	var r: float = HOME_RADII[ring] * (0.8 + 0.2 * minf(float(count) / float(BAT_CAP), 1.0))
	return Vector2(cos(a) * r, sin(a) * r * 0.45 - HOME_LIFTS[ring] + sin(time * 5.0 + float(index) * 1.7) * 2.5)


static func bat_gather_offset(index: int, count: int, time: float, q: float) -> Vector2:
	var a: float = TAU * float(index) / float(maxi(count, 1)) + time * (6.0 + 9.0 * q)
	return Vector2(cos(a), sin(a) * 0.5) * lerpf(46.0, 13.0, q * q) + Vector2(0, -20.0 * q)


static func bat_curve(a: Vector2, b: Vector2, side: float, u: float) -> Vector2:
	var d: Vector2 = b - a
	var c: Vector2 = a + d * 0.4 + d.orthogonal() * 0.55 * side + Vector2(0, -minf(20.0, d.length() * 0.15))
	return a.lerp(c, u).lerp(c.lerp(b, u), u)


static func snap(v: Vector2) -> Vector2:
	return (v / TEXEL).round() * TEXEL


static func spawn_fx(host: Node, kind: String, world_pos: Vector2, opts: Dictionary = {}) -> Node2D:
	if host == null or not is_instance_valid(host):
		return null
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/vampir_ulti_fx.gd" if kind.begins_with("r_") else "res://scripts/vampir_fx.gd"))
	fx.set("kind", kind)
	if opts.has("points"):
		fx.set("points", opts["points"])
	if opts.has("targets"):
		fx.set("targets", opts["targets"])
	if opts.has("face"):
		fx.set("face", opts["face"])
	if opts.has("sink"):
		fx.set("sink", opts["sink"])
	if opts.has("follow"):
		fx.set("follow", opts["follow"])
	host.add_child(fx)
	fx.global_position = world_pos
	if opts.has("follow"):
		fx.call("_follow_owner")
	return fx
