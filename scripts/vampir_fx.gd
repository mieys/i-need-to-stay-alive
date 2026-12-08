extends Node2D


const VampirMath := preload("res://scripts/vampir_math.gd")
const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")

const BAT_SHEETS := {
	"bat_in": [preload("res://assets/fx/vampir_donusum/in_front.png"), preload("res://assets/fx/vampir_donusum/in_ground.png"), 16],
	"bat_out": [preload("res://assets/fx/vampir_donusum/out_front.png"), preload("res://assets/fx/vampir_donusum/out_ground.png"), 14],
}
const BAT_FPS := 24.0
const BAT_ANCHOR := Vector2(68, 60)
const BAT_WORLD_PX := 0.847

const BLOOD := Color(0.77, 0.09, 0.16)
const BLOOD_D := Color(0.47, 0.05, 0.11)
const BLOOD_L := Color(1.0, 0.38, 0.38)
const FANG := Color(0.96, 0.93, 0.89)

const DRAIN_PX := BAT_WORLD_PX
const DRAIN_PIECES: Texture2D = preload("res://assets/fx/vampir_kan_cekme/parca.png")
const DRAIN_MAGIC: Texture2D = preload("res://assets/fx/vampir_kan_cekme/el.png")
const DRAIN_WOUND: Texture2D = preload("res://assets/fx/vampir_kan_cekme/yara.png")
const DRAIN_PIECE_CELL := 18
const DRAIN_MAGIC_CELL := 44
const DRAIN_WOUND_CELL := 30
const DRAIN_PULL_TIME := 0.58
const DRAIN_WAVES: Array[float] = [0.0, 0.12, 0.24]
const DRAIN_SIZES: Array[int] = [3, 1, 2, 0]
const DRAIN_GAP := 0.025
const DRAIN_STAGGER := 0.007
const DRAIN_TRAVEL := 0.22
const DRAIN_PULL_EXP := 1.9
const DRAIN_WOUND_STEP := 0.045
const DRAIN_SPIN_FPS := 16.0
const DRAIN_ABSORB := 0.2
const DRAIN_CUT_STEP := 0.04
const DRAIN_ROW_HALO := 0
const DRAIN_ROW_BACK := 1
const DRAIN_ROW_ORB := 2
const DRAIN_ROW_FRONT := 3
const DRAIN_ROW_ABSORB := 4

var kind: String = "hit"
var points: PackedVector2Array = PackedVector2Array()
var targets: Array = []
var face: String = ""
var sink: Node2D = null
var follow: Node2D = null

var _t: float = 0.0
var _life: float = 0.4
var _particles: Array = []
var _hand_pos: Vector2 = Vector2.ZERO
var _drain_end: float = DRAIN_PULL_TIME
var _pose_seen: bool = false
var night_glow_off: bool:
	get:
		return kind != "drain" or face == ""
var _sheet: Array[Sprite2D] = []
var _sheet_frames: int = 0


func _ready() -> void:
	top_level = true
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match kind:
		"hit":
			_life = 0.34
			_make_burst(9, 40.0, 110.0, [BLOOD, BLOOD_L, BLOOD_D, FANG], 1, 2)
		"bat_in", "bat_out":
			_setup_bat_sheet(BAT_SHEETS[kind])
		"drain":
			_life = DRAIN_PULL_TIME + DRAIN_ABSORB
			_hand_pos = _resolve_hand()
	queue_redraw()


func _setup_bat_sheet(d: Array) -> void:
	_sheet_frames = int(d[2])
	_life = float(_sheet_frames) / BAT_FPS
	for li in range(2):
		var spr := Sprite2D.new()
		spr.texture = d[li]
		spr.hframes = _sheet_frames
		spr.frame = 0
		spr.centered = false
		spr.offset = -BAT_ANCHOR
		spr.scale = Vector2(BAT_WORLD_PX, BAT_WORLD_PX)
		if li == 1:
			spr.z_as_relative = false
			spr.z_index = 0
		add_child(spr)
		_sheet.append(spr)
	_follow_owner()


