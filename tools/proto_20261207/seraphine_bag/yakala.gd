extends SceneTree


const RUNS := [
	["q_sag", 150.0, "skill", [Vector2(120, 10)]],
	["q_sol", 150.0, "skill", [Vector2(-120, 0)]],
	["e_asagi", 150.0, "skill2", [Vector2(40, 110)]],
	["q_yukari", 150.0, "skill", [Vector2(-40, -110)]],
	["q_iki", 150.0, "skill", [Vector2(120, 20), Vector2(-110, 30)]],
	["e_gece", 420.0, "skill2", [Vector2(120, 10)]],
]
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
	_out = OS.get_environment("SER_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 10)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(10).get("skill", 1))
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
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var player := main.get_node_or_null("Player") as Node2D
	await _wait(60)
	player.set("level", 12)
	player.global_position += Vector2(0.0, 110.0)
	await _wait(30)
	for a: Node in get_nodes_in_group("player_ally"):
		a.remove_from_group("player_ally")
	var home: Vector2 = player.global_position
	for run: Array in RUNS:
		atmo.call("debug_set_time", run[1])
		player.global_position = home
		player.set("item_shield_max", 400.0)
		player.set("item_shield_hp", 400.0)
		for k: String in ["skill_state", "skill2_state"]:
			player.set(k, "ready")
		player.set("skill_timer", 0.0)
		player.set("skill2_timer", 0.0)
		(player.get("skill_evolutions") as Dictionary)["melek_qf"] = (run[3] as Array).size() > 1
		var allies: Array = []
		for i in (run[3] as Array).size():
			var rp: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
			main.add_child(rp)
			rp.call("setup", 900 + i, 7, "Dost")
			rp.global_position = home + run[3][i]
			rp.set("_target_position", rp.global_position)
			rp.set("max_health", 100.0)
			rp.set("health", 30.0)
			rp.set("item_shield_max", 100.0)
			rp.set("item_shield_hp", 20.0)
			rp.set("mana_shield_on", true)
			allies.append(rp)
		await _wait(50)
		var p0: Vector2 = player.global_position
		Input.action_press(run[2])
		Input.action_press("move_down")
		var locked: int = 0
		for f in 96:
			await _wait(1)
			player.set("mana_shield_on", false)
			(player.get_node("ShieldVisual") as CanvasItem).visible = false
			if f == 2:
				Input.action_release(run[2])
			if player.call("is_melek_bonding"):
				locked += 1
				if player.global_position.distance_to(p0) > 1.5:
					print("SHOT KAYDI %s %.2f" % [run[0], player.global_position.distance_to(p0)])
			if f % 2 == 0:
				await _shot(player, "%s_%02d" % [run[0], f / 2], 330)
		Input.action_release("move_down")
		print("SHOT %s kilitli_kare=%d sonra_yurudu=%.1f durum=%s/%s" % [run[0], locked, player.global_position.distance_to(p0), player.get("skill_state"), player.get("skill2_state")])
		player.call("_end_skill_effects")
		player.call("_end_skill2_effects")
		await _wait(40)
		for rp: Node in allies:
			rp.queue_free()
		await _wait(10)
	quit()
