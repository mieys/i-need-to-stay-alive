extends CanvasLayer

const Ortak := preload("res://scripts/canlilik/canlilik_ortak.gd")

const REDRAW_INTERVAL := 1.0 / 30.0
const FADE_SPEED := 0.5
const EMBER_N := 5
const EMBER_RISE := 26.0
const EMBER_HOT := Color(1.0, 0.86, 0.45)
const EMBER_COOL := Color(1.0, 0.42, 0.16)
const WISP_COLOR := Color(0.58, 1.0, 0.86)
const WISP_ON := 0.42
const TRACK_COLOR := Color(0.52, 0.95, 0.86)
const TRACK_DOTS := 8
const TRACK_STEP := 0.38
const TRACK_FADE := 4.0
const EYE_COLOR := Color(1.0, 0.84, 0.32)
const EYE_ON := 0.3

var items: Array = []
var _drawer: Node2D = null
var _glow_small: ImageTexture = null
var _glow_wisp: ImageTexture = null
var _atmosphere: Node = null
var _night: float = 0.0
var _t: float = 0.0
var _redraw_acc: float = 0.0
var _visible: Array = []


func setup(list: Array) -> void:
	items = list


func _ready() -> void:
	layer = 1
	follow_viewport_enabled = true
	_glow_small = make_glow(7, 3, Color.WHITE)
	_glow_wisp = make_glow(19, 9, WISP_COLOR)
	_drawer = Node2D.new()
	_drawer.name = "Parilti"
	_drawer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_drawer.material = m
	_drawer.draw.connect(_draw_items)
	add_child(_drawer)


static func make_glow(n: int, r: int, col: Color) -> ImageTexture:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n / 2, n / 2)
	for y in range(n):
		for x in range(n):
			var d: float = Vector2(x, y).distance_to(c) / float(r)
			var a: float = 0.0
			if d <= 0.25:
				a = 0.5
			elif d <= 0.55:
				a = 0.22
			elif d <= 1.0:
				a = 0.08
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	img.set_pixel(n / 2, n / 2, Color(1, 1, 1, 0.9))
	return ImageTexture.create_from_image(img)


static func ember_state(it: Dictionary, k: int, t: float) -> Array:
	var cyc: float = 1.4 + 0.27 * float(k)
	var s: float = fmod(t + float(k) * 0.61 + float(it.get("off", 0.0)), cyc) / cyc
	var p: Vector2 = Vector2(it["pos"]) + Vector2(sin(s * 5.0 + float(k) * 1.7) * 3.0 + float(k - 2) * 1.5, -s * EMBER_RISE)
	var a: float = smoothstep(0.0, 0.06, s) * (1.0 - s)
	return [p.floor(), a, EMBER_HOT.lerp(EMBER_COOL, s)]


static func wisp_state(it: Dictionary, t: float) -> Array:
	var ph: float = float(it["ph"])
	var r: float = float(it.get("r", 8.0))
	var p: Vector2 = Vector2(it["pos"]) + Vector2(sin(t * 0.13 * TAU / 2.0 + ph) * r, sin(t * 0.09 * TAU / 2.0 + ph * 1.9) * r * 0.6)
	var per: float = float(it["per"])
	var s: float = fmod(t + float(it["off"]), per) / per
	var b: float = smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(WISP_ON - 0.12, WISP_ON, s))
	return [p.floor(), b * (0.75 + 0.25 * sin(t * 2.3 + ph))]


static func track_dots(it: Dictionary, t: float) -> Array:
	var per: float = float(it["per"])
	var lt: float = fmod(t + float(it["off"]), per)
	var ang: float = float(it["ang"])
	var out: Array = []
	for i in range(TRACK_DOTS):
		var born: float = float(i) * TRACK_STEP
		if lt < born:
			break
		var age: float = lt - born
		if age > TRACK_FADE:
			continue
		var a2: float = ang + sin(float(i) * 0.5 + float(it["ph"])) * 0.35
		var p: Vector2 = Vector2(it["pos"]) + Vector2(cos(ang), sin(ang)) * float(i) * 4.0 + Vector2(-sin(a2), cos(a2)) * (1.5 if i % 2 == 0 else -1.5)
		out.append([p.floor(), (1.0 - age / TRACK_FADE) * smoothstep(0.0, 0.2, age)])
	return out


static func eye_state(it: Dictionary, t: float) -> float:
	var per: float = float(it["per"])
	var s: float = fmod(t + float(it["off"]), per) / per
	if s > EYE_ON:
		return 0.0
	var lt: float = s * per
	if fmod(lt, 2.3) > 2.15:
		return 0.0
	return smoothstep(0.0, 0.03, s) * (1.0 - smoothstep(EYE_ON - 0.03, EYE_ON, s))


func _process(delta: float) -> void:
	_t += delta
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = Ortak.atmosphere(get_tree())
	_night = move_toward(_night, Ortak.night_alpha(_atmosphere), delta * FADE_SPEED)
	_redraw_acc += delta
	if _redraw_acc < REDRAW_INTERVAL:
		return
	_redraw_acc = 0.0
	var view: Rect2 = Ortak.view_rect(_drawer, 40.0)
	var vis: Array = []
	for it: Dictionary in items:
		if not view.has_point(it["pos"]):
			continue
		if str(it["kind"]) != "kivilcim" and _night <= 0.01:
			continue
		vis.append(it)
	if vis.is_empty() and _visible.is_empty():
		return
	_visible = vis
	_drawer.queue_redraw()


func _draw_items() -> void:
	for it: Dictionary in _visible:
		match str(it["kind"]):
			"kivilcim":
				for k in range(EMBER_N):
					var e: Array = ember_state(it, k, _t)
					var a: float = float(e[1])
					if a <= 0.02:
						continue
					var c: Color = e[2]
					_drawer.draw_rect(Rect2(e[0], Vector2.ONE), Color(c, a))
					_drawer.draw_texture_rect(_glow_small, Rect2(Vector2(e[0]) - Vector2(3, 3), Vector2(7, 7)), false, Color(c, a * 0.5))
			"isik":
				var w: Array = wisp_state(it, _t)
				var b: float = float(w[1]) * _night
				if b > 0.02:
					_drawer.draw_texture_rect(_glow_wisp, Rect2(Vector2(w[0]) - Vector2(9, 9), Vector2(19, 19)), false, Color(1, 1, 1, b))
			"iz":
				for d: Array in track_dots(it, _t):
					var a: float = float(d[1]) * _night
					if a > 0.02:
						_drawer.draw_rect(Rect2(d[0], Vector2.ONE), Color(TRACK_COLOR, a * 0.8))
						_drawer.draw_texture_rect(_glow_small, Rect2(Vector2(d[0]) - Vector2(3, 3), Vector2(7, 7)), false, Color(TRACK_COLOR, a * 0.35))
			"goz":
				var a: float = eye_state(it, _t) * _night
				if a > 0.02:
					for off: Vector2 in [Vector2.ZERO, Vector2(3, 0)]:
						var p: Vector2 = Vector2(it["pos"]) + off
						_drawer.draw_rect(Rect2(p, Vector2.ONE), Color(EYE_COLOR, a))
						_drawer.draw_texture_rect(_glow_small, Rect2(p - Vector2(3, 3), Vector2(7, 7)), false, Color(EYE_COLOR, a * 0.4))
