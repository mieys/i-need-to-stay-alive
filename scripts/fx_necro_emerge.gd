extends Node2D


const Raise := preload("res://scripts/necro_raise.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")

const SOIL: Array[Color] = [Color8(38, 25, 20), Color8(74, 50, 35), Color8(105, 73, 48), Color8(139, 102, 67)]
const PIT := Color8(17, 9, 24)
const GLOW: Array[Color] = [Color8(17, 46, 54), Color8(24, 88, 90)]
const OPEN_TIME := 0.15
const CLOSE_TIME := 0.34
const MAX_TIME := 2.0
const HEAP_COUNT := 17
const STRAY_COUNT := 4
const CRACK_COUNT := 5
const GRAVITY := 330.0
const CLOD_EVERY := 0.05
const BURST_CLODS := 9
const LAND_CLODS := 5

var radius: Vector2 = Vector2(13.0, 5.0)
var body_h: float = 28.0
var open_k: float = 0.0
var _front: Node2D = null
var _t: float = 0.0
var _closing: float = -1.0
var _clods: Array[Dictionary] = []
var _clod_t: float = 0.0
var _burst: bool = false
var _heap: Array[Dictionary] = []
var _cracks: Array[PackedVector2Array] = []


static func open(unit: Node2D, p_radius: Vector2, p_body_h: float) -> Node2D:
	var root: Node = unit.get_tree().current_scene if unit.is_inside_tree() else null
	if root == null:
		return null
	var fx: Node2D = (load("res://scripts/fx_necro_emerge.gd") as GDScript).new()
	fx.radius = p_radius
	fx.body_h = p_body_h
	fx.position = unit.global_position
	root.add_child(fx)
	GroundSlotScript.place(fx)
	fx.call("_attach_front", unit)
	return fx


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in HEAP_COUNT:
		var a: float = TAU * (float(i) + randf_range(-0.3, 0.3)) / float(HEAP_COUNT)
		_heap.append({"d": Vector2(cos(a), sin(a)) * randf_range(0.98, 1.12), "r": 3 if randf() < 0.55 else 2})
	for i in STRAY_COUNT:
		_heap.append({"d": Vector2.from_angle(randf() * TAU) * randf_range(1.4, 1.65), "r": 1})
	_heap.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["d"] as Vector2).y < (q["d"] as Vector2).y)
	for i in CRACK_COUNT:
		_cracks.append(_make_crack(TAU * (float(i) + randf_range(0.1, 0.9)) / float(CRACK_COUNT)))


