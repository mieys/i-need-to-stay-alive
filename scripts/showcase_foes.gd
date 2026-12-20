extends Node2D

const SPAWN_X := Vector2(420.0, 470.0)
const SPAWN_Y := Vector2(176.0, 258.0)
const RESPAWN_SEC := 1.2
const VIEW := Rect2(150.0, 112.0, 350.0, 176.0)
const OUT_SEC := 1.5
const TIER := 1

var want: Dictionary = {}
var hp_mult: float = 1.0
var paused: bool = false

var _live: Array = []
var _pending: Array = []
var _out_t: Dictionary = {}
var _started: bool = false


func _physics_process(delta: float) -> void:
	if not _started:
		_started = true
		var i: int = 0
		for kind: String in want:
			for _n in range(int(want[kind])):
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


func _spawn(kind: String, idx: int) -> void:
	if not is_inside_tree():
		return
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner == null:
		return
	var at := Vector2(lerpf(SPAWN_X.x, SPAWN_X.y, randf()) + float(idx % 3) * 8.0,
			lerpf(SPAWN_Y.x, SPAWN_Y.y, (float(idx % 5) + randf() * 0.6) / 5.0))
	var e: Node2D = spawner.call("spawn_one", kind, at, TIER) as Node2D
	if e == null:
		return
	e.set_meta(&"gosteri", true)
	var mh: float = float(e.get("max_health")) * hp_mult
	e.set("max_health", mh)
	e.set("health", mh)
	_live.append({"node": e, "kind": kind})


func set_scene(w: Dictionary, hpm: float) -> void:
	if str(w) == str(want) and is_equal_approx(hpm, hp_mult):
		return
	for rec: Dictionary in _live:
		var e: Variant = rec["node"]
		if is_instance_valid(e) and not bool((e as Node).get("is_dead")):
			(e as Node).call("dismiss_without_reward")
	_live.clear()
	_pending.clear()
	_out_t.clear()
	want = w.duplicate()
	hp_mult = hpm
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
