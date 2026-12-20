extends SceneTree

const CROP := Vector2i(620, 560)

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * _player.global_position * (float(img.get_width()) / 1920.0)
	return img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _shot(nm: String) -> void:
	(await _grab()).save_png(_dir.path_join(nm + ".png"))
	print("BE %s oyuncu=%s" % [nm, str(_player.global_position)])


func _orange(img: Image) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.r > 0.7 and c.g > 0.35 and c.g < 0.65 and c.b < 0.3:
				n += 1
	return n


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 17)
	gm.set("selected_character", int(chars.DEFS[17]["skill"]))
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
	_player.set("health", 5.0e5)
	_player.set("level", 10)
	var es: PackedScene = load("res://scenes/creatures/enemy_agac1.tscn")
	for off: Vector2 in [Vector2(50, -8), Vector2(-48, 22)]:
		var e: Node2D = es.instantiate()
		e.set("speed", 0.0)
		main.add_child(e)
		e.global_position = _player.global_position + off
		e.set("max_health", 1.0e9)
		e.set("health", 1.0e9)
	await _wait(0.8)
	var base: int = _orange(await _grab())
	_player.call("_dmc_toggle_e")
	print("BE e_aktif=%s bolge=%s ic=%s" % [_player.get("_dmc_e_active"), _player.get("is_in_merchant_zone"), _player.get("is_indoors")])
	await _wait(1.3)
	print("BE halka_pikseli once=%d e_acik=%d" % [base, _orange(await _grab())])
	await _shot("1_e")
	_player.call("_activate_skill")
	for i in 4:
		_player.call("take_damage", 1.0e5, null)
		await _wait(0.2)
	await _shot("2_e_q")
	_player.set("_toggle_opened_msec", {})
	_player.call("_cancel_active_skill_early")
	await _wait(0.2)
	await _shot("3_q_patlama")
	await _wait(1.0)
	_player.call("_activate_skill3")
	await _wait(1.2)
	await _shot("4_e_r")
	Input.action_press("move_left")
	await _wait(0.5)
	await _shot("5_yururken")
	Input.action_release("move_left")
	_player.set("_toggle_opened_msec", {})
	_player.call("_dmc_toggle_e")
	_player.call("_cancel_active_skill3_early")
	await _wait(0.8)
	await _shot("6_kapali")
	print("BE kor_kuresi alindi=%s" % _player.call("acquire_item", "kor_kuresi", {}, 0))
	await _wait(1.8)
	await _shot("7_kor_kuresi")
	print("BITTI")
	quit()
