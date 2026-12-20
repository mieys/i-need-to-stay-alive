extends Node2D


const LEAVES := preload("res://assets/fx/oakley/sarmasik/yaprak.png")
const TEXEL := 0.903
const MAX_LEN := 460
const TIP := 16
const TIP_THIN := 6
const TAIL := 10
const LEAF_CELL := 16.0
const LEAF_ANCHOR := 8.0
const RETRACT_SPEED := 150.0
const RETRACT_RATE := 3.2
const STEP := 0.45

const C_SHADOW := Color(0.086, 0.173, 0.102, 0.3)
const C_BARK := Color("5d5730")
const C_BARK_HI := Color("80793f")
const C_BARK_DARK := Color("33301c")
const C_YOUNG := Color("6c9440")
const C_YOUNG_DARK := Color("37592a")

const DIR_R := 0
const DIR_L := 1
const DIR_U := 2
const DIR_D := 3
const LEAF_OFFSET: Array[Vector2i] = [Vector2i(2, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 2)]
const TENDRIL: Array[Vector2i] = [Vector2i(1, -1), Vector2i(2, -2), Vector2i(2, -3), Vector2i(1, -4), Vector2i(0, -3)]

static var _index: PackedInt32Array = PackedInt32Array()

var _x: PackedInt32Array = PackedInt32Array()
var _y: PackedInt32Array = PackedInt32Array()
var _upright: PackedByteArray = PackedByteArray()
var _base: int = 0
var _done: int = 0
var _leaves: Array = []
var _tendrils: Array = []
var _next_leaf: int = 7
var _side: int = 1
var _cut: bool = false
var _retracting: bool = false
var _last: Vector2 = Vector2.INF

var _shadow_pts: PackedVector2Array = PackedVector2Array()
var _shadow_cols: PackedColorArray = PackedColorArray()
var _body_pts: PackedVector2Array = PackedVector2Array()
var _body_cols: PackedColorArray = PackedColorArray()


static func _indices(quads: int) -> PackedInt32Array:
	var have: int = _index.size() / 6
	while have < quads:
		var b: int = have * 4
		_index.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
		have += 1
	return _index.slice(0, quads * 6)


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_side = 1 if randf() < 0.5 else -1


func _ready() -> void:
	set_process(_retracting)


func size() -> int:
	return _x.size()


func advance(to: Vector2) -> void:
	if _retracting:
		return
	if _last == Vector2.INF:
		_last = to
		_push(roundi(to.x / TEXEL), roundi(to.y / TEXEL), Vector2.RIGHT)
		queue_redraw()
		return
	var d: Vector2 = to - _last
	var n: int = ceili(d.length() / STEP)
	if n <= 0:
		return
	if n > 900:
		_x.clear()
		_y.clear()
		_upright.clear()
		_reset_bake()
		n = 1
	var dir: Vector2 = d.normalized()
	for i in range(1, n + 1):
		var p: Vector2 = _last + d * (float(i) / float(n))
		_push(roundi(p.x / TEXEL), roundi(p.y / TEXEL), dir)
	_last = to
	_bake()
	var extra: int = _x.size() - MAX_LEN
	if extra > 0:
		_drop(extra)
		_cut = true
	queue_redraw()


func retract() -> void:
	_retracting = true
	set_process(true)


func _process(delta: float) -> void:
	_drop(maxi(1, roundi(float(_x.size()) * delta * RETRACT_RATE + RETRACT_SPEED * delta)))
	if _x.is_empty():
		queue_free()
		return
	queue_redraw()


func _reset_bake() -> void:
	_base += _done
	_done = 0
	_leaves.clear()
	_tendrils.clear()
	_shadow_pts.clear()
	_shadow_cols.clear()
	_body_pts.clear()
	_body_cols.clear()


func _push(x: int, y: int, dir: Vector2) -> void:
	var n: int = _x.size()
	if n > 0 and _x[n - 1] == x and _y[n - 1] == y:
		return
	if n > 1 and absi(_x[n - 2] - x) == 1 and absi(_y[n - 2] - y) == 1 and (_x[n - 1] == _x[n - 2] or _y[n - 1] == _y[n - 2]) \
			and (_leaves.is_empty() or int(_leaves[-1][0]) != _base + n - 1) and (_tendrils.is_empty() or int(_tendrils[-1][0]) != _base + n - 1):
		_x.remove_at(n - 1)
		_y.remove_at(n - 1)
		_upright.remove_at(n - 1)
		n -= 1
	_upright.append(1 if n > 0 and absi(y - _y[n - 1]) > absi(x - _x[n - 1]) else 0)
	_x.append(x)
	_y.append(y)
	_next_leaf -= 1
	if _next_leaf > 0:
		return
	_next_leaf = randi_range(7, 13)
	_side = -_side
	var normal := Vector2(-dir.y, dir.x) * float(_side)
	var leaf_dir: int
	if absf(normal.x) > absf(normal.y) * 0.9:
		leaf_dir = DIR_R if normal.x > 0.0 else DIR_L
	else:
		leaf_dir = DIR_D if normal.y > 0.0 else DIR_U
	_leaves.append([_base + n, leaf_dir, 3 if randf() < 0.62 else 2])
	if randf() < 0.22:
		_tendrils.append([_base + n, 1 if randf() < 0.5 else -1])


