extends Node2D

## Adanın gündüz kelebekleri (madde 1122): çiçek kümelerinin yanında ve birkaç açık çayırda minik (5x3 dünya px) renkli piksel kelebekler.
## Çiçeği olan noktada kelebek ara ara bir çiçeğe konar, kanatlarını yavaşça açıp kapar, sonra yine uçar. Gece / yağmurda söner.
## Konum = zamanın fonksiyonu (ağ yok, ateş böcekleri gibi). Yalnız görüntüyle kesişen noktalar, 30 kare/sn yeniden çizim.

const AtmosphereMathScript := preload("res://scripts/atmosphere_math.gd")

const DARK_MIN := 0.1
const DARK_SPAN := 0.25
const FADE_SPEED := 0.5
const REDRAW_INTERVAL := 1.0 / 30.0
const FLAP_FPS := 14.0
const REST_START := 0.5
const REST_END := 0.88
const BLEND := 0.08

## 0 = açık kanat, 1 = yarı, 2 = kapalı (yandan). W ana kanat, w kanat ucu / alt kanat, B gövde. Orijin = gövde (2, 1).
const FRAMES := [
	["WW.WW", "WwBwW", ".w.w."],
	[".W.W.", ".WBW.", "..w.."],
	["..W..", "..W..", "..B.."],
]
const FLAP_CYCLE := [0, 1, 2, 1]
const BODY := Color(0.2, 0.15, 0.13)
## [ana kanat, uç / alt kanat]
const COLORS := [
	[Color("e8893a"), Color("9c4a22")],
	[Color("f2d45c"), Color("c08a2a")],
	[Color("8fc8f0"), Color("3f74b8")],
	[Color("f4f1e6"), Color("b0a998")],
	[Color("f0a0c0"), Color("b25a86")],
	[Color("b9a0e8"), Color("6f55aa")],
]

var _spots: Array = []
var _atmosphere: Node = null
var _alpha: float = 0.0
var _t: float = 0.0
var _redraw_acc: float = 0.0
var _visible_spots: PackedInt32Array = PackedInt32Array()
var _pixels: Array = []


func setup(spots: Array) -> void:
	_spots = build_spots(spots)


static func build_spots(src: Array) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1075
	for s: Array in src:
		var c: Vector2 = s[0]
		var r: float = float(s[1])
		var lands: PackedVector2Array = PackedVector2Array(s[2])
		var flies: Array = []
		var bound := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		for l in lands:
			bound = bound.expand(l)
		for i in range(maxi(1, int(s[3]))):
			var a: float = rng.randf_range(0.0, TAU)
			var home: Vector2 = c + Vector2(cos(a), sin(a)) * rng.randf_range(0.0, r * 0.35)
			flies.append({
				"home": home, "ax": rng.randf_range(r * 0.45, r * 0.65), "ay": rng.randf_range(r * 0.3, r * 0.45),
				"fx": rng.randf_range(0.05, 0.09), "fy": rng.randf_range(0.07, 0.12), "ph": rng.randf_range(0.0, TAU),
				"cyc": rng.randf_range(10.0, 17.0), "off": rng.randf_range(0.0, 17.0), "lands": lands,
				"col": rng.randi_range(0, COLORS.size() - 1),
			})
		out.append([bound.grow(8.0), flies])
	return out


## Uçuş yolu: iki yavaş sinüs + hızlı yan sapma (kelebeğin kararsız uçuşu) + kanat çırpışıyla 1 px zıplama.
static func flight_position(b: Dictionary, t: float) -> Vector2:
	var ph: float = b["ph"]
	var ax: float = b["ax"]
	var ay: float = b["ay"]
	var x: float = sin(t * float(b["fx"]) * TAU + ph) * ax * 0.75 + sin(t * float(b["fx"]) * 3.1 * TAU + ph * 2.3) * ax * 0.25
	var y: float = sin(t * float(b["fy"]) * TAU + ph * 1.3) * ay * 0.8 + sin(t * 1.7 * TAU + ph) * ay * 0.15 + sin(t * 4.4 * TAU + ph) * 1.0
	return Vector2(b["home"]) + Vector2(x, y)


