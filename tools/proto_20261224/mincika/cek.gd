extends SceneTree


const CROP := Vector2i(680, 600)
var STYLES: Array = Array(OS.get_environment("MK_STYLES").split(",")).map(func(x): return "" if x == "0" else x)
var _dir: String = OS.get_environment("BE_DIR")
var _cid: int = int(OS.get_environment("MK_CHAR"))
var _p: Node2D = null
var _buf: Array = []
var _tag := ""
var _t0 := 0
var _last := -100
var _rec := false
var _slimes: Array = []
var _n := 0
var _k: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _fr(sec: float) -> void:
	for i in int(sec * 60.0):
		paused = false
		if _k:
			_k.call("step", 1.0 / 60.0)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
		if i == 0:
			print("KY olcek ", _p.get_global_transform_with_canvas().get_scale(), " img ", img.get_size(), " z ", _p.z_index)
		var r: Image = img.get_region(Rect2i(Vector2i(c) - CROP / 2 - Vector2i(0, 20), CROP))
		r.convert(Image.FORMAT_RGB8)
		r.save_png(_dir.path_join("%s_%04d.png" % [_tag, _n]))
		_n += 1
		await process_frame


func _spawn() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var kinds := ["enemy_slime1", "enemy_iskelet1", "enemy_slime1"]
	for i in 9:
		var s: Node2D = (load("res://scenes/creatures/%s.tscn" % kinds[i % 3]) as PackedScene).instantiate()
		current_scene.add_child(s)
		var an: float = TAU * float(i) / 9.0 * 0.62 - 0.9 + 0.13 * float(i % 3)
		s.global_position = _p.global_position + Vector2.from_angle(an) * (105.0 + 22.0 * float(i % 3))
		s.set("speed", 48.0)
		s.set("max_health", 6000000.0)
		s.set("health", 6000000.0)
		s.set("damage", 0.0)
		_slimes.append(s)


func _run() -> void:
	await process_frame
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_char_id", _cid)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(_cid).get("skill", 1))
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
	await _wait(3.0)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	await _wait(0.2)
	var home: Vector2 = _p.global_position
	for st in STYLES:
		seed(7)
		_p.global_position = home
		_n = 0
		_tag = st
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		_k = (load("res://tools/proto_20261224/mincika/mincika.gd") as GDScript).new()
		_k.set("style", st)
		_k.set("player", _p)
		main.add_child(_k)
		await _wait(0.3)
		await _fr(2.0)
		Input.action_press("move_right" if InputMap.has_action("move_right") else "ui_right")
		await _fr(0.7)
		Input.action_release("move_right" if InputMap.has_action("move_right") else "ui_right")
		await _fr(0.5)
		_spawn()
		_k.set("enemies", _slimes)
		await _fr(5.6)
		_k.set("interval", 0.55)
		_k.set("speed", 1.35)
		await _fr(3.0)
		for s in _slimes:
			if is_instance_valid(s):
				s.queue_free()
		_slimes.clear()
		await _fr(0.8)
		print("KY stil=", st, " kare=", _n)
		_k.queue_free()
		_k = null
		await _wait(0.3)
	print("BITTI")
	quit(0)
