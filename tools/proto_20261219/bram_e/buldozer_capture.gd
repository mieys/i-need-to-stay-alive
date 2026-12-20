extends SceneTree

const CROP := Vector2i(760, 560)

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
	_player.call("set_physics_process", true)
	var names: Array = ["enemy_agac1"]
	for nm: String in ["enemy_goblin1", "enemy_iskelet1", "enemy_ork1", "enemy_mantar1"]:
		if ResourceLoader.exists("res://scenes/creatures/%s.tscn" % nm):
			names.append(nm)
	var all: Array = []
	for i in 16:
		var e: Node2D = (load("res://scenes/creatures/%s.tscn" % names[i % names.size()]) as PackedScene).instantiate()
		main.add_child(e)
		e.global_position = _player.global_position + Vector2(-60.0 - 22.0 * float(i / 4), -36.0 + 22.0 * float(i % 4))
		e.set("max_health", 1.0e9)
		e.set("health", 1.0e9)
		all.append(e)
	await _wait(0.3)
	await _shot("0_once")
	var input: Dictionary = {"v": Vector2.LEFT}
	_player.set("input_override", _Pad.new(input))
	_player.call("_dmc_toggle_e")
	var pile: Node2D = _player.get_node("DemirciBuldozer")
	print("BE aktif=%s zoom=%s" % [_player.get("_dmc_e_active"), _player.get_viewport().get_camera_2d().zoom])
	await _wait(0.55)
	print("BE yigin=%d agirlik=%d" % [pile.call("count"), pile.call("weight")])
	await _shot("1_yigin")
	input["v"] = Vector2.DOWN
	await _wait(0.3)
	await _shot("2_donus")
	print("BE donus yigin=%d havada=%d" % [pile.call("count"), pile.call("airborne")])
	input["v"] = Vector2.RIGHT
	await _wait(0.45)
	await _shot("3_donus2")
	print("BE donus2 yigin=%d havada=%d aktif=%s" % [pile.call("count"), pile.call("airborne"), _player.get("_dmc_e_active")])
	if _player.get("_dmc_e_active"):
		_player.call("_dmc_toggle_e")
	await _wait(0.24)
	await _shot("4_cakma")
	await _wait(0.2)
	await _shot("5_sonra")
	await _wait(1.0)
	var lost: int = 0
	for e: Variant in all:
		if is_instance_valid(e) and float(e.get("health")) < 1.0e9 - 1.0:
			lost += 1
	print("BE hasar alan=%d/%d durum=%s evre=%s" % [lost, all.size(), _player.get("skill2_state"), _player.get("_dmc_bull_phase")])
	input["v"] = Vector2.LEFT
	_player.set("skill2_state", "ready")
	_player.call("_dmc_toggle_e")
	var t1: int = Time.get_ticks_msec()
	while bool(_player.get("_dmc_e_active")) and Time.get_ticks_msec() - t1 < 5000:
		await process_frame
	print("BE duz kosu %.2f sn evre=%s yer=%s" % [float(Time.get_ticks_msec() - t1) / 1000.0, _player.get("_dmc_bull_phase"), str(_player.global_position)])
	await _wait(0.25)
	await _shot("6_bitis")
	print("BITTI")
	quit()


class _Pad extends RefCounted:
	var d: Dictionary

	func _init(x: Dictionary) -> void:
		d = x

	func move_vector() -> Vector2:
		return d["v"]

	func just_pressed(_a: StringName) -> bool:
		return false

	func held(_a: StringName) -> bool:
		return false

	func spirit_id() -> String:
		return ""

	func pet_kind() -> String:
		return ""
