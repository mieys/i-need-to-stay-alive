extends Node

## İstemcideki görsel yer nesnesini başka bir oyuncunun kuklası tetiklememeli: yoksa istek bu istemci adına gider,
## kuklanın üstünden geçtiği altın / mıknatıs bu istemciye yazılır.


func _check(scene_path: String) -> void:
	var drop: Node2D = (load(scene_path) as PackedScene).instantiate()
	drop.set_meta("network_spawned", true)
	drop.set_meta("drop_network_id", 7)
	add_child(drop)
	var puppet := Node2D.new()
	puppet.add_to_group("remote_players")
	add_child(puppet)
	var was: bool = NetworkManager.is_multiplayer_active
	NetworkManager.is_multiplayer_active = true
	drop.call("_on_body_entered", puppet)
	var taken: bool = drop.is_queued_for_deletion()
	NetworkManager.is_multiplayer_active = was
	drop.free()
	puppet.free()
	assert(not taken, "kukla görsel nesneyi topladı: %s" % scene_path)


func test_gold_visual_ignores_other_players_puppet() -> void:
	_check("res://scenes/gold_drop.tscn")


func test_magnet_visual_ignores_other_players_puppet() -> void:
	_check("res://scenes/magnet_drop.tscn")
