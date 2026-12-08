extends Node2D


const MAX_GUSTS := 11
const MAX_LEAVES := 16
const BREEZE_GUSTS := 9
const BREEZE_LEAVES := 8
const BREEZE_ALPHA_MULT := 0.75
const REFERENCE_AREA := 960.0 * 540.0
const GUST_COLOR := Color(1.0, 1.0, 1.0, 0.55)
const LEAF_COLORS: Array[Color] = [Color(0.45, 0.62, 0.25), Color(0.36, 0.52, 0.2), Color(0.66, 0.54, 0.24), Color(0.55, 0.36, 0.18)]
const VIEW_MARGIN := 60.0
const STORM_GUST_COUNT_MULT := 2.2
const STORM_GUST_SPEED_MULT := 1.9
const STORM_GUST_TRAIL_MULT := 1.6
const STORM_LEAF_COUNT_MULT := 2.5
const STORM_LEAF_SPEED_MULT := 2.2
const STORM_ALPHA := 0.85

var intensity: float = 0.0
var breeze: float = 0.0
var wind_dir: Vector2 = Vector2.RIGHT
var storm: float = 0.0

var _gusts: Array = []
var _leaves: Array = []
var _view := Rect2()
var _pts := PackedVector2Array()
var _cols := PackedColorArray()


func _ready() -> void:
	z_index = 99
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_wind(value: float, angle: float, p_breeze: float = 0.0, p_storm: float = 0.0) -> void:
	intensity = clampf(value, 0.0, 1.0)
	breeze = clampf(p_breeze, 0.0, 1.0)
	storm = clampf(p_storm, 0.0, 1.0)
	wind_dir = Vector2.from_angle(angle)


func _process(delta: float) -> void:
	if not UISound.gfx_wind_fx:
		if visible or not _gusts.is_empty() or not _leaves.is_empty():
			_gusts.clear()
			_leaves.clear()
			visible = false
		return
	if intensity <= 0.001 and breeze <= 0.001 and _gusts.is_empty() and _leaves.is_empty():
		if visible:
			visible = false
		return
	visible = true
	_view = _visible_world_rect()
	var area_k: float = clampf(_view.get_area() / REFERENCE_AREA, 0.5, 2.5)
	var gust_target: int = int(round(MAX_GUSTS * intensity * lerpf(1.0, STORM_GUST_COUNT_MULT, storm) * area_k))
	var breeze_target: int = int(round(BREEZE_GUSTS * breeze * area_k))
	var leaf_target: int = int(round((MAX_LEAVES * intensity * lerpf(1.0, STORM_LEAF_COUNT_MULT, storm) + BREEZE_LEAVES * breeze) * area_k))

	var storm_count: int = 0
	var i: int = _gusts.size() - 1
	while i >= 0:
		var g: Dictionary = _gusts[i]
		g["head"] = float(g["head"]) + float(g["speed"]) * delta
		if float(g["head"]) - float(g["trail"]) > float(g["total"]):
			_gusts.remove_at(i)
		elif not bool(g["lite"]):
			storm_count += 1
		i -= 1
	var lite_count: int = _gusts.size() - storm_count
	if storm_count < gust_target and randf() < delta * 3.0 * lerpf(1.0, 3.0, storm):
		_spawn_gust(false)
	if lite_count < breeze_target and randf() < delta * 3.0:
		_spawn_gust(true)

	var expanded: Rect2 = _view.grow(VIEW_MARGIN * 2.0)
	var j: int = _leaves.size() - 1
	while j >= 0:
		var leaf: Dictionary = _leaves[j]
		leaf["t"] = float(leaf["t"]) + delta
		var t: float = float(leaf["t"])
		var perp := Vector2(-wind_dir.y, wind_dir.x)
		var vel: Vector2 = wind_dir * float(leaf["speed"]) + perp * sin(t * float(leaf["wobble"]) + float(leaf["phase"])) * 26.0 \
				+ Vector2(0.0, float(leaf["fall"]))
		leaf["pos"] = (leaf["pos"] as Vector2) + vel * delta
		var rel: Vector2 = (leaf["pos"] as Vector2) - _view.get_center()
		if (not expanded.has_point(leaf["pos"]) and rel.dot(vel) > 0.0) or t > 25.0:
			_leaves.remove_at(j)
		j -= 1
	if _leaves.size() < leaf_target and randf() < delta * 4.0 * lerpf(1.0, 3.0, storm):
		_spawn_leaf()
	queue_redraw()


