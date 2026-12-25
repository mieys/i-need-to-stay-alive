extends SceneTree


var _dir: String = OS.get_environment("BE_DIR")
var _p: Node2D = null
var _foes: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(nm + ".png"))


func _spawn(count: int, r0: float, r1: float, hp: float) -> void:
	var kinds := ["goblin1", "goblin1", "gnoll1", "iskelet1", "slime1"]
	for i in count:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % kinds[i % 5]) as PackedScene).instantiate()
		current_scene.add_child(e)
		var a: float = randf() * 1.6 - 0.8 if i % 4 != 0 else randf() * TAU
		e.global_position = _p.global_position + Vector2.from_angle(a) * randf_range(r0, r1) * Vector2(1.0, 0.75)
		e.set("max_health", hp)
		e.set("health", hp)
		e.set("damage", 0.0)
		_foes.append(e)


func _field() -> Node2D:
	return current_scene.get_node_or_null("NinjaCivi_%d" % _p.get_instance_id()) as Node2D


func _frame_ms(sec: float) -> float:
	var n: int = 0
	var t0: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(sec * 1e6):
		paused = false
		await process_frame
		n += 1
	return float(Time.get_ticks_usec() - t0) / 1000.0 / float(n)


func _run() -> void:
	await process_frame
	seed(11)
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(2).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(1.5)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd") or sc.resource_path.ends_with("enemy_spawner.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	_p = main.get_node("Player")
	_p.global_position += Vector2(30, 60)
	await _wait(2.0)
	for i in range((_p.get("owned_weapon_nodes") as Array).size() - 1, -1, -1):
		_p.call("remove_owned_weapon", i)
	gm.set("owned_weapons", [{"key": "civi", "level": 1}])
	(load("res://scripts/enchant_defs.gd") as GDScript).call("ensure_trait", (gm.get("owned_weapons") as Array)[0])
	print("KY silah ", _p.call("buy_weapon_copy", "civi", 1))
	_spawn(3, 165.0, 172.0, 6.0e8)
	await _wait(1.1)
	for e in _foes:
		e.queue_free()
	_foes.clear()
	await _wait(0.4)
	await _snap("yerde")
	_spawn(45, 170.0, 330.0, 30.0)
	for k in 5:
		await _wait(0.6)
		await _snap("o%d" % k)
	print("KY yerde ", (_field().get("nails") as Array).size(), " basan ", _field().get("steps"), " dugum ", _field().get_child_count())
	for e in _foes:
		if is_instance_valid(e):
			e.queue_free()
	_foes.clear()
	await _wait(0.3)
	_spawn(200, 150.0, 420.0, 6.0e8)
	var w: Node = (_p.get("owned_weapon_nodes") as Array).back()
	w.process_mode = Node.PROCESS_MODE_DISABLED
	var f: Node2D = _field()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var shot: Dictionary = {"damage": 0.0, "life": 999.0, "uses": 100000, "slow_dur": 2.0, "seed": 3, "tint": Color.WHITE}
	var on: Array = []
	var off: Array = []
	await _wait(1.0)
	for r in 5:
		(f.get("nails") as Array).clear()
		off.append(await _frame_ms(1.5))
		for k in 3:
			f.call("throw_nails", _p.global_position, (load("res://scripts/ninja_civi_math.gd") as GDScript).call("ring", _p.global_position, 13, k + 1), shot)
		await _wait(0.8)
		on.append(await _frame_ms(1.5))
	print("KY kare_ms civisiz ", off, " 39 civi ", on, " yerde ", (f.get("nails") as Array).size())
	var tt: int = Time.get_ticks_usec()
	for i in 100:
		f.call("_step_check", 7)
	print("KY basma_kontrolu_ms ", float(Time.get_ticks_usec() - tt) / 100000.0)
	print("BITTI")
	quit()
