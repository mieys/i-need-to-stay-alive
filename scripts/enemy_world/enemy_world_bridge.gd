extends Node


const EnemyTime := preload("res://scripts/enemy_time.gd")
const NODE_NAME := "EnemyWorldBridge"
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const BaseZonesScript := preload("res://scripts/pvp/base_zones.gd")
const LimboScript := preload("res://scripts/limbo.gd")
const VisionOccludersScript := preload("res://scripts/vision_occluders.gd")
const PLAYER_BODY_RADIUS := 11.4

const T_PLAYER := 0
const T_REMOTE := 1
const T_ALLY := 2
const T_TREE := 3
const T_ALLY_TAUNT := 4
const E_LOCO := 6
const SWEEP_EVERY := 30

static var _instance: Node = null

var _last_block_zone: Vector3 = Vector3(-1.0, -1.0, -1.0)
var world: Object = null
var _by_slot: Array = []
var _target_nodes: Array = []
var _active: Array = []
var _dying: Array = []
var _sweep_phase: int = 0
var _step_counter: int = 0
var _grid_layer: Object = null
var _grid_ready: bool = false

var last_bridge_ms: float = 0.0
var last_step_ms: float = 0.0
var last_view_ms: float = 0.0
var event_counts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
var last_tick_ms: float = 0.0
var last_pre_ms: float = 0.0
var last_events_ms: float = 0.0
var last_loop_ms: float = 0.0

var _clock: float = 0.0
var _prev_clock: float = 0.0
var _sync_clock: float = 0.0
var _dorm_nodes: Array = []
var _dorm_until := PackedFloat64Array()
var _dorm_next: float = INF
var dormant_count: int = 0
var stat_sleeps: int = 0
var stat_wakes_ext: int = 0
var stat_wakes_due: int = 0
var _brush_ids := PackedInt64Array()
var _brush_reveals: Array = []
var _wall_targets: Array = []
var _wall_sig: Array = []
var _hit_nodes: Array = []
var _hit_due := PackedFloat64Array()


static func get_or_create(tree: SceneTree) -> Node:
	var scene: Node = tree.current_scene
	if scene == null:
		return null
	if _instance != null and is_instance_valid(_instance) and not _instance.is_queued_for_deletion() \
			and (_instance.get_parent() == scene or (_instance.get_meta("pending_parent") if _instance.has_meta("pending_parent") else null) == scene):
		return _instance
	var b: Node = (load("res://scripts/enemy_world/enemy_world_bridge.gd") as GDScript).new()
	b.name = NODE_NAME
	b.set_meta("pending_parent", scene)
	scene.add_child.call_deferred(b)
	_instance = b
	return b


static func enemies_near(tree: SceneTree, pos: Vector2, radius: float) -> Variant:
	var b: Node = _instance
	if b == null or not is_instance_valid(b) or not b.is_inside_tree() or b.get_tree() != tree:
		return null
	if radius <= 0.0:
		return []
	var res: Array = b.world.call("query_points", pos, radius)
	var r2: float = radius * radius
	for c: Node in tree.get_nodes_in_group("mission_copies"):
		if is_instance_valid(c) and c.is_in_group("enemies") and not (c.get("is_dead") == true) \
				and pos.distance_squared_to((c as Node2D).global_position) <= r2:
			res.append(c)
	return res


func _init() -> void:
	world = ClassDB.instantiate("EnemyWorld")
	world.call("set_body_block_scale", GameManager.BODY_BLOCK_SCALE)
	add_child(world)


func register(e: Node2D, sprite: Object, params: Dictionary) -> int:
	var slot: int = int(world.call("add_enemy", e, sprite, e.global_position, params))
	while _by_slot.size() <= slot:
		_by_slot.append(null)
	_by_slot[slot] = e
	return slot


func unregister(slot: int) -> void:
	if slot < 0 or slot >= _by_slot.size():
		return
	var e = _by_slot[slot]
	_by_slot[slot] = null
	world.call("remove_enemy", slot)
	if e != null and is_instance_valid(e) and e.is_inside_tree() and not e.is_queued_for_deletion():
		_dying.append(e)


