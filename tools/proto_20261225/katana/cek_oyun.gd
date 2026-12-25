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
	var kinds := ["enemy_zombie1", "enemy_ork1", "enemy_iskelet1", "enemy_slime1", "enemy_golem1", "enemy_agac1"]
	for i in kinds.size():
		var path := "res://scenes/creatures/%s.tscn" % kinds[i]
		if not ResourceLoader.exists(path):
			continue
		var s: Node2D = (load(path) as PackedScene).instantiate()
		s.set_meta("creature_id", kinds[i].trim_prefix("enemy_"))
		current_scene.add_child(s)
		s.global_position = _p.global_position + Vector2.from_angle(TAU * float(i) / 6.0 + 0.4) * 78.0
		s.set("speed", 0.0)
		s.set("contact_damage", 0.0)
		s.set("max_health", 12.0)
		s.set("health", 12.0)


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
	gm2.set("owned_weapons", [{"key": "katana", "level": 1, "enchant": {"id": "sessiz_kesik", "ups": [], "final": false}}])
	print("KY al ", _p.call("buy_weapon_copy", "katana", 1))
	_n = 0
	_tag = "oyun"
	await _fr(0.7)
	Input.action_press("move_right")
	await _fr(0.5)
	Input.action_release("move_right")
	await _fr(0.3)
	if OS.get_environment("MK_GALERI") == "1":
		await _gallery()
	else:
		_spawn()
		await _fr(6.0)
	print("KY oldurme ", gm2.get("run_kills"), " kritik ", _p.get("katana_crit_kills"))
	print("BITTI")
	quit()


func _gallery() -> void:
	for w in _p.get("owned_weapon_nodes"):
		w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	var kinds := ["goblin1", "ork1", "zombie1", "iskelet1", "slime1", "golem1", "agac1", "hayalet1", "rat1", "minotaur1", "mantar1", "vampire1"]
	var made: Array = []
	for i in kinds.size():
		var s: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % kinds[i]) as PackedScene).instantiate()
		s.set_meta("creature_id", kinds[i])
		current_scene.add_child(s)
		s.global_position = _p.global_position + Vector2(-126.0 + 84.0 * float(i % 4), -84.0 + 84.0 * float(i / 4))
		s.set("speed", 0.0)
		made.append(s)
	_p.visible = false
	await _fr(0.4)
	for i in made.size():
		if is_instance_valid(made[i]):
			print("KY kes ", kinds[i], " ", made[i].call("_cut_start", 100 + i % 2, false))
			made[i].set_physics_process(false)
	await _fr(3.6)
