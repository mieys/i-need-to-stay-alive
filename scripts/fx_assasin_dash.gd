extends Node2D
class_name AssasinDashFx


const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")

const TEXEL := 0.903
const SIDE := 256
const DASH_TIME := 0.24
const LATE_LIMIT := 0.3
const MIN_LENGTH := 8.0
const FRONT_Z := 2
const SEG := 5.0
const FOLLOW_MAX := 26.0

const C_BLACK := Color("0a0412")
const C_DARK := Color("220e38")
const C_MID := Color("44206c")
const C_CORE := Color("7644b2")
const C_LIGHT := Color("bc96f0")

const WRAP := 62.0
const WRAP_TURN := 0.62
const WRAP_RX := 19.0
const WRAP_RY := 8.0
const WRAP_HALF := 2.7

static var _strands: Array[PackedFloat32Array] = [
	PackedFloat32Array([-0.95, 0.00, 0.34, 0.27, 11.0]),
	PackedFloat32Array([-0.42, 0.06, 0.50, 0.30, 3.0]),
	PackedFloat32Array([0.08, 0.09, 0.62, 0.33, -5.0]),
	PackedFloat32Array([0.56, 0.03, 0.46, 0.28, 5.0]),
	PackedFloat32Array([1.0, 0.05, 0.32, 0.25, 13.0]),
]

static var _show_mat: CanvasItemMaterial = null

var from: Vector2 = Vector2.INF
var to: Vector2 = Vector2.INF

var _age: float = 0.0
var _clock: float = 0.0
var _arrived: bool = false
var _drift: Vector2 = Vector2.ZERO
var _len: float = 0.0
var _half: float = 8.0
var _u: Vector2 = Vector2.RIGHT
var _n: Vector2 = Vector2.DOWN
var _o: Vector2 = Vector2.ZERO
var _vp: SubViewport = null
var _ci: RID = RID()
var _sprites: Array[Sprite2D] = []

@onready var _sound: AudioStreamPlayer2D = get_node_or_null("Sound")


func _ready() -> void:
	position = Vector2.ZERO
	if _sound:
		_sound.pitch_scale = randf_range(0.9, 1.1)
		_sound.play()
	if not from.is_finite() or not to.is_finite():
		return
	_len = from.distance_to(to) / TEXEL
	if _len < MIN_LENGTH:
		return
	_u = (to - from).normalized()
	_n = Vector2(-_u.y, _u.x)
	if _n.y < 0.0:
		_n = -_n
	_half = lerpf(6.5, 10.5, absf(_u.x))
	_o = Vector2(SIDE, SIDE) * 0.5 - _u * _len * 0.5
	_build()


func _build() -> void:
	if _show_mat == null:
		_show_mat = CanvasItemMaterial.new()
		_show_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIDE * 2, SIDE)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_ci = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci, _vp.find_world_2d().canvas)
	for i in 2:
		var s := Sprite2D.new()
		s.texture = _vp.get_texture()
		s.region_enabled = true
		s.region_rect = Rect2(SIDE * i, 0, SIDE, SIDE)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.material = _show_mat
		s.top_level = true
		s.z_as_relative = false
		s.z_index = FRONT_Z * i
		s.scale = Vector2.ONE * TEXEL
		add_child(s)
		s.global_position = (from + to) * 0.5
		_sprites.append(s)


func _exit_tree() -> void:
	if _ci.is_valid():
		RenderingServer.free_rid(_ci)
		_ci = RID()


func stop() -> void:
	return


func hit_flash() -> void:
	return


func _process(delta: float) -> void:
	_age += delta
	if _vp == null:
		if _sound == null or not _sound.playing or _age > 2.0:
			queue_free()
		return
	_clock += delta
	var head: float = _head()
	if _clock > DASH_TIME + 0.5:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		for s in _sprites:
			s.visible = false
		if _sound == null or not _sound.playing or _age > 3.0:
			queue_free()
		return
	var a: float = modulate.a
	for s in _sprites:
		s.modulate = Color(a, a, a, a)
	_paint(head)


func _head() -> float:
	var stop_at: float = _len - 4.0
	var body := get_parent() as Node2D
	if not _arrived:
		var done: float = _len
		if body != null:
			done = (PhysicsInterpScript.visual_position(body) - from).dot(_u) / TEXEL
		if done >= _len - 1.5 or _age >= DASH_TIME + LATE_LIMIT:
			_arrived = true
			_clock = maxf(_clock, DASH_TIME) if _age < DASH_TIME + 0.05 else DASH_TIME
		else:
			_clock = minf(_clock, DASH_TIME)
			return clampf(done - 4.0, 0.0, stop_at)
	if body != null:
		_drift = ((PhysicsInterpScript.visual_position(body) - to) / TEXEL).limit_length(FOLLOW_MAX)
	var k: float = clampf((_clock - DASH_TIME) / 0.15, 0.0, 1.0)
	return stop_at + WRAP * (1.0 - (1.0 - k) * (1.0 - k))


