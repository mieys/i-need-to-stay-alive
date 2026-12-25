extends Node2D

const SPAWN_X := Vector2(420.0, 470.0)
const SPAWN_Y := Vector2(176.0, 258.0)
const RESPAWN_SEC := 1.2
const VIEW := Rect2(150.0, 112.0, 350.0, 176.0)
const OUT_SEC := 1.5
const TIER := 1
const FADE_SEC := 0.3

signal fell(pos: Vector2)

var want: Dictionary = {}
var hp_mult: float = 1.0
var paused: bool = false
var staged: bool = false

var _live: Array = []
var _pending: Array = []
var _out_t: Dictionary = {}
var _started: bool = false


func _physics_process(delta: float) -> void:
	if staged:
		_watch_staged()
		return
	if not _started:
		_started = true
		var i: int = 0
		for kind: String in want:
			for _n in range(int(want[kind]) - _live_count(kind)):
				_spawn(kind, i)
				i += 1
		return
	for k in range(_live.size() - 1, -1, -1):
		var rec: Dictionary = _live[k]
		var e: Variant = rec["node"]
		if not is_instance_valid(e) or bool((e as Node).get("is_dead")):
			_live.remove_at(k)
			_pending.append({"kind": rec["kind"], "t": RESPAWN_SEC})
			continue
		var pos: Vector2 = (e as Node2D).global_position
		if VIEW.has_point(pos):
			_out_t.erase(e)
		else:
			_out_t[e] = float(_out_t.get(e, 0.0)) + delta
			if float(_out_t[e]) > OUT_SEC and pos.x < SPAWN_X.x:
				_out_t.erase(e)
				(e as Node).call("dismiss_without_reward")
	for k in range(_pending.size() - 1, -1, -1):
		_pending[k]["t"] = float(_pending[k]["t"]) - delta
		if float(_pending[k]["t"]) <= 0.0 and not paused:
			var kind: String = _pending[k]["kind"]
			_pending.remove_at(k)
			_spawn(kind, randi() % 4)


func _watch_staged() -> void:
	for k in range(_live.size() - 1, -1, -1):
		var e: Variant = _live[k]["node"]
		if not is_instance_valid(e):
			_live.remove_at(k)
		elif bool((e as Node).get("is_dead")):
			_live.remove_at(k)
			fell.emit((e as Node2D).global_position)


func restage(plan: Array, origin: Vector2, hpm: float, dmg: float = 1.0) -> void:
	staged = true
	hp_mult = hpm
	for rec: Dictionary in _live:
		var old: Variant = rec["node"]
		if is_instance_valid(old) and not bool((old as Node).get("is_dead")):
			(old as Node2D).visible = false
			(old as Node).call("dismiss_without_reward")
	_live.clear()
	for row: Array in plan:
		var e: Node2D = _spawn_at(str(row[0]), origin + (row[1] as Vector2), float(row[2]) if row.size() > 2 else 1.0)
		if e == null:
			continue
		if row.size() > 3:
			e.set("health", float(e.get("max_health")) * float(row[3]))
		e.set("contact_damage", float(e.get("contact_damage")) * dmg)
		e.modulate.a = 0.0
		e.create_tween().tween_property(e, "modulate:a", 1.0, FADE_SEC)


func _spawn(kind: String, idx: int) -> void:
	var at := Vector2(lerpf(SPAWN_X.x, SPAWN_X.y, randf()) + float(idx % 3) * 8.0,
			lerpf(SPAWN_Y.x, SPAWN_Y.y, (float(idx % 5) + randf() * 0.6) / 5.0))
	_spawn_at(kind, at)


func _spawn_at(kind: String, at: Vector2, hp_k: float = 1.0) -> Node2D:
	if not is_inside_tree():
		return null
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner == null:
		return null
	var e: Node2D = spawner.call("spawn_one", kind, at, TIER) as Node2D
	if e == null:
		return null
	e.set_meta(&"gosteri", true)
	var rec := {"node": e, "kind": kind, "hp": float(e.get("max_health")) * hp_k}
	_fill_health(rec)
	_live.append(rec)
	return e


func _fill_health(rec: Dictionary) -> void:
	var mh: float = float(rec["hp"]) * hp_mult
	(rec["node"] as Node).set("max_health", mh)
	(rec["node"] as Node).set("health", mh)


func refill() -> void:
	for rec: Dictionary in _live:
		if is_instance_valid(rec["node"]) and not bool((rec["node"] as Node).get("is_dead")):
			_fill_health(rec)


func _live_count(kind: String) -> int:
	var n: int = 0
	for rec: Dictionary in _live:
		if str(rec["kind"]) == kind:
			n += 1
	return n


func set_scene(w: Dictionary, hpm: float) -> void:
	if str(w) == str(want) and is_equal_approx(hpm, hp_mult):
		return
	want = w.duplicate()
	hp_mult = hpm
	var old: Array = _live
	_live = []
	for rec: Dictionary in old:
		var e: Variant = rec["node"]
		if not is_instance_valid(e) or bool((e as Node).get("is_dead")):
			continue
		if _live_count(str(rec["kind"])) < int(want.get(rec["kind"], 0)):
			_fill_health(rec)
			_live.append(rec)
		else:
			(e as Node).call("dismiss_without_reward")
	_pending.clear()
	_out_t.clear()
	_started = false


func live() -> Array:
	var out: Array = []
	for rec: Dictionary in _live:
		var e: Variant = rec["node"]
		if is_instance_valid(e) and not bool((e as Node).get("is_dead")):
			out.append(e)
	return out


func nearest(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var bd: float = INF
	for e: Node2D in live():
		var d: float = e.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = e
	return best


func nearest_dist(pos: Vector2) -> float:
	var e: Node2D = nearest(pos)
	return e.global_position.distance_to(pos) if e != null else INF
