extends "res://tools/kale_vadisi/kamp_cek.gd"
## Düşman kulelerindeki Kızıl Lich (2026-12-20): üç kule, dört yöne büyü kareleri.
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
	var bt: GDScript = load("res://scripts/base_tower.gd")
	for k in 3:
		var t: Node2D = bt.call("find", self, k)
		for j in k:
			var once: Node = bt.call("find", self, j)
			if once:
				once.call("take_damage_host", 1.0e9)
		await _wait(0.6)
		for yon: Array in ([["sol", Vector2(-150, 40)], ["sag", Vector2(150, 40)], ["asagi", Vector2(20, 130)], ["yukari", Vector2(0, -130)]] if k == 2 else [["sol", Vector2(-150, 40)]]):
			p.global_position = t.global_position + yon[1]
			await _wait(0.5)
			for i in 400:
				await process_frame
				if float(t.get("_pending")) > 0.0:
					break
			await _wait(0.42)
			await _ad("lich%d_%s_a" % [k + 1, yon[0]])
			await _wait(0.2)
			await _ad("lich%d_%s_b" % [k + 1, yon[0]])
	quit()
