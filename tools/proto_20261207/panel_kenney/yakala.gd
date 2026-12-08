extends SceneTree

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	var box: GDScript = load("res://scripts/pixel_box.gd")
	var old: Texture2D = box.get("grain_tex")
	for v: String in ["eski", "a", "b"] if OS.get_environment("CAP_SET") == "" else Array(OS.get_environment("CAP_SET").split(",")):
		var tex: Texture2D = old
		if v != "eski":
			tex = ImageTexture.create_from_image(Image.load_from_file(_out.path_join("panel_%s.png" % v)))
		box.set("grain_tex", tex)
		change_scene_to_file("res://scenes/character_select.tscn")
		await _wait(3.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("ekran_%s.png" % v))
		print("SHOT ", v)
	quit(0)