func _paint(head: float) -> void:
	RenderingServer.canvas_item_clear(_ci)
	var stop_at: float = _len - 4.0
	var turn: float = -1.0 if _u.x < 0.0 else 1.0
	var ang: float = _u.angle()
	var center: Vector2 = _o + _u * _len + Vector2(0.0, 3.0) + _drift
	var early: float = 1.0 - smoothstep(0.1, 0.3, _clock)
	var glint: bool = _clock < DASH_TIME + 0.03
	var verts: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var idx: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in _strands.size():
		var r: PackedFloat32Array = _strands[i]
		var k: float = clampf((_clock - 0.05 - r[1]) / (r[3] + 0.12), 0.0, 1.0)
		var tail: float = minf(_len + WRAP, (_len + WRAP) * k * k * (3.0 - 2.0 * k) + r[4] * early)
		if not _arrived:
			tail = minf(tail, head * 0.8 + r[4] * early)
		var span: float = head - tail
		if span < 2.0:
			continue
		var full: float = minf(span / 34.0, 1.0)
		var n: int = maxi(3, ceili(span / SEG))
		var pts := PackedVector2Array()
		var wid := PackedFloat32Array()
		var front := PackedByteArray()
		pts.resize(n + 1)
		wid.resize(n + 1)
		front.resize(n + 1)
		for j in n + 1:
			var f: float = float(j) / float(n)
			var s: float = tail + span * f
			var back: float = 1.0 - f
			var v: float = r[0] * _half * (0.5 + 0.55 * back) + sin(s * 0.082 + _clock * 19.0 + float(i) * 0.7) * 4.6 * pow(back, 0.8) * full
			var w: float = _half * r[2] * pow(f, 0.8) * full * (1.0 - 0.5 * smoothstep(0.86, 1.0, f))
			if s > _len:
				w = minf(w, WRAP_HALF * sin(PI * f))
			if s <= stop_at:
				pts[j] = _o + _u * s + _n * v + _drift * smoothstep(0.35, 1.0, s / stop_at)
			else:
				var a: float = (s - stop_at) / WRAP
				var th: float = ang + turn * a * TAU * WRAP_TURN
				var grow: float = smoothstep(0.0, 0.22, a)
				pts[j] = center + Vector2(cos(th) * (WRAP_RX + v * 0.35), sin(th) * (WRAP_RY + v * 0.3)) * grow + _n * v * (1.0 - grow)
				front[j] = 1 if sin(th) > 0.05 and grow > 0.6 else 0
			wid[j] = maxf(w, 0.0)
		var nor := PackedVector2Array()
		nor.resize(n + 1)
		for j in n + 1:
			nor[j] = (pts[mini(j + 1, n)] - pts[maxi(j - 1, 0)]).normalized().orthogonal()
		_strip(verts[0], idx[0], pts, nor, wid, front, 0, 0.0, 1.0, 99.0, 1.1)
		_strip(verts[1], idx[1], pts, nor, wid, front, 0, 0.0, 1.0, 99.0, 0.0)
		_strip(verts[2], idx[2], pts, nor, wid, front, int(n * 0.14), 0.18, 0.6, 99.0, 0.0)
		_strip(verts[3], idx[3], pts, nor, wid, front, int(n * 0.32), 0.34, 0.32, 1.6, 0.0)
		if glint and (i == 0 or i == 2):
			_strip(verts[4], idx[4], pts, nor, wid, front, int(n * 0.55), 0.5, 0.3, 0.6, 0.0)
	var cols: Array[Color] = [C_BLACK, C_DARK, C_MID, C_CORE, C_LIGHT]
	for p in 5:
		if not idx[p].is_empty():
			RenderingServer.canvas_item_add_triangle_array(_ci, idx[p], verts[p], PackedColorArray([cols[p]]))


func _strip(verts: PackedVector2Array, idx: PackedInt32Array, pts: PackedVector2Array, nor: PackedVector2Array, wid: PackedFloat32Array, front: PackedByteArray, first: int, lift: float, scale_w: float, cap: float, grow: float) -> void:
	var last: int = pts.size() - 1
	for j in range(first, last):
		var side := Vector2(SIDE, 0.0) if front[j] == 1 else Vector2.ZERO
		var b: int = verts.size()
		for q: int in [j, j + 1]:
			var w: float = minf(wid[q] * scale_w, cap) + grow
			var c: Vector2 = pts[q] + Vector2(0.0, -wid[q] * lift) + side
			if grow > 0.0 and (q == 0 or q == last):
				c += (pts[q] - pts[1 if q == 0 else last - 1]).normalized()
			verts.append(c + nor[q] * w)
			verts.append(c - nor[q] * w)
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b + 1, b + 3, b + 2]))
