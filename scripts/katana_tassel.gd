extends Node2D


const ANCHOR := Vector2(5.5, 42.0)
const TEX_HALF := Vector2(23.0, 23.0)
const SEG := 2.0
const PARENT: PackedInt32Array = [-1, 0, 1, 2, 3, 4, 5, 4, 7, 8]
const BEADS: PackedInt32Array = [6, 9]
const GRAVITY := 520.0
const DRAG := 2.6
const WIND := 60.0
const STEP := 1.0 / 120.0
const MAX_STEPS := 8
const JUMP := 160.0
const CORD := Color8(26, 19, 20)
const BEAD_EDGE := Color8(28, 0, 0)
const BEAD_CORE: Array[Color] = [Color8(121, 7, 17), Color8(151, 17, 20), Color8(195, 35, 29)]

var icon: Node2D = null
var _pos := PackedVector2Array()
var _prev := PackedVector2Array()
var _at: Vector2 = Vector2.INF
var _cell: float = 0.6
var _t: float = 0.0


static func attach(host: Node2D, weapon_icon: Node2D) -> Node2D:
	if host == null or weapon_icon == null:
		return null
	var r: Node2D = (load("res://scripts/katana_tassel.gd") as GDScript).new()
	r.name = "KatanaTassel"
	r.set("icon", weapon_icon)
	host.add_child(r)
	host.move_child(r, weapon_icon.get_index() + 1)
	return r


func _ready() -> void:
	process_priority = 60
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_t = randf() * 10.0


func points() -> PackedVector2Array:
	return _pos


func anchor_point() -> Vector2:
	var p: Vector2 = ANCHOR - TEX_HALF
	if icon.get("flip_h") == true:
		p.x = -p.x
	if icon.get("flip_v") == true:
		p.y = -p.y
	return icon.global_transform * p


func _reset(at: Vector2) -> void:
	_pos.resize(PARENT.size())
	_pos[0] = at
	for i in range(1, PARENT.size()):
		_pos[i] = _pos[PARENT[i]] + Vector2(0.25 if i >= 7 else 0.0, 1.0).normalized() * SEG * _cell
	_prev = _pos.duplicate()
	_at = at


func _process(delta: float) -> void:
	if not is_instance_valid(icon):
		queue_free()
		return
	var host: Node2D = get_parent() as Node2D
	if host == null:
		return
	visible = icon.visible and absf(host.global_transform.determinant()) > 0.000001
	if not visible or not is_visible_in_tree():
		_at = Vector2.INF
		return
	modulate = icon.modulate
	z_index = icon.z_index
	_cell = maxf(0.05, absf(icon.global_scale.x))
	var at: Vector2 = anchor_point()
	if _at == Vector2.INF or at.distance_to(_at) > JUMP:
		_reset(at)
	_simulate(delta, at)
	transform = host.global_transform.affine_inverse()
	queue_redraw()


func _simulate(delta: float, at: Vector2) -> void:
	if delta <= 0.0:
		return
	var n: int = clampi(ceili(delta / STEP), 1, MAX_STEPS)
	var dt: float = minf(delta, STEP * MAX_STEPS) / float(n)
	var from: Vector2 = _at
	var keep: float = exp(-DRAG * dt)
	var len_px: float = SEG * _cell
	for s in n:
		_t += dt
		var pull := Vector2(sin(_t * 1.9) * WIND + sin(_t * 4.3) * WIND * 0.4, GRAVITY) * _cell * dt * dt
		for i in range(1, _pos.size()):
			var p: Vector2 = _pos[i]
			_pos[i] = p + (p - _prev[i]) * keep + pull
			_prev[i] = p
		_pos[0] = from.lerp(at, float(s + 1) / float(n))
		_prev[0] = _pos[0]
		for i in range(1, _pos.size()):
			var a: Vector2 = _pos[PARENT[i]]
			var d: Vector2 = _pos[i] - a
			_pos[i] = a + (d.normalized() if d.length_squared() > 0.000001 else Vector2.DOWN) * len_px
	_at = at


func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p - _pos[0]) / _cell).round())


func _draw() -> void:
	if _pos.size() != PARENT.size():
		return
	var cells: Dictionary = {}
	for i in range(1, _pos.size()):
		var a: Vector2 = _pos[PARENT[i]]
		for k in 3:
			cells[_cell_of(a.lerp(_pos[i], float(k) * 0.5))] = CORD
	for b in BEADS:
		var dir: Vector2 = (_pos[b] - _pos[PARENT[b]]).normalized()
		var core: Array[Vector2i] = []
		for k in BEAD_CORE.size():
			core.append(_cell_of(_pos[b] + dir * _cell * float(k + 1)))
		for c in core:
			for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				cells[c + o] = BEAD_EDGE
		for k in core.size():
			cells[core[k]] = BEAD_CORE[k]
	var half := Vector2.ONE * _cell * 0.5
	for c: Vector2i in cells:
		draw_rect(Rect2(_pos[0] + Vector2(c) * _cell - half, Vector2.ONE * _cell), cells[c])
