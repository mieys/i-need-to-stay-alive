extends SceneTree

const CROP := Vector2i(760, 460)
const SHEETS := {"slam": [160, 88, 24.0], "quake": [256, 144, 22.0], "land": [272, 152, 24.0]}

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab(at: Vector2) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * at * (float(img.get_width()) / 1920.0)
	return img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	var math: GDScript = load("res://scripts/shaman_golem_math.gd")
	var id: int = math.CHAR_ID
	gm.set("selected_char_id", id)
	gm.set("selected_character", int(chars.DEFS[id]["skill"]))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var main: Node2D = current_scene as Node2D
	main.set("_run_end_recorded", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.0)
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	main.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	(main.get_node("HUD") as CanvasLayer).visible = false
	_player = main.get_node("Player")
	_player.global_position += Vector2(-170.0, 100.0)
	_player.set("facing", "down")
	_player.call("_skill_shaman_golem")
	await _wait(2.5)
	_player.set_physics_process(false)
	_player.set_process(false)
	var anim: AnimatedSprite2D = _player.get("anim")
	var at: Vector2 = _player.call("_golem_ground_pos")
	print("KY golem=", anim.animation, " kamera=", _player.get_viewport().get_camera_2d().zoom)
	for fam: String in ["yeni", "evrim"]:
		if fam == "evrim":
			(_player.get("skill_evolutions") as Dictionary)["shaman_rf"] = true
		for kind: String in SHEETS:
			anim.play("golem_idle_down" if anim.sprite_frames.has_animation("golem_idle_down") else anim.animation)
			_player.call("_shaman_golem_world_fx", kind, at)
			for c in main.get_children():
				if c.scene_file_path.contains("fx_shaman_golem_"):
					print("KY ", fam, " ", kind, " olcek=", c.scale, " kare=", c.sprite_frames.get_frame_count("play"))
			for f in 48:
				await process_frame
				if f % 3 == 0:
					(await _grab(at)).save_png(_dir.path_join("%s_%s_%02d.png" % [fam, kind, f / 3]))
	print("KY bitti")
	quit()
