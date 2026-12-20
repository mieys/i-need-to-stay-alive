extends "res://scripts/enchant_behavior.gd"


const KalkanGuard := preload("res://scripts/kalkan_guard.gd")
const SLOW_DUR := 1.5
const WALL_STUN := 1.0
const WALL_DAMAGE_MULT := 1.5
const HEAVY_AT := 0.5

var bashes: int = 0


func wants_wall() -> bool:
	return can_act() and n("siper_wall") > 0 and every(n("siper_wall"))


func _shield_ratio() -> float:
	var p: Node = owner_player()
	if p == null:
		return 0.0
	var mx: float = float(p.get("item_shield_max")) if p.get("item_shield_max") != null else 0.0
	if mx <= 0.0:
		return 0.0
	return float(p.get("item_shield_hp")) / mx


func guard_reduction() -> float:
	return KalkanGuard.DAMAGE_REDUCTION + f("siper_guard")


func bash_damage_mult(wall: bool) -> float:
	var m: float = (WALL_DAMAGE_MULT if wall else 1.0) * (1.0 + f("siper_ap"))
	if f("siper_heavy") > 0.0 and _shield_ratio() > HEAVY_AT:
		m *= 1.0 + f("siper_heavy")
	return m


func bash_push_mult() -> float:
	return 1.0 + f("siper_push")


func on_bash(victims: Array, wall: bool) -> void:
	if not can_act():
		return
	bashes += 1
	for v in victims:
		if wall:
			el(v, "stun", {"dur": WALL_STUN})
		if f("siper_slow") > 0.0:
			el(v, "slow", {"pct": f("siper_slow"), "dur": SLOW_DUR})
