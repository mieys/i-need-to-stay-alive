extends SceneTree

const SPOT := Vector2(1620, 610)
var _out: String = OS.get_environment("ZK_DIR")
var _var: String = OS.get_environment("ZK_VAR")
var _fx: Node = null
var _main: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		paused = false
		await process_frame


func _spawn(kind: String, at: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % kind) as PackedScene).instantiate()
	_main.add_child(e)
	e.global_position = at
	e.set("max_health", 900.0)
	e.set("health", 900.0)


func _slow_all(on: bool, f: int) -> void:
	for e: Node in get_nodes_in_group("enemies"):
		if e.get("is_dead") == true:
			continue
		var s: AnimatedSprite2D = e.get("anim_sprite")
		if on:
			if f % 8 == 0:
				e.call("apply_slow", 0.8, 0.3, true)
			if s:
				s.speed_scale = 0.2
				s.set_meta("zk", 1)
		elif s and s.has_meta("zk"):
			s.speed_scale = 1.0
			s.remove_meta("zk")
	for p: Node in get_nodes_in_group("enemy_projectiles"):
		if not ("speed" in p):
			continue
		if on and not p.has_meta("zk"):
			p.set_meta("zk", p.get("speed"))
			p.set("speed", float(p.get("speed")) * 0.2)
		elif not on and p.has_meta("zk"):
			p.set("speed", p.get_meta("zk"))
			p.remove_meta("zk")


func _dir(v: Vector2) -> void:
	for a: Array in [["move_right", v.x > 0.38], ["move_left", v.x < -0.38], ["move_down", v.y > 0.38], ["move_up", v.y < -0.38]]:
		if a[1]:
			Input.action_press(a[0])
		else:
			Input.action_release(a[0])


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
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
	_main = current_scene
	_main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(200)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(120)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	_main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		if not String(l.get_script().resource_path if l.get_script() else "").contains("atmosphere"):
			(l as CanvasLayer).visible = false
	var player := _main.get_node("Player") as Node2D
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	player.global_position = SPOT
	await _wait(60)
	seed(23)
	var kinds := ["goblin1", "slime1", "iskelet1", "gnoll1", "lich1", "ork1", "goblin2", "lich1"]
	for i in 56:
		_spawn(kinds[i % kinds.size()], SPOT + Vector2.from_angle(randf() * TAU) * randf_range(110, 270))
	var n := 0
	var cast := 78
	var total := cast + int((0.32 + 6.0 + 1.5) * 60.0)
	print("SHOT basla %s" % _var)
	for f in total:
		var a: float = f / 60.0 * 1.15
		_dir(Vector2.from_angle(roundf(a / (PI / 4.0)) * PI / 4.0) if f > 20 else Vector2.ZERO)
		if f == cast:
			_fx = (load("res://tools/proto_20261223/zaman_kirilmasi/zaman_fx.gd") as GDScript).new()
			_fx.set("variant", _var)
			_fx.set("host", player)
			_main.add_child(_fx)
			_main.move_child(_fx, player.get_index())
		if f > cast and (f - cast) % 60 == 0:
			for i in 5:
				_spawn(kinds[(i + f) % kinds.size()], player.global_position + Vector2.from_angle(randf() * TAU) * 250.0)
		_slow_all(is_instance_valid(_fx) and _fx.call("slowing"), f)
		await _wait(1)
		if f % 2 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			if n == 0:
				print("SHOT boyut %s zoom %s" % [img.get_size(), root.get_canvas_transform().get_scale()])
			var sz := Vector2i(img.get_width() * 2 / 3, img.get_height() * 2 / 3)
			img = img.get_region(Rect2i((img.get_size() - sz) / 2, sz))
			img.save_jpg("%s/%s_%03d.jpg" % [_out, _var, n], 0.95)
			n += 1
	print("SHOT bitti %d kare, atis=%d" % [n, cast / 2])
	quit()