func _drop(count: int) -> void:
	count = mini(count, _x.size())
	if count <= 0:
		return
	_x = _x.slice(count)
	_y = _y.slice(count)
	_upright = _upright.slice(count)
	_base += count
	var baked: int = mini(count, _done)
	if baked > 0:
		_shadow_pts = _shadow_pts.slice(baked * 4)
		_shadow_cols = _shadow_cols.slice(baked * 4)
		_body_pts = _body_pts.slice(baked * 8)
		_body_cols = _body_cols.slice(baked * 8)
		_done -= baked
	while not _leaves.is_empty() and int(_leaves[0][0]) < _base:
		_leaves.pop_front()
	while not _tendrils.is_empty() and int(_tendrils[0][0]) < _base:
		_tendrils.pop_front()


static func _quad(pts: PackedVector2Array, cols: PackedColorArray, x: float, y: float, w: float, c: Color) -> void:
	pts.append(Vector2(x, y))
	pts.append(Vector2(x + w, y))
	pts.append(Vector2(x + w, y + 1.0))
	pts.append(Vector2(x, y + 1.0))
	cols.append(c)
	cols.append(c)
	cols.append(c)
	cols.append(c)


static func _bark(x: int, y: int) -> Color:
	return C_BARK_HI if posmod(x * 7 + y * 13, 11) < 4 else C_BARK


func _bake() -> void:
	var end: int = _x.size() - TIP
	for i in range(_done, end):
		var x: int = _x[i]
		var y: int = _y[i]
		var up: bool = _upright[i] == 1
		_quad(_shadow_pts, _shadow_cols, x, y + (1 if up else 2), 3.0 if up else 1.0, C_SHADOW)
		_quad(_body_pts, _body_cols, x + (1 if up else 0), y + (0 if up else 1), 1.0, C_BARK_DARK)
		_quad(_body_pts, _body_cols, x, y, 1.0, _bark(x, y))
	_done = maxi(_done, end)


func _draw() -> void:
	var n: int = _x.size()
	if n == 0:
		return
	draw_set_transform_matrix(global_transform.affine_inverse() * Transform2D(Vector2(TEXEL, 0.0), Vector2(0.0, TEXEL), Vector2.ZERO))
	var tail: int = mini(TAIL, n) if _cut or _retracting else 0
	var item: RID = get_canvas_item()
	if _done > 0:
		RenderingServer.canvas_item_add_triangle_array(item, _indices(_done), _shadow_pts, _shadow_cols)
	for i in range(_done, n):
		var up0: bool = _upright[i] == 1
		draw_rect(Rect2(_x[i], _y[i] + (1 if up0 else 2), 3 if up0 else 1, 1), C_SHADOW)
	if _done > tail:
		RenderingServer.canvas_item_add_triangle_array(item, _indices((_done - tail) * 2), _body_pts.slice(tail * 8), _body_cols.slice(tail * 8))
	for i in mini(tail, _done):
		draw_rect(Rect2(_x[i], _y[i], 1, 1), _bark(_x[i], _y[i]))
	for i in range(_done, n):
		if i >= tail and n - i > TIP_THIN:
			var up: bool = _upright[i] == 1
			draw_rect(Rect2(_x[i] + (1 if up else 0), _y[i] + (0 if up else 1), 1, 1), C_YOUNG_DARK)
		draw_rect(Rect2(_x[i], _y[i], 1, 1), C_YOUNG)
	for t: Array in _tendrils:
		var ti: int = int(t[0]) - _base
		if n - ti <= 18 or ti <= tail:
			continue
		for o in TENDRIL:
			draw_rect(Rect2(_x[ti] + o.x * int(t[1]), _y[ti] + o.y, 1, 1), C_YOUNG)
	for l: Array in _leaves:
		var li: int = int(l[0]) - _base
		if li >= n:
			continue
		var e: int = mini(n - li, li + 1 if tail > 0 else 99)
		var stage: int = mini(int(l[2]), 3 if e > 15 else (2 if e > 9 else (1 if e > 4 else 0)))
		if stage <= 0:
			continue
		var off: Vector2i = LEAF_OFFSET[int(l[1])]
		draw_texture_rect_region(LEAVES, Rect2(_x[li] + off.x - LEAF_ANCHOR, _y[li] + off.y - LEAF_ANCHOR, LEAF_CELL, LEAF_CELL),
			Rect2(float(int(l[1])) * LEAF_CELL, float(stage - 1) * LEAF_CELL, LEAF_CELL, LEAF_CELL))
