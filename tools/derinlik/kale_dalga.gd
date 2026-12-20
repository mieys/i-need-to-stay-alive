extends SceneTree
## Kale Kuşatması dalga modu görüntüleri (2026-12-18): dalga afişi + sayaç, orman bossu (bekler / savaşır), kutu patlaması, boss dalgası, takım güçlenmesi.
## Gizli masaüstü: dort_kose_tur.ps1 -Betik res://tools/derinlik/kale_dalga.gd -Out <klasör>

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("dalga_%s.png" % name))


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
	var sp: Node = main.get_node("EnemySpawner")
	await _wait(1.2)
	await _shot("1_afis")
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	p.global_position = Vector2(2128 - 330, 600)
	await _wait(3.5)
	await _shot("2_orman_bekler")
	p.global_position = Vector2(2128 - 140, 560)
	await _wait(2.5)
	await _shot("3_orman_savas")
	p.global_position = Vector2(2056, 1480)
	await _wait(2.0)
	var crate: Node = null
	for c in get_nodes_in_group("forest_crates"):
		if crate == null or c.global_position.distance_to(p.global_position) < crate.global_position.distance_to(p.global_position):
			crate = c
	p.global_position = crate.global_position + Vector2(110, 20)
	await _wait(0.6)
	crate.take_damage(1.0e9)
	await _wait(0.15)
	await _shot("4_kutu_an")
	await _wait(0.6)
	await _shot("5_kutu_son")
	p.global_position = Vector2(3200, 1230)
	sp.call("debug_jump_to_tier", 5)
	await _wait(3.0)
	await _shot("6_boss_dalgasi")
	for b in get_nodes_in_group("boss"):
		b.die()
	await _wait(2.0)
	get_first_node_in_group("forest_boss").die()
	await _wait(1.2)
	await _shot("7_guclenme")
	quit(0)
