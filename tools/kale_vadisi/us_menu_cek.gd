extends "res://tools/kale_vadisi/kamp_cek.gd"
## Asker üssü menüsü (2026-12-20): kaynaklı / kaynaksız, seviye kartları açıkken; tuş 1 işçi alır, kart seçmez.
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
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		if n.name in [&"HUD", &"KampArayuz", &"HedefArayuz"]:
			(n as CanvasLayer).visible = true
	var m: Node = get_first_node_in_group("kale_kampi_mgr")
	var at: Vector2 = (m.get("info")["uretici"] as Vector2) + Vector2(40, 14)
	p.global_position = at
	await _wait(0.6)
	await _ad("us_bos")
	m.set("kaynak", 137)
	get_nodes_in_group("ally_towers")[0].call("set_health_value", 2100.0)
	current_scene.call("_show_level_up_screen", 3)
	for i in 8:
		p.global_position = at
		await _wait(0.15)
	await _ad("us_kart")
	var screen: Node = current_scene.get("_active_level_up_screen")
	for code: Key in [KEY_1, KEY_2, KEY_3]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		root.push_input(e)
		await _wait(0.1)
	print("US yan=", screen.get("side_panel"), " secildi=", screen.get("_has_chosen"), " isci=", m.workers.size(), " kaynak=", m.kaynak, " asker=", get_first_node_in_group("kale_ordu_mgr").call("alive_count"))
	await _ad("us_sonra")
	for yer: Array in [["us_cadir", m.info["cadirlar"][1]], ["us_depo", m.info["depo"]], ["us_araba", m.info["araba"]]]:
		p.global_position = (yer[1] as Vector2) + Vector2(0, 26)
		await _wait(0.5)
		await _ad(yer[0])
	var kule: Node2D = get_nodes_in_group("ally_towers")[0]
	for lv in [1, 2, 3]:
		if lv > 1:
			m.set("kaynak", 200)
			get_nodes_in_group("ally_towers").map(func(t): t.call("upgrade"))
		p.global_position = kule.global_position + Vector2(90, 40)
		await _wait(0.9)
		if lv == 2:
			kule.call("take_siege_damage", 500.0)
			await _wait(0.3)
		print("KULE ", lv, " kalkan=", kule.shield, " sv=", kule.level, " can=", kule.health)
		await _ad("us_kule%d" % lv)
	p.global_position = at
	await _wait(0.5)
	await _ad("us_son")
	p.global_position = at + Vector2(400, -300)
	await _wait(0.5)
	await _ad("us_uzak")
	quit()
