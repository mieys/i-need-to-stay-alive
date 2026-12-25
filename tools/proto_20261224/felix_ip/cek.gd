extends SceneTree


var _out: String = OS.get_environment("DKS_DIR")
var _n := 0
var _keep: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(player: Node2D, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var cam: Vector2 = root.get_canvas_transform() * player.global_position
	var half := Vector2(230, 190)
	img = img.get_region(Rect2i(Vector2i(cam - half + Vector2(0, 10)), Vector2i(half * 2.0)))
	img.save_png("%s/k_%02d.png" % [_out, _n])
	print("SHOT %02d %s" % [_n, tag])
	_n += 1


func _spawn(main: Node, at: Vector2, i: int) -> Node2D:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "iskelet1", "goblin1", "gnoll1"][i % 5]) as PackedScene).instantiate()
	main.add_child(e)
	e.global_position = at
	e.set("max_health", 260.0)
	e.set("health", 260.0)
	return e


func _dir(v: Vector2) -> void:
	for a: Array in [["move_right", v.x > 0.38], ["move_left", v.x < -0.38], ["move_down", v.y > 0.38], ["move_up", v.y < -0.38]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func _swap(path: String, by: String, look: String) -> void:
	var g: GDScript = load(by) as GDScript
	g.set("look", look)
	_keep.append(load(path))
	g.take_over_path(path)
	_keep.append(g)


func _run() -> void:
	await process_frame
	var v: String = OS.get_environment("DKS_VAR")
	if v in ["A", "B", "C"]:
		_swap("res://scripts/assasin_knot.gd", "res://tools/proto_20261224/felix_ip/ip.gd", v)
	elif v in ["1", "2"]:
		_swap("res://scripts/fx_assasin_shadow_hit.gd", "res://tools/proto_20261224/felix_ip/kesik.gd", v)
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(5).get("skill", 1))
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
	await _wait(200)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(120)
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
	if not player.has_method("_skill_assasin_knot"):
		print("SHOT oyun derlenmiyor")
		quit(3)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	player.global_position = Vector2(1620, 610)
	player.set("damage_bonus", 14.0)
	player.set("item_shield_max", 1000.0)
	player.set("item_shield_hp", 1000.0)
	await _wait(60)
	var list: Array = []
	for i in 70:
		list.append(_spawn(main, player.global_position + Vector2(-60, 0) + Vector2.from_angle(randf() * TAU) * randf_range(5, 120), i))
	var boss: Node2D = _spawn(main, player.global_position + Vector2(-60, 10), 4)
	boss.set("is_boss", true)
	boss.set("max_health", 50000.0)
	boss.set("health", 50000.0)
	await _wait(12)
	if not v in ["1", "2", "0"]:
		player.set("skill3_state", "ready")
		player.set("skill3_timer", 0.0)
		player.call("_activate_skill3")
		var a: float = PI * 0.5
		var closed: int = -1
		for f in 330:
			a += 1.86 / 60.0
			_dir(Vector2.from_angle(roundf((a + PI * 0.5) / (PI / 4.0)) * PI / 4.0))
			await _wait(1)
			var k: Variant = player.get("_assasin_knot")
			if closed < 0 and is_instance_valid(k) and k.loop_count() > 0:
				closed = f
				print("SHOT halka f=%d icerde=%d" % [f, (k._loops[0]["caught"] as Array).size()])
			if f % 4 == 0:
				await _shot(player, "f=%d" % f)
			if closed >= 0 and f - closed > 70:
				break
	else:
		for e: Node2D in list:
			e.global_position = player.global_position + Vector2(randf_range(50, 330), randf_range(-45, 45))
		player.set("damage_bonus", 5.0)
		await _wait(2)
		player.set("skill_state", "ready")
		player.call("_activate_skill")
		print("SHOT durum=%s gorunmez=%s" % [player.get("skill_state"), player.get("is_invisible")])
		for f in 110:
			_dir(Vector2.RIGHT if f < 75 else Vector2.LEFT)
			await _wait(1)
			if f % 3 == 0:
				await _shot(player, "f=%d" % f)
	quit()
