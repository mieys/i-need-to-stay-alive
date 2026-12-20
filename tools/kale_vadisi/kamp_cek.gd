extends SceneTree
## Kale kampı görüntüleri (madde 1375).
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/kamp_cek.gd -Out <klasör>

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("kamp_%s.png" % ad))


func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var p: Node2D = main.get_node("Player")
	var m: Node = get_first_node_in_group("kale_kampi_mgr")
	m.call("add_resource", 140)
	m.call("host_request", 1)
	m.call("host_request", 1)
	for i in m.workers.size():
		m.workers[i].t = [21.0, 8.0, 5.0, 2.5][i]
	p.global_position = Vector2(700, 1135)
	await _wait(2.0)
	await _shot("1_kapi")
	p.global_position = Vector2(724, 1400)
	await _wait(2.0)
	await _shot("2_uretici")
	p.global_position = Vector2(860, 1475)
	await _wait(2.0)
	await _shot("3_araba")
	var tree: Vector2 = load("res://scripts/kale_vadisi_meta.gd").ORMAN_AGACLARI[0][0]
	p.global_position = tree + Vector2(0, 3)
	await _wait(1.5)
	await _shot("4_kesme")
	p.global_position = Vector2(1120, 640)
	await _wait(2.5)
	await _shot("5_kule")
	for n in main.find_children("*", "", true, false):
		if "cycle_time" in n:
			n.set("cycle_time", 450.0)
	p.global_position = Vector2(690, 1140)
	await _wait(2.0)
	await _shot("6_gece")
	p.global_position = Vector2(1300, 600)
	await _wait(1.5)
	await _shot("7_gece_cit")
	quit()
