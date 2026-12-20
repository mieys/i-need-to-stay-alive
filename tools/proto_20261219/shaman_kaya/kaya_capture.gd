extends SceneTree

const CROP := Vector2i(1360, 440)

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null
var _cam_at: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * _cam_at * (float(img.get_width()) / 1920.0)
	return img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 12)
	gm.set("selected_character", int(chars.DEFS[12]["skill"]))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var main: Node2D = current_scene as Node2D
	main.set("_run_end_recorded", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.0)
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	main.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	(main.get_node("HUD") as CanvasLayer).visible = false
	_player = main.get_node("Player")
	_player.global_position += Vector2(-170.0, 100.0)
	_player.set("max_health", 1.0e6)
	_player.set("health", 1.0e6)
	_player.set("level", 10)
	_player.set("item_shield_max", 1.0e5)
	_player.set("item_shield_hp", 1.0e5)
	_player.set("facing", "right")
	if OS.get_environment("KY_EVO") == "1":
		for id in ["shaman_q1", "shaman_qf"]:
			_player.call("apply_skill_evolution", id, true)
	var es: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn")
	for n in 12:
		var e: Node2D = es.instantiate()
		e.set("speed", 0.0)
		main.add_child(e)
		e.global_position = _player.global_position + Vector2(70.0 + (n % 6) * 34.0, -14.0 + (n / 6) * 26.0)
		e.set("max_health", 1.0e9)
		e.set("health", 1.0e9)
	await _wait(0.6)
	_cam_at = _player.global_position + Vector2(185.0, 0.0)
	_player.call("_shaman_try_boulder")
	var b: Node2D = _player.get("_shaman_boulder")
	print("KY basla oyuncu=%s kaya=%s yol=%.0f" % [_player.global_position, b.global_position, b.get("roll_left")])
	var idx: int = 0
	for f in 230:
		await process_frame
		if f == 110:
			_player.set("_toggle_opened_msec", {})
			_player.call("_shaman_try_boulder")
		if f % 4 == 0:
			(await _grab()).save_png(_dir.path_join("k_%03d.png" % f))
			idx += 1
		if f % 20 == 0 and is_instance_valid(b):
			print("KY f=%d faz=%s kat=%s cap=%.0f yer=%s" % [f, b.get("phase"), b.get("tier"), b.call("diameter"), b.global_position])
	print("KY bitti kaya_var=%s" % is_instance_valid(b))
	print("BITTI")
	quit()
