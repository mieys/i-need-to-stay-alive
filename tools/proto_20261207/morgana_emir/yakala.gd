extends SceneTree


const DIRS := [["right", Vector2(1, 0)], ["down", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["up", Vector2(0, -1)]]
var _out: String = ""


func _shot(player: Node2D, n: String, half: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * player.global_position)
	var r := Rect2i(Vector2i(c) - Vector2i(half, half), Vector2i(half, half) * 2).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png("%s/%s.png" % [_out, n])


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _press(player: Node2D, action: String, tag: String, frames: int, every: int, move: String = "") -> void:
	var p0: Vector2 = player.global_position
	var moved: float = 0.0
	Input.action_press(action)
	if not move.is_empty():
		Input.action_press(move)
	for f in frames:
		await _wait(1)
		if f == 2:
			Input.action_release(action)
		if player.call("is_necro_commanding"):
			moved = maxf(moved, player.global_position.distance_to(p0))
		if f % every == 0:
			await _shot(player, "%s_%02d" % [tag, f / every], 480)
	if not move.is_empty():
		Input.action_release(move)
	print("SHOT %s emirde_kayma=%.2f sonra=%.1f savasci=%d okcu=%d q=%s/%.1f e=%s/%.1f" % [tag, moved, player.global_position.distance_to(p0), player.call("necro_unit_count", "warrior"),
		player.call("necro_unit_count", "archer"), player.get("skill_state"), player.get("skill_timer"), player.get("skill2_state"), player.get("skill2_timer")])


func _ready_keys(player: Node2D) -> void:
	for s in ["skill", "skill2"]:
		player.set(s + "_state", "ready")
		player.set(s + "_timer", 0.0)


func _hud(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var bar := current_scene.find_child("SkillBar", true, false) as Control
	var r: Rect2 = bar.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, bar.size)
	r = root.get_final_transform() * r
	img.get_region(Rect2i(r.grow(40.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png("%s/%s.png" % [_out, n])


func _run() -> void:
	await process_frame
	_out = OS.get_environment("CEKIM_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 11)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(11).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(240)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(150)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var player := main.get_node_or_null("Player") as Node2D
	await _wait(60)
	player.set("level", 12)
	for w: Node in (player.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	player.global_position += Vector2(0.0, 70.0)
	var home: Vector2 = player.global_position
	await _wait(30)
	for d: Array in DIRS.slice(0, int(OS.get_environment("CEKIM_YON")) if OS.has_environment("CEKIM_YON") else 4):
		player.set("item_shield_max", 4000.0)
		player.set("item_shield_hp", 4000.0)
		player.set("mana_shield_on", false)
		player.set("necro_souls", 80)
		player.set("facing", d[0])
		_ready_keys(player)
		for i in 5:
			var e: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
			main.add_child(e)
			var v: Vector2 = d[1]
			e.global_position = player.global_position + v * (190.0 + 22.0 * float(i % 3)) + v.orthogonal() * (-80.0 + 40.0 * i)
			e.set("max_health", 50000.0)
			e.set("health", 50000.0)
			e.set("speed", 8.0)
		await _wait(6)
		await _press(player, "skill", "%s_a_cagir" % d[0], 66, 6)
		player.set("item_shield_hp", 4000.0)
		_ready_keys(player)
		player.set("facing", d[0])
		await _press(player, "skill", "%s_c_hucum" % d[0], 66, 4)
		player.set("item_shield_hp", 4000.0)
		await _press(player, "skill2", "%s_b_okcu" % d[0], 66, 6)
		if d[0] == "right":
			await _hud("hud_manga")
		_ready_keys(player)
		player.global_position = home
		player.set("facing", d[0])
		player.set("item_shield_hp", 4000.0)
		await _press(player, "skill2", "%s_d_yaylim" % d[0], 66, 4)
		if d[0] == "right":
			await _hud("hud_bekleme")
		for u: Node in get_nodes_in_group("necro_units"):
			u.call("_die")
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		player.global_position = home
		await _wait(70)
	quit()