func _visible_world_rect() -> Rect2:
	var vp: Viewport = get_viewport()
	var size: Vector2 = vp.get_visible_rect().size
	var inv: Transform2D = vp.get_canvas_transform().affine_inverse()
	var a: Vector2 = inv * Vector2.ZERO
	var b: Vector2 = inv * size
	return Rect2(a, b - a).abs()


func _upwind_point(inside_chance: float) -> Vector2:
	var p := Vector2(randf_range(_view.position.x, _view.end.x), randf_range(_view.position.y, _view.end.y))
	if randf() >= inside_chance:
		p -= wind_dir * randf_range(_view.size.x * 0.1, _view.size.x * 0.35)
	return p


func _spawn_gust(lite: bool) -> void:
	var dir: Vector2 = wind_dir.rotated(randf_range(-0.12, 0.12))
	var st: float = 0.0 if lite else storm
	var curl: bool = randf() < (0.2 if lite else lerpf(0.45, 0.15, st))
	var k: float = 0.6 if lite else 1.0
	_gusts.append({
		"lite": lite,
		"origin": _upwind_point(0.7 if lite else 0.55),
		"dir": dir,
		"perp": Vector2(-dir.y, dir.x),
		"speed": randf_range(150.0, 230.0) * (0.7 if lite else lerpf(1.0, STORM_GUST_SPEED_MULT, st)),
		"trail": randf_range(34.0, 62.0) * (0.85 if lite else lerpf(1.0, STORM_GUST_TRAIL_MULT, st)),
		"head": 0.0,
		"total": randf_range(220.0, 380.0) * (0.9 if lite else lerpf(1.0, 1.5, st)),
		"amp": randf_range(1.2, 3.2) * (0.7 if lite else 1.0),
		"freq": randf_range(0.045, 0.085),
		"phase": randf() * TAU,
		"curl_at": randf_range(60.0, 150.0) * k if curl else -1.0,
		"curl_r": randf_range(4.0, 7.0),
		"curl_side": -1.0 if randf() < 0.5 else 1.0,
		"alpha": randf_range(0.6, 1.0) * (BREEZE_ALPHA_MULT if lite else 1.0),
		"base_a": GUST_COLOR.a if lite else lerpf(GUST_COLOR.a, STORM_ALPHA, st),
	})
	_bake_gust_cells(_gusts[_gusts.size() - 1])


func _bake_gust_cells(g: Dictionary) -> void:
	var cells := PackedVector2Array()
	var cs := PackedFloat32Array()
	var s_max: float = float(g["total"]) + float(g["trail"])
	var last := Vector2i(-999999, -999999)
	var s: float = 0.0
	while s <= s_max:
		var p: Vector2 = _gust_point(g, s)
		var cell := Vector2i(int(floor(p.x)), int(floor(p.y)))
		if cell != last:
			last = cell
			cells.append(Vector2(cell))
			cs.append(s)
		s += 0.8
	g["cells"] = cells
	g["cs"] = cs


func _spawn_leaf() -> void:
	var lite: bool = randf() >= intensity
	_leaves.append({
		"pos": _upwind_point(0.75 if lite else 0.35),
		"speed": randf_range(38.0, 72.0) if lite else randf_range(70.0, 125.0) * lerpf(1.0, STORM_LEAF_SPEED_MULT, storm),
		"fall": randf_range(8.0, 18.0) if lite else 0.0,
		"wobble": randf_range(1.2, 2.4) if lite else randf_range(1.6, 3.2),
		"phase": randf() * TAU,
		"spin": randf_range(3.5, 7.0) if lite else randf_range(5.0, 11.0),
		"fade_in": 0.9 if lite else 0.4,
		"color": LEAF_COLORS[randi() % LEAF_COLORS.size()],
		"t": 0.0,
	})


