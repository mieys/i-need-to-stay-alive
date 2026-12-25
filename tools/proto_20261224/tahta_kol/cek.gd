extends SceneTree


const CROP := Vector2i(520, 500)
var STYLES: Array = Array(OS.get_environment("TK_STYLES").split(",")).map(func(x): return "" if x == "0" else x)
var _dir: String = OS.get_environment("BE_DIR")
var _cid: int = int(OS.get_environment("TK_CHAR"))
var _p: Node2D = null
var _buf: Array = []
var _tag := ""
var _t0 := 0
var _last := -100
var _rec := false
var _slimes: Array = []
var _k: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		if _rec and Time.get_ticks_msec() - _last >= 45:
			_last = Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
			_buf.append([_tag, _last - _t0, img.get_region(Rect2i(Vector2i(c) - CROP / 2 - Vector2i(0, 60), CROP))])
		await process_frame


func _slime(on: bool) -> void:
	for s in _slimes:
		if is_instance_valid(s):
			s.queue_free()
	_slimes.clear()
	if not on:
		return
	for o in [Vector2(78, 0), Vector2(-78, 20), Vector2(20, 75), Vector2(-10, -95)]:
		var s: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		current_scene.add_child(s)
		s.global_position = _p.global_position + o
		s.set("speed", 0.0)
		s.set("max_health", 6000000.0)
		s.set("health", 6000000.0)
		_slimes.append(s)


func _walk(act: String, sec: float) -> void:
	Input.action_press(act)
	await _wait(sec)
	Input.action_release(act)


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
	for k in ["uzunkilic", "tabanca", "yay"]:
		_p.call("buy_weapon_copy", k, 1)
	_p.call("_reposition_weapon_icons")
	var home: Vector2 = _p.global_position
	for st in STYLES:
		if st != "":
			_k = (load("res://tools/proto_20261224/tahta_kol/kol.gd") as GDScript).new()
			_k.set("style", st)
			_k.set("player", _p)
			main.add_child(_k)
		_p.global_position = home
		await _walk("move_down" if InputMap.has_action("move_down") else "ui_down", 0.1)
		await _wait(1.6)
		_tag = "s%s" % ("0" if st == "" else st)
		_t0 = Time.get_ticks_msec()
		_last = -100
		_rec = true
		await _wait(0.7)
		_slime(true)
		await _wait(1.7)
		for a in ["right", "up", "left", "down"]:
			var act: String = ("move_" + a) if InputMap.has_action("move_" + a) else ("ui_" + a)
			await _walk(act, 0.5)
			await _wait(0.45)
		_slime(false)
		await _wait(1.6)
		_rec = false
		print("KY stil=", st, " kare=", _buf.size(), " us=", _k.get("last_us") if _k else 0)
		if _k:
			_k.call("remove")
			_k = null
		await _wait(0.3)
	for b in _buf:
		(b[2] as Image).save_png(_dir.path_join("%s_%05d.png" % [b[0], b[1]]))
	print("BITTI kare=", _buf.size())
	quit(0)
