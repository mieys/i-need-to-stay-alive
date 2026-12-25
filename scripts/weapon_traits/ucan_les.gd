extends "res://scripts/enchant_behavior.gd"


const LesFx := preload("res://scripts/fx_ucan_les.gd")
const NORMAL_RADIUS := 16.0
const MIN_WEIGHT := 0.35
const MAX_BODIES := 8
const NET_KILL_MS := 500
const PUSH := 14.0
const STUN := 0.5
const BOUNCE_LOOK := 130.0
const BOUNCE_WAYS := 16
const WALL_STEP := 10.0
const SWEEP_STEP := 10.0

var launches: int = 0
var body_hits: int = 0
var _bodies: Array = []
var _bolts: Dictionary = {}
var _seq: int = 0


func _on_setup() -> void:
	if not GameManager.enemy_died.is_connected(_on_enemy_died):
		GameManager.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	if GameManager.enemy_died.is_connected(_on_enemy_died):
		GameManager.enemy_died.disconnect(_on_enemy_died)


func _is_client() -> bool:
	return NetworkManager.net_active(self) and not NetworkManager.is_host


func hit_extra(t: Node, _dmg: float, _is_primary: bool, proj: Node2D) -> void:
	if proj == null or not is_instance_valid(proj) or not is_instance_valid(t) or not (t is Node2D) or t.get("is_boss") == true:
		return
	var dir: Vector2 = Vector2(proj.get("direction"))
	if t.get("is_dead") == true:
		_launch(t as Node2D, dir)
	elif _is_client():
		_bolts[t.get_instance_id()] = [t, dir, Time.get_ticks_msec() + NET_KILL_MS]


func _on_enemy_died(_pos: Vector2) -> void:
	if _bolts.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	for id in _bolts.keys():
		var rec: Array = _bolts[id]
		if not is_instance_valid(rec[0]) or now > int(rec[2]):
			_bolts.erase(id)
		elif rec[0].get("is_dead") == true:
			_bolts.erase(id)
			var killer: int = int(rec[0].get("last_attacker_peer_id"))
			if killer <= 0 or killer == my_peer():
				_launch.call_deferred(rec[0], rec[1])


static func body_radius(e: Node) -> float:
	var r: Variant = e.get("_body_radius")
	return float(r) if r != null else NORMAL_RADIUS


static func weight(e: Node) -> float:
	return clampf(NORMAL_RADIUS / maxf(1.0, body_radius(e)), MIN_WEIGHT, 1.0)


func clear_distance(from: Vector2, dir: Vector2, dist: float) -> float:
	var d: float = 0.0
	while d < dist:
		var nx: float = minf(dist, d + WALL_STEP)
		if GameManager.is_position_blocked_by_walls(from + dir * nx):
			return d
		d = nx
	return dist


func _launch(e: Node2D, raw_dir: Vector2) -> void:
	if not is_instance_valid(e) or not e.is_inside_tree() or not is_instance_valid(weapon) or not can_act() or _bodies.size() >= MAX_BODIES:
		return
	var dir: Vector2 = raw_dir.normalized() if raw_dir.length() > 0.001 else Vector2.RIGHT
	var from: Vector2 = e.global_position
	var full: float = f("les_dist", 120.0) * weight(e)
	var dist: float = clear_distance(from, dir, full)
	if dist < WALL_STEP:
		return
	_seq += 1
	launches += 1
	var id: String = "%d_%d_%d" % [my_peer(), weapon.get_instance_id(), _seq]
	LesFx.launch(e, id, from, dir, dist)
	_send(from, {"id": id, "net": int(e.get_meta("network_enemy_id", 0)), "dir": dir, "dist": dist})
	_bodies.append({"id": id, "from": from, "dir": dir, "dist": dist, "full": full, "t": 0.0, "at": from, "hits": {}, "left": 1 if flag("les_bounce") else 0})


func _send(pos: Vector2, data: Dictionary) -> void:
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_enchant_fx.rpc("ucan_les", pos, data)


func process_extra(delta: float) -> void:
	if _bodies.is_empty():
		return
	var alive: Array = []
	for b: Dictionary in _bodies:
		b["t"] = float(b["t"]) + delta
		var to: Vector2 = Vector2(b["from"]) + Vector2(b["dir"]) * LesFx.travelled(float(b["t"]), float(b["dist"]))
		_sweep(b, Vector2(b["at"]), to)
		b["at"] = to
		if float(b["t"]) < LesFx.duration(float(b["dist"])) or _bounce(b):
			alive.append(b)
	_bodies = alive


func _sweep(b: Dictionary, from: Vector2, to: Vector2) -> void:
	var steps: int = maxi(1, int(ceilf(from.distance_to(to) / SWEEP_STEP)))
	for i in range(1, steps + 1):
		_strike(b, from.lerp(to, float(i) / float(steps)))


func _strike(b: Dictionary, at: Vector2) -> void:
	var width: float = f("les_width", 13.0)
	var hits: Dictionary = b["hits"]
	var dir: Vector2 = b["dir"]
	for e in enemies_near(at, width + 24.0):
		var id: int = e.get_instance_id()
		if hits.has(id) or not is_enemy(e):
			continue
		var gap: Vector2 = (e as Node2D).global_position - at
		if gap.length() > width + clampf(body_radius(e) * 0.45, 5.0, 20.0):
			continue
		hits[id] = true
		body_hits += 1
		hit(e, ap() * f("les_ap", 0.6))
		if not is_enemy(e):
			continue
		var side: float = 1.0 if dir.cross(gap) >= 0.0 else -1.0
		el(e, "knock", {"dir": (dir + dir.orthogonal() * -side * 0.6).normalized(), "dist": PUSH * weight(e), "quiet": true})
		if f("les_stun") > 0.0:
			el(e, "stun", {"dur": f("les_stun")})


func bounce_dir(at: Vector2) -> Vector2:
	var near: Array = enemies_near(at, BOUNCE_LOOK)
	var best: Vector2 = Vector2.ZERO
	var most: int = 0
	for i in BOUNCE_WAYS:
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(BOUNCE_WAYS))
		var c: int = 0
		for e in near:
			var r: Vector2 = (e as Node2D).global_position - at
			if r.dot(d) > 0.0 and absf(r.cross(d)) < 24.0:
				c += 1
		if c > most:
			most = c
			best = d
	return best


func _bounce(b: Dictionary) -> bool:
	if int(b["left"]) <= 0:
		return false
	b["left"] = int(b["left"]) - 1
	var at: Vector2 = b["at"]
	var dir: Vector2 = bounce_dir(at)
	if dir == Vector2.ZERO:
		return false
	var dist: float = clear_distance(at, dir, float(b["full"]))
	if dist < WALL_STEP:
		return false
	b["from"] = at
	b["dir"] = dir
	b["dist"] = dist
	b["t"] = 0.0
	b["hits"] = {}
	for n in get_tree().get_nodes_in_group(LesFx.GROUP):
		if str(n.get("key")) == str(b["id"]):
			n.call("hop", at, dir, dist)
			break
	_send(at, {"id": b["id"], "hop": true, "dir": dir, "dist": dist})
	return true