func _gust_point(g: Dictionary, s: float) -> Vector2:
	var along: float = s
	var lateral: float = float(g["amp"]) * sin(s * float(g["freq"]) + float(g["phase"]))
	var c0: float = float(g["curl_at"])
	if c0 >= 0.0 and s > c0:
		var r: float = float(g["curl_r"])
		var loop_len: float = TAU * r
		if s < c0 + loop_len:
			var th: float = (s - c0) / r
			along = c0 + r * sin(th)
			lateral += r * (1.0 - cos(th)) * float(g["curl_side"])
		else:
			along = s - loop_len
	return (g["origin"] as Vector2) + (g["dir"] as Vector2) * along + (g["perp"] as Vector2) * lateral


func _cell(p: Vector2, c: Color) -> void:
	_pts.append(Vector2(p.x, p.y + 0.5))
	_pts.append(Vector2(p.x + 1.0, p.y + 0.5))
	_cols.append(c)


func _draw() -> void:
	_pts.clear()
	_cols.clear()
	for g: Dictionary in _gusts:
		var head: float = float(g["head"])
		var trail: float = float(g["trail"])
		var total: float = float(g["total"])
		var env: float = clampf(head / 24.0, 0.0, 1.0) * clampf((total - (head - trail)) / 40.0, 0.0, 1.0)
		if env <= 0.0:
			continue
		var base: Color = GUST_COLOR
		base.a = float(g.get("base_a", GUST_COLOR.a))
		var tail: float = maxf(0.0, head - trail)
		var cells: PackedVector2Array = g["cells"]
		var cs: PackedFloat32Array = g["cs"]
		var n: int = cs.size()
		var i: int = maxi(cs.bsearch(tail, true) - 1, 0)
		if i < n and cs[i] < tail and i + 1 < n and cs[i + 1] <= tail:
			i += 1
		var a_k: float = env * float(g["alpha"]) * base.a
		var inv_trail: float = 1.0 / maxf(trail, 1.0)
		while i < n:
			var s: float = maxf(cs[i], tail)
			if s > head:
				break
			var u: float = (s - tail) * inv_trail
			var a: float = a_k * u * u * (3.0 - 2.0 * u)
			if a > 0.03:
				var p: Vector2 = cells[i]
				_pts.append(Vector2(p.x, p.y + 0.5))
				_pts.append(Vector2(p.x + 1.0, p.y + 0.5))
				_cols.append(Color(base.r, base.g, base.b, a))
			i += 1
	for leaf: Dictionary in _leaves:
		var p2: Vector2 = (leaf["pos"] as Vector2).floor()
		var col: Color = leaf["color"]
		var fade: float = clampf(float(leaf["t"]) / float(leaf["fade_in"]), 0.0, 1.0)
		col.a = 0.9 * fade * clampf(maxf(intensity * 1.5, breeze), 0.0, 1.0)
		var spin: float = sin(float(leaf["t"]) * float(leaf["spin"]) + float(leaf["phase"]))
		var dark := Color(col.r * 0.7, col.g * 0.7, col.b * 0.7, col.a)
		if spin > 0.35:
			_cell(p2, col)
			_cell(p2 + Vector2(1.0, 0.0), col)
			_cell(p2 + Vector2(1.0, 1.0), dark)
		elif spin < -0.35:
			_cell(p2, col)
			_cell(p2 + Vector2(0.0, 1.0), col)
			_cell(p2 + Vector2(1.0, 0.0), dark)
		else:
			_cell(p2, col)
	if not _cols.is_empty():
		draw_multiline_colors(_pts, _cols, 1.0)
