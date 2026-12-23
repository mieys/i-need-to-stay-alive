extends "res://tools/kale_vadisi/kamp_cek.gd"
## Tek yollu Kale Kuşatması (2026-12-20): görüntüler + kule sırası / mola / hedef / asker denemesi.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/tek_yol_cek.gd -Out <klasör>


func _ad(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("yol_%s.png" % ad))


func _rapor(ad: String) -> void:
	var war: Node = get_first_node_in_group("koridor_savasi")
	var foes: Array = get_nodes_in_group("base_towers").map(func(t): return "%d:%.0f%s%s" % [t.target_index, t.health, " KILIT" if t.locked else "", " HEDEF" if t.is_in_group("enemies") else ""])
	var ally: Array = get_nodes_in_group("ally_towers").map(func(t): return roundf(t.health))
	var ordu: Node = get_first_node_in_group("kale_ordu_mgr")
	var asker: Array = ordu.units.values().map(func(u): return [(u.global_position as Vector2).round(), u.state])
	var core: Node = get_first_node_in_group("castle_core")
	var n: int = 0
	for e in get_nodes_in_group("enemies"):
		n += 1 if e.get("_ew_slot") != null and not e.is_in_group("forest_boss") else 0
	print("TY %s | hedef='%s' mola=%.1f | dusman=%s | bizim=%s | kale=%s | asker=%s | yaratik=%d | gorev=%s run=%s sampiyon=%d" % [ad, war.call("goal_text"), war.calm, foes, ally,
			("%.0f%s" % [core.health, " KILIT" if core.locked else ""]) if core else "-", asker, n, current_scene.get_node_or_null("WorldEventManager") != null,
			get_first_node_in_group("rune_pads_mgr") != null, get_nodes_in_group("kale_sampiyonlari").size()])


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
	p.global_position = Vector2(1064, 1180)
	await _wait(2.0)
	_rapor("bas")
	await _ad("1_ev")
	p.global_position = Vector2(760, 1130)
	await _wait(1.5)
	await _ad("2_kamp")
	p.global_position = Vector2(1500, 1220)
	Engine.time_scale = 4.0
	await _wait(8.0)
	_rapor("savunma")
	for i in 14:
		await _wait(0.5)
		if get_nodes_in_group("enemies").any(func(e): return e.get("_ew_slot") != null and e.global_position.distance_to(Vector2(1776, 1180)) < 200.0):
			break
	Engine.time_scale = 1.0
	p.global_position = Vector2(1700, 1230)
	for i in 6:
		await _wait(0.35)
		if i % 2 == 1:
			await _ad("3_kulemiz_%d" % i)
	_rapor("kulemiz")
	p.global_position = Vector2(2110, 1230)
	Engine.time_scale = 4.0
	await _wait(4.0)
	Engine.time_scale = 1.0
	_rapor("asker_yuruyus")
	await _ad("4_dusman_kule1")
	var t2: Node = load("res://scripts/base_tower.gd").find(self, 1)
	t2.call("take_damage", 5000.0)
	t2.call("take_damage_host", 5000.0)
	get_first_node_in_group("castle_core").call("take_damage", 5000.0)
	_rapor("kilitli_vurus")
	load("res://scripts/base_tower.gd").find(self, 0).call("take_damage_host", 1.0e9)
	await _wait(1.0)
	_rapor("kule1_dustu")
	await _ad("5_mola")
	p.global_position = Vector2(2700, 1230)
	await _wait(1.5)
	await _ad("6_kule2_3")
	for i in [1, 2]:
		load("res://scripts/base_tower.gd").find(self, i).call("take_damage_host", 1.0e9)
		await _wait(0.6)
	_rapor("kuleler_bitti")
	p.global_position = Vector2(3100, 1180)
	await _wait(1.5)
	await _ad("7_kale")
	p.global_position = Vector2(2128, 640)
	await _wait(1.5)
	await _ad("8_in")
	get_first_node_in_group("castle_core").call("take_damage_host", 1.0e9)
	await _wait(1.5)
	_rapor("zafer")
	await _ad("9_zafer")
	quit()
