extends SceneTree

var _gm: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	img = img.get_region(Rect2i(w / 2 - 240, h / 2 - 200, 480, 300))
	img.save_png(OS.get_environment("CAP_OUT").path_join("%s_%s.png" % [OS.get_environment("HARITA"), name]))


func _wait(sec: float) -> void:
	var t: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 1)
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_character", chars.get_def(1).get("skill", 1))
	_gm.set("selected_start_weapon", "sword")
	_gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	var t1: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 45000 and bool(_gm.get("invasion_pending")):
		paused = false
		await process_frame
	var house: Node = main.get_node("HouseInterior")
	var p: Node2D = main.get_node("Player")
	house.call("_do_exit_house")
	await _wait(1.0)
	await _shot("1_kapali")
	house.call("_enter_house")
	await _wait(0.12)
	await _shot("2_aciliyor")
	await _wait(0.16)
	await _shot("3_acik")
	print("KP iceride=%s" % p.get("is_indoors"))
	await _wait(1.6)
	print("KP iceride_sonra=%s" % p.get("is_indoors"))
	house.call("_exit_house")
	await _wait(0.5)
	await _shot("4_cikis_acik")
	await _wait(1.2)
	await _shot("5_cikis_kapandi")
	print("KP bitti")
	quit()
