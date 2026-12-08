extends SceneTree


const KEYS: Array = [[0.0, 0.7], [2.0, 0.7], [4.0, 0.45], [7.0, 0.35], [11.0, 0.22], [15.0, 0.12], [19.0, 0.05], [22.0, 0.05], [22.2, 0.8], [26.0, 0.8]]
const NIGHT_HP: Array = [0.35, 0.2, 0.06]


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _hp_at(t: float) -> float:
	for i in KEYS.size() - 1:
		if t < KEYS[i + 1][0]:
			return lerpf(KEYS[i][1], KEYS[i + 1][1], (t - KEYS[i][0]) / (KEYS[i + 1][0] - KEYS[i][0]))
	return KEYS[-1][1]


func _set_hp(player: Node, r: float) -> void:
	player.set("health", float(player.get("max_health")) * r)
	player.emit_signal("health_changed", player.get("health"), player.get("max_health"))


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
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
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var player := main.get_node_or_null("Player") as Node2D
	var low: Node = main.get_node("LowHpScreen")
	paused = false
	var f0 := Engine.get_process_frames()
	print("SHOT basla kare=", f0, " konum=", player.global_position, " donuk=", player.call("is_safe_zone_frozen"))
	var last_beats := 0
	for i in int(26.0 * 60.0):
		paused = false
		_set_hp(player, _hp_at(float(i) / 60.0))
		await process_frame
		if low.get("beats_played") != last_beats:
			last_beats = low.get("beats_played")
			print("VURUS t=%.2f hp=%.2f bpm=%.0f gain=%.2f" % [float(i) / 60.0, _hp_at(float(i) / 60.0), low.get("bpm"), low.get("heart_gain")])
	print("SHOT bitti kare=", Engine.get_process_frames())
	atmo.call("debug_set_time", 430.0)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	main.get_node("EnemySpawner").set_process(false)
	for k in NIGHT_HP.size():
		for i in 120:
			paused = false
			_set_hp(player, NIGHT_HP[k])
			await process_frame
		print("SHOT gece ", NIGHT_HP[k], " kare=", Engine.get_process_frames())
	quit()
