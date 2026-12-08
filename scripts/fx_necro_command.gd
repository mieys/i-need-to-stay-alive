extends Node2D


const Cmd := preload("res://scripts/necro_command.gd")
const FLAME_TEX: Texture2D = preload("res://assets/fx/necro/emir_alev.png")
const FLAME_FRAMES := 18
const BIRTH_FRAMES := 3
const LOOP_FRAMES := 12
const SURGE_FRAMES := 3
const FLAME_FPS := 18.0
const SURGE_FPS := 16.0
const FLAME_PALM := Vector2(8.0, 21.0)
const FX_Z := 44
const STREAKS := 4
const STREAK_LIFE := 0.18
const STREAK_STEPS := 18
const WAVE_LIFE := 0.22
const WAVE_R := Vector2(7.0, 21.0)
const WAVE_HALF := 0.95
const TEAL: Array[Color] = [Color8(230, 255, 245), Color8(150, 245, 214), Color8(61, 196, 176)]
const VIOLET: Array[Color] = [Color8(224, 196, 255), Color8(176, 112, 232), Color8(131, 65, 186)]

var caster: Node2D = null
var dir: Vector2 = Vector2.RIGHT
var released: bool = false
var hand_world: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _end: float = Cmd.TIME
var _release_t: float = -1.0
var _release_palm: Vector2 = Vector2.ZERO
var _pose_seen: bool = false
var _flame: Sprite2D = null
var _palm: Vector2 = Vector2(24.0, 24.0)


func setup(p_caster: Node2D, p_dir: Vector2) -> void:
	caster = p_caster
	dir = p_dir


func _ready() -> void:
	process_priority = 100
	z_as_relative = false
	z_index = FX_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flame = Sprite2D.new()
	_flame.texture = FLAME_TEX
	_flame.hframes = FLAME_FRAMES
	_flame.centered = false
	_flame.z_index = 1
	add_child(_flame)
	_update()


func release() -> void:
	released = true
	_release_t = _t
	_release_palm = _palm


func is_over() -> bool:
	return _t >= _end + Cmd.FADE


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(caster) or is_over():
		queue_free()
		return
	_update()


func _pose_broken(spr: AnimatedSprite2D) -> bool:
	if spr == null or caster.get("is_dead") == true or caster.get("is_downed") == true:
		return true
	if Cmd.is_command_anim(String(spr.animation)):
		_pose_seen = true
		return false
	return _pose_seen


func _flame_frame() -> int:
	if released:
		var s: int = int((_t - _release_t) * SURGE_FPS)
		if s < SURGE_FRAMES:
			return BIRTH_FRAMES + LOOP_FRAMES + s
	var k: int = int(_t * FLAME_FPS)
	return k if k < BIRTH_FRAMES else BIRTH_FRAMES + (k - BIRTH_FRAMES) % LOOP_FRAMES


func _update() -> void:
	var spr: AnimatedSprite2D = Cmd.sprite_of(caster)
	if _t < _end and _pose_broken(spr):
		_end = _t
	if spr == null:
		return
	if Cmd.is_command_anim(String(spr.animation)):
		_palm = Cmd.palm_px(String(spr.animation), spr.frame)
	var texel: float = maxf(absf(spr.global_scale.x), 0.01)
	global_position = Cmd.grid_origin(spr)
	scale = Vector2.ONE * texel
	hand_world = global_position + (_palm + Vector2(0.5, 0.5)) * texel
	_flame.position = _palm - FLAME_PALM
	_flame.frame = _flame_frame()
	modulate.a = 1.0 - clampf((_t - _end) / Cmd.FADE, 0.0, 1.0)
	queue_redraw()


func _dot(at: Vector2, size: float, col: Color) -> void:
	draw_rect(Rect2(at.floor(), Vector2(size, size)), col)


func _draw() -> void:
	if released:
		_draw_wave()
	else:
		_draw_streaks()


func _draw_streaks() -> void:
	var core: Vector2 = _palm + Cmd.FLAME_CORE_PX
	var inward: float = signf(24.0 - _palm.x)
	for i in STREAKS:
		var k: float = (_t - float(i) * 0.03) / STREAK_LIFE
		if k <= 0.0 or k >= 1.0:
			continue
		var tones: Array[Color] = VIOLET if i % 2 else TEAL
		var seen: Dictionary = {}
		for j in STREAK_STEPS:
			var kj: float = clampf(k - float(j) * 0.016, 0.0, 1.0)
			var a: float = float(i) * TAU / float(STREAKS) + kj * 2.6
			var q: Vector2 = (core + Vector2(cos(a), sin(a) * 0.85) * 12.0 * (1.0 - kj * kj)).floor()
			if not seen.has(q) and (q.x - _palm.x) * inward < 3.0:
				seen[q] = true
				draw_rect(Rect2(q, Vector2.ONE), tones[mini(j * 3 / STREAK_STEPS, 2)])


func _draw_wave() -> void:
	var k: float = (_t - _release_t) / WAVE_LIFE
	if k >= 1.0:
		return
	var core: Vector2 = _release_palm + Cmd.FLAME_CORE_PX * 0.5 + Vector2(0.5, 0.5)
	var r: float = lerpf(WAVE_R.x, WAVE_R.y, 1.0 - (1.0 - k) * (1.0 - k))
	var thick: float = lerpf(4.2, 1.4, k)
	var c0: Vector2 = core.floor()
	var n: int = ceili(r) + 2
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			var v: Vector2 = c0 + Vector2(float(x) + 0.5, float(y) + 0.5) - core
			var side: float = absf(dir.angle_to(v)) / WAVE_HALF
			var in_r: float = r - v.length()
			var w: float = thick * (1.0 - side * side)
			if side >= 1.0 or in_r < 0.0 or in_r > w:
				continue
			var tone: int = 0 if in_r < w * 0.35 and k < 0.6 else (1 if in_r < w * 0.7 else 2)
			draw_rect(Rect2(c0 + Vector2(x, y), Vector2.ONE), TEAL[tone])