static func fog_world(tree: SceneTree) -> Object:
	var b: Node = _instance
	if b == null or not is_instance_valid(b) or not b.is_inside_tree() or b.get_tree() != tree:
		return null
	return b.world


static func target_of(tree: SceneTree, e: Node2D) -> Node2D:
	var b: Node = _instance
	if b == null or not is_instance_valid(b) or not b.is_inside_tree() or b.get_tree() != tree:
		return null
	var slot: Variant = e.get("_ew_slot")
	if slot == null or int(slot) < 0:
		return null
	return b.target_node(int(b.world.call("get_target", int(slot))))


static func set_brush_stealth(tree: SceneTree, ids: PackedInt64Array, reveals: Array) -> void:
	if fog_world(tree) == null:
		return
	_instance._brush_ids = ids
	_instance._brush_reveals = reveals
	_instance._push_stealth()


func _push_stealth() -> void:
	if not world.has_method("set_stealth"):
		return
	var ids: PackedInt64Array = _brush_ids.duplicate()
	var reveals: Array = _brush_reveals.duplicate()
	for wp in _wall_targets:
		if not is_instance_valid(wp) or not is_instance_valid(wp.get("wall")):
			continue
		ids.append(wp.get_instance_id())
		reveals.append(PackedInt64Array((wp.get("wall").get("attackers") as Dictionary).keys()))
	world.call("set_stealth", ids, reveals)


func _sync_wall_stealth() -> void:
	var sig: Array = []
	for wp: Node in _wall_targets:
		var w: Variant = wp.get("wall")
		sig.append(wp.get_instance_id())
		sig.append(int(w.get("attack_rev")) if is_instance_valid(w) else -1)
	if sig == _wall_sig:
		return
	_wall_sig = sig
	_push_stealth()


static func fog_extra_enemies(tree: SceneTree) -> Array:
	var b: Node = _instance
	var out: Array = []
	if b != null and is_instance_valid(b):
		var keep: Array = []
		for e in b._dying:
			if e != null and is_instance_valid(e) and e.is_inside_tree():
				keep.append(e)
		b._dying = keep
		out.append_array(keep)
	for c in tree.get_nodes_in_group("mission_copies"):
		if is_instance_valid(c) and c.is_in_group("enemies"):
			out.append(c)
	return out


func wake(e: Node) -> void:
	_active.append(e)


func schedule_hit(e: Node, delay: float) -> void:
	_hit_nodes.append(e)
	_hit_due.append(_sync_clock + delay)


func _resolve_due_hits() -> void:
	var i: int = 0
	while i < _hit_nodes.size():
		if _hit_due[i] <= _clock + 0.000001:
			var e = _hit_nodes[i]
			_hit_nodes.remove_at(i)
			_hit_due.remove_at(i)
			if e != null and is_instance_valid(e):
				e._ew_resolve_hit()
		else:
			i += 1


func target_node(index: int) -> Node2D:
	if index < 0 or index >= _target_nodes.size():
		return null
	var n = _target_nodes[index]
	return n if is_instance_valid(n) else null


