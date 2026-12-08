extends Node2D


const LEAF_COLORS := [Color("6f8038"), Color("4e5d2a")]
const DUST := Color(0.77, 0.675, 0.5)
const CHIP := Color("4a3220")
const INK := Color("1a1410")
const Z_COLOR := Color("dfe9f2")
const BANG_COLOR := Color("ffd34d")
const Z_ROWS := ["####", "..#.", ".#..", "####"]
const BANG_ROWS := ["##", "##", "##", "..", "##"]
const Z_LIFE := 1.8

var _items: Array = []
var _bang_t: float = 0.0
var _bang_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


func puff(at: Vector2, n: int, r: float) -> void:
	for i in range(n):
		var a: float = float(i) / float(n) * TAU + randf_range(-0.2, 0.2)
		_items.append({"k": 0, "p": at + Vector2(cos(a) * 0.4, sin(a) * 0.2) * r, "v": Vector2(cos(a) * 3.0, sin(a) * 1.5) * r, "t": 0.0, "l": randf_range(0.22, 0.36)})
		_items.append({"k": 1, "p": at, "v": Vector2(randf_range(-60.0, 60.0), randf_range(-25.0, 25.0)), "z": 2.0, "vz": randf_range(40.0, 95.0), "t": 0.0, "l": 0.9})
	_wake()


func trail(at: Vector2) -> void:
	_items.append({"k": 0, "p": at, "v": Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 0.0)), "t": 0.0, "l": 0.28})
	_wake()


func leaves(at: Vector2, n: int) -> void:
	for i in range(n):
		_items.append({"k": 2, "p": at + Vector2(randf_range(-8.0, 8.0), randf_range(-14.0, -4.0)), "v": Vector2(randf_range(-32.0, 32.0), randf_range(-50.0, -15.0)),
				"t": 0.0, "l": randf_range(0.45, 0.8), "c": LEAF_COLORS[randi() % 2]})
	_wake()


func snore(at: Vector2) -> void:
	_items.append({"k": 3, "p": at, "v": Vector2(0.0, -9.0), "t": 0.0, "l": Z_LIFE})
	_wake()


func stop_snore() -> void:
	for it: Dictionary in _items:
		if int(it["k"]) == 3:
			it["l"] = minf(float(it["l"]), float(it["t"]) + 0.25)


func bang(at: Vector2, duration: float) -> void:
	_bang_pos = at
	_bang_t = duration
	_wake()


func _wake() -> void:
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_bang_t = maxf(0.0, _bang_t - delta)
	var keep: Array = []
	for it: Dictionary in _items:
		it["t"] += delta
		if float(it["t"]) >= float(it["l"]):
			continue
		it["p"] += (it["v"] as Vector2) * delta
		match int(it["k"]):
			0:
				it["v"] *= pow(0.03, delta)
			1:
				it["z"] += float(it["vz"]) * delta
				it["vz"] -= 330.0 * delta
				if float(it["z"]) <= 0.0:
					continue
			2:
				it["v"] = Vector2((it["v"] as Vector2).x * pow(0.2, delta), (it["v"] as Vector2).y + 110.0 * delta)
		keep.append(it)
	_items = keep
	queue_redraw()
	if _items.is_empty() and _bang_t <= 0.0:
		set_process(false)


func _draw() -> void:
	for it: Dictionary in _items:
		var p: Vector2 = (it["p"] as Vector2).round()
		var t: float = it["t"]
		var l: float = it["l"]
		match int(it["k"]):
			0:
				var r: float = roundf(2.0 + t * 6.0)
				draw_rect(Rect2(p - Vector2.ONE * floorf(r * 0.5), Vector2(r, maxf(1.0, r - 1.0))), Color(DUST, 0.55 * (1.0 - t / l)))
			1:
				draw_rect(Rect2(p - Vector2(0.0, roundf(float(it["z"]))), Vector2(2.0, 2.0)), CHIP)
			2:
				draw_rect(Rect2(p, Vector2(2.0, 1.0)), Color(it["c"] as Color, clampf((l - t) * 5.0, 0.0, 1.0)))
			3:
				var s: float = 1.0 if t < 0.9 else 1.5
				_glyph(Z_ROWS, p + Vector2(roundf(sin(t * 3.0) * 2.5), 0.0), s, Z_COLOR, clampf((l - t) * 4.0, 0.0, 1.0))
	if _bang_t > 0.0:
		_glyph(BANG_ROWS, _bang_pos.round(), 1.5, BANG_COLOR, 1.0)


func _glyph(rows: Array, at: Vector2, s: float, col: Color, a: float) -> void:
	var w: float = float((rows[0] as String).length()) * s
	var origin: Vector2 = at - Vector2(w * 0.5, float(rows.size()) * s)
	for pass_i in range(2):
		for y in range(rows.size()):
			var row: String = rows[y]
			for x in range(row.length()):
				if row[x] != "#":
					continue
				var r := Rect2(origin + Vector2(x, y) * s, Vector2(s, s))
				if pass_i == 0:
					draw_rect(r.grow(1.0), Color(INK, a))
				else:
					draw_rect(r, Color(col, a))