func _follow_owner() -> void:
	if follow != null and is_instance_valid(follow):
		global_position = PhysicsInterp.visual_position(follow) + VampirMath.BODY_CENTER


func _make_burst(count: int, v_min: float, v_max: float, colors: Array, size_min: int, size_max: int) -> void:
	for i in range(count):
		var a: float = randf() * TAU
		var v: Vector2 = Vector2(cos(a), sin(a)) * randf_range(v_min, v_max)
		_particles.append([Vector2.ZERO, v, colors[randi() % colors.size()], randi_range(size_min, size_max), randf() * 0.05])


func _sink_anim() -> AnimatedSprite2D:
	if sink == null or not is_instance_valid(sink):
		return null
	return sink.get("anim") as AnimatedSprite2D


func _resolve_hand() -> Vector2:
	if sink == null or not is_instance_valid(sink):
		return _hand_pos if _hand_pos != Vector2.ZERO else global_position
	var base: Vector2 = PhysicsInterp.visual_position(sink)
	var a: AnimatedSprite2D = _sink_anim()
	if face == "" or a == null:
		return base + VampirMath.BODY_CENTER
	var grip: float = clampf((_t - _drain_end) / (DRAIN_ABSORB * 0.6), 0.0, 1.0)
	var art: Vector2 = VampirMath.DRAIN_HAND[face] + VampirMath.DRAIN_ORB[face] * (1.0 - grip * grip)
	if VampirMath.is_drain_anim(String(a.animation)) and a.frame in VampirMath.DRAIN_LEAN_FRAMES:
		art += VampirMath.DRAIN_LEAN[face]
	return base + a.to_global(a.offset + art - Vector2(24.0, 24.0)) - sink.global_position


func _pose_broken() -> bool:
	if sink == null or not is_instance_valid(sink) or sink.get("is_dead") == true or sink.get("is_downed") == true:
		return true
	var a: AnimatedSprite2D = _sink_anim()
	if face == "" or a == null:
		return false
	if VampirMath.is_drain_anim(String(a.animation)):
		_pose_seen = true
		return false
	return _pose_seen


func _process_drain() -> void:
	for i in range(mini(targets.size(), points.size())):
		var e: Variant = targets[i]
		if is_instance_valid(e) and (e as Node2D).is_inside_tree() and e.get("is_dead") != true:
			points[i] = EnemyAim.point(e)
	if _t < _drain_end - 0.1 and _pose_broken():
		_drain_end = _t
		_life = _t + DRAIN_ABSORB
	_hand_pos = _resolve_hand()


func get_glow_segment() -> Array:
	return [_hand_pos, _hand_pos]


func get_night_glow_energy() -> float:
	return clampf(_t / 0.15, 0.0, 1.0) * clampf(1.0 - (_t - _drain_end) / DRAIN_ABSORB, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= _life:
		queue_free()
		return
	if _sheet_frames > 0:
		_follow_owner()
		var f: int = mini(int(_t * BAT_FPS), _sheet_frames - 1)
		for spr in _sheet:
			spr.frame = f
		return
	if kind == "drain":
		_process_drain()
	else:
		for p in _particles:
			var age: float = _t - float(p[4])
			if age > 0.0:
				p[0] = p[0] + p[1] * delta
				p[1] = p[1] * (1.0 - clampf(3.5 * delta, 0.0, 1.0))
	queue_redraw()


func _px(pos: Vector2, size_texel: int, col: Color) -> void:
	var s: float = float(size_texel) * VampirMath.TEXEL
	var p: Vector2 = VampirMath.snap(to_local(pos))
	draw_rect(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), col)


func _draw() -> void:
	match kind:
		"drain":
			_draw_drain()
		_:
			var fade: float = 1.0 - _t / _life
			for p in _particles:
				var age: float = _t - float(p[4])
				if age < 0.0:
					continue
				var size_texel: int = int(p[3])
				if fade < 0.35:
					size_texel = maxi(size_texel - 1, 0)
				if size_texel <= 0:
					continue
				var col: Color = p[2]
				_px(global_position + p[0], size_texel, col)


