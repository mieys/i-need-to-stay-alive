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
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		if not (atmo.is_ancestor_of(l) or l.is_ancestor_of(atmo)):
			(l as CanvasLayer).visible = false
	var p := main.get_node("Player") as Node2D
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var home := Vector2(1620, 610)
	p.global_position = home
	for w: Node in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	var anim: AnimatedSprite2D = p.get("anim")
	var base: SpriteFrames = anim.sprite_frames
	await _wait(40)
	for key: String in SETS:
		anim.sprite_frames = base if key == "0" else _frames(base, key, SETS[key])
		p.global_position = home
		var foes: Array = []
		for i in 5:
			var e: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
			main.add_child(e)
			e.global_position = home + Vector2.from_angle(TAU * i / 5.0) * 60.0
			e.set("max_health", 90000.0)
			e.set("health", 90000.0)
			e.set("speed", 0.0)
			foes.append(e)
		await _wait(5)
		p.set("skill3_state", "ready")
		p.call("_activate_skill3")
		await _wait(30)
		var vis: Array = []
		for c: Node in p.get_children():
			if c is CanvasItem and (c as CanvasItem).visible:
				vis.append(String(c.name))
		print("SHOT gorunen %s %s" % [key, vis])
		for f in 160:
			for c: Node in p.get_children():
				if c is CanvasItem and c != anim and not String(c.name).begins_with("ArashiHortum") and String(c.name) != "OverheadBar":
					(c as CanvasItem).visible = false
			if f in [40, 80, 120]:
				for n: String in ["move_left", "move_right", "move_up", "move_down"]:
					Input.action_release(n)
				Input.action_press({40: "move_right", 80: "move_down", 120: "move_left"}[f])
			if false:
				Input.action_press("move_left")
			if f % 2 == 0:
				await _shot(p, "%s_%02d" % [key, f / 2])
				print("KARE %d %s %d %s" % [f, anim.animation, anim.frame, p.get("facing")])
			await process_frame
		Input.action_release("move_left")
		print("SHOT %s klip=%s r=%s" % [key, anim.animation, p.get("_ark_r_active")])
		p.call("_cancel_active_skill3_early")
		for e: Node in foes:
			if is_instance_valid(e):
				e.queue_free()
		await _wait(25)
	print("BITTI")
	quit()