func _physics_process(delta: float) -> void:
	if int(world.call("get_count")) == 0:
		return
	delta = EnemyTime.dt(delta)
	_prev_clock = _clock
	_clock += delta
	_sync_clock = _prev_clock
	var t0: int = Time.get_ticks_usec()
	_refresh_grid()
	_build_targets()
	_build_extra_bodies()
	for e in _active:
		if e != null and is_instance_valid(e) and e._ew_slot >= 0:
			e._ew_push_state()
	var t_pre: int = Time.get_ticks_usec()
	world.call("step", delta)
	var t1: int = Time.get_ticks_usec()
	var ev: PackedInt32Array = world.call("pop_events")
	var j: int = 0
	while j < ev.size():
		var slot: int = ev[j + 1]
		event_counts[ev[j]] += 1
		var e = _by_slot[slot] if slot < _by_slot.size() else null
		if e != null and is_instance_valid(e):
			if ev[j] == E_LOCO:
				e._ew_on_loco(ev[j + 2])
			else:
				e._ew_on_event(ev[j], target_node(ev[j + 2]))
		j += 3
	if not _hit_nodes.is_empty():
		_resolve_due_hits()
	var n: int = _by_slot.size()
	var s: int = _sweep_phase
	while s < n:
		var e = _by_slot[s]
		if e != null and is_instance_valid(e) and not e._ew_awake:
			e._ew_push_state()
			if e._ew_still_active():
				e._ew_wake()
		s += SWEEP_EVERY
	_sweep_phase = (_sweep_phase + 1) % SWEEP_EVERY
	if _clock >= _dorm_next:
		_wake_due()
	var t_loop: int = Time.get_ticks_usec()
	var i: int = 0
	var keep: Array = []
	_step_counter += 1
	var frame: int = _step_counter
	while i < _active.size():
		var e = _active[i]
		i += 1
		if e == null or not is_instance_valid(e) or e._ew_slot < 0:
			continue
		if e._ew_tick_stamp == frame:
			if e._ew_awake and not keep.has(e):
				keep.append(e)
			continue
		e._ew_tick_stamp = frame
		e._ew_tick(delta)
		if e._ew_awake and e._ew_slot >= 0:
			keep.append(e)
	_active = keep
	_sync_clock = _clock
	world.call("end_tick")
	var t2: int = Time.get_ticks_usec()
	last_step_ms = float(world.call("get_last_step_ms"))
	last_view_ms = float(world.call("get_last_view_ms"))
	last_tick_ms = float(t2 - t1) / 1000.0
	last_bridge_ms = float(t2 - t0) / 1000.0
	last_pre_ms = float(t_pre - t0) / 1000.0
	last_events_ms = float(t_loop - t1) / 1000.0
	last_loop_ms = float(t2 - t_loop) / 1000.0


func dormant_add(e: Node, until: float) -> int:
	_dorm_nodes.append(e)
	_dorm_until.append(until)
	if until < _dorm_next:
		_dorm_next = until
	dormant_count = _dorm_nodes.size()
	stat_sleeps += 1
	return dormant_count - 1


func dormant_remove(idx: int) -> void:
	var last: int = _dorm_nodes.size() - 1
	if idx < 0 or idx > last:
		return
	stat_wakes_ext += 1
	if idx < last:
		var moved = _dorm_nodes[last]
		_dorm_nodes[idx] = moved
		_dorm_until[idx] = _dorm_until[last]
		if moved != null and is_instance_valid(moved):
			moved._ew_dorm_idx = idx
	_dorm_nodes.resize(last)
	_dorm_until.resize(last)
	dormant_count = last


func _wake_due() -> void:
	var nxt: float = INF
	var n: int = _dorm_nodes.size()
	var i: int = 0
	while i < n:
		var u: float = _dorm_until[i]
		if u <= _clock:
			var e = _dorm_nodes[i]
			n -= 1
			if i < n:
				var moved = _dorm_nodes[n]
				_dorm_nodes[i] = moved
				_dorm_until[i] = _dorm_until[n]
				if moved != null and is_instance_valid(moved):
					moved._ew_dorm_idx = i
			_dorm_nodes.resize(n)
			_dorm_until.resize(n)
			stat_wakes_due += 1
			if e != null and is_instance_valid(e):
				e._ew_dorm_due(_prev_clock)
			continue
		if u < nxt:
			nxt = u
		i += 1
	_dorm_next = nxt
	dormant_count = n


func reload_grid() -> void:
	_grid_ready = false
	_refresh_grid()


