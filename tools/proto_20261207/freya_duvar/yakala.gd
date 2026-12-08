extends SceneTree


const KEYS := [["down", ["move_down"]], ["right", ["move_right"]], ["up", ["move_up"]], ["left", ["move_left"]], ["diag", ["move_left", "move_down"]]]
var _out: String = ""


func _shot(player: Node2D, n: String, half: int = 300) -> void:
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
	_out = OS.get_environment("FREYA_OUT")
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
	player.set("level", 12)
	player.global_position += Vector2(0.0, 70.0)
	await _wait(30)
	for k: Array in KEYS:
		player.set("item_shield_max", 1000.0)
		player.set("item_shield_hp", 1000.0)
		player.set("pembe_q_charges", 3)
		for a: String in k[1]:
			Input.action_press(a)
		await _wait(6)
		Input.action_press("skill2")
		await _wait(20)
		for a: String in k[1]:
			Input.action_release(a)
		var p0: Vector2 = player.global_position
		await _wait(22)
		await _shot(player, "%s_a" % k[0])
		await _wait(50)
		await _shot(player, "%s_b" % k[0], 420)
		print("SHOT %s sarj=%s menzil=%.1f klip=%s kaydi=%.2f mana=%.0f" % [k[0], player.get("_pembe_charging"), player.get("_pembe_wall_reach"), (player.get("anim") as AnimatedSprite2D).animation, player.global_position.distance_to(p0), player.get("item_shield_hp")])
		Input.action_release("skill2")
		await _wait(75)
		await _shot(player, "%s_c" % k[0], 420)
		print("SHOT %s birakildi mana=%.0f duvar=%d" % [k[0], player.get("item_shield_hp"), get_nodes_in_group("pembe_walls").size()])
		for w: Node in get_nodes_in_group("pembe_walls"):
			w.queue_free()
		await _wait(10)
	for tm: Array in [["gunduz", 150.0], ["gece", 420.0]]:
		atmo.call("debug_set_time", tm[1])
		await _wait(30)
		Input.action_press("move_down")
		await _wait(4)
		Input.action_press("skill2")
		Input.action_release("move_down")
		await _wait(2)
		Input.action_release("skill2")
		await _wait(50)
		var w: Node2D = get_nodes_in_group("pembe_walls")[0]
		player.global_position = w.global_position + Vector2(10.0, -24.0)
		for i in 3:
			var e: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
			main.add_child(e)
			e.global_position = w.global_position + Vector2(-34.0 + 26.0 * i, -14.0 if i < 2 else 12.0)
			e.set("speed", 0.0)
		await _wait(6)
		await _shot(player, "cam_%s" % tm[0], 200)
		w.queue_free()
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		await _wait(10)
	quit()
