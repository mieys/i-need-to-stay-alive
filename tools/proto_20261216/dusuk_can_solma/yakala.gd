extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(240)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(150)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var player := main.get_node_or_null("Player") as Node2D
	var low: Node = main.get_node("LowHpScreen")
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	main.get_node("EnemySpawner").set_process(false)
	var sheet := Image.create(1920, 360, false, Image.FORMAT_RGB8)
	var ratios: Array = [1.0, 0.05, 0.0]
	for k in ratios.size():
		if ratios[k] <= 0.0:
			player.call("_go_down")
		for i in 240 if ratios[k] > 0.0 else 100:
			paused = false
			if ratios[k] > 0.0:
				player.set("health", float(player.get("max_health")) * ratios[k])
				player.emit_signal("health_changed", player.get("health"), player.get("max_health"))
			await process_frame
		while ratios[k] > 0.0 and float(low.call("beat_pulse")) > 0.05:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(OS.get_environment("SHOT_DIR") + "/can_%d.png" % int(ratios[k] * 100.0))
		img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i(640 * k, 0))
		print("SHOT ", ratios[k], " edge=", low.get("edge"))
	sheet.save_png(OS.get_environment("SHOT_DIR") + "/yanyana.png")
	quit()
