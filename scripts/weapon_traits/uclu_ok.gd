extends "res://scripts/enchant_behavior.gd"


const HASTE_TIME := 1.5


func fire_extra(target: Node2D, is_extra: bool) -> void:
	if is_extra or not is_instance_valid(target) or not can_act() or not every(n("fan_every", 3)):
		return
	var deg: float = f("fan_deg", 10.0)
	for k in range(n("fan_extra", 2)):
		var side: float = 1.0 if k % 2 == 0 else -1.0
		var step: float = float(k / 2 + 1)
		weapon.fire_enchant_shot(target, 0.02, f("fan_dmg", 0.8), deg_to_rad(deg * step * side))
	if f("fan_haste") > 0.0:
		haste(f("fan_haste"), HASTE_TIME)
	combo_emit("fan", {"t": target, "pos": target.global_position})
