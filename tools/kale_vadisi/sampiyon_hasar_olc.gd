extends SceneTree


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
	var weapon: String = OS.get_environment("WPN") if OS.get_environment("WPN") != "" else "sword"
	gm.set("selected_start_weapon", weapon)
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
	var war: Node = get_first_node_in_group("koridor_savasi")
	war.get("slots")[0]["left"] = 0.05
	war.get("slots")[1]["left"] = 999.0
	war.get("slots")[2]["left"] = 999.0
	await _wait(0.5)
	var script: GDScript = load("res://scripts/kale_sampiyon.gd")
	var points: Array = script.lane_points(0)
	var mid: Vector2 = script.lane_point(points, script.lane_length(points) * 0.5)
	var c: Node2D = war.call("champion", 0)
	c.global_position = mid
	c.set("lane", 0)
	p.global_position = mid + Vector2(0, 40)
	print("HO silah=%s sahip=%d can=%.0f/%.0f kalkan=%.0f ev_sahibi=%s gruplar=%s" % [weapon, (p.get("owned_weapon_nodes") as Array).size(),
			c.get("health"), c.get("max_health"), c.get("shield"), c.call("is_host_simulated"), c.get_groups()])
	for i in 8:
		c.global_position = mid
		p.global_position = mid + Vector2(0, 40)
		await _wait(1.0)
		if not is_instance_valid(c):
			print("HO oldu")
			break
		print("HO %d sn can=%.0f kalkan=%.0f durum=%s hasar_toplam=%.0f sis=%s" % [i + 1, c.get("health"), c.get("shield"), c.get("state"),
				p.get("match_damage_dealt"), c.get_meta("vis", -1.0)])
	quit()
