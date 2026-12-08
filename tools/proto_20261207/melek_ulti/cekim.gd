extends SceneTree

const SHOTS := [2, 6, 14, 26, 36, 60, 84, 100, 112]
var _tag: String = OS.get_environment("MU_TAG")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 10)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(10).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _frames(150)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _frames(120)
	var sp: Node = main.get_node_or_null("EnemySpawner")
	if sp:
		sp.set("_spawn_timer", 1.0e9)
	var p := main.get_node_or_null("Player") as Node2D
	p.set("level", 20)
	print("MU scale ", p.global_scale, " pos ", p.global_position)
	var atm: Node = get_first_node_in_group("atmosphere")
	var am: GDScript = load("res://scripts/atmosphere_math.gd")
	var best_day := 0.0
	var best_night := 0.0
	var dmin := 1.0e9
	var dmax := -1.0
	for s in 1200:
		var g: Dictionary = am.call("grade", float(s), 0.0, 0.0, 0.0, 0.0)
		var a: Color = g["ambient"]
		var l: float = a.get_luminance()
		if l < dmin:
			dmin = l
			best_night = float(s)
		if l > dmax:
			dmax = l
			best_day = float(s)
	print("MU day ", best_day, " night ", best_night)
	for mode: String in ["gunduz", "gece"]:
		atm.set("cycle_time", best_day if mode == "gunduz" else best_night)
		await _frames(30)
		p.set("skill3_state", "ready")
		p.set("skill3_timer", 0.0)
		p.set("facing", "right" if mode == "gunduz" else "up")
		p.set("item_shield_max", 300.0)
		p.set("item_shield_hp", 300.0)
		await _frames(3)
		p.call("_activate_skill3")
		for f in range(1, 130):
			await process_frame
			if f % 20 == 1:
				print("MU %s f%d anim=%s" % [mode, f, p.get_node("AnimatedSprite2D").animation])
			if f == 8:
				_report(p, mode)
			if SHOTS.has(f):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/proto_20261207/melek_ulti/out/%s_%s_%03d.png" % [_tag, mode, f]))
		await _frames(40)
	print("MU done")
	quit()


func _report(p: Node, mode: String) -> void:
	for c: Node in p.find_children("*", "", true, false):
		if c.name.begins_with("NightGlow"):
			print("MU %s isik %s r=%.0f e=%.2f" % [mode, c.get_parent(), c.get("radius"), c.call("current_energy")])
		if c is AnimatedSprite2D and (c as AnimatedSprite2D).sprite_frames and (c as AnimatedSprite2D).sprite_frames.resource_path.contains("melek_"):
			var m: Material = (c as CanvasItem).material
			print("MU %s sprite %s malzeme=%s" % [mode, (c as AnimatedSprite2D).sprite_frames.resource_path.get_file(), (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial else str(m)])
