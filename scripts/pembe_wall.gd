extends Node2D


const PembeMath := preload("res://scripts/pembe_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const WallShader: Shader = preload("res://shaders/pembe_cam_duvar.gdshader")

const WT := PembeMath.WORLD_TEXEL
const TARGET_GROUP := "pembe_wall_targets"
const DepthScript := preload("res://scripts/depth_occluders.gd")
const PembeSfx := preload("res://scripts/pembe_sfx.gd")
const HIT_SFX_GAP := 0.12
const DEPTH_Z := 0
const DEPTH_FRONT_Z := 2
const DEPTH_EVERY := 2
const MUZZLE_BACK := 14.0
const AROUND_SKIN := 0.5
const AROUND_STEP_MAX := 8.0
const AROUND_GIVE_UP := 4.0
const PLAYER_BODY_RADIUS := 11.4
const HOLD_REACH := 12.0
const SMASH_BEHIND_SLACK := 4.0

var owner_peer: int = 0
var wall_id: int = 0
var dir: Vector2 = Vector2.RIGHT
var caster_feet: Vector2 = Vector2.ZERO
var reach: float = PembeMath.WALL_D1
var _travel: float = PembeMath.WALL_TRAVEL
var _block_dist: float = PembeMath.WALL_D0
var hp_max: float = 100.0
var authoritative: bool = false
var block_authority: bool = false
var on_sweep_hit: Callable = Callable()
var on_break: Callable = Callable()
var on_hit_event: Callable = Callable()
var explode: bool = false
var on_end: Callable = Callable()
var _burst_t: float = -1.0
var amp: bool = false
static var _absorb_frame: int = -1
static var _absorb_walls: Array = []

var hp: float = 100.0
var _n: Vector2 = Vector2.DOWN
var _t: float = 0.0
var _settled_t: float = -1.0
var _broken_t: float = -1.0
var _break_time: float = 1.0
var _shards_land: float = 0.0
var _shards_top: float = 0.0
var _shard_speed: float = 1.0
var _shard_ab := PackedVector4Array()
var _shard_cd := PackedVector4Array()
var _shard_rects: Array[Rect2] = []
var _shards_still: bool = false
var _expire_k: float = 0.0
var _flash: float = 0.0
var _shape: Dictionary = {}
var _center_art: Vector2 = Vector2.ZERO
var _mat: ShaderMaterial
var _glow: Node2D = null
var _glow_mat: ShaderMaterial
var _overlay: Node2D
var _bbc: BackBufferCopy
var _quad: Node2D
var _swept: Dictionary = {}
var attackers: Dictionary = {}
var attack_rev: int = 0
var _hold_left: Dictionary = {}
var _blocked_once: Dictionary = {}
var _around: Dictionary = {}
var _side: Dictionary = {}
var _proxies: Array[Node2D] = []
var _hits: int = 0
var _cracks: Array = []
var _hit_sparks: Array = []
var _last_hit_art: Vector2 = Vector2.ZERO
var _hit_event_cd: float = 0.0
var _hit_sfx_at: float = -1.0
var _shards: Array[Shard] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	_n = PembeMath.wall_normal(dir)
	reach = clampf(reach, PembeMath.WALL_D1, PembeMath.WALL_REACH_MAX)
	_travel = PembeMath.wall_travel_time(reach)
	global_position = caster_feet + dir * reach * WT
	hp = hp_max
	_rng.seed = hash([owner_peer, wall_id])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = DEPTH_Z
	set_meta("_foot_visual", self)
	set_meta("_foot_local", 0.0)
	add_to_group("ysort_props")
	add_to_group("pembe_walls")
	_mat = ShaderMaterial.new()
	_mat.shader = WallShader
	_mat.set_shader_parameter("texel", WT)
	_mat.set_shader_parameter("mode", 0)
	_mat.set_shader_parameter("d", dir)
	_mat.set_shader_parameter("n", _n)
	_mat.set_shader_parameter("thick", PembeMath.WALL_THICK)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_bbc)
	_quad = Node2D.new()
	_quad.name = "Glass"
	_quad.material = _mat
	_quad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quad.draw.connect(_draw_glass)
	add_child(_quad)
	_overlay = Node2D.new()
	_overlay.name = "Overlay"
	_overlay.scale = Vector2(WT, WT)
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_glow = Node2D.new()
	_glow.name = "PembeWallGlow"
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = WallShader
	_glow_mat.set_shader_parameter("texel", WT)
	_glow_mat.set_shader_parameter("mode", 1)
	_glow_mat.set_shader_parameter("d", dir)
	_glow_mat.set_shader_parameter("n", _n)
	_glow.material = _glow_mat
	_glow.draw.connect(_draw_glow)
	_glow.global_position = global_position
	_glow.z_index = 0
	if get_parent() != null:
		get_parent().add_child.call_deferred(_glow)
		_place_glow.call_deferred()
	_update_shape()
	PembeSfx.play_at.call_deferred(get_parent(), PembeSfx.WALL_FORM, global_position + _center_art * WT, PembeSfx.WALL_FORM_DB, 0.04)
	if block_authority:
		_make_proxies()


func _place_glow() -> void:
	if is_instance_valid(_glow) and _glow.is_inside_tree():
		GroundSlotScript.move_after_map(_glow)


func _exit_tree() -> void:
	if is_instance_valid(_glow):
		_glow.queue_free()
	for p in _proxies:
		if is_instance_valid(p):
			p.queue_free()
	_proxies.clear()


func is_broken() -> bool:
	return _broken_t >= 0.0


func is_solid() -> bool:
	return _broken_t < 0.0 and _expire_k <= 0.0


func growth() -> float:
	return PembeMath.ease_out(_t / PembeMath.WALL_TRAVEL)


