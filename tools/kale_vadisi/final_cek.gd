extends "res://tools/kale_vadisi/kamp_cek.gd"
## Kale Kuşatması finali (2026-12-21): 30 dk geri sayım -> öfkeli Minotor. Süreyi atlar, boss'u izler, öldürüp zaferi doğrular.


func _ad(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("final_%s.png" % ad))


func _boss() -> Node:
	for b in get_nodes_in_group("boss"):
		if is_instance_valid(b) and str(b.get_meta("creature_id", "")) == "minotaur9":
			return b
	return null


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
	p.global_position = Vector2(1500, 1220)
	await _wait(2.0)
	var war: Node = get_first_node_in_group("koridor_savasi")
	print("FN kule=%d cekirdek=%d hedef='%s'" % [get_nodes_in_group("base_towers").size(), get_nodes_in_group("castle_core").size(), war.call("goal_text")])
	gm.set("game_time", 1740.0)
	await _wait(1.0)
	print("FN geri sayim hedef='%s'" % war.call("goal_text"))
	await _ad("1_sayac")
	gm.set("game_time", 1798.0)
	var b: Node = null
	for i in 40:
		await _wait(0.5)
		b = _boss()
		if b != null:
			break
	if b == null:
		print("FN HATA boss dogmadi")
		quit()
		return
	print("FN boss dogdu hp=%.0f kalkan=%.0f hasar=%.0f olcek=%s hedef='%s' bossgrubu=%s" % [b.max_health, b.item_shield_max, b.contact_damage, str(b.scale), war.call("goal_text"), b.is_in_group("boss")])
	var mc: Object = b.get("_abilities").get("_minotaur")
	print("FN yetenek=%s final=%s" % [mc != null, mc.get("_final") if mc != null else "-"])
	p.global_position = b.global_position + Vector2(380, 0)
	var last_phase: int = -1
	var counts: Dictionary = {}
	var t: float = 0.0
	var shot: int = 0
	while t < 40.0 and is_instance_valid(b) and b.get("is_dead") != true:
		await _wait(0.1)
		t += 0.1
		var ph: int = int(mc.get("phase"))
		if ph != last_phase:
			last_phase = ph
			if ph == 1:
				var key: String = "mod%d" % int(mc.get("mode"))
				counts[key] = int(counts.get(key, 0)) + 1
				print("FN t=%.1f windup mod=%d combo=%s dist=%.0f" % [t, int(mc.get("mode")), mc.get("_combo_next"), b.global_position.distance_to(p.global_position)])
		if t > 6.0 and shot < 2 and ph == 1:
			shot += 1
			await _ad("2_hucum_%d" % shot)
	print("FN 40 sn ozet=%s" % str(counts))
	if is_instance_valid(b) and b.get("is_dead") != true:
		b.call("take_damage_host", 1.0e13, false, 100.0, 0)
	await _wait(3.0)
	print("FN oldu=%s zafer=%s faz=%d hedef='%s'" % [(not is_instance_valid(b)) or b.get("is_dead") == true, gm.get("victory_reached"), int(get_first_node_in_group("enemy_spawner").call("get_run_phase")), war.call("goal_text")])
	await _ad("3_son")
	quit()
