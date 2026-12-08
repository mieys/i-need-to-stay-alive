extends SceneTree

var _dir: String = OS.get_environment("FX_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(5).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	current_scene.set("_run_end_recorded", true)
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	if house:
		var intro: Node = house.get_node_or_null("HouseIntro")
		house.call("_do_exit_house")
		if intro and intro.has_method("_set_phase"):
			intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(2.5)
	var p: Node2D = current_scene.get_node("Player")
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	p.set("max_health", 400.0)
	p.set("health", 400.0)
	p.set("mana_shield_on", false)
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.set("damage", 0.0)
	p.set("facing", "right")
	Input.action_press("move_right")
	await _wait(0.2)
	p.call("_try_assasin_dash2")
	await _wait(0.1)
	await _snap("1_e_sag")
	await _wait(0.6)
	Input.action_release("move_right")
	Input.action_press("move_down")
	await _wait(0.15)
	p.call("_try_assasin_dash2")
	await _wait(0.1)
	await _snap("2_e_asagi")
	Input.action_release("move_down")
	await _wait(0.6)
	var roster: Array = sp.call("_spawnable_roster", 2)
	for i in 8:
		sp.call("debug_spawn_creature", roster[i % roster.size()], 2, 1, p.global_position)
	await _wait(0.3)
	for e in get_nodes_in_group("enemies"):
		e.set("max_health", 5000.0)
		e.set("health", 5000.0)
		e.call("teleport_to", p.global_position + Vector2(130.0 + randf() * 50.0, randf() * 120.0 - 60.0))
	p.set("health", 100.0)
	p.set("_last_damage_taken_at_msec", -100000)
	p.call("take_damage", 5.0)
	Input.action_press("move_left")
	await _wait(0.45)
	await _snap("3_bolunme")
	await _wait(0.4)
	Input.action_release("move_left")
	p.set("health", 350.0)
	await _wait(0.9)
	await _snap("4_kopya")
	var near: int = 0
	for d in get_nodes_in_group("player_decoys"):
		for e in get_nodes_in_group("enemies"):
			near += 1 if e.global_position.distance_to(d.global_position) < e.global_position.distance_to(p.global_position) else 0
		print("KOPYA can=", d.health, "/", d.max_health, " yakin=", near, "/", get_nodes_in_group("enemies").size())
		d.call("take_damage", 1.0e6)
	await _wait(0.16)
	await _snap("5_bicak")
	await _wait(0.5)
	await _snap("6_korku")
	quit()
