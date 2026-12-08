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
	player.set("item_shield_max", 300.0)
	player.set("item_shield_hp", 300.0)
	player.set("_pembe_armor_timer", 0.0)
	player.call("_pembe_clear_armor")
	await _wait(60)
	player.set("_pembe_armor_timer", 0.0)
	player.call("_pembe_clear_armor")
	await _wait(1)
	for i in 6:
		await _wait(5)
		await _shot(player, "0_olusum_%d" % i, 90)
	await _wait(60)
	for k: Array in KEYS.slice(0, 4):
		for a: String in k[1]:
			Input.action_press(a)
		await _wait(14)
		await _shot(player, "1_yuru_%s" % k[0], 90)
		for a: String in k[1]:
			Input.action_release(a)
		await _wait(12)
		await _shot(player, "2_dur_%s" % k[0], 90)
		print("SHOT ", k[0], " ", (player.get("anim") as AnimatedSprite2D).animation, " ", player.call("pembe_armor_values"))
	Input.action_press("move_down")
	await _wait(6)
	Input.action_release("move_down")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/tam_ekran.png" % _out)
	var mx: float = player.get("_pembe_armor_max")
	for c: Array in [["3_vurus", 0.8, 3], ["4_catlak1", 0.45, 30], ["5_catlak2", 0.2, 30], ["6_kirilma_a", 0.0, 3], ["6_kirilma_b", 0.0, 8]]:
		player.set("_pembe_armor", mx * float(c[1]))
		player.call("_pembe_armor_changed")
		await _wait(int(c[2]))
		await _shot(player, c[0], 90)
	await _wait(40)
	player.set("_pembe_armor_timer", 0.0)
	await _wait(60)
	Input.action_press("skill2")
	await _wait(30)
	await _shot(player, "7_duvar_tut", 90)
	Input.action_release("skill2")
	await _wait(60)
	player.call("_skill_pembe_flight")
	await _wait(40)
	await _shot(player, "8_ucus", 90)
	player.call("_end_pembe_flight")
	await _wait(20)
	player.call("_skill_pembe_beam")
	await _wait(60)
	await _shot(player, "9_isin", 90)
	player.call("_end_pembe_beam")
	await _wait(60)
	atmo.call("debug_set_time", 420.0)
	await _wait(60)
	await _shot(player, "a_gece", 90)
	quit()
