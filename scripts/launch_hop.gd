extends Node


const PUSH_DECAY := 11.0
const HOLD := 0.08
const MAX_HOP := 24.0
const MAX_PUSH := 60.0
const META_BASE := &"launch_offset_y"

static var _inst: Node = null

var _hops: Dictionary = {}


static func air_time(hop: float) -> float:
	return 0.1 + hop * 0.028


static func start(e: Node2D, dir: Vector2, push: float, hop: float, drives: bool) -> void:
	if not is_instance_valid(e) or not e.is_inside_tree():
		return
	if _inst == null or not is_instance_valid(_inst) or _inst.is_queued_for_deletion() or not _inst.is_inside_tree():
		_inst = (load("res://scripts/launch_hop.gd") as GDScript).new()
		_inst.name = "LaunchHops"
		e.get_tree().root.add_child(_inst)
	_inst.call("_add", e, dir, clampf(push, 0.0, MAX_PUSH), clampf(hop, 0.0, MAX_HOP), drives)


static func airborne(e: Node) -> bool:
	return is_instance_valid(e) and _inst != null and is_instance_valid(_inst) and (_inst.get("_hops") as Dictionary).has(e.get_instance_id())


static func height_of(e: Node) -> float:
	return float((_inst.get("_hops") as Dictionary)[e.get_instance_id()]["y"]) if airborne(e) else 0.0


func _sprite_of(e: Node2D) -> Node2D:
	for p: String in ["frame_sprite", "anim_sprite"]:
		var v: Variant = e.get(p)
		if v is Node2D and is_instance_valid(v):
			return v as Node2D
	return null


func _add(e: Node2D, dir: Vector2, push: float, hop: float, drives: bool) -> void:
	var id: int = e.get_instance_id()
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var x: Dictionary = _hops.get(id, {})
	if not x.is_empty():
		if not drives and float(x["t"]) < 0.12:
			return
		x["dir"] = d
		x["left"] = minf(float(x["left"]) * 0.5 + push, MAX_PUSH)
		x["y0"] = x["y"]
		x["hop"] = hop
		x["air"] = air_time(hop)
		x["t"] = 0.0
		return
	var sp: Node2D = _sprite_of(e)
	if sp != null and not sp.has_meta(META_BASE):
		sp.set_meta(META_BASE, (sp.get("offset") as Vector2).y)
	_hops[id] = {"e": e, "sp": sp, "dir": d, "left": push, "hop": hop, "air": air_time(hop), "t": 0.0, "y": 0.0, "y0": 0.0, "drives": drives}


func _physics_process(delta: float) -> void:
	for id: int in _hops:
		var x: Dictionary = _hops[id]
		var ev: Variant = x["e"]
		if not bool(x["drives"]) or not is_instance_valid(ev) or (ev as Node).get("is_dead") == true:
			continue
		var e: Node2D = ev as Node2D
		var step: float = float(x["left"]) * (1.0 - exp(-delta * PUSH_DECAY))
		x["left"] = float(x["left"]) - step
		var to: Vector2 = e.global_position + (x["dir"] as Vector2) * step
		if GameManager.is_position_blocked_by_walls(to):
			x["left"] = 0.0
			to = e.global_position
		e.call("carry_to", to, HOLD)


func _process(delta: float) -> void:
	for id: int in _hops.keys():
		var x: Dictionary = _hops[id]
		if not is_instance_valid(x["e"]):
			_hops.erase(id)
			continue
		x["t"] = float(x["t"]) + delta
		var u: float = clampf(float(x["t"]) / float(x["air"]), 0.0, 1.0)
		x["y"] = 4.0 * float(x["hop"]) * u * (1.0 - u) + float(x["y0"]) * (1.0 - u)
		_lift(x["sp"], float(x["y"]))
		if u >= 1.0:
			_hops.erase(id)


func _lift(v: Variant, y: float) -> void:
	if v == null or not is_instance_valid(v):
		return
	var sp: Node2D = v as Node2D
	var off: Vector2 = sp.get("offset")
	off.y = float(sp.get_meta(META_BASE, 0.0)) - y / maxf(0.01, absf(sp.global_scale.y))
	sp.set("offset", off)