func _make_crack(a: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var at: Vector2 = Vector2(cos(a) * radius.x, sin(a) * radius.y)
	var step := Vector2(cos(a), sin(a) * 0.55)
	var bend: float = randf_range(-0.5, 0.5)
	for i in randi_range(8, 13):
		if i % 3 == 2:
			bend = -bend
		at += step.rotated(bend)
		pts.append(at.floor())
	return pts

func _attach_front(unit: Node2D) -> void:
	_front = Node2D.new()
	_front.name = "EmergeFront"
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	unit.add_child(_front)
	_front.draw.connect(_draw_front)


func close() -> void:
	if _closing >= 0.0:
		return
	_closing = 0.0
	for i in LAND_CLODS:
		_add_clod(randf_range(-0.9, 0.9), 0.0, randf_range(35.0, 70.0))


func _exit_tree() -> void:
	if is_instance_valid(_front):
		_front.queue_free()


func _process(delta: float) -> void:
	if _front == null or not is_instance_valid(_front):
		_closing = maxf(_closing, 0.0)
	elif not _front.can_process():
		return
	_t += delta
	if _closing < 0.0 and _t >= MAX_TIME:
		close()
	if _closing >= 0.0:
		_closing += delta
		if _closing >= CLOSE_TIME:
			queue_free()
			return
		open_k = 1.0 - _closing / CLOSE_TIME
	else:
		open_k = clampf(_t / OPEN_TIME, 0.0, 1.0)
		_shed(delta)
	_move_clods(delta)
	queue_redraw()
	if is_instance_valid(_front):
		_front.queue_redraw()


func _shed(delta: float) -> void:
	if not _burst and _t >= OPEN_TIME * 0.5:
		_burst = true
		for i in BURST_CLODS:
			_add_clod(lerpf(-1.0, 1.0, (float(i) + randf()) / float(BURST_CLODS)), 0.0, randf_range(50.0, 105.0))
	var k: float = Raise.lift(_t)
	if k <= 0.0 or k >= 1.0:
		return
	_clod_t += delta
	if _clod_t >= CLOD_EVERY:
		_clod_t = 0.0
		_add_clod(randf_range(-0.6, 0.6), body_h * k * randf_range(0.3, 0.9), randf_range(-10.0, 25.0))


func _add_clod(side: float, z: float, vz: float) -> void:
	_clods.append({"p": Vector2(side * radius.x, sqrt(maxf(0.0, 1.0 - side * side)) * radius.y), "z": z, "vz": vz,
		"v": Vector2(side * randf_range(14.0, 34.0), randf_range(0.0, 9.0)), "s": 2 if randf() < 0.55 else 1})


func _move_clods(delta: float) -> void:
	for i in range(_clods.size() - 1, -1, -1):
		var c: Dictionary = _clods[i]
		c["vz"] = float(c["vz"]) - GRAVITY * delta
		c["z"] = float(c["z"]) + float(c["vz"]) * delta
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		if float(c["z"]) <= 0.0 and float(c["vz"]) < 0.0:
			_clods.remove_at(i)


func _size() -> Vector2i:
	return Vector2i(roundi(radius.x * open_k), maxi(roundi(radius.y * open_k), 1))


static func _arc(x: int, r: Vector2i) -> int:
	var e: float = (float(x) + 0.5) / float(maxi(r.x, 1))
	return floori(float(r.y) * sqrt(maxf(0.0, 1.0 - e * e)))


func _cell(ci: CanvasItem, x: int, y: int, h: int, c: Color) -> void:
	if h > 0:
		ci.draw_rect(Rect2(float(x), float(y), 1.0, float(h)), c)


func _draw() -> void:
	var r: Vector2i = _size()
	if r.x < 2:
		return
	for c: PackedVector2Array in _cracks:
		for i in roundi(float(c.size()) * open_k):
			draw_rect(Rect2(c[i], Vector2.ONE), SOIL[0])
	for x in range(-r.x, r.x):
		var a: int = _arc(x, r)
		_cell(self, x, -a, a * 2, PIT)
	if _closing < 0.0:
		_draw_glow(r)
	_draw_heap(self, r, false)


func _draw_glow(r: Vector2i) -> void:
	var beat: float = 0.5 + 0.5 * sin(_t * 20.0)
	for i in GLOW.size():
		var g := Vector2i(roundi(float(r.x) * (0.8 - 0.3 * float(i) + 0.06 * beat)), roundi(float(r.y) * (0.75 - 0.3 * float(i))))
		if g.x < 2 or g.y < 1:
			continue
		for x in range(-g.x, g.x):
			var a: int = _arc(x, g)
			_cell(self, x, -a + 1, a * 2 - 1, GLOW[i])


func _draw_heap(ci: CanvasItem, r: Vector2i, front: bool) -> void:
	for h: Dictionary in _heap:
		var d: Vector2 = h["d"]
		if (d.y >= 0.0) == front:
			_draw_lump(ci, Vector2i(roundi(d.x * float(r.x)), roundi(d.y * float(r.y))), roundi(float(h["r"]) * open_k))


func _draw_lump(ci: CanvasItem, at: Vector2i, r: int) -> void:
	if r <= 0:
		return
	if r == 1:
		ci.draw_rect(Rect2(at.x, at.y, 2.0, 1.0), SOIL[2])
		ci.draw_rect(Rect2(at.x, at.y + 1, 2.0, 1.0), SOIL[0])
		return
	var top: int = at.y - r
	ci.draw_rect(Rect2(at.x - r + 1, top, float(r * 2 - 2), 1.0), SOIL[2])
	ci.draw_rect(Rect2(at.x - r, top + 1, float(r * 2), float(r)), SOIL[1])
	ci.draw_rect(Rect2(at.x - r, top + 1, float(r), 1.0), SOIL[3] if r > 2 else SOIL[2])
	ci.draw_rect(Rect2(at.x - r + 1, top + r + 1, float(r * 2 - 2), 1.0), SOIL[0])


func _draw_front() -> void:
	var r: Vector2i = _size()
	if r.x >= 2:
		for x in range(-r.x, r.x):
			var a: int = _arc(x, r)
			_cell(_front, x, a, 1, SOIL[1])
			_cell(_front, x, a + 1, 1, SOIL[0])
		_draw_heap(_front, r, true)
	for c: Dictionary in _clods:
		var at := Vector2((c["p"] as Vector2).x, (c["p"] as Vector2).y - float(c["z"])).floor()
		var s: float = float(c["s"])
		_front.draw_rect(Rect2(at, Vector2(s + 1.0, s + 1.0)), SOIL[0])
		_front.draw_rect(Rect2(at, Vector2(s, s)), SOIL[2])
