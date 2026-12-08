extends SceneTree


const DIRS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2(-0.7071, 0.7071)]
const TIMES: Array[float] = [-0.03, 0.08, 0.14, 0.22, 0.34, 0.5, 0.9]


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	var out: String = OS.get_environment("FREYA_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 16)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(16).get("skill", 1))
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
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var player := main.get_node_or_null("Player") as Node2D
	await _wait(60)
	var feet: Vector2 = player.global_position + Vector2(0.0, 15.0)
	for di in DIRS.size():
		var w: Node2D = nm.call("spawn_pembe_wall", main, 1, 500 + di, DIRS[di], feet, 100.0, false, false)
		await _wait(50)
		var ti: int = 0
		var f: int = -2
		while ti < TIMES.size():
			if f == 0:
				var us: int = Time.get_ticks_usec()
				w.call("shatter")
				print("SHOT yon=%d parca=%d kurma_us=%d yerde=%.2f sure=%.2f hiz=%.2f" % [di, (w.get("_shards") as Array).size(), Time.get_ticks_usec() - us, w.get("_shards_land"), w.get("_break_time"), w.get("_shard_speed")])
			await process_frame
			paused = false
			if is_instance_valid(w) and float(f) / 60.0 >= TIMES[ti]:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * feet)
				img.get_region(Rect2i(Vector2i(c) - Vector2i(230, 250), Vector2i(460, 460))).save_png("%s/d%d_%d.png" % [out, di, ti])
				ti += 1
			elif not is_instance_valid(w):
				break
			f += 1
		if is_instance_valid(w):
			var us2: int = Time.get_ticks_usec()
			for i in 100:
				w.call("_update_shards", 0.2)
			print("SHOT guncelleme_us=%.0f" % (float(Time.get_ticks_usec() - us2) / 100.0))
			w.queue_free()
		await _wait(20)
	quit()