func get_night_glow_energy() -> float:
	if _broken_t >= 0.0:
		return clampf(1.0 - (_t - _broken_t) / 0.5, 0.0, 1.0)
	var k: float = clampf(growth() * 1.5, 0.0, 1.0) * (1.0 - _expire_k)
	return clampf(k * (0.857 + 0.143 * _flash), 0.0, 1.0)


func get_glow_segment() -> Array:
	if _shape.is_empty():
		return [global_position, global_position]
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"]) * WT
	var mid: Vector2 = c - Vector2(0.0, (float(_shape["zb"]) + float(_shape["h"]) * 0.5) * WT)
	return [mid - _n * hl, mid + _n * hl]


func _update_shape() -> void:
	var e: float = growth()
	_shape = PembeMath.wall_shape(e, PembeMath.ease_out(_t / _travel), reach)
	_center_art = -dir * (reach - float(_shape["dist"]))


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta / PembeMath.WALL_HIT_FLASH)
	_hit_event_cd = maxf(0.0, _hit_event_cd - delta)
	for s in _hit_sparks:
		s[1] += delta
	_hit_sparks = _hit_sparks.filter(func(s: Array) -> bool: return float(s[1]) < 0.12)
	if _broken_t >= 0.0:
		var bt: float = _t - _broken_t
		if bt >= _break_time:
			queue_free()
			return
	else:
		if _settled_t < 0.0 and _t >= _travel:
			_settled_t = _t
		if _settled_t >= 0.0 and _t - _settled_t >= PembeMath.WALL_LIFE:
			_begin_burst()
			_expire_k = clampf((_t - _settled_t - PembeMath.WALL_LIFE) / PembeMath.WALL_EXPIRE_TIME, 0.0, 1.0)
			if _expire_k >= 1.0:
				queue_free()
				return
			_set_targets_enabled(false)
		_update_shape()
	if (Engine.get_process_frames() + get_instance_id()) % DEPTH_EVERY == 0:
		_update_depth()
	_push_uniforms()
	_bbc.visible = _on_screen()
	_quad.queue_redraw()
	_overlay.queue_redraw()
	if is_instance_valid(_glow):
		_glow.queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_solid():
		return
	var settled: bool = _settled_t >= 0.0
	if not settled or _t - _settled_t < 0.1:
		_sweep()
	if block_authority:
		_block_enemies(delta)
		_place_proxies()


func _update_depth() -> void:
	set_meta("_foot_local", _center_art.y * WT)
	if _broken_t >= 0.0 and _t - _broken_t >= PembeMath.WALL_BREAK_FLASH + _shards_land:
		z_index = DEPTH_Z
		set_meta("_foot_local", _shards_top * WT)
		return
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"])
	var h: float = float(_shape["h"])
	var zb: float = float(_shape["zb"])
	var behind: bool = false
	for ch: Vector4 in DepthScript.collect_characters(get_tree()):
		var rel: Vector2 = (Vector2(ch.x, ch.y) - c) / WT
		if absf(rel.x) > hl + ch.z / WT + 4.0 or absf(rel.y) > hl + zb + h + 4.0:
			continue
		if PembeMath.wall_hides_feet(rel, ch.z / WT, dir, _n, hl, h, zb, PembeMath.WALL_THICK):
			behind = true
			break
	z_index = DEPTH_FRONT_Z if behind else DEPTH_Z


func _push_uniforms() -> void:
	_mat.set_shader_parameter("center", _center_art)
	_mat.set_shader_parameter("hl", float(_shape["hl"]))
	_mat.set_shader_parameter("h", float(_shape["h"]))
	_mat.set_shader_parameter("zb", float(_shape["zb"]))
	_mat.set_shader_parameter("t", _t)
	var start_flash: float = 0.8 if _t < 0.08 else 0.0
	_mat.set_shader_parameter("flash", maxf(_flash, start_flash))
	_mat.set_shader_parameter("expire", _expire_k)
	_mat.set_shader_parameter("qmin", _qmin())
	var e: float = growth()
	var ga: float = clampf((e - 0.55) / 0.45, 0.0, 1.0) * (1.0 - _expire_k)
	if _broken_t >= 0.0:
		ga = 0.0
		var bt: float = _t - _broken_t
		_mat.set_shader_parameter("brk", bt)
		_mat.set_shader_parameter("shard_a", 0.9 * clampf((_break_time - bt) / PembeMath.WALL_SHARD_FADE, 0.0, 1.0))
		if not _shards_still:
			_update_shards(maxf(0.0, bt - PembeMath.WALL_BREAK_FLASH))
			_mat.set_shader_parameter("shard_ab", _shard_ab)
			_mat.set_shader_parameter("shard_cd", _shard_cd)
	if is_instance_valid(_glow):
		_glow.visible = ga > 0.0
	_glow_mat.set_shader_parameter("center", _center_art)
	_glow_mat.set_shader_parameter("hl", float(_shape["hl"]))
	_glow_mat.set_shader_parameter("glow_a", ga)


func _qmin() -> float:
	var hl: float = float(_shape["hl"])
	var top: float = float(_shape["zb"]) + float(_shape["h"])
	var best: float = INF
	for sa: float in [-1.0, 1.0]:
		for sb: float in [-1.0, 1.0]:
			var p: Vector2 = _center_art + dir * (PembeMath.WALL_THICK * 0.5 * sa) + _n * (hl * sb)
			best = minf(best, p.x + 0.9 * (p.y - top))
	return floor(best)


func _bounds() -> Rect2:
	var hl: float = float(_shape["hl"])
	var top: float = float(_shape["zb"]) + float(_shape["h"])
	var r := Rect2(_center_art, Vector2.ZERO)
	for sa: float in [-1.0, 1.0]:
		for sb: float in [-1.0, 1.0]:
			var p: Vector2 = _center_art + dir * (PembeMath.WALL_THICK * 0.5 * sa) + _n * (hl * sb)
			r = r.expand(p).expand(p - Vector2(0.0, top))
	for sr: Rect2 in _shard_rects:
		r = r.merge(sr)
	r = r.grow(4.0)
	return Rect2(r.position * WT, r.size * WT)


