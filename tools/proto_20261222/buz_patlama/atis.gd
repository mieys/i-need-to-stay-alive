extends SceneTree


var _out: String = OS.get_environment("BP_DIR")
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = Vector2(img.get_size()) * 0.5
	var half := Vector2(440, 330) * (img.get_width() / 1920.0)
	img.get_region(Rect2i(Vector2i(c - half), Vector2i(half * 2.0))).save_png("%s/%s_%03d.png" % [_out, tag, _n])
	_n += 1


func _enemy(main: Node, at: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "gnoll1"][randi() % 3]) as PackedScene).instantiate()
	main.add_child(e)
	e.global_position = at
	e.set("max_health", 9000.0)
	e.set("health", 9000.0)
	e.set("speed", 20.0)


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 13)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(13).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(120)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(90)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var player := main.get_node("Player") as Node2D
	player.global_position = Vector2(1690, 600)
	for i in range((player.get("owned_weapon_nodes") as Array).size() - 1, -1, -1):
		var wn: Node = player.get("owned_weapon_nodes")[i]
		if is_instance_valid(wn):
			wn.set_process(false)
			wn.set_physics_process(false)
	var entry: Dictionary = (load("res://scripts/enchant_defs.gd") as GDScript).call("new_weapon_entry", "buz_asasi", 1, 0)
	if OS.get_environment("BP_FINAL") == "1":
		entry["enchant"] = {"id": "kirik_buz", "ups": [0, 1, 2, 3], "final": true}
	gm.get("owned_weapons").append(entry)
	print("SHOT alindi=%s entry=%s" % [player.call("buy_weapon_copy", "buz_asasi", 1), entry])
	await _wait(40)
	for i in 12:
		var a: float = TAU * i / 12.0
		_enemy(main, player.global_position + Vector2(cos(a), sin(a) * 0.8) * randf_range(95, 135))
	var at: Vector2 = player.global_position
	var seen: Dictionary = {}
	var kayit := 0
	for f in 260:
		await _wait(1)
		var var_mi := false
		for n: Node in main.get_children():
			if n.get("sheet") != null and str(n.get("sheet")).begins_with("buz_"):
				var_mi = true
				if not seen.has(n.get_instance_id()):
					seen[n.get_instance_id()] = true
					print("SHOT atis f=%d %s" % [f, n.get("sheet")])
		if (var_mi or kayit > 0) and kayit < 30:
			kayit += 1
			await _shot("atis" + OS.get_environment("BP_FINAL"))
			await _wait(1)
	print("SHOT patlama=%d" % seen.size())
	print("SHOT dusman=%d" % get_nodes_in_group("enemies").size())
	print("BITTI")
	quit()
