extends SceneTree


const WEAPONS := ["uzunkilic", "tabanca", "yay"]
const CROP := Vector2i(640, 560)

var _dir: String = OS.get_environment("RE_DIR")
var _cid: int = int(OS.get_environment("RE_CHAR"))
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
	_p.global_position += Vector2(30, 30)
	await _wait(3.0)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	await _wait(0.2)
	for k in WEAPONS:
		_p.call("buy_weapon_copy", k, 1)
	_p.call("_reposition_weapon_icons")
	for o in [Vector2(92, 8), Vector2(-120, 30), Vector2(40, 85)]:
		var s: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		main.add_child(s)
		s.global_position = _p.global_position + o
		s.set("speed", 0.0)
		s.set("max_health", 600000.0)
		s.set("health", 600000.0)
	await _wait(1.0)
	_p.call("apply_skill_evolution", "talon_r1", true)
	for v in 4:
		_p.call("_skill_talon_mirror_form")
		var fx: Node = null
		if v > 0:
			for c in _p.get_children():
				if c.get_script() != null and (c.get_script() as Script).resource_path.ends_with("fx_talon_form.gd"):
					c.free()
			fx = (load("res://tools/proto_20261222/talon_r/form_v2.gd") as GDScript).new()
			fx.set("variant", v)
			_p.add_child(fx)
		await _wait(0.12)
		await _grab("v%d_acilis" % v)
		await _wait(0.9)
		for k in 6:
			await _grab("v%d_a%02d" % [v, k])
			await _wait(0.05)
		_p.call("_skill_talon_weapon_salvo")
		await _wait(0.4)
		for k in 14:
			await _grab("v%d_b%02d" % [v, k])
			await _wait(0.03)
		_p.call("_end_talon_weapon_salvo")
		_p.call("_end_talon_mirror_form")
		if fx != null:
			fx.call("off")
		await _wait(0.8)
	for b in _buf:
		(b[1] as Image).save_png(_dir.path_join(b[0] + ".png"))
	print("BITTI kare=", _buf.size())
	quit(0)