func _refresh_grid() -> void:
	var layer: TileMapLayer = GameManager.get_forest_layer()
	if layer == _grid_layer and _grid_ready:
		return
	_grid_layer = layer
	_grid_ready = true
	if layer == null:
		world.call("set_grid", PackedByteArray(), Vector2i.ZERO, Vector2i.ZERO, 16.0, Vector2.ZERO)
		return
	if EnemyPathingScript._layer != layer or EnemyPathingScript._astar == null:
		EnemyPathingScript._build(layer)
	var blocked: PackedByteArray = EnemyPathingScript._blocked
	var size: Vector2i = EnemyPathingScript._size
	if blocked.size() != size.x * size.y:
		world.call("set_grid", PackedByteArray(), Vector2i.ZERO, Vector2i.ZERO, 16.0, Vector2.ZERO)
		return
	var cw: float = float(layer.tile_set.tile_size.x) * layer.global_scale.x
	var fog_walls: PackedByteArray = EnemyPathingScript._fog_blocked
	if not VisionOccludersScript.WALLS_BLOCK_VISION:
		## Boş dizi C++'ta hareket duvarlarına düşer; aynı boyda SIFIR dizi = görüşü kesen duvar yok (madde 1291).
		fog_walls = PackedByteArray()
		fog_walls.resize(blocked.size())
		fog_walls.fill(0)
	world.call("set_grid", blocked, EnemyPathingScript._origin, size, cw, layer.global_position, fog_walls)
	if world.has_method("set_region_rects"):
		world.call("set_region_rects", DungeonWorldScript.region_rects())


