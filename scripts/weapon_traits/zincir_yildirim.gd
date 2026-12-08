extends "res://scripts/enchant_behavior.gd"


const SLOW_TIME := 1.0


func on_chain(_primary: Node, targets: Array, _dmg: float) -> void:
	if f("chain_slow") <= 0.0:
		return
	for e in targets:
		if is_enemy(e):
			el(e, "slow", {"pct": f("chain_slow"), "dur": SLOW_TIME})
