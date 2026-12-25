extends SceneTree


const HALF := Vector2(150, 185)
var SETS: Dictionary = {"0": 0.0} if OS.get_environment("AD_ONLY") == "1" else {"0": 0.0, "A": 30.0, "B": 36.0, "C": 30.0}
var _out: String = OS.get_environment("AD_OUT")
var _src: String = OS.get_environment("AD_SRC")


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(p: Node2D, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k: Vector2 = Vector2(img.get_size()) / root.get_visible_rect().size
	var c: Vector2 = p.get_global_transform_with_canvas().origin * k - Vector2(0, 95)
	img.get_region(Rect2i(Vector2i((c - HALF).round()), Vector2i(HALF * 2.0))).save_png("%s/%s.png" % [_out, tag])


func _frames(base: SpriteFrames, key: String, fps: float) -> SpriteFrames:
	var sf: SpriteFrames = base.duplicate(true)
	var tex := ImageTexture.create_from_image(Image.load_from_file("%s/spin_%s.png" % [_src, key]))
	for d: String in ["down", "left", "right", "up"]:
		var clip := "spin_" + d
		sf.clear(clip)
		sf.set_animation_speed(clip, fps)
		sf.set_animation_loop(clip, true)
		for i in tex.get_width() / 96:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 96, 0, 96, 96)
			sf.add_frame(clip, at)
	return sf


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 18)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(18).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_spiritual", "adc")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(110)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(70)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	var p := main.get_node("Player") as Node2D
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	p.global_position = Vector2(1620, 610)
	p.set("level", 20)
	p.set("item_shield_max", 1000.0)
	p.set("item_shield_hp", 1000.0)
	await _wait(40)
	await _tam("once")
	await _bas("skill3")
	await _wait(30)
	for a: String in ["skill", "skill2"]:
		await _bas(a)
		await _wait(6)
		print("SHOT %s -> q=%s e=%s adim=%s mesgul=%s r=%s" % [a, p.get("skill_state"), p.get("skill2_state"), p.get("_ark_step"), p.get("_ark_busy"), p.get("_ark_r_active")])
	await _tam("ulti")
	var s0: String = str(p.get("spirit_state"))
	await _bas("skill4")
	await _wait(3)
	print("SHOT ruhani %s: %s -> %s" % [p.call("get_spirit_id"), s0, p.get("spirit_state")])
	p.call("_cancel_active_skill3_early")
	await _wait(20)
	await _bas("skill")
	await _wait(3)
	print("SHOT ulti sonrasi q=%s adim=%s" % [p.get("skill_state"), p.get("_ark_step")])
	await _tam("sonra")
	print("BITTI")
	quit()


func _bas(a: String) -> void:
	Input.action_press(a)
	await _wait(2)
	Input.action_release(a)
	await _wait(1)


func _tam(tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/hud_%s.png" % [_out, tag])
