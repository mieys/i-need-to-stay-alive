extends SceneTree

const POINTS := [["orta", Vector2i(74, 47)], ["toprak_kuzey", Vector2i(85, 30)], ["toprak_bati", Vector2i(51, 51)], ["plato_bati", Vector2i(66, 40)]]
const VARIANTS := ["eski", "b", "piksel"]
const DIR := "res://tools/proto_20261209/ada_doku/"
const LAYERS := ["Yer/Zemin Çimen", "Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları 2"]

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _tex(path: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))


func _run() -> void:
	_out = ProjectSettings.globalize_path(DIR + "out")
	DirAccess.make_dir_recursive_absolute(_out)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_kills", 1)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(3.0)
	var p0: Node = main.get_node("Player")
	var hi: Node = main.get_node_or_null("HouseInterior")
	if hi != null and bool(p0.get("is_indoors")):
		hi.call("_do_exit_house")
	if "intro_seat_face" in p0:
		p0.set("intro_seat_face", "")
	await _wait(5.0)
	var atmo: Node = main.get_node_or_null("Atmosphere")
	if atmo:
		atmo.set("cycle_time", 150.0)
	var harita: Node = main.get_node("Harita")
	var zemin := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var sprite := harita.get_node("Yer/Zemin Çimen Doku") as Sprite2D
	var b_zemin: Texture2D = sprite.texture
	var b_doku: Texture2D = null
	var mats: Array[ShaderMaterial] = []
	for path: String in LAYERS:
		var sm := (harita.get_node(path) as TileMapLayer).material as ShaderMaterial
		mats.append(sm)
		b_doku = sm.get_shader_parameter("cim_doku")
	var c_zemin: Texture2D = _tex(DIR + "out/zemin_piksel.png")
	var c_doku: Texture2D = _tex(DIR + "out/doku_piksel.png")
	print("CAP b doku %s" % str(b_doku))
	var p: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	var sv: Node = p.get_node_or_null("ShieldVisual")
	for pt: Array in POINTS:
		var cell: Vector2i = pt[1]
		p.global_position = Vector2(cell.x * 16 + 8, cell.y * 16 + 8)
		p.reset_physics_interpolation()
		for e in get_nodes_in_group("enemies"):
			if is_instance_valid(e):
				(e as Node).queue_free()
		await _wait(2.0)
		if sv is CanvasItem:
			(sv as CanvasItem).visible = false
		for v: String in VARIANTS:
			zemin.visible = v == "eski"
			sprite.visible = v != "eski"
			sprite.texture = c_zemin if v == "piksel" else b_zemin
			for sm: ShaderMaterial in mats:
				sm.set_shader_parameter("cim_doku_var", v != "eski")
				sm.set_shader_parameter("cim_doku", c_doku if v == "piksel" else b_doku)
			await _wait(0.35)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			img.get_region(Rect2i(w / 2 - 480, h / 2 - 300, 960, 540)).save_png(_out.path_join("%s_%s.png" % [pt[0], v]))
			var z: Image = img.get_region(Rect2i(w / 2 + 40, h / 2 - 120, 240, 135))
			z.resize(960, 540, Image.INTERPOLATE_NEAREST)
			z.save_png(_out.path_join("%s_%s_yakin.png" % [pt[0], v]))
		print("CAP %s tamam" % pt[0])
	quit(0)
