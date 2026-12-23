extends "res://tools/kale_vadisi/lich_cek.gd"
## Düşman kulesinin tek hedefli atışı: asker ve oyuncu üstünde uçuş + isabet kareleri.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/kule_atis_cek.gd -Out <klasör>


func _alev() -> Node2D:
	for b in get_nodes_in_group("enemy_projectiles"):
		if b.get("single") == true:
			return b
	return null


func _seri(ad: String, t: Node2D) -> void:
	for i in 600:
		await process_frame
		if _alev() != null:
			break
	await _wait(0.15)
	await _ad("%s_ucus" % ad)
	var alev: Node2D = _alev()
	print("ATIS %s kilit=%s" % [ad, alev.get("lock") if alev != null else "-"])
	for i in 600:
		await process_frame
		if _alev() == null:
			break
	await _wait(0.07)
	await _ad("%s_isabet" % ad)
	print("ATIS %s vardi" % ad)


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
	var t: Node2D = (load("res://scripts/base_tower.gd") as GDScript).call("find", self, 0)
	p.global_position = t.global_position + Vector2(-400, 40)
	await _wait(0.6)
	var asker: Node2D = (load("res://scripts/kale_asker.gd") as GDScript).new()
	asker.call("setup", 9001, 0, 1)
	main.add_child(asker)
	asker.global_position = t.global_position + Vector2(-170, 40)
	asker.set("state", 1)
	p.global_position = t.global_position + Vector2(-250, 40)
	await _seri("asker", t)
	asker.queue_free()
	p.global_position = t.global_position + Vector2(-160, 40)
	await _seri("oyuncu", t)
	quit()
