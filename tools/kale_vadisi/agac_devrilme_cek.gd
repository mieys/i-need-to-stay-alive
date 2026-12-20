extends SceneTree
## Ağaç devrilme görüntüleri: işçi ağacı + oyuncu ağacı.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/agac_devrilme_cek.gd -Out <klasör>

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
	var w: Node2D = m.workers[0]
	var w2: Node2D = m.workers[1]
	var base: float = w.call("first_trip") + 8.0 - 5.4
	p.global_position = Vector2(512, 1140)
	w.t = base - 1.2
	w2.t = w2.call("first_trip") + 8.0 - 5.4 - 3.5
	await _wait(0.6)
	for k in 14:
		print("CAP isci yas=%.2f clip=%s dusuk=%s" % [w.call("tree_age", w.t), w._anim.animation, w._down])
		await _shot("isci_%02d" % k)
		await _wait(0.5)
	var trees: Node = get_first_node_in_group("forest_trees_mgr")
	var trunk: Vector2 = trees.trees[0]["trunk"]
	p.global_position = trunk + Vector2(-20, -10)
	var t1: int = Time.get_ticks_msec()
	while not trees.trees[0]["broken"] and Time.get_ticks_msec() - t1 < 8000:
		paused = false
		await process_frame
	print("CAP oyuncu kirildi=%s fx=%s" % [trees.trees[0]["broken"], trees.trees[0].has("fall")])
	for k in 14:
		await _shot("oyuncu_%02d" % k)
		await _wait(0.45)
	quit()
