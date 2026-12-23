extends Node

const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const VineScript: GDScript = preload("res://scripts/oakley_vine.gd")


func _vines() -> int:
	var n: int = 0
	for c: Node in get_tree().current_scene.get_children():
		if c.get_script() == VineScript and not c.is_queued_for_deletion():
			n += 1
	return n


func test_vine_copy_leaves_with_its_player() -> void:
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	rp.call("setup", 555, 11, "diger")
	await get_tree().process_frame
	rp.call("_spawn_vine_visual", "v1", Vector2.ZERO, Vector2(40, 0), 0.0)
	await get_tree().process_frame
	assert(_vines() == 1, "kopya sarmaşık kuruldu")
	rp.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_vines() == 0, "oyuncu ayrılınca sarmaşık kopyası kalmamalı")
