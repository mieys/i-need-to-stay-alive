extends SceneTree
## Kale Vadisi karanlık makyaj görüntüleri (madde 1377): gündüz + gece.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/makyaj_cek.gd -Out <klasör>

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
	root.get_texture().get_image().save_png(_out.path_join("mk_%s.png" % ad))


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
	var yer := {"1_avlu": Vector2(3560, 1330), "2_kuzey": Vector2(3040, 640), "3_iskelet": Vector2(2850, 1430), "4_mezar": Vector2(3270, 980), "5_in": Vector2(2128, 660), "6_kisla": Vector2(3440, 1640), "7_harabe": Vector2(2200, 1460), "8_harabe2": Vector2(2400, 1330), "9_gecis": Vector2(2660, 760), "10_gecis": Vector2(2600, 1640)}
	for k: String in yer:
		p.global_position = yer[k]
		await _wait(1.2)
		await _shot(k)
	for n in main.find_children("*", "", true, false):
		if "cycle_time" in n:
			n.set("cycle_time", 450.0)
	for k: String in ["1_avlu", "2_kuzey"]:
		p.global_position = yer[k]
		await _wait(1.2)
		await _shot("gece_" + k)
	var m: Node = get_first_node_in_group("kale_sus_mgr")
	var acik := 0
	for q: Dictionary in m.get("pieces"):
		acik += 1 if (q["node"] as Sprite2D).visible else 0
	print("sus: ", (m.get("pieces") as Array).size(), " gorunen: ", acik)
	quit()
