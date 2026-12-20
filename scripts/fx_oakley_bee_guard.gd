extends Node2D
class_name OakleyBeeGuard

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


const TEXEL := 1.212
const BEE_FRAMES := preload("res://assets/fx/oakley/bee_tiny_frames.tres")
const BURST_FRAMES := preload("res://assets/fx/oakley/bee_swarm_burst_frames.tres")
const BUZZ_PATH := "res://assets/audio/oakley/oakley_q.mp3"
const BUZZ_GAP := 0.8
const BUZZ_DB := -8.0
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")

const DURATION := 10.0
const BEE_COUNT := 14
const GUARD_RADIUS := 130.0
const STING_INTERVAL := 1.0
const KNOCKBACK_DISTANCE := 70.0
const DAMAGE_RATIO_PER_STACK := 0.20
const LEAVE_TIME := 0.5
const FEET := Vector2(0.0, 30.0)
const ORBIT_CENTER := Vector2(0.0, 12.0)
const ORBIT_RX_MIN := 58.0
const ORBIT_RX_MAX := 118.0
const ORBIT_FLATTEN := 0.5
const BURST_OFFSET := Vector2(0.0, -8.0 - 2.0 * TEXEL)
const CHARGE_BEES := 3
const CHARGE_MIN_BEES := 2
const GATHER_TIME := 0.14
const DASH_TIME := 0.13
const RETURN_TIME := 0.34
const RALLY_T := 0.3
const CLUSTER_R := 3.5
const HIT_LIFT := Vector2(0.0, -8.0)
const ST_ORBIT := 0
const ST_CHARGE := 1
const ST_RETURN := 2

var _host: Node2D = null
var _authority: bool = false
var _damage_bonus: float = 0.0
var _t: float = 0.0
var _leave_t: float = -1.0
var _bees: Array = []
var _recent: Dictionary = {}
var _charges: Array = []
var _sfx: AudioStreamPlayer2D = null

var duration: float = DURATION
var range_mult: float = 1.0
var sting_interval: float = STING_INTERVAL
var flower_dust: bool = false
var plague: bool = false
const FLOWER_DUST_CHANCE := 0.10
const FLOWER_DUST_MAX := 3
const FLOWER_DUST_POLL := 0.1
var dust_chance: float = FLOWER_DUST_CHANCE
var _stung: Dictionary = {}
var _dust_poll: float = 0.0
var _flowers_dropped: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_host = get_parent() as Node2D
	_authority = _host != null and _host.is_in_group("player")
	if _authority and "damage_bonus" in _host:
		_damage_bonus = float(_host.get("damage_bonus"))
	var burst := AnimatedSprite2D.new()
	burst.sprite_frames = BURST_FRAMES
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.scale = Vector2.ONE * TEXEL
	burst.position = BURST_OFFSET
	burst.z_index = 3
	add_child(burst)
	burst.animation_finished.connect(burst.queue_free)
	burst.play(&"burst")
	for i in range(BEE_COUNT):
		var node := AnimatedSprite2D.new()
		node.sprite_frames = BEE_FRAMES
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.scale = Vector2.ONE * TEXEL
		node.z_index = 3
		add_child(node)
		node.play(&"fly")
		node.frame = i % 4
		var layer: float = float(i % 4) / 3.0
		_bees.append({
			"node": node,
			"phase": TAU * float(i) / float(BEE_COUNT),
			"speed": (0.9 + 0.35 * float((i * 7) % 5) / 4.0) * (1.0 if i % 2 == 0 else -1.0),
			"radius": lerpf(ORBIT_RX_MIN, ORBIT_RX_MAX, layer) * range_mult,
			"wob": 0.6 + 0.15 * float(i % 4),
			"st": ST_ORBIT,
			"rk": 0.0,
			"rfrom": ORBIT_CENTER,
		})
		node.position = ORBIT_CENTER
	var stream: AudioStream = load(BUZZ_PATH) as AudioStream if ResourceLoader.exists(BUZZ_PATH) else null
	if stream != null:
		_sfx = AudioStreamPlayer2D.new()
		_sfx.stream = stream
		_sfx.volume_db = BUZZ_DB
		_sfx.max_distance = 900.0
		add_child(_sfx)
		_sfx.finished.connect(func() -> void:
			get_tree().create_timer(BUZZ_GAP).timeout.connect(func() -> void:
				if is_instance_valid(self) and _leave_t < 0.0 and is_instance_valid(_sfx):
					_sfx.play()))
		_sfx.play()


