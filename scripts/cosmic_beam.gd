extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const CreatureDepthScript := preload("res://scripts/creature_depth.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const BeamShader: Shader = preload("res://shaders/kozmik_isin.gdshader")

const LIGHT_PROVIDER_GROUP := &"night_light_provider"
const BINS := 360
const MARCH := 12.0
const SKIP_COVER := 64.0
const REACH_MOVE := 10.0
const LONE_TREE_CELLS := 8
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const RAYS := 40
const LIGHT_STEP := 72.0
const LIGHT_RADIUS := 44.0
const COL_EDGE := Color(0.62, 0.32, 1.0)
const COL_MID := Color(0.86, 0.62, 1.0)
const COL_CORE := Color(1.0, 0.95, 1.0)
const TEXEL := 1.2
const ORB_EXTENT := 26.0
const BROW_CELL: Array[Vector2] = [Vector2(39.5, 31.0), Vector2(39.5, 30.0), Vector2(33.0, 32.0), Vector2(46.0, 32.0)]
const FLY_BOB: Array[int] = [0, 1, 2, -2]
const CAST_BOB: Array[int] = [0, 1, 2, 2, -3, -2]

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _angle0: float = 0.0
var _sign: float = 1.0
var _half: float = 0.35
var _length: float = 820.0
var _warn: float = 1.2
var _spin: float = 10.0
var _tick: float = 0.5
var _oy: float = -21.0
var _t: float = 0.0
var _boss: Node2D = null
var _boss_id: int = 0
var _cool: Dictionary = {}
var _reach: Dictionary = {}
var _reach_origin: Vector2 = Vector2.INF
var _lone: Dictionary = {}
var _anchor: Vector2 = Vector2.INF
var _face_locked: bool = false
var _beam_poly: Polygon2D = null
var _orb_poly: Polygon2D = null
var _beam_mat: ShaderMaterial = null
var _orb_mat: ShaderMaterial = null


func _ready() -> void:
	z_as_relative = false
	z_index = CreatureDepthScript.ABOVE_CREATURES_Z
	add_to_group(LIGHT_PROVIDER_GROUP)
	_angle0 = float(data.get("angle", 0.0))
	_sign = float(data.get("sign", 1.0))
	_half = float(data.get("half_angle", 0.35))
	_length = float(data.get("length", 820.0))
	_warn = float(data.get("warn", 1.2))
	_spin = float(data.get("spin_time", 10.0))
	_tick = float(data.get("tick", 0.5))
	_oy = float(data.get("oy", -21.0))
	_boss_id = int(data.get("boss", 0))
	_boss = source
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = BeamShader
	_beam_poly = Polygon2D.new()
	_beam_poly.material = _beam_mat
	_beam_poly.show_behind_parent = true
	add_child(_beam_poly)
	_orb_mat = ShaderMaterial.new()
	_orb_mat.shader = BeamShader
	_orb_mat.set_shader_parameter("part", 1)
	_orb_poly = Polygon2D.new()
	_orb_poly.material = _orb_mat
	var e: float = ORB_EXTENT
	_orb_poly.polygon = PackedVector2Array([Vector2(-e, -e), Vector2(e, -e), Vector2(e, e), Vector2(-e, e)])
	add_child(_orb_poly)
	_follow_boss()
	_update_visual()
	queue_redraw()


func _update_visual() -> void:
	if _beam_poly == null:
		return
	var a: float = current_angle()
	var warn_k: float = clampf(_t / _warn, 0.0, 1.0) if _t < _warn else -1.0
	_beam_poly.polygon = _fan(a, 1.0, RAYS)
	for m: ShaderMaterial in [_beam_mat, _orb_mat]:
		m.set_shader_parameter("ang", a)
		m.set_shader_parameter("half_w", _half)
		m.set_shader_parameter("len", _length)
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("warn", warn_k)
		m.set_shader_parameter("texel", TEXEL)


func current_angle() -> float:
	if _t < _warn:
		return _angle0
	return _angle0 + _sign * TAU * clampf((_t - _warn) / _spin, 0.0, 1.0)


func _follow_boss() -> bool:
	if _boss == null or not is_instance_valid(_boss):
		if _boss_id > 0:
			_boss = NetworkManager.find_enemy_by_net_id(_boss_id)
	if _boss != null and is_instance_valid(_boss):
		if _boss.get("is_dead") == true or (_boss.is_in_group(&"forest_boss") and not _boss.is_in_group("boss")):
			return false
		_lock_face()
		_anchor = _boss.global_position
		global_position = _anchor + _brow_offset()
		return true
	return _boss_id <= 0 and source == null


func _boss_row() -> int:
	var world: Object = _boss.get("_ew_world") as Object
	var slot: int = int(_boss.get("_ew_slot")) if _boss.get("_ew_slot") != null else -1
	if world != null and slot >= 0:
		return int(world.call("get_facing_row", slot))
	return int(_boss.get("_sprite_row")) if _boss.get("_sprite_row") != null else 0


func _brow_offset() -> Vector2:
	var sp: Sprite2D = _boss.get("frame_sprite") as Sprite2D
	if sp == null or not is_instance_valid(sp) or sp.texture == null:
		return Vector2(0.0, _oy)
	var row: int = clampi(_boss_row(), 0, BROW_CELL.size() - 1)
	var col: int = sp.frame % maxi(sp.hframes, 1)
	var specials: Variant = _boss.get("special_textures")
	var bob_table: Array[int] = CAST_BOB if specials is Dictionary and (specials as Dictionary).get("cast") == sp.texture else FLY_BOB
	var bob: float = float(bob_table[col]) if col < bob_table.size() else 0.0
	return sp.get_global_transform() * (sp.get_rect().position + BROW_CELL[row] + Vector2(0.0, bob)) - _boss.global_position


func _lock_face() -> void:
	if _face_locked:
		return
	var world: Object = _boss.get("_ew_world") as Object
	var slot: int = int(_boss.get("_ew_slot")) if _boss.get("_ew_slot") != null else -1
	if world != null and slot >= 0 and world.has_method("set_face_lock"):
		world.call("set_face_lock", slot, true)
		_face_locked = true


func _exit_tree() -> void:
	if not _face_locked or _boss == null or not is_instance_valid(_boss):
		return
	var world: Object = _boss.get("_ew_world") as Object
	var slot: int = int(_boss.get("_ew_slot")) if _boss.get("_ew_slot") != null else -1
	if world != null and slot >= 0:
		world.call("set_face_lock", slot, false)
	_face_locked = false


func _physics_process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if not _follow_boss() or _t >= _warn + _spin:
		queue_free()
		return
	if authoritative and _t >= _warn:
		for p in AbilitiesScript.damageable_players(get_tree()):
			var id: int = (p as Node).get_instance_id()
			_cool[id] = float(_cool.get(id, 0.0)) - delta
			if _in_beam((p as Node2D).global_position) and float(_cool[id]) <= 0.0:
				_cool[id] = _tick
				AbilitiesScript.deal_special_damage(p, damage, source, "cosmic")
	_update_visual()
	queue_redraw()


func _ground() -> Vector2:
	if _anchor != Vector2.INF:
		return Vector2(global_position.x, _anchor.y)
	return global_position - Vector2(0.0, _oy)


func reach_at(angle: float) -> float:
	var g: Vector2 = _ground()
	if _reach_origin == Vector2.INF or g.distance_to(_reach_origin) > REACH_MOVE:
		_reach.clear()
		_reach_origin = g
	var b: int = posmod(int(round(angle / TAU * float(BINS))), BINS)
	if _reach.has(b):
		return float(_reach[b])
	var r: float = _march(float(b) * TAU / float(BINS))
	_reach[b] = r
	return r


func _march(angle: float) -> float:
	var dir: Vector2 = Vector2.from_angle(angle)
	var d: float = MARCH
	var in_cover: bool = true
	while d < _length:
		if _stops_beam(_reach_origin + dir * d):
			if not in_cover or d > SKIP_COVER:
				return d
		else:
			in_cover = false
		d += MARCH
	return _length


func _stops_beam(pos: Vector2) -> bool:
	if not GameManager.is_position_blocked_by_forest(pos):
		return false
	var forest: TileMapLayer = GameManager.get_forest_layer()
	var cell: Vector2i = forest.local_to_map(forest.to_local(pos))
	return DungeonWorldScript.has_wall_cell(cell) or not _is_lone_tree(forest, cell)


func _is_lone_tree(forest: TileMapLayer, cell: Vector2i) -> bool:
	if _lone.has(cell):
		return bool(_lone[cell])
	var seen: Dictionary = {cell: true}
	var open: Array[Vector2i] = [cell]
	var low: Vector2i = cell
	var high: Vector2i = cell
	var lone: bool = true
	while lone and not open.is_empty():
		var at: Vector2i = open.pop_back()
		low = low.min(at)
		high = high.max(at)
		var span: Vector2i = high - low + Vector2i.ONE
		lone = maxi(span.x, span.y) <= LONE_TREE_CELLS
		for side: Vector2i in SIDES:
			var next: Vector2i = at + side
			if not seen.has(next) and forest.get_cell_source_id(next) != -1:
				seen[next] = true
				open.append(next)
	if lone:
		for c: Vector2i in seen:
			_lone[c] = true
	else:
		_lone[cell] = false
	return lone


func _in_beam(world_pos: Vector2) -> bool:
	var off: Vector2 = world_pos - _ground()
	var d: float = off.length()
	if d > _length + AbilitiesScript.TARGET_BODY_RADIUS:
		return false
	if d < 1.0:
		return true
	var slack: float = asin(clampf(AbilitiesScript.TARGET_BODY_RADIUS / maxf(d, AbilitiesScript.TARGET_BODY_RADIUS + 0.1), 0.0, 1.0))
	if absf(angle_difference(off.angle(), current_angle())) > _half + slack:
		return false
	return d <= reach_at(off.angle()) + AbilitiesScript.TARGET_BODY_RADIUS * 0.5


func get_night_lights() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	if _t < _warn:
		out.append([global_position, 40.0, COL_MID, 0.3 + 0.5 * _t / _warn])
		return out
	out.append([global_position, 56.0, COL_MID, 1.0])
	var a: float = current_angle()
	for side: float in [-0.55, 0.0, 0.55]:
		var ang: float = a + side * _half
		var dir: Vector2 = Vector2.from_angle(ang)
		var reach: float = reach_at(ang)
		var d: float = LIGHT_STEP
		while d < reach:
			out.append([global_position + dir * d, LIGHT_RADIUS, COL_EDGE, 0.75])
			d += LIGHT_STEP
	return out


func _fan(a: float, frac: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in range(steps + 1):
		var ang: float = a - _half * frac + _half * frac * 2.0 * float(i) / float(steps)
		pts.append(Vector2.from_angle(ang) * reach_at(ang))
	return pts


func _draw() -> void:
	if _t < _warn:
		return
	var a: float = current_angle()
	var flick: int = int(_t * 14.0)
	for i in range(RAYS + 1):
		var ang: float = a - _half + _half * 2.0 * float(i) / float(RAYS)
		var reach: float = reach_at(ang)
		if reach >= _length - 6.0 or (i + flick) % 2 == 1:
			continue
		var c: Vector2 = (Vector2.from_angle(ang) * reach / TEXEL).floor() * TEXEL
		var arm: int = 2 + (i * 7 + flick) % 3
		for k in range(1, arm + 1):
			var col: Color = Color(COL_MID, 0.9) if k < arm else Color(COL_EDGE, 0.75)
			for off: Vector2 in [Vector2(k, 0), Vector2(-k, 0), Vector2(0, k), Vector2(0, -k)]:
				draw_rect(Rect2(c + off * TEXEL, Vector2(TEXEL, TEXEL)), col)
		draw_rect(Rect2(c - Vector2(TEXEL, TEXEL) * 0.5, Vector2(TEXEL, TEXEL) * 2.0), COL_CORE)
