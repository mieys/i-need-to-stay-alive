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
	var p: Node = current_scene.get_node("Player")
	current_scene.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	gm.set("team_level", 30)
	var evo := load("res://scripts/skill_evolutions.gd")
	for e: Dictionary in evo.slot_list(5, "skill2"):
		if not bool(e.get("final", false)):
			p.skill_evolutions[str(e["id"])] = true
	p.set("evo_points", 2)
	await _wait(1.0)
	await _snap("1_kulak")
	var hud_evo: Node = null
	for n in root.find_children("EvoUpgrade", "", true, false):
		hud_evo = n
	if hud_evo:
		var marks: Dictionary = hud_evo.get("_marks")
		for slot: String in marks:
			var m: Control = marks[slot]
			print("KULAK ", slot, " vis=", m.visible, " rect=", m.get_global_rect())
		var dock: Control = hud_evo.get_parent().get("dock_frame")
		if dock:
			print("DOCK ", dock.get_global_rect(), " olcek=", dock.get_global_transform().get_scale())
		var icons: Dictionary = hud_evo.get("slot_icons")
		for slot: String in icons:
			var ic: Control = icons[slot]
			print("IKON ", slot, " ", ic.get_global_rect(), " boy=", ic.size, " olcek=", ic.get_global_transform().get_scale())
		(marks["skill2"] as Control).mouse_entered.emit()
		await _wait(0.3)
		await _snap("2_uzerinde")
		(marks["skill2"] as Control).mouse_exited.emit()
		if (marks["skill"] as Control).visible:
			(marks["skill"] as Control).mouse_entered.emit()
			await _wait(0.3)
			await _snap("3_temel")
	quit(0)