func _on_screen() -> bool:
	var b: Rect2 = _bounds()
	b.position += global_position
	return get_viewport_rect().intersects(get_viewport().get_canvas_transform() * b)


func _draw_glass() -> void:
	if _broken_t >= 0.0 and _t - _broken_t >= PembeMath.WALL_BREAK_FLASH:
		_draw_shards()
		return
	_quad.draw_rect(_bounds(), Color.WHITE)


func _draw_shards() -> void:
	var count: int = _shard_rects.size()
	if count == 0:
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for k in count:
		var r: Rect2 = _shard_rects[k]
		var a: Vector2 = r.position * WT
		var b: Vector2 = r.end * WT
		var base: int = k * 4
		var uv := Vector2(float(k), 0.0)
		points.append_array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		uvs.append_array([uv, uv, uv, uv])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	RenderingServer.canvas_item_add_triangle_array(_quad.get_canvas_item(), indices, points, PackedColorArray([Color.WHITE]), uvs)


func _draw_glow() -> void:
	if not is_instance_valid(_glow):
		return
	var hl: float = float(_shape["hl"]) + 10.0
	var r := Rect2(_center_art - Vector2(hl, hl), Vector2(hl, hl) * 2.0)
	_glow.draw_rect(Rect2(r.position * WT, r.size * WT), Color.WHITE)


