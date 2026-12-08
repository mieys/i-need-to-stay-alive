extends Node2D


const GROUP := &"night_glow"

var color: Color = Color(1.0, 0.8, 0.5)
var radius: float = 48.0
var energy: float = 0.8
var flicker: float = 0.0
var decay: float = 0.0
var hide_in_fog: bool = false
var fade_with_owner: bool = true
var energy_cap: float = -1.0

var _age: float = 0.0
var _seed: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_seed = randf() * 100.0
	set_process(decay > 0.0 or flicker > 0.0)


func _process(delta: float) -> void:
	_age += delta
	if decay > 0.0 and _age >= decay:
		queue_free()


static func attach(target: Node, profile: Dictionary) -> Node2D:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return null
	var glow := Node2D.new()
	glow.set_script(load("res://scripts/night_glow.gd"))
	glow.name = "NightGlow"
	glow.set("color", profile.get("color", Color(1.0, 0.8, 0.5)))
	glow.set("radius", float(profile.get("radius", 48.0)))
	glow.set("energy", float(profile.get("energy", 0.8)))
	glow.set("flicker", float(profile.get("flicker", 0.0)))
	glow.set("decay", float(profile.get("decay", 0.0)))
	glow.set("hide_in_fog", bool(profile.get("hide_in_fog", false)))
	glow.set("fade_with_owner", bool(profile.get("fade_with_owner", true)))
	glow.set("energy_cap", float(profile.get("energy_cap", -1.0)))
	glow.position = Vector2(profile.get("offset", Vector2.ZERO))
	target.add_child(glow)
	return glow


func current_energy() -> float:
	if not is_visible_in_tree():
		return 0.0
	var e: float = energy
	var owner_node: Node = get_parent()
	if owner_node != null and owner_node.has_method("get_night_glow_energy"):
		e *= clampf(float(owner_node.call("get_night_glow_energy")), 0.0, 1.0)
	if decay > 0.0:
		e *= clampf(1.0 - _age / decay, 0.0, 1.0)
	if flicker > 0.0:
		var t: float = _age * 9.0 + _seed
		e *= 1.0 - flicker * (0.5 + 0.25 * sin(t) + 0.25 * sin(t * 2.7 + 1.3))
	if fade_with_owner:
		var n: Node = owner_node
		var depth: int = 0
		while n != null and n is CanvasItem and depth < 4:
			var ci := n as CanvasItem
			e *= ci.modulate.a
			if depth == 0:
				e *= ci.self_modulate.a
			n = n.get_parent()
			depth += 1
	return e


func current_color() -> Color:
	var owner_node: Node = get_parent()
	if owner_node != null and owner_node.has_method("get_night_glow_color"):
		return owner_node.call("get_night_glow_color")
	return color


func current_segment() -> Array:
	var owner_node: Node = get_parent()
	if owner_node != null and owner_node.has_method("get_glow_segment"):
		return owner_node.call("get_glow_segment")
	return []


func is_segment_light() -> bool:
	var owner_node: Node = get_parent()
	return owner_node != null and owner_node.has_method("get_glow_segment")