func _build_targets() -> void:
	_target_nodes.clear()
	var pos := PackedVector2Array()
	var kind := PackedInt32Array()
	var targetable := PackedByteArray()
	var ghost := PackedByteArray()
	var body := PackedFloat32Array()
	var zone := PackedFloat32Array()
	var ids := PackedInt64Array()
	var tree := get_tree()
	var local_p: Node = tree.get_first_node_in_group("player")
	if local_p != null and is_instance_valid(local_p):
		var ok: bool = not (local_p.has_method("is_invisible_now") and local_p.is_invisible_now()) \
				and not (local_p.has_method("is_indoors_now") and local_p.is_indoors_now()) \
				and not (local_p.has_method("is_in_merchant_zone_now") and local_p.is_in_merchant_zone_now()) \
				and not (local_p.get("is_dead") == true) 				and not (local_p.get("in_limbo") == true) \
				and not BaseZonesScript.shelters((local_p as Node2D).global_position)
		_add_target(local_p, T_PLAYER, ok, pos, kind, targetable, ghost, body, zone, ids)
	var probe_r: float = -1.0
	var probe_c: Vector2 = Vector2.ZERO
	if local_p != null and is_instance_valid(local_p) and local_p is CollisionObject2D and ((local_p as CollisionObject2D).collision_layer & 2) != 0 			and not (local_p.get("in_limbo") == true):
		var cs: CollisionShape2D = local_p.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs != null and not cs.disabled and cs.shape is CircleShape2D:
			probe_r = (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
			probe_c = cs.global_position
	world.call("set_hit_probe", probe_c, probe_r)
	var net_on: bool = NetworkManager.net_active(self)
	if net_on or tree.has_group(&"gosteri_muttefik"):
		for rp: Node in tree.get_nodes_in_group("remote_players"):
			if not is_instance_valid(rp) or not (net_on or rp.is_in_group(&"gosteri_muttefik")):
				continue
			var ok2: bool = not (rp.get("is_invisible") == true) and not (rp.has_method("is_leap_untargetable") and rp.is_leap_untargetable()) and not (rp.get("is_dead") == true) \
					and not (rp.get("is_downed") == true) and not (rp.get("is_indoors") == true) \
					and not (rp.get("is_in_merchant_zone") == true) and not (rp.get("in_limbo") == true) \
					and not BaseZonesScript.shelters((rp as Node2D).global_position)
			_add_target(rp, T_REMOTE, ok2, pos, kind, targetable, ghost, body, zone, ids)
	for ally: Node in tree.get_nodes_in_group("player_allies"):
		if not is_instance_valid(ally):
			continue
		_add_target(ally, T_ALLY_TAUNT if ally.get("taunt_only") == true else T_ALLY, not (ally.get("is_dead") == true) and ally.get("taunt_closed") != true and not LimboScript.ally_sheltered(ally), pos, kind, targetable, ghost, body, zone, ids)
	_wall_targets = tree.get_nodes_in_group("pembe_wall_targets")
	_sync_wall_stealth()
	for wp: Node in _wall_targets:
		if is_instance_valid(wp):
			_add_target(wp, T_ALLY, not (wp.get("is_dead") == true), pos, kind, targetable, ghost, body, zone, ids)
	var granny: Node2D = GameManager.babaanne_target
	if is_instance_valid(granny) and granny.is_inside_tree():
		_add_target(granny, T_REMOTE, not (granny.get("is_dead") == true), pos, kind, targetable, ghost, body, zone, ids)
	var is_client: bool = NetworkManager.net_active(self) and not NetworkManager.is_host
	if (GameManager.defend_tree_active or is_client) and is_instance_valid(GameManager.defend_tree_ref):
		_add_target(GameManager.defend_tree_ref, T_TREE, true, pos, kind, targetable, ghost, body, zone, ids)
	world.call("set_targets", pos, kind, targetable, ghost, body, zone, ids)
	world.call("set_merchant_zone", GameManager.merchant_zone_active, GameManager.merchant_zone_pos,
			GameManager.MERCHANT_ZONE_RADIUS)
	_push_block_zones()


func _push_block_zones() -> void:
	var z: Vector3 = HouseSiege.live.block_zone() if HouseSiege.live != null and is_instance_valid(HouseSiege.live) else Vector3.ZERO
	if z == _last_block_zone:
		return
	_last_block_zone = z
	if z.z > 0.0:
		world.call("set_block_zones", PackedVector2Array([Vector2(z.x, z.y)]), PackedFloat32Array([z.z]))
	else:
		world.call("set_block_zones", PackedVector2Array(), PackedFloat32Array())


func _build_extra_bodies() -> void:
	var pos := PackedVector2Array()
	var rad := PackedFloat32Array()
	for c: Node in get_tree().get_nodes_in_group("mission_copies"):
		if not is_instance_valid(c) or not c.is_in_group("enemies") or c.get("is_dead") == true or not (c is Node2D):
			continue
		pos.append((c as Node2D).global_position)
		var r: Variant = c.get("_body_radius")
		rad.append(float(r) if r != null else 20.0)
	for b: Node in get_tree().get_nodes_in_group("weapon_stands"):
		if is_instance_valid(b) and b is Node2D and b.has_method("block_center"):
			pos.append(b.call("block_center"))
			rad.append(float(b.get("block_radius")))
	world.call("set_extra_bodies", pos, rad)


func _add_target(n: Node, k: int, ok: bool, pos: PackedVector2Array, kind: PackedInt32Array, targetable: PackedByteArray,
		ghost: PackedByteArray, body: PackedFloat32Array, zone: PackedFloat32Array, ids: PackedInt64Array) -> void:
	_target_nodes.append(n)
	pos.append((n as Node2D).global_position)
	kind.append(k)
	targetable.append(1 if ok else 0)
	var limbo: bool = n.get("in_limbo") == true or n.has_meta(&"limbo_prev_pm")
	var z: float = 0.0
	if (k == T_PLAYER or k == T_REMOTE) and n.get("paladin_zone_active") == true and not (n.get("is_dead") == true):
		z = float(n.get("paladin_zone_radius"))
	var ghost_now: bool = n.has_method("is_ghost_now") and n.is_ghost_now()
	ghost.append(1 if (k != T_TREE and ((limbo and z <= 0.0) or ghost_now)) else 0)
	body.append(PLAYER_BODY_RADIUS)
	zone.append(z)
	ids.append(n.get_instance_id())
