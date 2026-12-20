extends RefCounted


const DropAttraction := preload("res://scripts/drop_attraction.gd")

const KIND_XP := "xp"
const KIND_GOLD := "gold"
const CELL := 56.0
const MERGE_RADIUS := 56.0
const OVERFLOW_RADIUS := 260.0
const XP_MERGE_MAX := 8
const GOLD_MERGE_MAX := 12
const OVERFLOW_MERGE_MAX := 40
const XP_HARD_CAP := 500
static var xp_cap: int = 300
static var gold_cap: int = 200

static var _grids: Dictionary = {KIND_XP: {}, KIND_GOLD: {}}
static var _cells: Dictionary = {}
static var _counts: Dictionary = {KIND_XP: 0, KIND_GOLD: 0}


static func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / CELL), floori(pos.y / CELL))


static func register(kind: String, node: Node2D) -> void:
	var id: int = node.get_instance_id()
	if _cells.has(id):
		return
	var cell: Vector2i = cell_of(node.global_position)
	var grid: Dictionary = _grids[kind]
	if not grid.has(cell):
		grid[cell] = {}
	(grid[cell] as Dictionary)[id] = node
	_cells[id] = [kind, cell]
	_counts[kind] = int(_counts[kind]) + 1


static func unregister(node: Node2D) -> void:
	var id: int = node.get_instance_id()
	if not _cells.has(id):
		return
	var info: Array = _cells[id]
	_cells.erase(id)
	var grid: Dictionary = _grids[info[0]]
	var bucket: Variant = grid.get(info[1])
	if bucket is Dictionary:
		(bucket as Dictionary).erase(id)
		if (bucket as Dictionary).is_empty():
			grid.erase(info[1])
	_counts[info[0]] = maxi(0, int(_counts[info[0]]) - 1)


static func count(kind: String) -> int:
	return int(_counts.get(kind, 0))


static func reset() -> void:
	_grids = {KIND_XP: {}, KIND_GOLD: {}}
	_cells.clear()
	_counts = {KIND_XP: 0, KIND_GOLD: 0}


static func xp_over_cap() -> bool:
	return count(KIND_XP) >= xp_cap


static func gold_over_cap() -> bool:
	return count(KIND_GOLD) >= gold_cap


static func find_target(kind: String, pos: Vector2, tier: int, radius: float, max_merged: int) -> Node2D:
	var grid: Dictionary = _grids[kind]
	if grid.is_empty():
		return null
	var c0: Vector2i = cell_of(pos)
	var span: int = ceili(radius / CELL)
	var r2: float = radius * radius
	var best: Node2D = null
	var best_d: float = INF
	for dx in range(-span, span + 1):
		for dy in range(-span, span + 1):
			var bucket: Variant = grid.get(Vector2i(c0.x + dx, c0.y + dy))
			if bucket == null:
				continue
			for n: Variant in (bucket as Dictionary).values():
				if not is_instance_valid(n):
					continue
				var node: Node2D = n as Node2D
				if not node.has_method("can_merge") or not bool(node.call("can_merge", tier, max_merged)):
					continue
				var d: float = pos.distance_squared_to(node.global_position)
				if d <= r2 and d < best_d:
					best_d = d
					best = node
	return best


static func absorb_xp(pos: Vector2, tier: int, value: float, kill_team: int = -1) -> bool:
	var over: bool = xp_over_cap()
	var target: Node2D = find_target(KIND_XP, pos, tier, OVERFLOW_RADIUS if over else MERGE_RADIUS, OVERFLOW_MERGE_MAX if over else XP_MERGE_MAX)
	if target == null:
		return false
	if int(target.get_meta(&"kill_team", -1)) != kill_team:
		return false
	target.call("merge_in", value)
	return true


static func absorb_gold(pos: Vector2, amount: int) -> bool:
	var over: bool = gold_over_cap()
	var target: Node2D = find_target(KIND_GOLD, pos, -1, OVERFLOW_RADIUS if over else MERGE_RADIUS, OVERFLOW_MERGE_MAX if over else GOLD_MERGE_MAX)
	if target == null:
		return false
	target.call("merge_in", amount)
	return true


static func credit_xp(tree: SceneTree, pos: Vector2, value: float) -> bool:
	var p: Node2D = DropAttraction.nearest_collector(tree, pos)
	if p == null:
		return false
	var v: float = value * (load("res://scripts/xp_orb.gd") as GDScript).call("xp_gain_mult_for", p)
	if NetworkManager.net_active_scene():
		NetworkManager.host_collect_xp(v, int(p.get("peer_id")) if "peer_id" in p else 0)
	else:
		GameManager.add_team_xp(v)
	if p.is_in_group("player") and p.has_method("on_xp_collected_extra"):
		p.on_xp_collected_extra(1)
	return true


static func credit_gold(tree: SceneTree, pos: Vector2, amount: int) -> bool:
	var p: Node2D = DropAttraction.nearest_collector(tree, pos)
	if p == null:
		return false
	if not p.is_in_group("player") and not p.has_method("collect_gold"):
		return false
	if NetworkManager.net_active_scene():
		amount = NetworkManager.host_split_creature_gold(amount, pos, p)
	if p.is_in_group("player"):
		GameManager.gold += amount
	elif amount > 0:
		p.collect_gold(amount)
	return true
