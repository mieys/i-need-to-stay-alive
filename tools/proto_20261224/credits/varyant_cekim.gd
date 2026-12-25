extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	(load("res://scripts/localization.gd") as GDScript).call("apply", "tr")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(1.4, true).timeout
	var mm: Node = current_scene
	mm.call("_set_menu_parts_visible", false)
	for m: String in ["a", "b", "c"]:
		(mm.get("_bg_blur") as Control).visible = m == "b"
		var s: Control = (load("res://tools/proto_20261224/credits/varyant.gd") as GDScript).new()
		s.set("mode", m)
		mm.add_child(s)
		await create_timer(0.7, true).timeout
		await RenderingServer.frame_post_draw
		var im: Image = root.get_texture().get_image()
		im.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
		im.save_png(ProjectSettings.globalize_path("res://tools/proto_20261224/credits/out/secenek_%s.png" % m))
		print("AK ", m)
		s.queue_free()
		await process_frame
	quit()
