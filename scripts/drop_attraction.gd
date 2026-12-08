extends Node


static var _cache_frame: int = -1
static var _nodes: Array[Node2D] = []
static var _positions: PackedVector2Array = PackedVector2Array()
static var _ranges: PackedFloat32Array = PackedFloat32Array()
static var _xp_ranges: PackedFloat32Array = PackedFloat32Array()
static var _peer_ids: PackedInt32Array = PackedInt32Array()
static var _alive: Array[bool] = []
static var _ghost: Array[bool] = []
static var _local_index: int = -1
static var _local_peer_id: int = 0

const DEFAULT_PICKUP_RANGE := 60.0
const WAKE_MARGIN := 64.0
const WAKE_CHECK_SPREAD := 3

static func place_on_ground(drop: Node) -> void:
	if drop == null or not is_instance_valid(drop) or not drop.is_inside_tree():
		return
	preload("res://scripts/enemy_abilities.gd").place_on_ground(drop.get_tree(), drop)
	preload("res://scripts/drop_shore_drift.gd").watch(drop as Node2D)


static var _sleeping: Array = []
static var _wake_cursor: int = 0
static var _ticker: Node = null
static var last_query_far: bool = false


static func _refresh(tree: SceneTree) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame == _cache_frame:
		return
	_cache_frame = frame
	_nodes.clear()
	_positions.clear()
	_ranges.clear()
	_xp_ranges.clear()
	_peer_ids.clear()
	_alive.clear()
	_ghost.clear()
	_local_index = -1
	var local_player: Node2D = tree.get_first_node_in_group("player") as Node2D
	var mp: bool = NetworkManager.is_multiplayer_active
	var mp_api: MultiplayerAPI = tree.root.multiplayer
	_local_peer_id = mp_api.get_unique_id() if (mp and mp_api.has_multiplayer_peer()) else 0
	if local_player and is_instance_valid(local_player):
		_local_index = 0
		_push(local_player, _local_peer_id)
	if not mp:
		return
	for rp: Node in tree.get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp is Node2D:
			_push(rp as Node2D, int(rp.get("peer_id")) if "peer_id" in rp else -1)


static func _push(n: Node2D, peer_id: int) -> void:
	_nodes.append(n)
	_positions.append(n.global_position)
	var r: float = float(n.call("get_pickup_range")) if n.has_method("get_pickup_range") else DEFAULT_PICKUP_RANGE
	_ranges.append(r)
	_xp_ranges.append(maxf(r, float(n.call("get_xp_pickup_range"))) if n.has_method("get_xp_pickup_range") else r)
	_peer_ids.append(peer_id)
	_alive.append(n.get("is_dead") != true)
	_ghost.append(n.has_method("is_hadime_ghost") and bool(n.call("is_hadime_ghost")))


static func _target_index(pos: Vector2, is_magnetized: bool, magnet_target_peer_id: int) -> int:
	var local_ok: bool = _local_index >= 0 and not _ghost[_local_index]
	if not NetworkManager.is_multiplayer_active:
		return _local_index if local_ok else -1
	if is_magnetized and magnet_target_peer_id >= 0:
		if magnet_target_peer_id == _local_peer_id:
			if local_ok and _alive[_local_index]:
				return _local_index
		else:
			for i in range(_nodes.size()):
				if i != _local_index and _alive[i] and not _ghost[i] and _peer_ids[i] == magnet_target_peer_id:
					return i
	var best: int = _local_index if local_ok else -1
	var best_d: float = INF
	if local_ok:
		best_d = pos.distance_squared_to(_positions[_local_index])
	for i in range(_nodes.size()):
		if i == _local_index or not _alive[i] or _ghost[i]:
			continue
		var d: float = pos.distance_squared_to(_positions[i])
		if d < best_d:
			best_d = d
			best = i
	return best


static func attraction_target(drop: Node2D, is_magnetized: bool, magnet_target_peer_id: int, xp: bool = false) -> Node2D:
	_refresh(drop.get_tree())
	last_query_far = false
	var pos: Vector2 = drop.global_position
	var idx: int = _target_index(pos, is_magnetized, magnet_target_peer_id)
	if idx < 0:
		last_query_far = not is_magnetized
		return null
	var n: Node2D = _nodes[idx]
	if not is_instance_valid(n):
		return null
	if is_magnetized:
		return n
	var r: float = _xp_ranges[idx] if xp else _ranges[idx]
	var d2: float = pos.distance_squared_to(_positions[idx])
	if d2 <= r * r:
		return n
	last_query_far = not _near_any_player(pos)
	return null


static func _near_any_player(pos: Vector2) -> bool:
	for i in range(_nodes.size()):
		if _ghost[i]:
			continue
		var r: float = _xp_ranges[i] + WAKE_MARGIN
		if pos.distance_squared_to(_positions[i]) <= r * r:
			return true
	return false


static func put_to_sleep(drop: Node2D) -> void:
	drop.set_physics_process(false)
	_sleeping.append(drop)
	if _ticker == null or not is_instance_valid(_ticker):
		var script: GDScript = load("res://scripts/drop_attraction.gd")
		_ticker = script.new()
		_ticker.name = "DropSleepTicker"
		drop.get_tree().root.add_child.call_deferred(_ticker)


static func wake(drop: Node2D) -> void:
	drop.set_physics_process(true)
	set_visual_awake(drop, true)


static func set_visual_awake(drop: Node2D, awake: bool) -> void:
	if not is_instance_valid(drop) or bool(drop.get("visual_asleep")) == (not awake):
		return
	drop.set("visual_asleep", not awake)
	drop.set_process(awake)
	var spr: AnimatedSprite2D = drop.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if spr != null:
		if awake:
			spr.play()
		else:
			spr.pause()
	var shadow: Node = drop.get_node_or_null("DropShadow")
	if shadow != null and (not awake or shadow.get("_root_bob") == true):
		shadow.set_process(awake)


static func _on_screen(drop: Node2D, view: Rect2) -> bool:
	return drop.is_visible_in_tree() and view.has_point(drop.global_position)


static func nearest_collector(tree: SceneTree, pos: Vector2) -> Node2D:
	_refresh(tree)
	var idx: int = _target_index(pos, false, -1)
	if idx < 0 or not _alive[idx]:
		return null
	var n: Node2D = _nodes[idx]
	return n if is_instance_valid(n) else null


func _physics_process(_delta: float) -> void:
	var n: int = _sleeping.size()
	if n == 0:
		return
	_refresh(get_tree())
	var vp: Viewport = get_viewport()
	var view: Rect2 = (vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()).grow(96.0)
	var budget: int = int(ceil(float(n) / float(WAKE_CHECK_SPREAD)))
	if _wake_cursor >= n:
		_wake_cursor = 0
	var i: int = _wake_cursor
	while budget > 0 and not _sleeping.is_empty():
		if i >= _sleeping.size():
			i = 0
		budget -= 1
		var d: Variant = _sleeping[i]
		var drop_out: bool = not is_instance_valid(d) or (d as Node2D).is_queued_for_deletion() or (d as Node2D).is_physics_processing()
		if not drop_out and ((d as Node2D).get("is_magnetized") == true or _near_any_player((d as Node2D).global_position)):
			(d as Node2D).set_physics_process(true)
			set_visual_awake(d as Node2D, true)
			drop_out = true
		if drop_out:
			_sleeping[i] = _sleeping[_sleeping.size() - 1]
			_sleeping.pop_back()
		else:
			set_visual_awake(d as Node2D, _on_screen(d as Node2D, view))
			i += 1
	_wake_cursor = i
