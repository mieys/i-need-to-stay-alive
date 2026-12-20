extends SceneTree


const SETS := [["uzunkilic", "tabanca", "yay"], ["boomerang", "fire_staff", "pence"], ["kalkan", "pompali", "topuz"], ["dagger", "tufek", "crossbow"], ["mizrak", "makineli", "arcane"], ["yinyang", "buz_asasi", "gokkusagi"], ["fisek", "tuftuf", "lightning_staff"]]
const AIMS := [Vector2(175, 0), Vector2(-175, 0), Vector2(20, 130), Vector2(-20, -130)]
const CROP := Vector2i(640, 560)

var _dir: String = OS.get_environment("RE_DIR")
var _only: String = OS.get_environment("RE_SETS")
var _buf: Array = []
var _p: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
	var r := Rect2i(Vector2i(c) - CROP / 2 - Vector2i(0, 30), CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	_buf.append([name, img.get_region(r)])


func _record(tag: String, sec: float, fps: float) -> void:
	var t0: int = Time.get_ticks_msec()
	var k: int = 0
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		if Time.get_ticks_msec() - t0 >= int(k * 1000.0 / fps):
			await _grab("%s_%03d" % [tag, k])
			k += 1
		await process_frame


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()


func _spawn(main: Node, at: Array) -> void:
	for o in at:
		var s: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		main.add_child(s)
		s.global_position = _p.global_position + o
		s.set("speed", 0.0)
		s.set("max_health", 600000.0)
		s.set("health", 600000.0)


func _run() -> void:
	await process_frame
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	var cid: int = int(OS.get_environment("RE_CHAR")) if OS.get_environment("RE_CHAR") != "" else 1
	gm.set("selected_char_id", cid)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(cid).get("skill", 1))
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
	_clear()
	_p = main.get_node("Player")
	_p.global_position += Vector2(30, 30)
	await _wait(4.0)
	print("SHOT pencere=", root.get_texture().get_size(), " gorunur=", root.get_visible_rect().size, " konum=", _p.global_position)
	var real: bool = OS.get_environment("RE_GERCEK") == "1"
	var hands: Node2D = (load("res://tools/proto_20261219/ruh_eli/ruh_elleri.gd") as GDScript).new() if not real else Node2D.new()
	if not real:
		hands.call("setup", _p)
	for si in SETS.size():
		if _only != "" and not _only.contains(str(si)):
			continue
		if not real:
			hands.call("clear_hands")
		for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
			w.queue_free()
		(_p.get("owned_weapon_nodes") as Array).clear()
		await _wait(0.2)
		for k in SETS[si]:
			_p.call("buy_weapon_copy", k, 1)
		_p.call("_reposition_weapon_icons")
		if not real:
			hands.call("set_mode", 1)
		for k in (0 if OS.get_environment("RE_YON") == "0" else AIMS.size()):
			_spawn(main, [AIMS[k]])
			await _wait(0.95)
			await _record("s%d_yon%d" % [si, k], 0.2, 15.0)
			_clear()
			await _wait(0.1)
		if OS.get_environment("RE_VURUS") != "":
			hands.call("set_mode", 1)
			if OS.get_environment("RE_VURUS") == "yukari":
				_p.global_position += Vector2(0, 70)
				await _wait(0.4)
			for k in ([3] if OS.get_environment("RE_VURUS") == "yukari" else [0, 1, 2, 3]):
				_spawn(main, [[Vector2(80, 0), Vector2(-80, 0), Vector2(0, 85), Vector2(0, -85)][k]])
				await _wait(0.5)
				await _record("vurus%d" % k, 1.5, 30.0)
				_clear()
				await _wait(0.2)
			var bash: int = 0
			var wrong: int = 0
			for q in hands.get("shield_log"):
				var dir := Vector2(sin(q[0] * PI / 4.0), cos(q[0] * PI / 4.0))
				bash += 1 if q[3] else 0
				if (q[1] as Vector2).x * dir.x > 0.01 or bool(q[2]) != (q[0] in [3, 4, 5]):
					wrong += 1
			print("SHOT kalkan kare=%d vurus_karesi=%d onde=%d" % [(hands.get("shield_log") as Array).size(), bash, wrong])
		elif si < 3:
			for m in ([1] if real else [0, 1]):
				if not real:
					hands.call("set_mode", m)
				await _wait(1.0)
				var tag: String = "s%d_m%d" % [si, m]
				await _record(tag + "_a_bos", 0.3, 15.0)
				_spawn(main, [Vector2(92, 8), Vector2(-120, 30), Vector2(40, 85)])
				await _record(tag + "_b_savas", 2.0, 15.0)
				Input.action_press("move_right")
				await _record(tag + "_c_yuru", 0.5, 15.0)
				Input.action_release("move_right")
				Input.action_press("move_left")
				await _record(tag + "_d_yuru", 0.5, 15.0)
				Input.action_release("move_left")
				_clear()
				await _record(tag + "_e_kin", 1.8, 15.0)
	print("SHOT kare=", _buf.size())
	for b in _buf:
		(b[1] as Image).save_png(_dir.path_join(b[0] + ".png"))
	print("BITTI")
	quit(0)
