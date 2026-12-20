extends RefCounted


const COOP := "coop"
const PVP := "pvp"
const MODES: Array[String] = [COOP, PVP]

const FEATURE_OVERRIDES := {
	PVP: {"ev_acilisi": false},
}

static var room_mode: String = COOP


static func set_room_mode(mode: String) -> void:
	room_mode = mode if MODES.has(mode) else COOP


static func current() -> String:
	var env: String = preload("res://scripts/security/security_guard.gd").dev_env("MOD")
	if MODES.has(env):
		return env
	return room_mode if _multiplayer_active() else COOP


static func is_pvp() -> bool:
	return current() == PVP


static func is_pvp_for(n: Node) -> bool:
	if not is_pvp():
		return false
	var nm: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("NetworkManager") if Engine.get_main_loop() is SceneTree else null
	var r: Variant = nm.get("offline_root") if nm != null else null
	if r is Node and is_instance_valid(r) and n != null and (n == r or (r as Node).is_ancestor_of(n)):
		return false
	return true


static func feature_override(name: String) -> Variant:
	var o: Dictionary = FEATURE_OVERRIDES.get(current(), {})
	if o.has(name):
		return bool(o[name])
	return null


static func display_name(mode: String) -> String:
	return "2v2 Takım" if mode == PVP else "Ortak"


static func _multiplayer_active() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return false
	var nm: Node = (loop as SceneTree).root.get_node_or_null("NetworkManager")
	return nm != null and bool(nm.get("is_multiplayer_active"))
