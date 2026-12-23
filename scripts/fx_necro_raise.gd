extends Node2D


const Cmd := preload("res://scripts/necro_command.gd")
const Raise := preload("res://scripts/necro_raise.gd")
const FLAME_TEX: Texture2D = preload("res://assets/fx/necro/kaldirma_alev.png")
const FLAME_FRAMES := 13
const BIRTH_FRAMES := 2
const LOOP_FRAMES := 8
const SURGE_FRAMES := 3
const FLAME_FPS := 16.0
const FLAME_PALM := Vector2(8.0, 20.0)
const FX_Z := 44

var caster: Node2D = null
var _t: float = 0.0
var _end: float = Raise.TIME
var _pose_seen: bool = false
var _flames: Array[Sprite2D] = []


func setup(p_caster: Node2D) -> void:
	caster = p_caster


func _ready() -> void:
	process_priority = 100
	z_as_relative = false
	z_index = FX_Z
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 2:
		var f := Sprite2D.new()
		f.texture = FLAME_TEX
		f.hframes = FLAME_FRAMES
		f.centered = false
		add_child(f)
		_flames.append(f)
	_update()


func cut_short() -> void:
	_end = minf(_end, _t)


func is_over() -> bool:
	return _t >= _end + Raise.FADE


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(caster) or is_over():
		queue_free()
		return
	_update()


func _pose_broken(spr: AnimatedSprite2D) -> bool:
	if spr == null or caster.get("is_dead") == true or caster.get("is_downed") == true:
		return true
	if Raise.is_raise_anim(String(spr.animation)):
		_pose_seen = true
		return false
	return _pose_seen


func _flame_frame(i: int) -> int:
	if _t >= Raise.RELEASE:
		return BIRTH_FRAMES + LOOP_FRAMES + mini(int((_t - Raise.RELEASE) * FLAME_FPS), SURGE_FRAMES - 1)
	var k: int = int(_t * FLAME_FPS)
	return k if k < BIRTH_FRAMES else BIRTH_FRAMES + (k - BIRTH_FRAMES + i * 3) % LOOP_FRAMES


func _update() -> void:
	var spr: AnimatedSprite2D = Cmd.sprite_of(caster)
	if _t < _end and _pose_broken(spr):
		_end = _t
	visible = spr != null and _pose_seen and caster.is_visible_in_tree()
	if not visible:
		return
	global_position = Cmd.grid_origin(spr)
	scale = Vector2.ONE * maxf(absf(spr.global_scale.x), 0.01)
	if Raise.is_raise_anim(String(spr.animation)):
		var hands: Array = Raise.palms(String(spr.animation), spr.frame)
		for i in 2:
			_flames[i].position = (hands[i] as Vector2) - FLAME_PALM
	for i in 2:
		_flames[i].frame = _flame_frame(i)
	modulate.a = 1.0 - clampf((_t - _end) / Raise.FADE, 0.0, 1.0)