func _orbit_pos(b: Dictionary) -> Vector2:
	var a: float = float(b["phase"]) + float(b["speed"]) * _t
	var r: float = float(b["radius"]) * (1.0 + 0.08 * sin(_t * 2.3 + float(b["phase"]) * 2.0))
	var bob: float = sin(_t * 9.0 + float(b["phase"]) * 3.0) * float(b["wob"]) * 2.0
	var open: float = clampf(_t / 0.55, 0.0, 1.0)
	open = 1.0 - pow(1.0 - open, 3.0)
	return ORBIT_CENTER + Vector2(cos(a) * r, sin(a) * r * ORBIT_FLATTEN + bob) * open


func _process(delta: float) -> void:
	_t += delta
	var host_down: bool = _host == null or not is_instance_valid(_host) or _host.get("is_dead") == true
	if _leave_t < 0.0 and (_t >= duration or host_down):
		_leave_t = 0.0
	if _leave_t >= 0.0:
		_process_leave(delta)
		return
	if _authority:
		_authority_area(delta)
		if flower_dust:
			_poll_poisoned_deaths(delta)
	_tick_bees(delta)


func _tick_bees(delta: float) -> void:
	var prev: Array = []
	prev.resize(_bees.size())
	for i in range(_bees.size()):
		prev[i] = (_bees[i]["node"] as Node2D).position
	_tick_charges(delta)
	for i in range(_bees.size()):
		var b: Dictionary = _bees[i]
		var node: AnimatedSprite2D = b["node"]
		var st: int = int(b["st"])
		if st == ST_ORBIT:
			node.position = _orbit_pos(b)
		elif st == ST_RETURN:
			b["rk"] = float(b["rk"]) + delta
			var u: float = clampf(float(b["rk"]) / RETURN_TIME, 0.0, 1.0)
			u = 1.0 - pow(1.0 - u, 3.0)
			node.position = Vector2(b["rfrom"]).lerp(_orbit_pos(b), u)
			if u >= 1.0:
				b["st"] = ST_ORBIT
		var dx: float = node.position.x - Vector2(prev[i]).x
		if absf(dx) > 0.05:
			node.flip_h = dx < 0.0


func _authority_area(delta: float) -> void:
	for id in _recent.keys():
		_recent[id] = float(_recent[id]) - delta
		if float(_recent[id]) <= 0.0:
			_recent.erase(id)
	var free: Array = _free_bees()
	if free.size() < CHARGE_MIN_BEES:
		return
	var feet: Vector2 = global_position + FEET
	var radius: float = GUARD_RADIUS * range_mult
	for e in EnemyQueryScript.candidates(get_tree(), feet, radius + 1.0):
		if free.size() < CHARGE_MIN_BEES:
			break
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		var id: int = e.get_instance_id()
		if _recent.has(id) or _is_charge_target(e):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		if epos.distance_to(feet) > radius:
			continue
		if not VisionFogScript.can_target(e):
			continue
		_recent[id] = sting_interval
		var picked: PackedInt32Array = _pick_bees(free, to_local(epos + HIT_LIFT))
		_start_charge(e, picked, epos)
		if NetworkManager.net_active(self):
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_bee_charge", epos,
					{"b": picked, "e": int((e as Node).get_meta("network_enemy_id", 0))})


func remote_charge(bee_idx: PackedInt32Array, enemy: Node, wpos: Vector2) -> void:
	if _authority or _leave_t >= 0.0:
		return
	var picked := PackedInt32Array()
	for i in bee_idx:
		if i >= 0 and i < _bees.size() and int(_bees[i]["st"]) != ST_CHARGE:
			picked.append(i)
	if picked.is_empty():
		return
	_start_charge(enemy, picked, wpos)


func _free_bees() -> Array:
	var out: Array = []
	for i in range(_bees.size()):
		if int(_bees[i]["st"]) != ST_CHARGE:
			out.append(i)
	return out


func _is_charge_target(e: Object) -> bool:
	for c in _charges:
		if c["enemy"] == e:
			return true
	return false


func _pick_bees(free: Array, target_local: Vector2) -> PackedInt32Array:
	free.sort_custom(func(a: int, b: int) -> bool:
		return (_bees[a]["node"] as Node2D).position.distance_squared_to(target_local) \
				< (_bees[b]["node"] as Node2D).position.distance_squared_to(target_local))
	var out := PackedInt32Array()
	while out.size() < CHARGE_BEES and not free.is_empty():
		out.append(int(free.pop_front()))
	return out


func _start_charge(enemy: Node, picked: PackedInt32Array, wpos: Vector2) -> void:
	var from: Array = []
	var mid := Vector2.ZERO
	for i in picked:
		var p: Vector2 = (_bees[i]["node"] as Node2D).position
		from.append(p)
		mid += p
		_bees[i]["st"] = ST_CHARGE
	mid /= float(picked.size())
	_charges.append({
		"enemy": enemy if is_instance_valid(enemy) else null,
		"bees": picked,
		"from": from,
		"k": 0.0,
		"rally": mid.lerp(to_local(wpos + HIT_LIFT), RALLY_T),
		"wpos": wpos,
	})


