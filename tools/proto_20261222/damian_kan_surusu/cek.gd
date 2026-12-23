extends SceneTree


var _out: String = OS.get_environment("DKS_DIR")
var _mode: String = OS.get_environment("DKS_VAR")
var _n := 0
var _log: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(player: Node2D, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var f: float = img.get_width() / 1920.0
	var c: Vector2 = Vector2(img.get_size()) * 0.5
	var half := Vector2(480, 400) * f
	img = img.get_region(Rect2i(Vector2i(c - half), Vector2i(half * 2.0)))
	img.save_jpg("%s/%s_%04d.jpg" % [_out, _mode, _n], 0.95)
	_log.append("%d;%s" % [_n, tag])
	_n += 1


func _spawn(main: Node, at: Vector2, hp: float) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "goblin1", "slime1", "goblin1", "gnoll1"][randi() % 6]) as PackedScene).instantiate()
	main.add_child(e)
	e.global_position = at
	e.set("max_health", hp)
	e.set("health", hp)
	e.set("speed", 34.0)


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 13)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(13).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 90000:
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
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var player := main.get_node("Player") as Node2D
	if not player.has_method("_vampir_start_bats"):
		print("SHOT oyun derlenmiyor, cikiliyor")
		quit(3)
		return
	await _wait(60)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	player.global_position = Vector2(1620, 610)
	player.call("buy_weapon_copy", "tabanca", 1)
	player.call("buy_weapon_copy", "yay", 1)
	player.set("facing", "down")
	await _wait(60)
	seed(23)
	for i in 34:
		var a: float = TAU * randf()
		_spawn(main, player.global_position + Vector2(cos(a), sin(a) * 0.8) * randf_range(120, 230), 20.0)
	player.set("damage_bonus", 12.0)
	print("SHOT basla mod=%s boyut=%s silah=%d" % [_mode, root.get_texture().get_size(), (player.get("owned_weapon_nodes") as Array).size()])
	await _wait(20)
	var fx: Node2D = null
	var total: int = 860
	for f in total:
		if f == 24:
			if _mode == "yeni":
				fx = Node2D.new()
				fx.set_script(load("res://tools/proto_20261222/damian_kan_surusu/kan_surusu.gd"))
				main.add_child(fx)
				fx.call("setup", player)
				fx.call("start")
			elif _mode == "oyun":
				player.set("skill3_state", "ready")
				player.set("skill3_timer", 0.0)
				player.call("_activate_skill3")
			else:
				player.call("_vampir_start_bats")
		if _mode == "oyun" and f == 24 + 57 + 600:
			player.call("_vampir_release_finale")
		if _mode == "eski" and f == 24 + 57 + 600:
			player.call("_vampir_stop_bats")
		if f > 60 and f < 690 and f % 5 == 0:
			var a: float = TAU * randf()
			_spawn(main, player.global_position + Vector2(cos(a) * 270.0, sin(a) * 215.0), 20.0)
		if f == 200:
			Input.action_press("move_right")
		if f == 235:
			Input.action_release("move_right")
			Input.action_press("move_up")
		if f == 270:
			Input.action_release("move_up")
			Input.action_press("move_left")
		if f == 305:
			Input.action_release("move_left")
		await _wait(1)
		if f % 2 == 0:
			var tag: String = "eski;6"
			if fx != null:
				tag = "%s;%d" % [fx.get("phase"), fx.call("bat_count")]
			elif _mode == "yeni":
				tag = "bekle;0"
			elif _mode == "oyun":
				var sw: Variant = player.get("_vampir_swarm")
				if is_instance_valid(sw):
					tag = "faz%d;%d" % [sw.phase, sw._pos.size()]
				else:
					tag = "yok;0"
			await _shot(player, tag)
		if f % 120 == 0:
			print("SHOT f=%d %s olum=%s" % [f, _log[-1], fx.call("kill_count") if fx != null else "-"])
	var fa := FileAccess.open("%s/%s.txt" % [_out, _mode], FileAccess.WRITE)
	fa.store_string("\n".join(_log))
	fa.close()
	print("BITTI")
	quit()
