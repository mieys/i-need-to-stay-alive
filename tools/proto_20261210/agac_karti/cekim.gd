extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	for loc: String in ["en", "tr"]:
		TranslationServer.set_locale(loc)
		change_scene_to_file("res://scenes/main_menu.tscn")
		for i in 240:
			await process_frame
		var card: Control = current_scene.find_child("TreeCard", true, false) as Control
		if card == null:
			print("AK kart yok")
			continue
		var img: Image = root.get_texture().get_image()
		var gr: Rect2 = card.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, card.size)
		var r := Rect2i(gr.grow(24.0))
		print("AK img ", img.get_size(), " vis ", card.is_visible_in_tree(), " mod ", card.modulate, " sz ", card.size)
		img.save_png(ProjectSettings.globalize_path("res://tools/proto_20261210/agac_karti/out/tam_%s.png" % loc))
		img.get_region(r).save_png(ProjectSettings.globalize_path("res://tools/proto_20261210/agac_karti/out/kart_%s.png" % loc))
		print("AK ", loc, " ", r)
	quit()
