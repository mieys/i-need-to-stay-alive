extends SceneTree


const HALF := Vector2(236, 150)
const FRAMES := 40

var _out: String = OS.get_environment("DKS_DIR")
var _kinds: PackedStringArray = OS.get_environment("DKS_KINDS").split(",")
var _hour: float = float(OS.get_environment("DKS_TIME"))


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(mid: Vector2, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k: Vector2 = Vector2(img.get_size()) / root.get_visible_rect().size
	var c: Vector2 = (root.get_canvas_transform() * mid) * k
	img.get_region(Rect2i(Vector2i((c - HALF).round()), Vector2i(HALF * 2.0))).save_png("%s/%s.png" % [_out, tag])


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(5).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(200)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(120)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", _hour)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		if not (atmo.is_ancestor_of(l) or (l.get_script() != null and "atmos" in l.get_script().resource_path) or l.is_ancestor_of(atmo)):
			(l as CanvasLayer).visible = false
		print("SHOT katman %s %s" % [l.name, (l as CanvasLayer).visible])
	var player := main.get_node("Player") as Node2D
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var home := Vector2(1620, 610)
	var fx_script: GDScript = load("res://tools/proto_20261223/felix_dash/hamle_fx.gd")
	player.global_position = home
	for w: Node in (player.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	await _wait(60)
	for kind: String in _kinds:
		for d: Array in [["sag", Vector2.RIGHT], ["capraz", Vector2(-1, 1).normalized()]]:
			var dir: Vector2 = d[1]
			var a: Vector2 = home - dir * 62.4
			var b: Vector2 = home + dir * 62.4
			player.global_position = a
			player.set("facing", "right" if dir.x > 0.0 else "left")
			var foes: Array = []
			for i in 2:
				var e: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
				main.add_child(e)
				e.global_position = a.lerp(b, 0.36 + 0.34 * i) + Vector2(-dir.y, dir.x) * (22.0 if i == 0 else -20.0)
				e.set("max_health", 90000.0)
				e.set("health", 90000.0)
				e.set("speed", 0.0)
				foes.append(e)
			await _wait(70)
			player.global_position = a
			await _wait(2)
			await _shot(home, "%s_%s_00" % [kind, d[0]])
			var fx: Node2D = null
			var pose: String = "right" if dir.x > 0.0 else "left"
			if kind in ["0", "4", "5"]:
				for n: String in ["move_right", "move_left", "move_down", "move_up"]:
					Input.action_release(n)
				if dir.x < 0.0:
					Input.action_press("move_left")
					Input.action_press("move_down")
				player.call("_assasin_dash2_execute")
			else:
				fx = (load("res://tools/proto_20261223/felix_dash/kuyruk_v2.gd") if kind in ["1", "2", "3"] else fx_script).new()
				fx.kind = kind
				fx.player = player
				fx.from = a
				fx.to = b
				main.add_child(fx)
				fx.start()
			player.set("_assasin_dash_pose_dir", pose)
			for f in range(1, FRAMES):
				player.set("_assasin_dash2_moving_until_msec", Time.get_ticks_msec() + 5000 if f < 15 else 0)
				if f == 15:
					Input.action_release("move_left")
					Input.action_release("move_down")
				if fx != null:
					player.global_position = a.lerp(b, minf(1.0, float(f) / 14.4))
					player.call("_play_dash_pose", pose) if f < 15 else null
					fx.step(1.0 / 60.0)
					if f == 15:
						for e: Node2D in foes:
							player.call("_spawn_assasin_dash_hit_fx", e.global_position, dir)
				if kind == "5" and f == 16:
					Input.action_press("move_down")
				if kind == "5" and f == 38:
					Input.action_release("move_down")
				if f == 13:
					for ch: Node in player.get_children():
						if ch.scene_file_path.ends_with("fx_assasin_dash.tscn"):
							print("SHOT dbg clock=%s age=%s len=%s head=%s arr=%s drift=%s from=%s to=%s" % [ch.get("_clock"), ch.get("_age"), ch.get("_len"), ch.call("_head"), ch.get("_arrived"), ch.get("_drift"), ch.get("from"), ch.get("to")])
							(ch.get("_vp") as SubViewport).get_texture().get_image().save_png(_out + "/vp.png")
							var u0 := Time.get_ticks_usec()
							for z in 100:
								ch.call("_paint", 140.0)
							print("SHOT cizim us=%.0f" % (float(Time.get_ticks_usec() - u0) / 100.0))
				await _shot(home, "%s_%s_%02d" % [kind, d[0], f])
				await _wait(1)
			if fx != null:
				fx.finish()
			for e: Node2D in foes:
				e.queue_free()
			await _wait(40)
			print("SHOT %s %s" % [kind, d[0]])
	print("BITTI")
	quit()
