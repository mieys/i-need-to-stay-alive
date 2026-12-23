extends SceneTree


const DIRS := [["right", Vector2(1, 0)], ["down", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["up", Vector2(0, -1)]]
var _out: String = ""


func _shot(player: Node2D, n: String, half: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * player.global_position)
	var r := Rect2i(Vector2i(c) - Vector2i(half, half), Vector2i(half, half) * 2).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png("%s/%s.png" % [_out, n])


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _series(player: Node2D, action: String, tag: String, half: int) -> void:
	Input.action_press(action)
	for f in 78:
		await _wait(1)
		if f == 2:
			Input.action_release(action)
		if f % 3 == 0:
			await _shot(player, "%s_%02d" % [tag, f / 3], half)
	print("SHOT %s klip=%s birlik=%d ordu=%d" % [tag, (player.get("anim") as AnimatedSprite2D).animation, (player.get("_necro_active_pets") as Array).size(), (player.get("_necro_army") as Array).size()])


func _run() -> void:
	await process_frame
	_out = OS.get_environment("CEKIM_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 11)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(11).get("skill", 1))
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
	player.set("level", 12)
	for w: Node in (player.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	player.global_position += Vector2(0.0, 40.0)
	var home: Vector2 = player.global_position
	await _wait(30)
	var only: String = OS.get_environment("CEKIM_YON")
	for d: Array in DIRS:
		if not only.is_empty() and not only.contains(d[0]):
			continue
		player.set("item_shield_max", 4000.0)
		player.set("item_shield_hp", 4000.0)
		player.set("mana_shield_on", false)
		player.set("necro_souls", 80)
		player.set("facing", d[0])
		player.set("skill_state", "ready")
		player.set("skill2_state", "ready")
		await _wait(4)
		await _series(player, "skill2" if d[0] == "left" else "skill", d[0], 260)
		for u: Node in get_nodes_in_group("necro_units"):
			u.call("_die")
		await _wait(70)
	if only.is_empty() or only.contains("ordu"):
		player.call("apply_skill_evolution", "necro_r2", true)
		player.call("apply_skill_evolution", "necro_rf", true)
		player.set("facing", "down")
		player.set("skill3_state", "ready")
		player.set("item_shield_hp", 4000.0)
		await _wait(4)
		await _series(player, "skill3", "ordu", 330)
	quit()
