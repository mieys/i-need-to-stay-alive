extends SceneTree
## Rün kaldırımı görüntüleri (madde 1374): boşta, dolarken, dolunca, dinlenirken; gündüz + gece.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/run_kaldirimi/run_cek.gd -Out <klasör>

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
	root.get_texture().get_image().save_png(_out.path_join("run_%s.png" % ad))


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
	var m: Node = get_first_node_in_group("rune_pads_mgr")
	p.global_position = Vector2(1648, 1245)
	await _wait(2.5)
	await _shot("1_sol_bosta")
	p.global_position = Vector2(2128, 1376)
	await _wait(6.2)
	await _shot("2_orta_dolarken")
	m.pads[1]["progress"] = 0.985
	await _wait(0.45)
	await _shot("3_orta_dolunca")
	m.pads[1]["rest"] = 100.0
	await _wait(2.5)
	await _shot("4_orta_dinlenirken")
	for n in main.find_children("*", "", true, false):
		if "cycle_time" in n:
			n.set("cycle_time", 450.0)
			print("gece: ", n.name)
	p.global_position = Vector2(2704, 1150)
	m.pads[2]["progress"] = 0.5
	await _wait(2.0)
	await _shot("5_sag_gece")
	quit(0)
