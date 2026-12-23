extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const MAX_EMBERS := 192
const COLORS: Array[Color] = [Color("a6ffe4"), Color("3cf0cb"), Color("23959a")]

const CRIMSON: Array[Color] = [Color("ffd9a0"), Color("ff5a34"), Color("94182e")]

var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _red := PackedByteArray()


func _ready() -> void:
	top_level = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


func count() -> int:
	return _pos.size()


func add(pos: Vector2, vel: Vector2, life: float, crimson: bool = false) -> void:
	if _pos.size() >= MAX_EMBERS:
		return
	_pos.append(pos)
	_vel.append(vel)
	_age.append(0.0)
	_life.append(life)
	_red.append(1 if crimson else 0)
	if not is_processing():
		set_process(true)


func _process(delta: float) -> void:
	var n: int = _pos.size()
	var w: int = 0
	for i in n:
		var a: float = _age[i] + delta
		if a >= _life[i]:
			continue
		_age[w] = a
		_life[w] = _life[i]
		_red[w] = _red[i]
		_vel[w] = _vel[i]
		_pos[w] = _pos[i] + _vel[i] * delta
		w += 1
	if w != n:
		_pos.resize(w)
		_vel.resize(w)
		_age.resize(w)
		_life.resize(w)
		_red.resize(w)
	queue_redraw()
	if w == 0:
		set_process(false)


func _draw() -> void:
	var T: float = PixelDraw.TEXEL
	var sz := Vector2(T, T)
	for i in _pos.size():
		var k: float = _age[i] / _life[i]
		draw_rect(Rect2((_pos[i] / T).floor() * T, sz), (CRIMSON if _red[i] == 1 else COLORS)[mini(2, int(k * 3.0))])
