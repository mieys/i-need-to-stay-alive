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
	var gm2: Node = root.get_node("GameManager")
	gm2.set("owned_weapons", [{"key": "mincika", "level": 1}])
	print("KY al ", _p.call("buy_weapon_copy", "mincika", 1))
	var w: Node = (_p.get("owned_weapon_nodes") as Array)[0]
	if OS.get_environment("MK_FINAL") == "1":
		w.call("set_enchant", {"id": "ayaklari_yerden", "ups": [0, 1, 2, 3], "final": true})
	var rp: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	main.add_child(rp)
	rp.call("setup", 77, 5, "Dost")
	rp.global_position = home + Vector2(-85, 0)
	rp.set("_target_position", rp.global_position)
	rp.call("update_weapon_visuals", ["mincika"])
	_n = 0
	_tag = "oyun"
	await _fr(1.6)
	Input.action_press("move_right" if InputMap.has_action("move_right") else "ui_right")
	await _fr(0.5)
	Input.action_release("move_right" if InputMap.has_action("move_right") else "ui_right")
	_spawn()
	var last: int = 0
	var step: int = int(w.get("_mincika_combo"))
	for i in 90:
		var now: int = int(w.get("_mincika_combo"))
		if now != step:
			step = now
			var pl: Dictionary = w.get("_mincika_plan")
			var off: Vector2 = rp.global_position - _p.global_position
			var aim: Vector2 = (pl["keys"][2][1] as Vector2) + off
			rp.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": (pl["dir"] as Vector2).x, "direction_y": (pl["dir"] as Vector2).y,
				"target_pos_x": aim.x, "target_pos_y": aim.y, "mk": pl["k"], "mk_size": 1.0, "mk_speed": 1.0, "mk_dragon": pl["dragon"], "chain_hold": 0.0})
			last += 1
		await _fr(0.05)
	var hp: Array = []
	for s in _slimes:
		if is_instance_valid(s):
			hp.append(6000000.0 - float(s.get("health")))
	print("KY vurus=", last, " kare=", _n, " hasar=", hp)
	print("BITTI")
	quit(0)
