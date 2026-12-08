extends Node2D


const BushTexture := preload("res://assets/decor/bush_Bush11.png")
const GroundShadowScript := preload("res://scripts/ground_shadow.gd")

const BUSH_SCALE := 1.15
const ROOT_DROP := 10.0
const OUT_DELAY := 0.15
const OUT_TIME := 0.3
const INK := Color("2e222f")

var eyes: bool = false
var eye_scale: float = 1.25
var eye_look: float = 0.0

var _t: float = 0.0
var _out: float = -1.0
var _rustle: float = 0.0
var _sprite: Sprite2D = null
var _shadow: Node2D = null
var _eyes: Node2D = null
var _eyes_key: Vector2 = Vector2(-9.0, 0.0)


func _ready() -> void:
	add_to_group("ysort_pets")
	set_meta("_foot_visual", self)
	set_meta("_foot_local", 2.0)
	set_meta("_depth_extent", Vector2(26.0, 50.0))
	_shadow = GroundShadowScript.new()
	_shadow.name = "Shadow"
	add_child(_shadow)
	_shadow.set_process(false)
	_shadow.position = Vector2(0.0, 5.0)
	_shadow.set("radius", Vector2(16.0, 5.0))
	_shadow.queue_redraw()
	_shadow.scale = Vector2.ZERO
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = BushTexture
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.offset = Vector2(-floorf(BushTexture.get_width() * 0.5), -float(BushTexture.get_height()))
	_sprite.position = Vector2(0.0, ROOT_DROP)
	_sprite.scale = Vector2.ZERO
	add_child(_sprite)
	_eyes = Node2D.new()
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)


func rustle() -> void:
	_rustle = 1.0


func leave() -> void:
	if _out < 0.0:
		_out = 0.0
		eyes = false


func is_leaving() -> bool:
	return _out >= 0.0


func _process(delta: float) -> void:
	_t += delta
	_rustle = maxf(0.0, _rustle - delta * 2.2)
	var s: float = 1.0
	if _out >= 0.0:
		_out += delta
		s = clampf(1.0 - (_out - OUT_DELAY) / OUT_TIME, 0.0, 1.0)
		if s <= 0.0:
			queue_free()
			return
	elif _t < 0.22:
		s = clampf(_t / 0.16, 0.0, 1.0) * (1.0 + 0.25 * sin(clampf(_t / 0.22, 0.0, 1.0) * PI))
	_sprite.scale = Vector2.ONE * BUSH_SCALE * s
	_shadow.scale = Vector2.ONE * minf(s, 1.0)
	_sprite.position.x = roundf(_rustle * sin(_t * 35.0) * 1.2)
	var key := Vector2(eye_look, 1.0 if eyes else 0.0)
	if key != _eyes_key:
		_eyes_key = key
		_eyes.queue_redraw()


func _draw_eyes() -> void:
	if not eyes:
		return
	for ex: float in [12.0, 17.0]:
		_px(ex - 1.0, 11.0, 5.0, 5.0, INK)
		_px(ex, 12.0, 3.0, 3.0, Color.WHITE)
		_px(ex + 1.0 + eye_look, 13.0, 1.0, 1.0, INK)


func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	_eyes.draw_rect(Rect2((x - 16.0) * eye_scale, (y - 31.0) * eye_scale, w * eye_scale, h * eye_scale), c)