func _draw_drain() -> void:
	draw_set_transform(-global_position, 0.0, Vector2(DRAIN_PX, DRAIN_PX))
	var hand: Vector2 = _hand_pos / DRAIN_PX
	var cut: int = int((_t - _drain_end) / DRAIN_CUT_STEP) + 1 if _t > _drain_end else 0
	var flying: Array = []
	var arrived: int = 0
	for i in range(points.size()):
		var from: Vector2 = points[i] / DRAIN_PX
		var to_hand: Vector2 = hand - from
		var bow: Vector2 = to_hand.orthogonal() * (0.17 if i % 2 == 0 else -0.17)
		for w in range(DRAIN_WAVES.size()):
			var wave: float = _t - DRAIN_WAVES[w] - DRAIN_STAGGER * float(i)
			if wave <= 0.0 or DRAIN_WAVES[w] >= _drain_end:
				continue
			var wf: int = int(wave / DRAIN_WOUND_STEP)
			if wf < 6:
				_dr_cell(DRAIN_WOUND, DRAIN_WOUND_CELL, wf, 0, from)
			for k in range(DRAIN_SIZES.size()):
				var x: float = (wave - DRAIN_GAP * float(k)) / DRAIN_TRAVEL
				if x <= 0.0:
					continue
				if x >= 1.0:
					arrived += 1
					continue
				var h: float = float((i * 37 + w * 17 + k * 29) % 23) / 11.0 - 1.0
				var start: Vector2 = from + Vector2(h * 6.0, float((i * 13 + k * 19 + w * 7) % 11) - 5.0)
				var ctrl: Vector2 = (start + hand) * 0.5 + bow * (1.0 + h * 0.55) + Vector2(0.0, -8.0)
				var u: float = pow(x, DRAIN_PULL_EXP)
				var pos: Vector2 = _bezier(start, ctrl, hand, u)
				var dir: Vector2 = _bezier(start, ctrl, hand, minf(u + 0.04, 1.0)) - pos
				var size: int = DRAIN_SIZES[k] - cut - (1 if x < 0.12 else 0)
				if size >= 0:
					flying.append([pos, wrapi(roundi(dir.angle() / (TAU / 16.0)), 0, 16), size])
	if face != "" and _t < _drain_end:
		var spin: int = int(_t * DRAIN_SPIN_FPS) % 8
		_dr_cell(DRAIN_MAGIC, DRAIN_MAGIC_CELL, spin, DRAIN_ROW_HALO, hand)
		_dr_cell(DRAIN_MAGIC, DRAIN_MAGIC_CELL, spin, DRAIN_ROW_BACK, hand)
		var total: int = points.size() * DRAIN_WAVES.size() * DRAIN_SIZES.size()
		_dr_cell(DRAIN_MAGIC, DRAIN_MAGIC_CELL, int(7.0 * float(arrived) / float(maxi(total, 1))), DRAIN_ROW_ORB, hand)
	for layer in [4, 0]:
		for f in flying:
			_dr_cell(DRAIN_PIECES, DRAIN_PIECE_CELL, f[1], int(f[2]) + layer, f[0])
	if _t < _drain_end:
		if face != "":
			_dr_cell(DRAIN_MAGIC, DRAIN_MAGIC_CELL, int(_t * DRAIN_SPIN_FPS) % 8, DRAIN_ROW_FRONT, hand)
		return
	var af: int = mini(int((_t - _drain_end) / DRAIN_ABSORB * 8.0), 7)
	if face != "" or af >= 4:
		_dr_cell(DRAIN_MAGIC, DRAIN_MAGIC_CELL, af, DRAIN_ROW_ABSORB, hand)


func _dr_cell(tex: Texture2D, cell: int, col: int, row: int, center: Vector2) -> void:
	var size := Vector2(cell, cell)
	draw_texture_rect_region(tex, Rect2((center - size * 0.5).round(), size), Rect2(Vector2(col * cell, row * cell), size))


func _bezier(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return a * u * u + c * 2.0 * u * t + b * t * t
