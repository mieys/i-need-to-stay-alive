extends Node

## Talon Hamle Vuruşu: hamle sırasında ölüp silinen hedef, listedeki diğer hedeflerin vurulmasını kesmemeli.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")


class Target extends Node2D:
	var is_dead: bool = false
	var hits: int = 0

	func take_damage(_amount: float, _is_crit: bool = false, _pen: float = 0.0, _area: bool = false) -> void:
		hits += 1


func test_freed_target_does_not_cancel_the_remaining_hits() -> void:
	GameManager.reset()
	GameManager.selected_char_id = 1
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	await get_tree().process_frame
	var alive := Target.new()
	add_child(alive)
	var gone := Target.new()
	add_child(gone)
	var pending: Array = [[alive, 0.5], [gone, 0.5]]
	gone.free()
	p.call("_talon_dash_apply_hits", pending, 1.01, 10.0)
	assert(alive.hits == 1, "sağ kalan hedef vurulmalı")
	assert(pending.is_empty(), "liste boşalmalı")
	p.free()
	alive.free()
