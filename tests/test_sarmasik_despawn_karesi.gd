extends Node

## Sarmaşık aynı karede kaldırıldıysa (ağdan despawn) kalan _process çağrısı görseli boş bulup betik hatası vermemeli.

const VineScript: GDScript = preload("res://scripts/oakley_vine.gd")


func test_process_after_despawn_in_the_same_frame_is_ignored() -> void:
	var vine: Node2D = VineScript.new()
	vine.call("mark_as_network_visual")
	vine.call("set_start", Vector2.ZERO, Vector2(40, 0), 0.0)
	add_child(vine)
	for i in 3:
		await get_tree().process_frame
	vine.call("update_network_vine_state", Vector2(60, 0))
	for i in 3:
		await get_tree().process_frame
	vine.call("despawn")
	assert(vine.get("_visual") == null, "görsel sahneye bırakıldı")
	vine.call("_process", 0.016)
	assert(vine.is_queued_for_deletion())