func _sweep() -> void:
	if not authoritative and not block_authority:
		return
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"])
	var travelled: float = minf(float(_shape["dist"]) - PembeMath.WALL_D0, PembeMath.WALL_D1 - PembeMath.WALL_D0)
	for e in EnemyQueryScript.candidates(get_tree(), c, hl * WT + 60.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var id: int = (e as Object).get_instance_id()
		if _swept.has(id):
			continue
		var rel: Vector2 = ((e as Node2D).global_position - c) / WT
		var a: float = rel.dot(dir)
		var b: float = rel.dot(_n)
		var er: float = _enemy_r_art(e)
		if absf(b) > hl + er * 0.5 or a > PembeMath.WALL_THICK * 0.5 + er or a < -(travelled + PembeMath.WALL_THICK * 0.5 + er):
			continue
		_swept[id] = true
		if block_authority:
			_set_attacker(id, true)
			_hold_left.erase(id)
			_side[id] = 1
			var front: float = PembeMath.WALL_THICK * 0.5 + _hold_r_art(e)
			if a < front and e.has_method("teleport_to"):
				var np: Vector2 = c + (dir * front + _n * b) * WT
				if not GameManager.is_position_blocked_by_walls(np):
					e.teleport_to(np)
			if e.has_method("apply_knockback_distance") and e.get("is_boss") != true:
				e.apply_knockback_distance(dir, PembeMath.WALL_KNOCKBACK)
		if authoritative and on_sweep_hit.is_valid():
			on_sweep_hit.call(e)


func _enemy_r_art(e: Node) -> float:
	var r: Variant = e.get("_body_radius")
	return (float(r) if r != null else 12.0) / WT


func _hold_r_art(e: Node) -> float:
	var r: float = _enemy_r_art(e)
	if e.get("is_ranged") == true:
		return r
	return minf(r, ((r * WT + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE + HOLD_REACH) / WT)


func _set_attacker(id: int, on: bool) -> void:
	if attackers.has(id) == on:
		return
	if on:
		attackers[id] = true
	else:
		attackers.erase(id)
	attack_rev += 1


func _tick_holds(delta: float) -> void:
	for id: int in _hold_left.keys():
		var left: float = float(_hold_left[id]) - delta
		if left > 0.0:
			_hold_left[id] = left
			continue
		_hold_left.erase(id)
		_side.erase(id)
		_set_attacker(id, false)


func _block_enemies(delta: float) -> void:
	_tick_holds(delta)
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"])
	var half: float = PembeMath.WALL_THICK * 0.5
	var step: float = maxf(0.0, float(_shape["dist"]) - _block_dist)
	_block_dist = float(_shape["dist"])
	for e in EnemyQueryScript.candidates(get_tree(), c, hl * WT + 50.0):
		if not is_instance_valid(e) or e.get("is_dead") == true or e.is_in_group(&"base_towers"):
			continue
		var rel: Vector2 = ((e as Node2D).global_position - c) / WT
		var a: float = rel.dot(dir)
		var b: float = rel.dot(_n)
		var er: float = _enemy_r_art(e)
		var id: int = (e as Object).get_instance_id()
		if not attackers.has(id):
			_walk_around(e as Node2D, id, Vector2(a, b), half + er, hl, c, delta)
			continue
		er = _hold_r_art(e)
		var side: float = float(_side.get(id, 0))
		var back: float = half + er + (step if side > 0.0 else 0.0)
		if absf(b) > hl + er * PembeMath.WALL_END_GRIP or a >= half + er or a <= -back:
			continue
		if side == 0.0:
			side = 1.0 if a >= 0.0 else -1.0
			_side[id] = int(side)
		var np: Vector2 = c + (dir * (side * (half + er)) + _n * b) * WT
		if GameManager.is_position_blocked_by_walls(np):
			continue
		if e.has_method("teleport_to"):
			e.teleport_to(np)
		else:
			(e as Node2D).global_position = np


func _walk_around(e: Node2D, id: int, p: Vector2, lim: float, hl: float, c: Vector2, delta: float) -> void:
	var st: Dictionary = _around.get(id, {})
	var near := Vector2(0.0, clampf(p.y, -hl, hl))
	var off: Vector2 = p - near
	var touched: bool = st.has("p")
	if touched and absf(p.y) < hl and (st["p"] as Vector2).x * p.x < 0.0 and absf((st["p"] as Vector2).y) < hl:
		off = Vector2((st["p"] as Vector2).x, 0.0)
	elif off.length() >= lim + AROUND_SKIN:
		if touched:
			st.erase("p")
		return
	var nrm: Vector2 = off.normalized() if off.length() > 0.001 else Vector2.RIGHT
	var q: Vector2 = near + nrm * lim if off.length() < lim or off != p - near else p
	if touched and _settled_t >= 0.0:
		var from: Vector2 = st["p"]
		var mv: Vector2 = p - from
		var goal: Vector2 = _goal_of(e, c)
		if mv.length() > 0.01 and mv.dot(nrm) < 0.0 and goal != Vector2.INF and goal.x * q.x <= 0.0 and (goal - q).dot(nrm) < 0.0:
			if not _blocked_once.has(id) and absf(q.y) <= hl * PembeMath.WALL_BLOCK_FACE and e.get("is_ranged") != true:
				_blocked_once[id] = true
				_hold_left[id] = PembeMath.WALL_BLOCK_TIME
				_side[id] = 1 if q.x >= 0.0 else -1
				_set_attacker(id, true)
				_around.erase(id)
				_move_to(e, c + (dir * q.x + _n * q.y) * WT)
				return
			var sa: float = 1.0 if q.x >= 0.0 else -1.0
			if not st.has("s") or (absf(q.y) < hl and float(st["sa"]) != sa):
				st["sa"] = sa
				var up: float = q.distance_to(Vector2(0.0, hl)) + goal.distance_to(Vector2(0.0, hl))
				var down: float = q.distance_to(Vector2(0.0, -hl)) + goal.distance_to(Vector2(0.0, -hl))
				st["s"] = 1.0 if up <= down else -1.0
			st["t"] = float(st.get("t", 0.0)) + delta
			var tangent: Vector2 = Vector2(-nrm.y, nrm.x) * float(st["s"]) * float(st["sa"])
			var np: Vector2 = from + tangent * minf(mv.length(), AROUND_STEP_MAX)
			var nn := Vector2(0.0, clampf(np.y, -hl, hl))
			np = nn + (np - nn).normalized() * lim
			if GameManager.is_position_blocked_by_walls(c + (dir * np.x + _n * np.y) * WT):
				if st.has("flip"):
					_set_attacker(id, true)
					return
				st["flip"] = true
				st["s"] = -float(st["s"])
			else:
				q = np
			if float(st["t"]) >= AROUND_GIVE_UP:
				_set_attacker(id, true)
				return
	st["p"] = q
	_around[id] = st
	if q.is_equal_approx(p):
		return
	_move_to(e, c + (dir * q.x + _n * q.y) * WT)


func _move_to(e: Node2D, wp: Vector2) -> void:
	if GameManager.is_position_blocked_by_walls(wp):
		return
	if e.has_method("teleport_to"):
		e.call("teleport_to", wp)
	else:
		e.global_position = wp


func _goal_of(e: Node2D, c: Vector2) -> Vector2:
	var t: Node2D = BridgeScript.target_of(get_tree(), e)
	if t == null:
		var best: float = INF
		for g: String in ["player", "remote_players"]:
			for p: Node in get_tree().get_nodes_in_group(g):
				var d: float = (p as Node2D).global_position.distance_squared_to(e.global_position)
				if d < best:
					best = d
					t = p as Node2D
	if t == null:
		return Vector2.INF
	var rel: Vector2 = (t.global_position - c) / WT
	return Vector2(rel.dot(dir), rel.dot(_n))


class WallProxy extends Node2D:
	var wall: Node = null
	var is_dead: bool = false

	func take_damage(amount: float, source: Node2D = null) -> void:
		if is_dead or wall == null or not is_instance_valid(wall):
			return
		wall.call("apply_hit", amount, source)


func _make_proxies() -> void:
	var length: float = PembeMath.WALL_HL1 * 2.0 * WT
	var count: int = maxi(2, int(ceil(length / PembeMath.WALL_PROXY_SPACING)) + 1)
	for i in count:
		var p := WallProxy.new()
		p.name = "PembeWallTarget%d" % i
		p.wall = self
		p.set_meta(&"pembe_u", -1.0 + 2.0 * float(i) / float(count - 1))
		p.add_to_group(TARGET_GROUP)
		_proxies.append(p)
		if get_parent() != null:
			get_parent().add_child.call_deferred(p)
	_place_proxies()


func _place_proxies() -> void:
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"])
	for p in _proxies:
		if is_instance_valid(p):
			p.global_position = c + _n * (float(p.get_meta(&"pembe_u", 0.0)) * hl * WT)


func _set_targets_enabled(on: bool) -> void:
	for p in _proxies:
		if not is_instance_valid(p):
			continue
		(p as WallProxy).is_dead = not on
		if on:
			p.add_to_group(TARGET_GROUP)
		elif p.is_in_group(TARGET_GROUP):
			p.remove_from_group(TARGET_GROUP)


func apply_hit(amount: float, source: Node2D, at: Vector2 = Vector2.INF) -> void:
	if not is_solid() or amount <= 0.0:
		return
	hp -= amount
	var art: Vector2 = _hit_point_art(source, at)
	if hp <= 0.0:
		hp = 0.0
		shatter()
		if on_break.is_valid():
			on_break.call(self)
		return
	show_hit(hp / maxf(1.0, hp_max), art)
	if on_hit_event.is_valid() and _hit_event_cd <= 0.0:
		_hit_event_cd = 0.2
		on_hit_event.call(self, hp / maxf(1.0, hp_max), art)


func smash() -> bool:
	if not block_authority or not is_solid():
		return false
	apply_hit(maxf(hp, 1.0), null)
	return true


func closest_point(p: Vector2) -> Vector2:
	var c: Vector2 = global_position + _center_art * WT
	var half: float = PembeMath.WALL_THICK * 0.5 * WT
	var hl: float = float(_shape["hl"]) * WT
	var rel: Vector2 = p - c
	return c + dir * clampf(rel.dot(dir), -half, half) + _n * clampf(rel.dot(_n), -hl, hl)


static func smash_path(tree: SceneTree, from: Vector2, to: Vector2, pad: float) -> bool:
	var broke: bool = false
	var heading: Vector2 = (to - from).normalized()
	for w: Node in tree.get_nodes_in_group("pembe_walls"):
		if not is_instance_valid(w) or not w.is_inside_tree() or not w.call("crosses", from, to, pad):
			continue
		var ahead: float = ((w.call("closest_point", from) as Vector2) - from).dot(heading)
		if ahead >= -SMASH_BEHIND_SLACK and w.call("smash"):
			broke = true
	return broke


static func smash_around(tree: SceneTree, center: Vector2, radius: float, cone_dir: Vector2 = Vector2.ZERO, cone_half: float = PI) -> bool:
	var broke: bool = false
	for w: Node in tree.get_nodes_in_group("pembe_walls"):
		if is_instance_valid(w) and w.is_inside_tree() and w.call("within_swing", center, radius, cone_dir, cone_half) and w.call("smash"):
			broke = true
	return broke


func within_swing(center: Vector2, radius: float, cone_dir: Vector2, cone_half: float) -> bool:
	if not is_solid() or _shape.is_empty():
		return false
	var mid: Vector2 = global_position + _center_art * WT
	var end: Vector2 = _n * float(_shape["hl"]) * WT
	for p: Vector2 in [closest_point(center), mid - end, mid - end * 0.5, mid, mid + end * 0.5, mid + end]:
		var to: Vector2 = p - center
		if to.length() > radius:
			continue
		if cone_dir == Vector2.ZERO or to.length() <= 1.0 or absf(cone_dir.angle_to(to)) <= cone_half:
			return true
	return false


static func absorbing_wall(tree: SceneTree, prev: Vector2, cur: Vector2, pad: float = 2.0) -> Node2D:
	var frame: int = Engine.get_physics_frames()
	if frame != _absorb_frame:
		_absorb_frame = frame
		_absorb_walls.clear()
		for w: Node in tree.get_nodes_in_group("pembe_walls"):
			_absorb_walls.append(w)
	for w in _absorb_walls:
		if is_instance_valid(w) and (w as Node).is_inside_tree() and w.call("crosses", prev, cur, pad):
			return w
	return null


static func shot_blocker(tree: SceneTree, prev: Vector2, cur: Vector2, pad: float, shot_dir: Vector2, first_step: bool) -> Node2D:
	return absorbing_wall(tree, prev - shot_dir * MUZZLE_BACK if first_step else prev, cur, pad)


static func shielded(tree: SceneTree, from: Vector2, to: Vector2) -> bool:
	return any_wall_crossed(tree, from, to, 0.0) != null


static func clip_ray(tree: SceneTree, origin: Vector2, ray: Vector2, max_len: float) -> Array:
	var best: float = max_len
	var hit: Node2D = null
	for w: Node in tree.get_nodes_in_group("pembe_walls"):
		var d: float = float(w.call("ray_distance", origin, ray))
		if d < best:
			best = d
			hit = w as Node2D
	return [best, hit]


func ray_distance(origin: Vector2, ray: Vector2) -> float:
	if not is_solid() or _shape.is_empty():
		return INF
	var c: Vector2 = global_position + _center_art * WT
	var half: float = PembeMath.WALL_THICK * 0.5 * WT
	var hl: float = float(_shape["hl"]) * WT
	var a: float = (origin - c).dot(dir)
	var b: float = (origin - c).dot(_n)
	if absf(a) <= half:
		return 1.0 if absf(b) <= hl else INF
	var da: float = ray.dot(dir)
	if a * da >= 0.0:
		return INF
	var d: float = (absf(a) - half) / absf(da)
	return maxf(d, 1.0) if absf(b + ray.dot(_n) * d) <= hl else INF


static func skill_amp(tree: SceneTree, prev: Vector2, cur: Vector2) -> float:
	if tree == null:
		return 1.0
	for w: Node in tree.get_nodes_in_group("pembe_walls"):
		if is_instance_valid(w) and w.get("amp") == true and w.is_inside_tree() and w.call("crosses", prev, cur, 2.0):
			return 1.0 + PembeMath.EVO_Q_AMP
	return 1.0


static func any_wall_crossed(tree: SceneTree, prev: Vector2, cur: Vector2, pad: float = 2.0) -> Node2D:
	for w: Node in tree.get_nodes_in_group("pembe_walls"):
		if is_instance_valid(w) and w.is_inside_tree() and w.call("crosses", prev, cur, pad):
			return w
	return null


func crosses(prev: Vector2, cur: Vector2, pad: float) -> bool:
	if not is_solid() or _shape.is_empty():
		return false
	var c: Vector2 = global_position + _center_art * WT
	var hl: float = float(_shape["hl"]) * WT + pad
	var half: float = PembeMath.WALL_THICK * 0.5 * WT + pad
	var a0: float = (prev - c).dot(dir)
	var a1: float = (cur - c).dot(dir)
	var b1: float = (cur - c).dot(_n)
	if absf(a1) <= half and absf(b1) <= hl:
		return true
	if (a0 > 0.0) != (a1 > 0.0) and absf(a0 - a1) > 0.0001:
		var b0: float = (prev - c).dot(_n)
		return absf(lerpf(b0, b1, a0 / (a0 - a1))) <= hl
	return false


static func absorb_shot(wall: Node2D, shot: Node2D, damage: float, authoritative: bool, at: Vector2 = Vector2.INF) -> void:
	if wall == null or not is_instance_valid(wall):
		return
	if authoritative and wall.get("block_authority") == true:
		wall.call("apply_hit", maxf(1.0, damage), shot, at)
	else:
		wall.call("absorb_flash", shot, at)


func absorb_flash(shot: Node2D, at: Vector2 = Vector2.INF) -> void:
	if not is_solid():
		return
	_flash = maxf(_flash, 0.6)
	_hit_sparks.append([_hit_point_art(shot, at), 0.0])


func _hit_point_art(source: Node2D, at: Vector2 = Vector2.INF) -> Vector2:
	var hl: float = float(_shape["hl"])
	var b: float = 0.0
	var side: float = 1.0
	if at != Vector2.INF or (source != null and is_instance_valid(source)):
		var rel: Vector2 = ((at if at != Vector2.INF else source.global_position) - global_position) / WT - _center_art
		b = clampf(rel.dot(_n), -hl + 4.0, hl - 4.0)
		side = 1.0 if rel.dot(dir) >= 0.0 else -1.0
	var z: float = 7.0 + float(_hits % 3) * 3.0
	return (_center_art + _n * b + dir * (PembeMath.WALL_THICK * 0.5 * side) - Vector2(0.0, z)).round()


func show_hit(hp_frac: float, art: Vector2) -> void:
	if not is_solid():
		return
	_hits += 1
	_flash = 1.0
	_last_hit_art = art
	if _hit_sfx_at < 0.0 or _t - _hit_sfx_at >= HIT_SFX_GAP:
		_hit_sfx_at = _t
		PembeSfx.play_at(get_parent(), PembeSfx.pick(PembeSfx.Q_HITS), global_position + art * WT, PembeSfx.Q_HIT_DB, 0.07)
	_hit_sparks.append([art, 0.0])
	var want: int = clampi(int(floor((1.0 - hp_frac) / PembeMath.WALL_CRACK_STEP + 0.001)), 0, 5)
	while _cracks.size() < want:
		_cracks.append(_make_crack(art, 900 + _cracks.size() * 31, 1.0 + 0.15 * _cracks.size()))


func shatter() -> void:
	if _broken_t >= 0.0:
		return
	_broken_t = _t
	var variant: int = PembeSfx.break_index(owner_peer, wall_id)
	var pitch: float = 1.0 + _rng.randf_range(-PembeSfx.Q_BREAK_JITTER, PembeSfx.Q_BREAK_JITTER)
	_break_time = PembeSfx.Q_BREAK_AUDIBLE[variant] / pitch
	var sfx: AudioStreamPlayer2D = PembeSfx.play_at(get_parent(), PembeSfx.Q_BREAKS[variant], global_position + _center_art * WT, PembeSfx.Q_BREAK_DB, 0.0)
	if sfx != null:
		sfx.pitch_scale = pitch
	_begin_burst()
	_set_targets_enabled(false)
	_build_shards()
	_push_uniforms()


class Shard:
	var pts := PackedVector2Array()
	var ground: Vector2
	var vel: Vector2
	var z: float
	var vz: float
	var delay: float
	var land: float
	var hop_vz: float
	var hop: float
	var spin: float
	var tumble: float

	func rest_time() -> float:
		return delay + land + hop


func _build_shards() -> void:
	var hl: float = float(_shape["hl"])
	var z0: float = float(_shape["zb"])
	var height: float = float(_shape["h"]) + PembeMath.WALL_THICK * 0.5
	var cols: int = PembeMath.WALL_SHARD_COLS
	var rows: int = PembeMath.WALL_SHARD_ROWS
	var cell := Vector2(2.0 * hl / cols, height / rows)
	var grid := PackedVector2Array()
	for j in rows + 1:
		for i in cols + 1:
			var jit := Vector2(_rng.randf_range(-0.36, 0.36), _rng.randf_range(-0.36, 0.36))
			if i == 0 or i == cols:
				jit.x = 0.0
			if j == 0 or j == rows:
				jit.y = 0.0
			grid.append(Vector2(-hl, z0) + (Vector2(i, j) + jit) * cell)
	_shards.clear()
	var origin_u: float = _rng.randf_range(-0.5, 0.5) * hl
	for j in rows:
		for i in cols:
			var a: Vector2 = grid[j * (cols + 1) + i]
			var b: Vector2 = grid[j * (cols + 1) + i + 1]
			var c: Vector2 = grid[(j + 1) * (cols + 1) + i + 1]
			var d: Vector2 = grid[(j + 1) * (cols + 1) + i]
			if _rng.randf() < 0.5:
				_add_shard([a, b, c], false, origin_u)
				_add_shard([a, c, d], false, origin_u)
			else:
				_add_shard([a, b, d], false, origin_u)
				_add_shard([b, c, d], false, origin_u)
	for i in PembeMath.WALL_SHARD_CHIPS:
		var p := Vector2(_rng.randf_range(-hl, hl), z0 + _rng.randf_range(0.2, 1.0) * height)
		var ang: float = _rng.randf() * TAU
		var tri: Array = []
		for q in 3:
			tri.append(p + Vector2.from_angle(ang + q * TAU / 3.0 + _rng.randf_range(-0.5, 0.5)) * _rng.randf_range(1.4, 3.0))
		_add_shard(tri, true, origin_u)
	var rest: float = 0.0
	for s in _shards:
		rest = maxf(rest, s.rest_time())
	_shard_speed = maxf(PembeMath.WALL_SHARD_MIN_SPEED, rest / (_break_time * PembeMath.WALL_SHARD_LAND_K - PembeMath.WALL_BREAK_FLASH))
	_shards_land = rest / _shard_speed
	_shard_ab.resize(PembeMath.WALL_SHARD_MAX)
	_shard_cd.resize(PembeMath.WALL_SHARD_MAX)
	_shards_still = false


func _add_shard(poly: Array, chip: bool, origin_u: float) -> void:
	var hl: float = maxf(1.0, float(_shape["hl"]))
	var cen := Vector2.ZERO
	for p: Vector2 in poly:
		cen += p
	cen /= poly.size()
	var s := Shard.new()
	for p: Vector2 in poly:
		s.pts.append(Vector2(p.x - cen.x, cen.y - p.y))
	var back: bool = _rng.randf() < PembeMath.WALL_SHARD_BACK_CHANCE
	var push: float = _rng.randf_range(36.0, 115.0) if chip else _rng.randf_range(20.0, 90.0)
	if not back:
		push = -_rng.randf_range(6.0, 22.0)
	s.ground = _center_art + _n * cen.x + dir * _rng.randf_range(-2.0, 2.0)
	s.vel = -dir * push + _n * (cen.x / hl * _rng.randf_range(4.0, 18.0) + _rng.randf_range(-10.0, 10.0))
	s.z = maxf(0.5, cen.y)
	s.vz = _rng.randf_range(30.0, 85.0) if chip else _rng.randf_range(8.0, 62.0)
	s.delay = absf(cen.x - origin_u) / hl * 0.05
	var g: float = PembeMath.WALL_SHARD_GRAVITY
	s.land = (s.vz + sqrt(s.vz * s.vz + 2.0 * g * s.z)) / g
	s.hop_vz = (g * s.land - s.vz) * (_rng.randf_range(0.25, 0.38) if chip else _rng.randf_range(0.14, 0.3))
	s.hop = 2.0 * s.hop_vz / g
	s.spin = _rng.randf_range(2.0, 8.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
	s.tumble = _rng.randf_range(6.0, 15.0)
	_shards.append(s)


func _update_shards(tt: float) -> void:
	_shards_still = tt >= _shards_land
	tt *= _shard_speed
	var g: float = PembeMath.WALL_SHARD_GRAVITY
	_shard_rects.resize(_shards.size())
	_shards_top = INF
	for k in _shards.size():
		var s: Shard = _shards[k]
		var lt: float = clampf(tt - s.delay, 0.0, s.land + s.hop)
		var air: float = minf(lt, s.land)
		var hop: float = lt - air
		var z: float = s.z + s.vz * air - 0.5 * g * air * air
		if hop > 0.0:
			z = s.hop_vz * hop - 0.5 * g * hop * hop
		var moved: float = air + hop * 0.45
		var pos: Vector2 = s.ground + s.vel * moved - Vector2(0.0, maxf(0.0, z))
		var ang: float = s.spin * moved
		var flat: float = lerpf(0.35 + 0.65 * absf(cos(s.tumble * air)), PembeMath.WALL_SHARD_FLAT, smoothstep(0.0, 1.0, air / s.land))
		var open: float = lerpf(0.35, 1.0, smoothstep(0.0, PembeMath.WALL_SHARD_OPEN, lt))
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var v := PackedVector2Array()
		var r := Rect2(pos, Vector2.ZERO)
		for p in s.pts:
			var face := Vector2(p.x * ca - p.y * sa, (p.x * sa + p.y * ca) * flat)
			var q: Vector2 = pos + (_n * p.x + Vector2(0.0, p.y)).lerp(face, open)
			v.append(q)
			r = r.expand(q)
		var last: Vector2 = v[v.size() - 1]
		_shard_ab[k] = Vector4(v[0].x, v[0].y, v[1].x, v[1].y)
		_shard_cd[k] = Vector4(v[2].x, v[2].y, last.x, last.y)
		var lo: Vector2 = (r.position - Vector2.ONE).floor()
		_shard_rects[k] = Rect2(lo, (r.end + Vector2.ONE).ceil() - lo)
		_shards_top = minf(_shards_top, lo.y)


func _make_crack(art: Vector2, seed_v: int, size: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + wall_id * 7
	var pts: Dictionary = {}
	var nb: int = rng.randi_range(3, 5)
	var a0: float = rng.randf() * TAU
	for b in nb:
		var ang: float = a0 + b * TAU / nb + rng.randf_range(-0.4, 0.4)
		var p: Vector2 = art
		var ln: float = rng.randf_range(5.0, 11.0) * size
		var steps: int = int(ln / 2.0) + 1
		for s in steps:
			ang += rng.randf_range(-0.55, 0.55)
			var np: Vector2 = p + Vector2.from_angle(ang) * 2.2
			for q in _line_px(p, np):
				pts[q] = true
			if s == steps / 2 and rng.randf() < 0.6:
				var ba: float = ang + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.6, 1.1)
				for q in _line_px(np, np + Vector2.from_angle(ba) * 4.0):
					pts[q] = true
			p = np
	var out := PackedVector2Array()
	for q: Vector2 in pts.keys():
		out.append(q)
	return out


static func _line_px(a: Vector2, b: Vector2) -> Array[Vector2]:
	var x0: int = roundi(a.x)
	var y0: int = roundi(a.y)
	var x1: int = roundi(b.x)
	var y1: int = roundi(b.y)
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	var out: Array[Vector2] = []
	while true:
		out.append(Vector2(x0, y0))
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy
	return out


func _face_px(p: Vector2) -> int:
	var hl: float = float(_shape["hl"])
	var h: float = float(_shape["h"])
	var zb: float = float(_shape["zb"])
	var c: Vector2 = p + Vector2(0.5, 0.5) - _center_art
	if PembeMath.wall_cover(c, dir, _n, hl, h, zb, PembeMath.WALL_THICK) == 0:
		return 0
	for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if PembeMath.wall_cover(c + o, dir, _n, hl, h, zb, PembeMath.WALL_THICK) == 0:
			return 2
	return 1


func _begin_burst() -> void:
	if not explode or _burst_t >= 0.0:
		return
	_burst_t = _t
	if authoritative and on_end.is_valid():
		on_end.call(self, global_position + _center_art * WT, blast_radius_world())


func blast_radius_world() -> float:
	return (float(_shape.get("hl", PembeMath.WALL_HL1)) + PembeMath.EVO_Q_BLAST_PAD) * WT


func _draw_burst() -> void:
	var k: float = (_t - _burst_t) / PembeMath.EVO_Q_BLAST_TIME
	if k < 0.0 or k >= 1.0:
		return
	var rmax: float = float(_shape.get("hl", PembeMath.WALL_HL1)) + PembeMath.EVO_Q_BLAST_PAD
	var r: float = rmax * (1.0 - pow(1.0 - k, 3.0))
	var a: float = 1.0 - k
	var steps: int = maxi(24, int(r * 4.0))
	var seen: Dictionary = {}
	for i in steps:
		var ang: float = TAU * float(i) / float(steps)
		var q: Vector2 = (_center_art + Vector2(cos(ang) * r, sin(ang) * r * 0.55)).round()
		if seen.has(q):
			continue
		seen[q] = true
		_overlay.draw_rect(Rect2(q, Vector2.ONE), Color(PembeMath.C_PALE, a))
		var inner: Vector2 = (_center_art + Vector2(cos(ang) * (r - 2.0), sin(ang) * (r - 2.0) * 0.55)).round()
		_overlay.draw_rect(Rect2(inner, Vector2.ONE), Color(PembeMath.C_DEEP, a * 0.7))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + wall_id
	for i in 6:
		var ang: float = rng.randf_range(0.0, TAU)
		var p: Vector2 = _center_art + Vector2(cos(ang), sin(ang) * 0.55) * r * rng.randf_range(0.5, 1.0) - Vector2(0.0, k * 10.0)
		var sr: int = roundi(sin(k * PI) * 2.5)
		if sr > 0:
			_sparkle(p.round(), sr, a)


func _draw_overlay() -> void:
	if _burst_t >= 0.0:
		_draw_burst()
	if _broken_t >= 0.0:
		_draw_break_sparkles()
		return
	if _expire_k > 0.0:
		_draw_expire_motes()
		return
	if not _cracks.is_empty():
		var crack: Dictionary = {}
		for cr: PackedVector2Array in _cracks:
			for q in cr:
				crack[q] = true
		for q: Vector2 in crack.keys():
			var sh: Vector2 = q + Vector2(1, 1)
			if not crack.has(sh) and _face_px(sh) == 1:
				_overlay.draw_rect(Rect2(sh, Vector2.ONE), Color(PembeMath.C_DEEP, 0.55))
		for q: Vector2 in crack.keys():
			if _face_px(q) == 1:
				_overlay.draw_rect(Rect2(q, Vector2.ONE), Color(PembeMath.C_WHITE, 0.95))
	if growth() > 0.5:
		var hl: float = float(_shape["hl"])
		var top: float = float(_shape["zb"]) + float(_shape["h"])
		var front: float = 1.0 if dir.y >= 0.0 else -1.0
		for pair: Array in [[0.23, 0.0], [0.71, 0.45]]:
			var cyc: float = fmod(_t + float(pair[1]), 0.9) / 0.9
			var r: int = roundi(sin(cyc * PI) * 2.4)
			if r >= 1:
				var u: float = float(pair[0]) * 2.0 - 1.0
				var p: Vector2 = _center_art + _n * (u * hl) + dir * (PembeMath.WALL_THICK * 0.5 * front) - Vector2(0.0, top)
				_sparkle(p.round(), r, 0.95)
	for s: Array in _hit_sparks:
		_sparkle(s[0], 3 if float(s[1]) < 0.06 else 2, 1.0)


func _draw_break_sparkles() -> void:
	var dt: float = _t - _broken_t
	if dt >= 0.4:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + wall_id
	var hl: float = float(_shape["hl"])
	var top: float = float(_shape["zb"]) + float(_shape["h"])
	for k in 4:
		var u: float = rng.randf_range(-1.0, 1.0)
		var p: Vector2 = _center_art + _n * (u * hl) - Vector2(0.0, rng.randf_range(0.0, top))
		var r: int = roundi(sin(minf(1.0, dt / 0.4) * PI) * 3.0)
		if r > 0:
			_sparkle((p + Vector2(rng.randf_range(-6.0, 6.0), -dt * 20.0)).round(), r, 1.0)


func _draw_expire_motes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + wall_id
	var hl: float = float(_shape["hl"])
	var top_now: float = float(_shape["zb"]) + float(_shape["h"]) * (1.0 - _expire_k)
	for i in 6:
		var u: float = rng.randf_range(-1.0, 1.0)
		var r: int = roundi(sin(minf(1.0, _expire_k) * PI) * 2.0)
		if r > 0:
			var p: Vector2 = _center_art + _n * (u * hl) - Vector2(0.0, top_now + _expire_k * 14.0 + rng.randf_range(0.0, 4.0))
			_sparkle(p.round(), r, 0.9)


func _sparkle(p: Vector2, r: int, a: float) -> void:
	if r >= 2:
		for o: Vector2 in [Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
			_overlay.draw_rect(Rect2(p + o, Vector2.ONE), Color(PembeMath.C_PALE, 0.7 * a))
	var col := Color(PembeMath.C_WHITE, a)
	_overlay.draw_rect(Rect2(p + Vector2(-r, 0), Vector2(2 * r + 1, 1)), col)
	_overlay.draw_rect(Rect2(p + Vector2(0, -r), Vector2(1, 2 * r + 1)), col)
