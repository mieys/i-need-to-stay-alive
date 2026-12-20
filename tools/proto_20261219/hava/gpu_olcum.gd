extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(path: String) -> void:
	await _wait(0.3)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path.get_file(), " ", img.get_size())


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	await _wait(float(OS.get_environment("CEKIM_BEKLE")))
	var overlay: Node = main.get_node("AtmosphereOverlay")
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var gpu := {false: [], true: []}
	var kare := {false: [], true: []}
	for tur: int in 12:
		for on: bool in [false, true]:
			overlay.set("_has_tone", on)
			await _wait(0.4)
			var t0: int = Time.get_ticks_usec()
			var n: int = 0
			while Time.get_ticks_usec() - t0 < 900000:
				paused = false
				await process_frame
				n += 1
				gpu[on].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			kare[on].append((Time.get_ticks_usec() - t0) / 1000.0 / n)
	for on: bool in [false, true]:
		gpu[on].sort()
		kare[on].sort()
		print("SONUC ton=", on, " gpu_ortanca=%.3f ms kare_ortanca=%.3f ms n=%d" % [gpu[on][gpu[on].size() / 2], kare[on][kare[on].size() / 2], gpu[on].size()], " boyut=", root.size)
	quit()
