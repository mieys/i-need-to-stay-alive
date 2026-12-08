extends SceneTree


const DIRS := {"right": Vector2(1, 0), "left": Vector2(-1, 0), "down": Vector2(0, 1), "up": Vector2(0, -1)}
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


func _run() -> void:
	await process_frame
	_out = OS.get_environment("LYRA_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 4)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(4).get("skill", 1))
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
	player.global_position += Vector2(0.0, 70.0)
	for w: Node in (player.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	await _wait(30)
	var runs: Array = []
	for s: Array in [["lanet", 0, "skill2", 60], ["hortum", 1, "skill2", 84], ["buz", 0, "skill3", 66]]:
		for d: String in DIRS:
			runs.append(s + [d, 150.0])
		runs.append(s + ["down", 420.0])
	for r: Array in runs:
		var tag: String = "%s_%s%s" % [r[0], r[4], "_gece" if float(r[5]) > 200.0 else ""]
		atmo.call("debug_set_time", r[5])
		player.set("buyucu_variation_set", r[1])
		player.set("buyucu_variation", [0, 2][r[1]])
		player.set("_buyucu_variation_cooldowns", [0.0, 0.0, 0.0, 0.0] as Array[float])
		player.set("item_shield_max", 400.0)
		player.set("item_shield_hp", 400.0)
		player.set("damage_bonus", 1.0)
		player.set("facing", r[4])
		var v: Vector2 = DIRS[r[4]]
		for i in 3:
			var e: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
			main.add_child(e)
			e.global_position = player.global_position + v * (95.0 + 22.0 * float(i % 2)) + v.orthogonal() * (-40.0 + 40.0 * i)
			e.set("max_health", 5000.0)
			e.set("health", 5000.0)
			e.set("speed", 1.0)
		await _wait(40)
		player.set("facing", r[4])
		var p0: Vector2 = player.global_position
		var locked: int = 0
		Input.action_press(r[2])
		for f in int(r[3]):
			await _wait(1)
			for c: Node in player.get_children():
				var sc: Script = c.get_script()
				if sc != null and sc.resource_path.contains("shield") and c is CanvasItem:
					(c as CanvasItem).visible = false
			if f == 2:
				Input.action_release(r[2])
				Input.action_press("move_down")
			if player.call("is_buyucu_hand_casting"):
				locked += 1
			if f % 3 == 0:
				await _shot(player, "%s_%02d" % [tag, f / 3], 240)
		Input.action_release("move_down")
		print("SHOT %s kilitli_kare=%d yurudu=%.1f hortum=%d" % [tag, locked, player.global_position.distance_to(p0), (player.get("_buyucu_active_tornadoes") as Array).size()])
		for t: Variant in player.get("_buyucu_active_tornadoes"):
			if is_instance_valid(t):
				(t as Node).queue_free()
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		player.global_position = p0
		await _wait(60)
	quit()
