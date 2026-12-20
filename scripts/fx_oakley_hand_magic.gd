extends Node2D


const C_DEEP := Color("3f9a3c")
const C_MID := Color("7fd257")
const C_LIGHT := Color("c3ee86")
const C_GLOW := Color(0.36, 0.78, 0.26)
const TICK := 0.05
const VEINS := 7
const PULSE_TIME := 1.15
const FLOW_SPEED := 9.0
const FLOW_BAND := 4.0
const BREATH := 2.6
const PALMS := {
	"down": [Vector2(-5.0, -3.0), Vector2(4.0, -3.0)],
	"left": [Vector2(-6.0, -5.0), Vector2(-3.0, -4.0)],
	"right": [Vector2(5.0, -5.0), Vector2(2.0, -4.0)],
}
const PALM_GLOW := Vector2(13.0, 11.0)

static var _glow_tex: GradientTexture2D = null

var hands: Array = [Vector2.ZERO, Vector2.ZERO]
var facing: String = ""
var _origin: Vector2 = Vector2.ZERO
var _veins: Array = []
var _t: float = 0.0
var _tick: float = 0.0
var _grow: float = 0.0
var _fade: float = 0.0
var _ground: Node2D = null
var _glow: Node2D = null
var _front: Node2D = null
var _palm_glow: Node2D = null


static func _glow_texture() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.width = 64
		_glow_tex.height = 64
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
	return _glow_tex


func _ready() -> void:
	show_behind_parent = true
	_glow = Node2D.new()
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	_glow.show_behind_parent = true
	add_child(_glow)
	_ground = Node2D.new()
	_ground.show_behind_parent = true
	_ground.draw.connect(_draw_veins)
	add_child(_ground)
	_palm_glow = Node2D.new()
	_palm_glow.z_index = 1
	_palm_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_palm_glow.material = add
	_palm_glow.draw.connect(_draw_palm_glow)
	add_child(_palm_glow)
	_front = Node2D.new()
	_front.z_index = 1
	_front.draw.connect(_draw_flow)
	add_child(_front)


func aim(new_facing: String, new_hands: Array, origin: Vector2) -> void:
	if facing == new_facing:
		return
	facing = new_facing
	hands = new_hands
	_origin = origin
	_veins.clear()
	for i in VEINS:
		var hand: Vector2 = hands[i % 2]
		var ang: float = TAU * (float(i) + randf_range(-0.28, 0.28)) / float(VEINS)
		var length: int = randi_range(19, 27)
		var bend: float = randf_range(-0.07, 0.07)
		var p: Vector2 = hand
		var path: PackedVector2Array = PackedVector2Array()
		for s in length * 2:
			ang += bend + sin(float(s) * 0.45 + float(i) * 1.7) * 0.13
			p += Vector2(cos(ang), sin(ang) * 0.55) * 0.5
			var px := p.round()
			if path.is_empty() or path[-1] != px:
				path.append(px)
		_veins.append([path, float(i) * 0.37])


func step(delta: float, grown: float, releasing: bool) -> void:
	_t += delta
	_grow = maxf(_grow, grown)
	_fade = 1.0 - grown if releasing else 0.0
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	_glow.queue_redraw()
	_ground.queue_redraw()
	_front.queue_redraw()
	_palm_glow.queue_redraw()


func _draw_glow() -> void:
	var k: float = _grow * (1.0 - _fade)
	if k <= 0.0:
		return
	var breath: float = 0.85 + 0.15 * sin(_t * BREATH)
	var mid: Vector2 = ((hands[0] as Vector2) + (hands[1] as Vector2)) * 0.5
	var size := Vector2(58.0, 34.0) * (0.6 + 0.4 * k)
	_glow.draw_texture_rect(_glow_texture(), Rect2(mid - size * 0.5, size), false, Color(C_GLOW, 0.5 * k * breath))


func _draw_veins() -> void:
	for v: Array in _veins:
		var path: PackedVector2Array = v[0]
		var n: int = path.size()
		var from: int = int(_fade * float(n))
		var to: int = int(_grow * float(n))
		var head: float = fposmod(_t / PULSE_TIME + float(v[1]), 1.0) * float(n + 6)
		for i in range(from, to):
			var rest: float = 1.0 - float(i) / float(n)
			var gap: float = head - float(i)
			var c: Color = C_DEEP
			var a: float = 0.55 * minf(1.0, rest * 2.2)
			if gap >= 0.0 and gap < 6.0:
				c = C_LIGHT if gap < 2.0 else C_MID
				a = minf(1.0, rest * 2.4) * (0.9 if gap < 4.0 else 0.7)
			_ground.draw_rect(Rect2(path[i], Vector2.ONE), Color(c, a))


func _draw_palm_glow() -> void:
	var k: float = _grow * maxf(0.0, 1.0 - _fade * 4.0)
	if k <= 0.0 or not PALMS.has(facing):
		return
	var breath: float = 0.8 + 0.2 * sin(_t * BREATH * 1.6)
	for h in 2:
		var palm: Vector2 = (PALMS[facing][h] as Vector2) - _origin + Vector2(0.0, 2.5)
		_palm_glow.draw_texture_rect(_glow_texture(), Rect2(palm - PALM_GLOW * 0.5, PALM_GLOW), false, Color(C_GLOW, 0.3 * k * breath))


func _draw_flow() -> void:
	if _grow <= 0.0 or not PALMS.has(facing):
		return
	for h in 2:
		var ground: Vector2 = (hands[h] as Vector2).round()
		var palm: Vector2 = ((PALMS[facing][h] as Vector2) - _origin).round()
		var rows: int = int(ground.y - palm.y) + 1
		for i in range(int(minf(1.0, _fade * 2.5) * float(rows + 1)), int(_grow * float(rows)) + 1):
			var w: float = float(i) / float(maxi(1, rows))
			var x: float = roundf(lerpf(palm.x, ground.x, w))
			var band: float = fposmod(float(i) - _t * FLOW_SPEED + float(h) * 2.0, FLOW_BAND)
			var c: Color = C_LIGHT if band > FLOW_BAND - 1.5 else C_MID
			_front.draw_rect(Rect2(x, palm.y + float(i), 1.0, 1.0), c)
			_front.draw_rect(Rect2(x - 1.0, palm.y + float(i), 1.0, 1.0), C_MID if c == C_LIGHT else C_DEEP)
		if _grow >= 1.0 and _fade < 1.0:
			_front.draw_rect(Rect2(ground + Vector2(-2.0, 2.0), Vector2(4.0, 1.0)), C_MID)
			_front.draw_rect(Rect2(ground + Vector2(-1.0, 2.0), Vector2(2.0, 1.0)), C_LIGHT)
