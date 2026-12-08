extends Node2D


const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const ZONE_FRAMES := preload("res://assets/fx/korsan/zone_frames.tres")
const TEXEL := 1.212

const OPEN_TIME := 0.35
const BLINK_TIME := 0.7
const BODY_CENTER := Vector2(0, 4)
const SLOW_TINT := Color(0.72, 0.88, 1.0, 1.0)

var fixed: bool = false
var radius_mult: float = 1.0
var slow_tint: bool = false

var _t: float = 0.0
var _anim: AnimatedSprite2D = null


func _ready() -> void:
	z_index = 0
	show_behind_parent = true
	if fixed:
		var host: Node2D = get_parent() as Node2D
		var world_pos: Vector2 = host.global_position if host else global_position
		var world_scale: Vector2 = host.global_scale if host else Vector2.ONE
		top_level = true
		global_position = world_pos
		scale = world_scale
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = ZONE_FRAMES
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.position = BODY_CENTER
	_anim.show_behind_parent = true
	_anim.scale = Vector2.ZERO
	if slow_tint:
		_anim.modulate = SLOW_TINT
	add_child(_anim)
	_anim.play("loop")


func _process(delta: float) -> void:
	_t += delta
	var total: float = KorsanFxMath.BOMBARDMENT_DURATION
	if _t >= total:
		queue_free()
		return
	var open: float = clampf(_t / OPEN_TIME, 0.0, 1.0)
	open = 1.0 - (1.0 - open) * (1.0 - open)
	_anim.scale = Vector2.ONE * TEXEL * open * radius_mult
	var remaining: float = total - _t
	_anim.visible = not (remaining < BLINK_TIME and int(_t * 12.0) % 2 == 0)