func _tick_charges(delta: float) -> void:
	var i: int = 0
	while i < _charges.size():
		var c: Dictionary = _charges[i]
		c["k"] = float(c["k"]) + delta
		var e: Variant = c["enemy"]
		if e != null and is_instance_valid(e) and (e as Node).get("is_dead") != true:
			c["wpos"] = (e as Node2D).global_position
		var k: float = float(c["k"])
		var bees: PackedInt32Array = c["bees"]
		var tgt: Vector2 = to_local(Vector2(c["wpos"]) + HIT_LIFT)
		var rally: Vector2 = c["rally"]
		if k >= GATHER_TIME + DASH_TIME:
			if _authority:
				_bee_impact(e)
			for j in range(bees.size()):
				var b: Dictionary = _bees[bees[j]]
				b["st"] = ST_RETURN
				b["rk"] = 0.0
				b["rfrom"] = tgt + _cluster_off(j, bees.size()) * 2.5
				(b["node"] as Node2D).position = b["rfrom"]
			_charges.remove_at(i)
			continue
		for j in range(bees.size()):
			var node: Node2D = _bees[bees[j]]["node"]
			var off: Vector2 = _cluster_off(j, bees.size())
			if k < GATHER_TIME:
				var u: float = k / GATHER_TIME
				u = 1.0 - pow(1.0 - u, 2.0)
				node.position = Vector2(c["from"][j]).lerp(rally + off, u)
			else:
				var v: float = (k - GATHER_TIME) / DASH_TIME
				node.position = (rally + off).lerp(tgt + off * 0.4, v * v)
		i += 1


func _cluster_off(j: int, n: int) -> Vector2:
	var a: float = TAU * float(j) / float(maxi(n, 1)) + _t * 7.0
	return Vector2(cos(a), sin(a) * 0.7) * CLUSTER_R


func _bee_impact(e: Variant) -> void:
	if e == null or not is_instance_valid(e) or (e as Node).get("is_dead") == true:
		return
	var epos: Vector2 = (e as Node2D).global_position
	var feet: Vector2 = global_position + FEET
	if e.has_method("apply_bee_poison"):
		e.call("apply_bee_poison", (_damage_bonus * DAMAGE_RATIO_PER_STACK) / 4.0, plague)
		if flower_dust:
			_stung[(e as Object).get_instance_id()] = {"node": e, "pos": epos, "until": _t + 4.0}
	if e.has_method("apply_knockback_distance") and (e as Node).get("is_boss") != true:
		var away: Vector2 = epos - feet
		e.call("apply_knockback_distance", away if away.length() > 0.01 else Vector2.RIGHT, KNOCKBACK_DISTANCE)


func _poll_poisoned_deaths(delta: float) -> void:
	_dust_poll -= delta
	if _dust_poll > 0.0 or _stung.is_empty():
		return
	_dust_poll = FLOWER_DUST_POLL
	for id in _stung.keys():
		var rec: Dictionary = _stung[id]
		var n: Variant = rec["node"]
		if is_instance_valid(n) and (n as Node).get("is_dead") != true:
			rec["pos"] = (n as Node2D).global_position
			if _t >= float(rec["until"]):
				_stung.erase(id)
			continue
		_stung.erase(id)
		if _t <= float(rec["until"]) + FLOWER_DUST_POLL:
			_on_poisoned_death(Vector2(rec["pos"]))


func _on_poisoned_death(at: Vector2) -> void:
	if _flowers_dropped >= FLOWER_DUST_MAX or randf() > dust_chance:
		return
	if not is_instance_valid(_host) or _host.get("is_dead") == true or not _host.has_method("_spawn_oakley_flower_at"):
		return
	if GameManager.is_position_blocked_by_walls(at):
		return
	_flowers_dropped += 1
	_host.call("_spawn_oakley_flower_at", at, _host.global_position)


func _process_leave(delta: float) -> void:
	_leave_t += delta
	var k: float = clampf(_leave_t / LEAVE_TIME, 0.0, 1.0)
	if _authority and flower_dust:
		_poll_poisoned_deaths(delta)
	if k < 1.0:
		for b in _bees:
			var node: Node2D = b["node"]
			var dir: Vector2 = (node.position - ORBIT_CENTER)
			dir = dir.normalized() if dir.length() > 0.5 else Vector2.RIGHT.rotated(float(b["phase"]))
			node.position += (dir * 90.0 + Vector2(0.0, -40.0)) * delta
	modulate.a = 1.0 - k
	if is_instance_valid(_sfx):
		_sfx.volume_db = BUZZ_DB - 40.0 * k
	if k >= 1.0:
		if _authority and flower_dust and not _stung.is_empty() and _leave_t < LEAVE_TIME + 4.5:
			return
		queue_free()
