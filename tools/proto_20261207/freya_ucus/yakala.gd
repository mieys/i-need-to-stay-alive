extends SceneTree


const KEYS := [["down", ["move_down"]], ["right", ["move_right"]], ["up", ["move_up"]], ["left", ["move_left"]], ["diag", ["move_left", "move_down"]]]
var _out: String = ""


func _shot(player: Node2D, n: String, half: int = 130) -> void:
	await RenderingServer.frame_post_draw
	var an := player.get("anim") as AnimatedSprite2D
	var dn := an.get_node_or_null("PembeDisc") as Node2D
	print("SHOT %s %s kare %d ofset %s disk %s" % [n, an.animation, an.frame, an.offset, dn.position if dn != null else Vector2.INF])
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
	player.global_position += Vector2(0.0, 90.0)
	player.set("item_shield_max", 300.0)
	player.set("item_shield_hp", 300.0)
	player.set("_pembe_armor_timer", 999.0)
	player.call("_pembe_clear_armor")
	await _wait(60)
	player.call("_skill_pembe_flight")
	for i in 5:
		await _wait(3)
		await _shot(player, "0_olusum_%d" % i)
	await _wait(30)
	for i in 4:
		await _wait(12)
		await _shot(player, "1_dur_%d" % i)
	for k: Array in KEYS:
		for a: String in k[1]:
			Input.action_press(a)
		await _wait(34)
		await _shot(player, "2_uc_%s" % k[0])
		for a: String in k[1]:
			Input.action_release(a)
		print("SHOT ", k[0], " ", (player.get("anim") as AnimatedSprite2D).animation, " ", player.global_position)
		await _wait(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/tam_ekran.png" % _out)
	if OS.get_environment("FREYA_GIF") == "1":
		var n: int = 0
		for k: Array in [["right"], ["right", "down"], ["down"], ["left", "down"], ["left"], ["left", "up"], ["up"], ["right", "up"]]:
			for a: String in k:
				Input.action_press("move_" + a)
			for i in 8:
				await _wait(2)
				await _shot(player, "g_%03d" % n, 150)
				n += 1
			for a: String in k:
				Input.action_release("move_" + a)
		for i in 10:
			await _wait(2)
			await _shot(player, "g_%03d" % n, 150)
			n += 1
	player.call("_end_pembe_flight")
	for i in 5:
		await _wait(3)
		await _shot(player, "3_bitis_%d" % i)
	await _wait(30)
	atmo.call("debug_set_time", 420.0)
	player.call("_skill_pembe_flight")
	await _wait(60)
	Input.action_press("move_right")
	await _wait(30)
	await _shot(player, "4_gece")
	Input.action_release("move_right")
	quit()
