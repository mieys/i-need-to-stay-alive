extends Node2D


const KnotMath := preload("res://scripts/assasin_knot_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")
const UltFx := preload("res://scripts/assasin_ult_fx.gd")
const KNOT_SHADER: Shader = preload("res://shaders/assasin_knot.gdshader")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const ECHO_SHADER: Shader = preload("res://shaders/assasin_passive_echo.gdshader")

const TEXEL := 1.212
const FEET := Vector2(0.0, 15.0)
const VP_STEP := 64
const VP_MAX := 1024
const PAD := 8.0
const OVER_Z := 60
const TELEPORT := 420.0
const CARRY_HOLD := 0.25
const LENS_STEPS := 16
const BODY_LIFT := Vector2(0.0, -20.0)
const NET_TIMEOUT := 14.0
const BLOCK_SKIN := 9.0
const BLOCK_CELL := 24.0
const BLOCK_STEP := 2.5
const BLOCK_JUMP := 90.0

const C_BLACK := Color("0a0412")
const C_DARK := Color("220e38")
const C_MID := Color("44206c")
const C_CORE := Color("7644b2")
const C_LIGHT := Color("bc96f0")
const C_WHITE := Color("f7edff")

const ECHO_COUNT := 5
const ECHO_GAP := 0.085
const ECHO_LIFE := 0.32
const ECHO_ALPHA := [0.5, 0.36, 0.24, 0.12]

const SND_CLOSE := "res://assets/audio/assasin_swing3.mp3"
const SND_TICK := "res://assets/audio/assasin_swing1.mp3"
const SND_BURST := "res://assets/audio/claw_slash.mp3"

signal loop_closed(polygon: PackedVector2Array, auto: bool, ids: PackedInt32Array, rope: PackedVector2Array)

static var _mat: ShaderMaterial = null
static var _echo_mat: ShaderMaterial = null
static var _show_mat: CanvasItemMaterial = null

var caster: Node2D = null
var authoritative: bool = false
var blocks: bool = false
var tracking: bool = false
var manual_loops: int = 0

var _rope := PackedVector2Array()
var _len := PackedFloat32Array()
var _cross := PackedFloat32Array()
var _smooth := PackedVector2Array()
var _cells: Dictionary = {}
var _seg_cells: Dictionary = {}
var _lo := Vector2.INF
var _hi := -Vector2.INF
var _last_at: Dictionary = {}
var _hint: int = -1
var _loops: Array[Dictionary] = []
var _join: Dictionary = {}
var _fade: Dictionary = {}
var _touch_t: float = 0.0
var _touch_until: Dictionary = {}
var _time: float = 0.0
var _phys: int = 0
var _echoes: Array[Dictionary] = []
var _echo_t: float = 0.0
var _echo_last := Vector2.INF

var _vp: SubViewport = null
var _ci: RID = RID()
var _ground: Sprite2D = null
var _over: Sprite2D = null
var _org := Vector2.ZERO


static func spawn(host: Node2D, is_authoritative: bool) -> Node2D:
	var scene: Node = host.get_tree().current_scene
	if scene == null:
		return null
	var k: Node2D = (load("res://scripts/assasin_knot.gd") as GDScript).new()
	k.set("caster", host)
	k.set("authoritative", is_authoritative)
	k.set("blocks", NetworkManager.is_host or not NetworkManager.net_active(host))
	scene.add_child(k)
	return k


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	process_physics_priority = 50
	process_priority = 100
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = KNOT_SHADER
		_echo_mat = ShaderMaterial.new()
		_echo_mat.shader = ECHO_SHADER
		_show_mat = CanvasItemMaterial.new()
		_show_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	GroundSlotScript.place(self)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.size = Vector2i(VP_STEP, VP_STEP)
	add_child(_vp)
	_ci = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci, _vp.find_world_2d().canvas)
	RenderingServer.canvas_item_set_material(_ci, _mat.get_rid())
	_ground = _screen(0)
	for i in ECHO_COUNT:
		var s := Sprite2D.new()
		s.material = _echo_mat
		s.visible = false
		add_child(s)
		_echoes.append({"s": s, "t": ECHO_LIFE})
	_over = _screen(OVER_Z)


