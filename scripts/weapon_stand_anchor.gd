extends Node2D


const LOCAL_STATE := {
	"is_dead": false, "is_downed": false, "is_in_merchant_zone": false, "is_indoors": false,
	"is_stunned": false, "is_invisible": false, "in_limbo": false, "brush_state": 0,
	"leap_lift": 0.0, "velocity": Vector2.ZERO, "is_chat_typing": false,
}

var owner_player: Node = null
var net_vfx_id: int = 0

static var _native: Dictionary = {}


static func is_native(key: String) -> bool:
	if _native.is_empty():
		for p: Dictionary in ClassDB.class_get_property_list("Node2D"):
			_native[str(p["name"])] = true
		_native["owner_player"] = true
		_native["net_vfx_id"] = true
		_native["script"] = true
	return _native.has(key)


func _get(property: StringName) -> Variant:
	var key: String = str(property)
	if is_native(key):
		return null
	if LOCAL_STATE.has(key):
		return LOCAL_STATE[key]
	if is_instance_valid(owner_player) and key in owner_player:
		return owner_player.get(key)
	return null


func _set(property: StringName, value: Variant) -> bool:
	var key: String = str(property)
	if is_native(key):
		return false
	if LOCAL_STATE.has(key):
		return true
	if is_instance_valid(owner_player) and key in owner_player:
		owner_player.set(key, value)
		return true
	return false


func _fwd(method: String, args: Array = [], fallback: Variant = null) -> Variant:
	if is_instance_valid(owner_player) and owner_player.has_method(method):
		return owner_player.callv(method, args)
	return fallback


func has_item(key: String) -> bool:
	return bool(_fwd("has_item", [key], false))


func item_on_weapon_attack() -> void:
	_fwd("item_on_weapon_attack")


func item_first_hit(target: Node) -> bool:
	return bool(_fwd("item_first_hit", [target], false))


func item_kemik_take_bonus() -> float:
	return float(_fwd("item_kemik_take_bonus", [], 0.0))


func item_on_crit(crit_damage: float) -> void:
	_fwd("item_on_crit", [crit_damage])


func assasin_mastery_crit_bonus() -> float:
	return float(_fwd("assasin_mastery_crit_bonus", [], 0.0))


func evo_weapon_hit(weapon: Node, target: Node2D, dmg: float, dir: Vector2) -> void:
	_fwd("evo_weapon_hit", [weapon, target, dmg, dir])


func enchant_haste_value() -> float:
	return float(_fwd("enchant_haste_value", [], 0.0))


func on_enchant_event(event: String, data: Dictionary) -> void:
	if event == "assasin_dash_kill":
		return
	_fwd("on_enchant_event", [event, data])


func get_attack_interval_mult() -> float:
	return float(_fwd("get_attack_interval_mult", [], 1.0))


func enchant_add_attack_power(amount: float) -> void:
	_fwd("enchant_add_attack_power", [amount])


func heal(amount: float, boost: bool = true, src: StringName = &"", quiet: bool = false) -> void:
	_fwd("heal", [amount, boost, src, quiet])


func heal_shield(amount: float, mirror: bool = true, boost: bool = true, src: StringName = &"") -> void:
	_fwd("heal_shield", [amount, mirror, boost, src])


func set_enchant_ward(radius: float, dur: float) -> void:
	_fwd("set_enchant_ward", [radius, dur])


func apply_evo_buff(key: String, value: float, duration: float) -> void:
	_fwd("apply_evo_buff", [key, value, duration])


func enchant_invuln(dur: float) -> void:
	_fwd("enchant_invuln", [dur])


func has_passive(id: String) -> bool:
	return bool(_fwd("has_passive", [id], false))


func pembe_weapon_glow() -> bool:
	return bool(_fwd("pembe_weapon_glow", [], false))


func _get_weapon_index(_weapon: Node) -> int:
	return 0


func get_weapon_net_slot(_weapon: Node) -> int:
	return -1
