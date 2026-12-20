extends SceneTree
## Yaratıkların kaleden eve iki yoldan yürüyüşünü ölçer (ekransız): YO satırları = konum, yürüyüşçü mü, hangi yol. Ortam: YO_SN (oyun saniyesi).


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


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
	await _wait(2.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var p: Node2D = main.get_node("Player")
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	var park := Vector2(2128, 1300)
	if OS.get_environment("YO_YER") != "":
		var c: PackedStringArray = OS.get_environment("YO_YER").split(",")
		park = Vector2(float(c[0]), float(c[1]))
	Engine.time_scale = 4.0
	var sec: float = float(OS.get_environment("YO_SN")) if OS.get_environment("YO_SN") != "" else 100.0
	var last: Dictionary = {}
	var start: float = float(gm.get("game_time"))
	var via := [{}, {}]
	var adim: int = 0
	while float(gm.get("game_time")) - start < sec and Time.get_ticks_msec() - t0 < 75000:
		p.global_position = park
		await _wait(1.0)
		adim += 1
		var march: Node = get_first_node_in_group("base_march")
		var m: Dictionary = march.get("marchers") if march else {}
		var still := 0
		var pocket := 0
		var raid := 0
		var n := 0
		for e in get_nodes_in_group("enemies"):
			if not (e is Node2D) or (e as Node).is_in_group("mission_copies") or e.get("is_boss") == true or e.is_in_group("forest_boss"):
				continue
			n += 1
			var id: int = e.get_instance_id()
			var q: Vector2 = e.global_position
			if q.x < 3000.0 and q.x > 1300.0:
				via[0 if q.y < 1060.0 else 1][id] = true
			raid += 1 if e.has_meta(&"raider") else 0
			if OS.get_environment("YO_IZ") != "" and q.x > 2976.0:
				print("IZ %.0f %s %.2f %.2f %s %s" % [float(gm.get("game_time")) - start, str(e.get("_ew_slot")), q.x / 16.0, q.y / 16.0, str(m.has(id)), str(m[id].get("goal", Vector2.ZERO) / 16.0) + " " + str(m[id]["i"]) + " " + str(m[id]["stuck"]) if m.has(id) else "-"])
			var stuck: bool = last.has(id) and q.distance_to(last[id]) < 8.0 and not e.has_meta(&"raider")
			last[id] = q
			if stuck:
				still += 1
				if adim % 3 == 0:
					print("YO DURAN %s konum=%s yuruyen=%s uygun=%s yuva=%s gruplar=%s meta=%s yol=%d" % [e.get("enemy_type"), q / 16.0, m.has(id), march.call("eligible", e), e.get("_ew_slot"), e.get_groups(), e.get_meta_list(), (march.call("path_from", q, id) as PackedVector2Array).size()])
			if q.x > 3000.0 and q.x < 3050.0 and q.y > 1000.0:
				pocket += 1
		print("YO t=%.0f yaratik=%d yuruyen=%d baskin=%d duran=%d cep=%d ust=%d alt=%d rota=%s" % [float(gm.get("game_time")) - start, n, m.size(), raid, still, pocket, via[0].size(), via[1].size(), str((march.get("routes") as Array).map(func(r): return r.size())) if march else "-"])
	quit(0)
