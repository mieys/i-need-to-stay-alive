extends Node2D


const TRAIL_FRAMES := preload("res://assets/fx/necro/trail_frames.tres")
const IMPACT_FRAMES := preload("res://assets/fx/necro/impact_frames.tres")

const SPEED := 430.0
const MIN_TIME := 0.16
const MAX_TIME := 0.42
const ARC_MAX := 30.0
const PX := 2.0
const SMOKE_LIFE := 0.16
const TRAIL_EVERY := 0.04
const TRAIL_SCALE := 1.212
const TRAIL_LIFE := 5.0 / 16.0
const IMPACT_SCALE := 0.42
const IMPACT_LIFE := 9.0 / 22.0

const C_OUT := Color8(28, 12, 39)
const C_VIO := Color8(131, 65, 186)
const C_TEAL_D := Color8(26, 110, 110)
const C_TEAL := Color8(61, 196, 176)
const C_TEAL_L := Color8(150, 245, 214)
const C_CORE := Color8(230, 255, 245)

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _dur: float = 0.3
var _arc: float = 0.0
var _t: float = 0.0
var _impact: bool = false
var _trail_t: float = 0.0
var _smoke: Array = []
var _vel_dir: Vector2 = Vector2.RIGHT


static func flight_time(from: Vector2, to: Vector2) -> float:
	return clampf(from.distance_to(to) / SPEED, MIN_TIME, MAX_TIME)


static func path_point(from: Vector2, to: Vector2, k: float) -> Vector2:
	var arc: float = clampf(from.distance_to(to) * 0.3, 6.0, ARC_MAX)
	return from.lerp(to, k) + Vector2(0.0, -arc * 4.0 * k * (1.0 - k))


func setup(from: Vector2, to: Vector2, impact: bool) -> void:
	_from = from
	_to = to
	_impact = impact
	_dur = flight_time(from, to)
	global_position = from


func _ready() -> void:
	z_index = 45
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / maxf(_dur, 0.01), 0.0, 1.0)
	var prev: Vector2 = global_position
	global_position = path_point(_from, _to, k)
	var v: Vector2 = global_position - prev
	if v.length() > 0.01:
		_vel_dir = v.normalized()
	_smoke.append([prev, 0.0])
	for s in _smoke:
		s[1] = float(s[1]) + delta
	_smoke = _smoke.filter(func(s: Array) -> bool: return float(s[1]) < SMOKE_LIFE)
	_trail_t += delta
	if _trail_t >= TRAIL_EVERY and k < 0.95:
		_trail_t = 0.0
		_spawn_sprite(TRAIL_FRAMES, global_position, TRAIL_SCALE, TRAIL_LIFE, z_index - 1)
	if k >= 1.0:
		if _impact:
			_spawn_sprite(IMPACT_FRAMES, _to, IMPACT_SCALE, IMPACT_LIFE, 2)
		queue_free()
		return
	queue_redraw()


func _spawn_sprite(frames: SpriteFrames, pos: Vector2, sc: float, life: float, z: int) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * sc
	s.z_as_relative = false
	s.z_index = z
	tree.current_scene.add_child(s)
	s.global_position = pos
	s.play(frames.get_animation_names()[0])
	tree.create_timer(life).timeout.connect(s.queue_free)


func _px(local: Vector2, c: Color, size: float = 1.0) -> void:
	var p: Vector2 = (local / PX).floor() * PX
	draw_rect(Rect2(p, Vector2(PX, PX) * size), c)


func _draw() -> void:
	for s in _smoke:
		var age: float = float(s[1]) / SMOKE_LIFE
		var c: Color = C_VIO if age < 0.35 else (C_OUT if age < 0.7 else C_TEAL_D)
		_px((s[0] as Vector2) - global_position, c)
	var flick: int = int(_t * 18.0) % 2
	for y in range(-3, 4):
		for x in range(-3, 4):
			var d2: float = float(x * x + y * y)
			var c: Color
			if d2 <= 1.0:
				c = C_OUT if d2 > 0.0 else C_VIO
			elif d2 <= 4.0:
				c = C_TEAL
			elif d2 <= 10.0:
				c = C_OUT
			else:
				continue
			_px(Vector2(x, y) * PX, c)
	var hl: Vector2 = Vector2(-1, -2) if flick == 0 else Vector2(1, -2)
	_px(hl * PX, C_TEAL_L)
	_px((hl + Vector2(0, 1)) * PX, C_CORE)
	var back: Vector2 = -_vel_dir
	for i in range(2 + flick):
		_px(back * PX * (3.0 + float(i)), C_TEAL if i == 0 else C_TEAL_D)