func _screen(z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = _vp.get_texture()
	s.material = _show_mat
	s.scale = Vector2.ONE * TEXEL
	s.visible = false
	if z != 0:
		s.z_as_relative = false
		s.z_index = z
	add_child(s)
	return s


func _exit_tree() -> void:
	if _ci.is_valid():
		RenderingServer.free_rid(_ci)
		_ci = RID()


func start() -> void:
	tracking = true
	manual_loops = 0
	_fade = {}
	_touch_until.clear()
	_reset_rope()
	if is_instance_valid(caster):
		_push_point(caster.global_position)


func finish(emit_loop: bool) -> void:
	if not tracking:
		return
	tracking = false
	_hint = -1
	if _rope.size() >= 1 and is_instance_valid(caster) and caster.global_position.distance_to(_rope[_rope.size() - 1]) > 0.5:
		_push_point(caster.global_position)
	if _rope.size() < 2:
		_reset_rope()
	elif _len[_len.size() - 1] >= KnotMath.MIN_JOIN_PATH:
		_join = {"t": 0.0, "emit": emit_loop}
	else:
		_fade = {"t": 0.0}


func cancel() -> void:
	if not tracking and _join.is_empty():
		return
	tracking = false
	_hint = -1
	_join = {}
	if _rope.size() >= 2:
		_fade = {"t": 0.0}
	else:
		_reset_rope()


func rope_points() -> PackedVector2Array:
	return _rope


func loop_count() -> int:
	return _loops.size()


func is_idle() -> bool:
	return not tracking and _loops.is_empty() and _join.is_empty() and _fade.is_empty()


func add_remote_loop(polygon: PackedVector2Array, auto: bool, ids: PackedInt32Array, rope: PackedVector2Array) -> void:
	var caught: Array = []
	for id: int in ids:
		var e: Node = NetworkManager.find_enemy_by_net_id(id)
		if e != null:
			caught.append(e)
	_add_loop(polygon, auto, caught, 0.0)
	if auto:
		return
	_reset_rope()
	for p: Vector2 in rope:
		_push_point(p)


func _reset_rope() -> void:
	_rope.clear()
	_len.clear()
	_cross.clear()
	_smooth.clear()
	_cells.clear()
	_seg_cells.clear()
	_lo = Vector2.INF
	_hi = -Vector2.INF
	_hint = -1


func _push_point(p: Vector2) -> void:
	var n: int = _rope.size()
	_rope.append(p)
	_len.append(_len[n - 1] + _rope[n - 1].distance_to(p) if n > 0 else 0.0)
	_cross.append(_cross[n - 1] + _rope[n - 1].cross(p) if n > 0 else 0.0)
	_smooth.append(p)
	for i in range(maxi(0, n - 4), n + 1):
		_smooth[i] = KnotMath.smooth_open_at(_rope, i)
	if authoritative:
		var c := Vector2i((p / KnotMath.ROPE_CELL).floor())
		for x in range(-1, 2):
			for y in range(-1, 2):
				_cells[c + Vector2i(x, y)] = true
	if not blocks:
		return
	_lo = _lo.min(p)
	_hi = _hi.max(p)
	if n > 0:
		_add_segment(n, p)
		if _rope[n - 1].distance_to(p) > BLOCK_CELL * 0.5:
			_add_segment(n, (_rope[n - 1] + p) * 0.5)


func _add_segment(i: int, at: Vector2) -> void:
	var c := Vector2i((at / BLOCK_CELL).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var key: Vector2i = c + Vector2i(x, y)
			if not _seg_cells.has(key):
				_seg_cells[key] = []
			var list: Array = _seg_cells[key]
			if list.is_empty() or int(list[-1]) != i:
				list.append(i)


func _block_creatures() -> void:
	if _rope.size() < 2 or not _fade.is_empty():
		if not _last_at.is_empty():
			_last_at.clear()
		return
	var seen: Dictionary = {}
	for e: Variant in EnemyQueryScript.candidates(get_tree(), (_lo + _hi) * 0.5, _lo.distance_to(_hi) * 0.5 + BLOCK_CELL):
		if not _usable(e) or not _movable(e):
			continue
		var id: int = (e as Object).get_instance_id()
		var to: Vector2 = (e as Node2D).global_position
		var from: Vector2 = _last_at.get(id, to)
		seen[id] = to
		if _is_held(e):
			continue
		if from.distance_to(to) > BLOCK_JUMP:
			from = to
		var spot: Vector2 = _stop_at_rope(from, to)
		if spot == to:
			continue
		if GameManager.is_position_blocked_by_walls(spot):
			spot = from
		seen[id] = spot
		if e.has_method("teleport_to"):
			e.call("teleport_to", spot)
		else:
			(e as Node2D).global_position = spot
	_last_at = seen


func _stop_at_rope(from: Vector2, to: Vector2) -> Vector2:
	var near: Array = _segments_near(from, to)
	if near.is_empty():
		return to
	var cross: int = -1
	var cross_d: float = INF
	var foot := Vector2.ZERO
	var foot_d: float = INF
	for i: int in near:
		var a: Vector2 = _rope[i - 1]
		var b: Vector2 = _rope[i]
		var hit: Variant = Geometry2D.segment_intersects_segment(from, to, a, b)
		if hit != null and from.distance_to(hit) < cross_d:
			cross_d = from.distance_to(hit)
			cross = i
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(to, a, b)
		if c.distance_to(to) < foot_d:
			foot_d = c.distance_to(to)
			foot = c
	if cross < 0:
		if foot_d >= BLOCK_SKIN:
			return to
		var away: Vector2 = to - foot if foot_d > 0.01 else from - foot
		if away.length() <= 0.01:
			away = Vector2.UP
		var pushed: Vector2 = to.move_toward(foot + away.normalized() * BLOCK_SKIN, BLOCK_STEP)
		return to if _crosses(near, to, pushed) else pushed
	var p0: Vector2 = _rope[cross - 1]
	var p1: Vector2 = _rope[cross]
	var nrm: Vector2 = (p1 - p0).orthogonal().normalized()
	if nrm.dot(from - p0) < 0.0:
		nrm = -nrm
	var slid: Vector2 = Geometry2D.get_closest_point_to_segment(to, p0, p1) + nrm * BLOCK_SKIN
	slid = from.move_toward(slid, from.distance_to(to))
	return from if _crosses(near, from, slid) else slid


func _segments_near(from: Vector2, to: Vector2) -> Array:
	var out: Array = []
	var steps: int = maxi(1, ceili(from.distance_to(to) / BLOCK_CELL))
	var prev := Vector2i.MAX
	for k in range(steps + 1):
		var c := Vector2i((from.lerp(to, float(k) / float(steps)) / BLOCK_CELL).floor())
		if c != prev and _seg_cells.has(c):
			out.append_array(_seg_cells[c])
		prev = c
	return out


func _crosses(near: Array, from: Vector2, to: Vector2) -> bool:
	for i: int in near:
		if Geometry2D.segment_intersects_segment(from, to, _rope[i - 1], _rope[i]) != null:
			return true
	return false


func _area_from(i: int) -> float:
	var n: int = _rope.size() - 1
	return absf((_cross[n] - _cross[i] + _rope[n].cross(_rope[i])) * 0.5)


func _physics_process(delta: float) -> void:
	_time += delta
	_phys += 1
	if not is_instance_valid(caster):
		if tracking:
			tracking = false
			_fade = {"t": 0.0}
	elif tracking:
		if caster.get("is_dead") == true:
			cancel()
		elif authoritative and caster.has_method("assasin_knot_blocked") and bool(caster.call("assasin_knot_blocked")):
			caster.call("assasin_knot_abort")
			cancel()
		elif not authoritative and _time > NET_TIMEOUT:
			cancel()
		else:
			_follow(caster.global_position)
			if authoritative:
				_tick_touch(delta)
	if blocks:
		_block_creatures()
	if not _join.is_empty():
		_join["t"] = float(_join["t"]) + delta
		if float(_join["t"]) >= KnotMath.JOIN_TIME:
			_finish_join(bool(_join["emit"]))
	if not _fade.is_empty():
		_fade["t"] = float(_fade["t"]) + delta
		if float(_fade["t"]) >= KnotMath.DISSOLVE_TIME:
			_fade = {}
			_reset_rope()
	for i in range(_loops.size() - 1, -1, -1):
		_tick_loop(_loops[i], delta)
		if float(_loops[i]["t"]) >= KnotMath.LOOP_TIME:
			_loops.remove_at(i)
	if is_idle() and _echoes_done():
		queue_free()


func _follow(p: Vector2) -> void:
	if _rope.is_empty():
		_push_point(p)
		return
	var last: Vector2 = _rope[_rope.size() - 1]
	var d: float = last.distance_to(p)
	if d > TELEPORT:
		_reset_rope()
		_push_point(p)
		return
	if d < KnotMath.STEP:
		return
	var n: int = maxi(1, floori(d / KnotMath.STEP / 2.0))
	for i in range(1, n + 1):
		_advance(last.lerp(p, float(i) / float(n)))


func _advance(p: Vector2) -> void:
	var n: int = _rope.size()
	var last: Vector2 = _rope[n - 1]
	if authoritative:
		for i in range(n - 2):
			var hit: Variant = Geometry2D.segment_intersects_segment(last, p, _rope[i], _rope[i + 1])
			if hit != null:
				_close(i, hit, p)
				return
	_push_point(p)
	_hint = -1
	var total: float = _len[n]
	for i in range(n + 1):
		if total - _len[i] < KnotMath.MIN_PATH:
			return
		var m: float = _rope[i].distance_to(p)
		if m >= KnotMath.HINT or _area_from(i) <= KnotMath.MIN_AREA_NEAR:
			continue
		if _hint < 0:
			_hint = i
			if not authoritative:
				return
		if m <= KnotMath.NEAR:
			var best: int = i
			for j in range(i + 1, n):
				if total - _len[j] < KnotMath.MIN_PATH or _rope[j].distance_to(p) >= _rope[best].distance_to(p):
					break
				best = j
			_close(best, _rope[best], p)
			return


func _close(i: int, at: Vector2, p: Vector2) -> void:
	var poly := PackedVector2Array([at])
	poly.append_array(_rope.slice(i + 1))
	var kept: PackedVector2Array = _rope.slice(0, i + 1)
	_reset_rope()
	for q: Vector2 in kept:
		_push_point(q)
	if _rope[_rope.size() - 1].distance_to(at) > 0.5:
		_push_point(at)
	if at.distance_to(p) > 0.5:
		_push_point(p)
	var made: bool = false
	for part: PackedVector2Array in KnotMath.simple_loops(KnotMath.resample(poly, KnotMath.LOOP_POINTS, true)):
		_make_loop(part, false)
		made = true
	if made:
		manual_loops += 1


func _finish_join(emit_loop: bool) -> void:
	_join = {}
	var poly: PackedVector2Array = KnotMath.resample(KnotMath.join_polygon(_rope), KnotMath.LOOP_POINTS, true)
	_reset_rope()
	if not emit_loop:
		return
	for part: PackedVector2Array in KnotMath.simple_loops(poly):
		_make_loop(part, true)


func _make_loop(raw: PackedVector2Array, auto: bool) -> void:
	var poly: PackedVector2Array = raw
	for i in KnotMath.SMOOTH_PASSES:
		poly = KnotMath.smooth_closed(poly)
	var caught: Array = _inside(poly)
	var ids := PackedInt32Array()
	for e: Node in caught:
		var id: int = int(e.get_meta("network_enemy_id", 0))
		if id > 0:
			ids.append(id)
	var mult: float = 1.0
	if not auto and is_instance_valid(caster) and caster.has_method("assasin_knot_chain_mult"):
		mult = float(caster.call("assasin_knot_chain_mult", manual_loops))
	_add_loop(poly, auto, caught, mult)
	loop_closed.emit(poly, auto, ids, KnotMath.resample(_rope, KnotMath.NET_ROPE_POINTS, false))


func _inside(poly: PackedVector2Array) -> Array:
	var c: Vector2 = KnotMath.center(poly)
	var r: float = 0.0
	for p: Vector2 in poly:
		r = maxf(r, p.distance_to(c))
	var out: Array = []
	for e: Variant in EnemyQueryScript.candidates(get_tree(), c, r):
		if _usable(e) and Geometry2D.is_point_in_polygon((e as Node2D).global_position, poly):
			out.append(e)
	return out


static func _usable(e: Variant) -> bool:
	return is_instance_valid(e) and e is Node2D and (e as Node).is_inside_tree() and e.get("is_dead") != true \
			and not (e as Node).has_meta(&"untargetable")


static func _movable(e: Node) -> bool:
	return e.has_method("carry_to") and e.get("is_boss") != true and e.get("anchored") != true \
			and e.get("is_ability_invisible") != true and e.get("is_retreating") != true


func _is_held(e: Node) -> bool:
	for l: Dictionary in _loops:
		if not bool(l["cut"]) and (l["held"] as Dictionary).has(e.get_instance_id()):
			return true
	return false


func _add_loop(poly: PackedVector2Array, auto: bool, caught: Array, mult: float) -> void:
	if poly.size() < 3:
		return
	var c: Vector2 = KnotMath.center(poly)
	var local := PackedVector2Array()
	for p: Vector2 in poly:
		local.append((p - c) / TEXEL)
	var held: Dictionary = {}
	for e: Node in caught:
		if _movable(e) and not _is_held(e):
			held[e.get_instance_id()] = [e, (e as Node2D).global_position]
	var r: float = sqrt(KnotMath.area(local) / PI)
	var pack: float = KnotMath.pack_radius(r * TEXEL, held.size())
	var reach: float = 0.0
	for id: int in held:
		reach = maxf(reach, ((held[id] as Array)[1] as Vector2).distance_to(c))
	for id: int in held:
		var rec: Array = held[id]
		rec.append(c + KnotMath.pack_offset((rec[1] as Vector2) - c, reach, pack))
	_loops.append({
		"c": c, "p": local, "auto": auto, "caught": caught, "held": held, "mult": mult,
		"t": 0.0, "n": 0, "flash": 0.0, "burst": false, "cut": false,
		"r0": r, "r1": pack / TEXEL, "to": KnotMath.noose(local, pack / TEXEL), "axis": KnotMath.long_axis(local),
	})
	UltFx.play_sound(get_parent(), c, SND_CLOSE, -8.0 if auto else -3.0, 0.7, 1300.0, 1.0)


static func _triangles(p: PackedVector2Array) -> PackedInt32Array:
	var t: PackedInt32Array = Geometry2D.triangulate_polygon(p)
	return t if not t.is_empty() else Geometry2D.triangulate_delaunay(p)


static func _slash_len(l: Dictionary) -> float:
	return maxf(float(l["r1"]) * 2.1, float(l["r0"]) * 0.95)


func _tick_loop(l: Dictionary, delta: float) -> void:
	var t: float = float(l["t"]) + delta
	l["t"] = t
	l["flash"] = maxf(0.0, float(l["flash"]) - delta)
	if bool(l["cut"]):
		return
	_hold(l, KnotMath.press(t))
	while int(l["n"]) < KnotMath.TICKS and t >= KnotMath.tick_time(int(l["n"])):
		l["n"] = int(l["n"]) + 1
		l["flash"] = 0.1
		UltFx.play_sound(get_parent(), l["c"], SND_TICK, -13.0, 1.15 + 0.08 * float(l["n"]), 1300.0, 1.0)
		_strike(l, false)
	if t >= KnotMath.TRAP_TIME:
		l["burst"] = true
	if t >= KnotMath.TRAP_TIME + KnotMath.SNAP_TIME:
		l["cut"] = true
		UltFx.play_sound(get_parent(), l["c"], SND_BURST, -5.0 if bool(l["auto"]) else 0.0, 0.75, 1300.0, 1.0)
		if authoritative:
			CameraShakeScript.add_at(l["c"], 0.25 if bool(l["auto"]) else 0.4, 900.0)
		_strike(l, true)


func _hold(l: Dictionary, k: float) -> void:
	var held: Dictionary = l["held"]
	var i: int = 0
	for id: int in held.keys():
		i += 1
		var rec: Array = held[id]
		if not _usable(rec[0]):
			held.erase(id)
			continue
		if (i + _phys) % 2 != 0:
			continue
		var e: Node2D = rec[0]
		var to: Vector2 = (rec[1] as Vector2).lerp(rec[2], k)
		var p: Vector2 = e.global_position
		if not GameManager.is_position_blocked_by_walls(Vector2(to.x, p.y)):
			p.x = to.x
		if not GameManager.is_position_blocked_by_walls(Vector2(p.x, to.y)):
			p.y = to.y
		e.call("carry_to", p, CARRY_HOLD)


func _strike(l: Dictionary, final_hit: bool) -> void:
	if not authoritative or not is_instance_valid(caster):
		return
	for e: Variant in l["caught"]:
		if _usable(e):
			caster.call("assasin_knot_hit", e, bool(l["auto"]), final_hit, float(l["mult"]))


func _tick_touch(delta: float) -> void:
	_touch_t -= delta
	if _touch_t > 0.0:
		return
	_touch_t = 0.1
	if _rope.size() < 2 or not bool(caster.call("assasin_knot_burns")):
		return
	var lo: Vector2 = _rope[0]
	var hi: Vector2 = lo
	for i in range(1, _rope.size(), 3):
		lo = lo.min(_rope[i])
		hi = hi.max(_rope[i])
	for e: Variant in EnemyQueryScript.candidates(get_tree(), (lo + hi) * 0.5, lo.distance_to(hi) * 0.5 + 24.0):
		if not _usable(e) or not _cells.has(Vector2i(((e as Node2D).global_position / KnotMath.ROPE_CELL).floor())):
			continue
		var id: int = (e as Object).get_instance_id()
		if _time < float(_touch_until.get(id, 0.0)):
			continue
		_touch_until[id] = _time + KnotMath.ROPE_TOUCH_INTERVAL
		caster.call("assasin_knot_touch", e)


func _process(delta: float) -> void:
	_tick_echoes(delta)
	_draw_all()


func _echoes_done() -> bool:
	for e: Dictionary in _echoes:
		if float(e["t"]) < ECHO_LIFE:
			return false
	return true


func _tick_echoes(delta: float) -> void:
	_echo_t -= delta
	for e: Dictionary in _echoes:
		var t: float = minf(ECHO_LIFE, float(e["t"]) + delta)
		e["t"] = t
		var s: Sprite2D = e["s"]
		s.visible = t < ECHO_LIFE
		if s.visible:
			s.modulate = Color(C_CORE if t < 0.12 else C_MID, ECHO_ALPHA[mini(3, int(t / 0.08))])
	if not tracking or _echo_t > 0.0 or not is_instance_valid(caster) or not caster.is_visible_in_tree():
		return
	var a: AnimatedSprite2D = caster.get("anim") as AnimatedSprite2D
	if a == null or a.sprite_frames == null or a.global_position.distance_to(_echo_last) < 3.0:
		return
	_echo_t = ECHO_GAP
	_echo_last = a.global_position
	var e: Dictionary = _echoes.pop_front()
	_echoes.append(e)
	var s: Sprite2D = e["s"]
	s.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	s.centered = a.centered
	s.offset = a.offset
	s.flip_h = a.flip_h
	s.global_transform = a.global_transform
	e["t"] = 0.0


func _draw_all() -> void:
	if not _ci.is_valid():
		return
	RenderingServer.canvas_item_clear(_ci)
	var live: PackedVector2Array = _smooth
	if tracking and _rope.size() > 0 and is_instance_valid(caster):
		live = _smooth.duplicate()
		live.append(PhysicsInterpScript.visual_position(caster))
	if live.size() < 2 and _loops.is_empty():
		_ground.visible = false
		_over.visible = false
		return
	_fit(live)
	for l: Dictionary in _loops:
		_draw_loop(l)
	if live.size() >= 2:
		_draw_rope(live)
	var a: float = 0.5
	for l: Dictionary in _loops:
		if bool(l["burst"]):
			a = 0.95
	_ground.visible = true
	_over.visible = true
	_ground.global_position = _org
	_over.global_position = _org
	_over.modulate = Color(a, a, a, a)


func _fit(live: PackedVector2Array) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in live:
		lo = lo.min(p)
		hi = hi.max(p)
	for l: Dictionary in _loops:
		for p: Vector2 in l["p"]:
			var w: Vector2 = (l["c"] as Vector2) + p * TEXEL
			lo = lo.min(w)
			hi = hi.max(w)
		var arm: Vector2 = Vector2.ONE * (_slash_len(l) * 1.2 + 6.0 - BODY_LIFT.y) * TEXEL
		lo = lo.min((l["c"] as Vector2) - arm)
		hi = hi.max((l["c"] as Vector2) + arm)
	var grid: float = TEXEL * float(VP_STEP)
	_org = ((lo + FEET) / grid - Vector2.ONE * PAD / float(VP_STEP)).floor() * grid
	var need: Vector2 = (hi + FEET - _org) / TEXEL + Vector2.ONE * PAD
	var size := Vector2i(clampi(ceili(need.x / VP_STEP) * VP_STEP, VP_STEP, VP_MAX), clampi(ceili(need.y / VP_STEP) * VP_STEP, VP_STEP, VP_MAX))
	size = size.max(_vp.size)
	if size != _vp.size:
		_vp.size = size


func _art(p: Vector2) -> Vector2:
	return (p + FEET - _org) / TEXEL


func _fill(points: PackedVector2Array, col: Color) -> void:
	var idx: PackedInt32Array = _triangles(points)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_ci, idx, points, PackedColorArray([col]))


func _fill_inset(points: PackedVector2Array, d: float, col: Color) -> void:
	for q: PackedVector2Array in Geometry2D.offset_polygon(points, -d):
		if q.size() >= 3:
			_fill(q, col)


func _lens(at: Vector2, axis: float, half: Vector2, bow: float, sharp: float, col: Color) -> void:
	if half.x < 1.0 or half.y < 0.4:
		return
	var v := PackedVector2Array()
	for side: int in [1, -1]:
		for i in LENS_STEPS:
			var x: float = (-1.0 + 2.0 * float(i) / float(LENS_STEPS)) * float(side)
			var body: float = 1.0 - x * x
			v.append(at + Vector2(x * half.x, float(side) * half.y * pow(body, sharp) - bow * body).rotated(axis))
	_fill(v, col)


func _draw_loop(l: Dictionary) -> void:
	var t: float = l["t"]
	if t >= KnotMath.TRAP_TIME + KnotMath.SNAP_TIME:
		_draw_slash(l, clampf((t - KnotMath.TRAP_TIME - KnotMath.SNAP_TIME) / KnotMath.SLASH_TIME, 0.0, 1.0))
	elif t >= KnotMath.TRAP_TIME:
		_draw_snap(l, clampf((t - KnotMath.TRAP_TIME) / KnotMath.SNAP_TIME, 0.0, 1.0))
	else:
		_draw_noose(l, t)


func _draw_noose(l: Dictionary, t: float) -> void:
	var at: Vector2 = _art(l["c"])
	var p: PackedVector2Array = l["p"]
	var to: PackedVector2Array = l["to"]
	var auto: bool = l["auto"]
	var k: float = KnotMath.press(t)
	at += (BODY_LIFT * k).round()
	var tense: float = clampf((t - KnotMath.PRESS_TIME) / (KnotMath.TRAP_TIME - KnotMath.PRESS_TIME), 0.0, 1.0)
	if tense > 0.0:
		at.x += 1.0 if int(_time * 40.0) % 2 == 0 else -1.0
	var v := PackedVector2Array()
	v.resize(p.size())
	for i in p.size():
		v[i] = at + p[i].lerp(to[i], k)
	var r: float = lerpf(float(l["r0"]), float(l["r1"]), k)
	var fa: float = 0.62 + 0.2 * k
	_fill(v, Color(C_MID, fa))
	_fill_inset(v, maxf(2.0, r * 0.14), Color(C_DARK, fa))
	_fill_inset(v, maxf(4.0, r * 0.38), Color(C_BLACK, fa))
	var open: float = 1.0 - clampf(t / KnotMath.FILL_TIME, 0.0, 1.0)
	if open > 0.0:
		var hole := PackedVector2Array()
		for q: Vector2 in p:
			hole.append(at + q * open)
		_fill(hole, Color(0.0, 0.0, 0.0, 0.0))
	v.append(v[0])
	v.append(v[1])
	var fat: float = 2.0 if float(l["flash"]) > 0.0 or tense > 0.0 else 0.0
	_line(v, C_BLACK, 5.0 + fat)
	_line(v, C_CORE if auto else C_LIGHT, 3.0 + fat)
	_line(v, C_LIGHT if auto else C_WHITE, 1.0 + fat * 0.5)


func _draw_snap(l: Dictionary, u: float) -> void:
	var at: Vector2 = _art(l["c"]) + BODY_LIFT
	var axis: float = l["axis"]
	var r0: float = l["r0"]
	var r1: float = l["r1"]
	var span: float = _slash_len(l)
	var shut: float = u * u
	var late: float = shut * u
	_lens(at, axis, Vector2(lerpf(r0 * 1.05, span, u), lerpf(r0 * 0.85, r1 * 0.35, late)), 0.0, 0.8, Color(C_BLACK, 0.5))
	_lens(at, axis, Vector2(lerpf(r0 * 0.8, span, u), lerpf(r0 * 0.6, r1 * 0.3, late)), 0.0, 0.8, Color(C_MID, 0.8))
	var ring := Vector2(lerpf(r1, span * 0.96, u), lerpf(r1, 2.0, shut))
	var sharp: float = lerpf(0.5, 1.0, u)
	var hot: Color = C_LIGHT if bool(l["auto"]) else C_WHITE
	_lens(at, axis, ring + Vector2(3.0, 3.0), 0.0, sharp, Color(C_BLACK, 0.95))
	_lens(at, axis, ring + Vector2(1.5, 1.5), 0.0, sharp, C_LIGHT)
	_lens(at, axis, ring, 0.0, sharp, hot)
	_lens(at, axis, ring - Vector2(3.0, 2.5), 0.0, sharp, Color(C_DARK, 0.95))


func _draw_slash(l: Dictionary, u: float) -> void:
	var at: Vector2 = _art(l["c"]) + BODY_LIFT
	var axis: float = l["axis"]
	var r1: float = l["r1"]
	var auto: bool = l["auto"]
	var span: float = _slash_len(l) * (1.0 + 0.16 * (1.0 - pow(1.0 - u, 3.0)))
	var thin: float = 1.0 - clampf((u - 0.12) / 0.88, 0.0, 1.0)
	var w: float = clampf(r1 * 0.34, 4.0, 9.0) * thin * (0.75 if auto else 1.0)
	var bow: float = span * 0.07
	var a: float = 0.95 if u < 0.5 else 0.8
	_lens(at, axis, Vector2(span * 0.8, r1 * 0.75 * thin * thin), bow, 0.8, Color(C_DARK, 0.55))
	_lens(at, axis, Vector2(span, w + 1.6), bow, 1.0, Color(C_BLACK, a))
	_lens(at, axis, Vector2(span * 0.97, w), bow, 1.0, Color(C_CORE, a))
	_lens(at, axis, Vector2(span * 0.92, w * 0.66), bow, 1.1, Color(C_LIGHT, a))
	if u < 0.6:
		_lens(at, axis, Vector2(span * 0.86, w * 0.4), bow, 1.2, C_LIGHT if auto else C_WHITE)


func _line(points: PackedVector2Array, col: Color, w: float) -> void:
	if points.size() >= 2:
		RenderingServer.canvas_item_add_polyline(_ci, points, PackedColorArray([col]), w, false)


func _draw_rope(live: PackedVector2Array) -> void:
	var n: int = live.size()
	var pts := PackedVector2Array()
	var dist := PackedFloat32Array()
	pts.resize(n)
	dist.resize(n)
	var s: float = 0.0
	var total: float = _len[_len.size() - 1] / TEXEL
	for i in n:
		var p: Vector2 = _art(live[i])
		if i > 0:
			s += _art(live[i - 1]).distance_to(p)
		var dir: Vector2 = (live[mini(i + 1, n - 1)] - live[maxi(i - 1, 0)]).normalized()
		var w: float = sin(_time * 5.0 + s * 0.09) * 1.4 * clampf(minf(s, total - s) / 20.0, 0.0, 1.0)
		pts[i] = p + Vector2(-dir.y, dir.x) * w
		dist[i] = s
	var a: float = 1.0
	var from: int = 0
	if not _fade.is_empty():
		var u: float = float(_fade["t"]) / KnotMath.DISSOLVE_TIME
		a = 1.0 - floorf(u * 4.0) * 0.2
		while from < n - 2 and dist[from] < s * u:
			from += 1
	elif not _join.is_empty():
		var u: float = clampf(float(_join["t"]) / KnotMath.JOIN_TIME, 0.0, 1.0)
		var gap: Vector2 = (pts[0] - pts[n - 1]) * u * u * 0.5
		pts.append(pts[n - 1] + gap)
		pts.insert(0, pts[0] - gap)
		dist.append(s + gap.length())
		dist.insert(0, -gap.length())
		n += 2
	if from > 0:
		pts = pts.slice(from)
		dist = dist.slice(from)
		n = pts.size()
	var bright: int = 0 if not _join.is_empty() else (_hint if _hint >= 0 and from == 0 else n)
	_line(pts, Color(C_BLACK, a), 5.0)
	_line(pts, Color(C_CORE, a), 3.0)
	if bright < n - 1:
		_line(pts.slice(bright), Color(C_LIGHT, a), 3.0)
	var run := PackedVector2Array()
	var run_hot: bool = false
	for i in n:
		var hot: bool = i >= bright
		var on: bool = sin(dist[i] * 0.055 - _time * 9.0) > (-0.2 if hot else 0.72)
		if on and (run.is_empty() or hot == run_hot):
			run.append(pts[i])
			run_hot = hot
			continue
		_line(run, Color(C_WHITE if run_hot else C_LIGHT, a), 1.0)
		run = PackedVector2Array()
	_line(run, Color(C_WHITE if run_hot else C_LIGHT, a), 1.0)