## 0 = uçuyor, 1 = çiçeğe konmuş
static func rest_weight(b: Dictionary, t: float) -> float:
	var lands: PackedVector2Array = b["lands"]
	if lands.is_empty():
		return 0.0
	var cyc: float = b["cyc"]
	var s: float = fmod(t + float(b["off"]), cyc) / cyc
	return smoothstep(REST_START - BLEND, REST_START, s) * (1.0 - smoothstep(REST_END, REST_END + BLEND, s))


static func land_point(b: Dictionary, t: float) -> Vector2:
	var lands: PackedVector2Array = b["lands"]
	var n: int = int(floor((t + float(b["off"])) / float(b["cyc"])))
	return lands[posmod(n, lands.size())]


## [konum (dünya pikseline oturtulmuş), kare 0/1/2]
static func butterfly_state(b: Dictionary, t: float) -> Array:
	var w: float = rest_weight(b, t)
	var p: Vector2 = flight_position(b, t)
	if w > 0.0:
		p = p.lerp(land_point(b, t), w)
	var frame: int
	if w > 0.97:
		## konmuş: kanatlar çoğunlukla açık, ara ara yavaşça kapanır
		var k: float = fmod((t + float(b["off"])) * 0.7, 3.0)
		frame = 2 if k > 2.6 else (1 if k > 2.3 else 0)
	else:
		frame = FLAP_CYCLE[int((t + float(b["off"])) * FLAP_FPS) % FLAP_CYCLE.size()]
	return [p.floor(), frame]


func _ready() -> void:
	z_index = 4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_pixels = build_pixels()


## kare -> [[ofset, tür 0 W / 1 w / 2 B], ...]
static func build_pixels() -> Array:
	var out: Array = []
	for f: Array in FRAMES:
		var px: Array = []
		for y in range(f.size()):
			var row: String = f[y]
			for x in range(row.length()):
				var ch: String = row[x]
				if ch == ".":
					continue
				px.append([Vector2(x - 2, y - 1), 0 if ch == "W" else (1 if ch == "w" else 2)])
		out.append(px)
	return out


func _process(delta: float) -> void:
	_t += delta
	_alpha = move_toward(_alpha, _target_alpha(), delta * FADE_SPEED)
	var on: bool = _alpha > 0.01 and not _spots.is_empty()
	if visible != on:
		visible = on
		if not on:
			_visible_spots = PackedInt32Array()
	if not on:
		return
	_redraw_acc += delta
	if _redraw_acc < REDRAW_INTERVAL:
		return
	_redraw_acc = 0.0
	var view: Rect2 = _view_rect()
	var vis := PackedInt32Array()
	for i in range(_spots.size()):
		if view.intersects(_spots[i][0]):
			vis.append(i)
	if vis.is_empty() and _visible_spots.is_empty():
		return
	_visible_spots = vis
	queue_redraw()


func _target_alpha() -> float:
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		var scene: Node = get_tree().current_scene
		_atmosphere = scene.get_node_or_null("Atmosphere") if scene != null else null
		if _atmosphere == null:
			return 1.0
	var w: int = int(_atmosphere.get("weather"))
	if w == AtmosphereMathScript.Weather.RAINY or w == AtmosphereMathScript.Weather.STORM:
		return 0.0
	var dark: float = float(_atmosphere.call("get_darkness"))
	return 1.0 - clampf((dark - DARK_MIN) / DARK_SPAN, 0.0, 1.0)


## görünen alan bu düğümün yerel koordinatında (noktalar harita kökünün yerelinde; düğüm haritanın çocuğu, konumu 0)
func _view_rect() -> Rect2:
	var vp: Viewport = get_viewport()
	if vp == null:
		return Rect2()
	var inv: Transform2D = (vp.get_canvas_transform() * get_global_transform()).affine_inverse()
	var size: Vector2 = vp.get_visible_rect().size
	return Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * size).grow(8.0)


func _draw() -> void:
	if _alpha <= 0.01:
		return
	var one := Vector2.ONE
	for si in _visible_spots:
		for b: Dictionary in _spots[si][1]:
			var st: Array = butterfly_state(b, _t)
			var p: Vector2 = st[0]
			var pal: Array = COLORS[int(b["col"])]
			var cols: Array = [Color(pal[0], _alpha), Color(pal[1], _alpha), Color(BODY, _alpha)]
			for px: Array in _pixels[int(st[1])]:
				draw_rect(Rect2(p + Vector2(px[0]), one), cols[int(px[1])])
