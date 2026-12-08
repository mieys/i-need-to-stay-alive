extends SceneTree


const DIRS := ["right", "left", "down", "up"]
const VEC := {"right": Vector2(1, 0), "left": Vector2(-1, 0), "down": Vector2(0, 1), "up": Vector2(0, -1)}
var _out: String = ""


func _shot(at: Vector2, n: String, half: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = root.get_final_transform() * (root.get_canvas_transform() * at)
	var r := Rect2i(Vector2i(c) - Vector2i(half, half), Vector2i(half, half) * 2).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png("%s/%s.png" % [_out, n])


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	_out = OS.get_environment("HADIME_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 14)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(14).get("skill", 1))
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
	player.global_position += Vector2(0.0, 70.0)
	await _wait(30)
	for run: Array in [["gunduz", 150.0, DIRS, false], ["gece", 420.0, ["right"], false], ["kitap", 150.0, ["down"], true]]:
		atmo.call("debug_set_time", run[1])
		await _wait(30)
		for d: String in run[2]:
			var tag: String = "%s_%s" % [run[0], d]
			player.set("item_shield_max", 400.0)
			player.set("item_shield_hp", 400.0)
			for s: String in ["skill", "skill2"]:
				player.set(s + "_state", "ready")
				player.set(s + "_timer", 0.0)
			for i in 4:
				var e: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
				main.add_child(e)
				var v: Vector2 = VEC[d]
				e.global_position = player.global_position + v * (90.0 + 16.0 * float(i % 3)) + v.orthogonal() * (-60.0 + 40.0 * i)
				e.set("max_health", 5000.0)
				e.set("health", 5000.0)
				e.set("speed", 20.0)
			player.set("facing", d)
			if run[3]:
				player.call("_hadime_toggle_q")
			await _wait(40)
			player.set("facing", d)
			var p0: Vector2 = player.global_position
			Input.action_press("skill2")
			var locked: int = 0
			var opened: int = -1
			for f in 78:
				await _wait(1)
				for c: Node in player.get_children():
					var sc: Script = c.get_script()
					if sc != null and sc.resource_path.contains("shield") and c is CanvasItem:
						(c as CanvasItem).visible = false
				if f == 1:
					Input.action_release("skill2")
					Input.action_press("move_up")
				if player.call("is_hadime_ritual"):
					locked += 1
					if player.global_position.distance_to(p0) > 0.5:
						print("SHOT KAYDI %s %.2f" % [tag, player.global_position.distance_to(p0)])
				if opened < 0 and not get_nodes_in_group("hadime_black_holes").is_empty():
					opened = f
				if f % 3 == 0:
					await _shot(p0, "%s_%02d" % [tag, f / 3], 240)
			Input.action_release("move_up")
			print("SHOT %s kilitli_kare=%d cukur_kare=%d sonra_yurudu=%.1f klip=%s" % [tag, locked, opened, player.global_position.distance_to(p0), (player.get("anim") as AnimatedSprite2D).animation])
			for e: Node in get_nodes_in_group("enemies") + get_nodes_in_group("hadime_black_holes"):
				e.queue_free()
			if run[3]:
				player.call("_hadime_end_q")
			player.global_position = p0
			await _wait(20)
	quit()
