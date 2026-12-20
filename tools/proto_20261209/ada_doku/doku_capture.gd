extends SceneTree

const POINTS := [["orta", Vector2i(74, 47)], ["toprak_kuzey", Vector2i(85, 30)], ["toprak_bati", Vector2i(51, 51)], ["plato_bati", Vector2i(66, 40)]]
const VARIANTS := ["su_an", "asil", "ada_tonu"]
const DIR := "res://tools/proto_20261209/ada_doku/"
const LAYERS := ["Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları 2"]
const INC := "#include \"res://shaders/cimen_desen.gdshaderinc\""
const ESKI := "if (cim_stil == 1) { return cim_renk_cevir(cd_ornek_cayir(tex_rgb, px)); }"
const YENI := "if (cim_stil == 1) { float lt = dot(cd_ornek_renk(cim_taban.rgb), vec3(0.299, 0.587, 0.114)); float lc = dot(cd_ornek_renk(tex_rgb), vec3(0.299, 0.587, 0.114)); return clamp(texture(ad_doku, (px + 0.5) / 64.0).rgb * ad_carpan * clamp(lc / max(lt, 0.001), 0.35, 1.35), 0.0, 1.0); }"
const HEDEF := Vector3(34.0, 118.0, 76.0)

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


func _carpan(v: String) -> Vector3:
	if v != "ada_tonu":
		return Vector3.ONE
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(DIR + "doku.png"))
	var s := Vector3.ZERO
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c: Color = img.get_pixel(x, y)
			s += Vector3(c.r8, c.g8, c.b8)
	s /= float(img.get_width() * img.get_height())
	return HEDEF / s


func _variant_mat(orig: ShaderMaterial, v: String, cache: Dictionary, doku: Texture2D) -> ShaderMaterial:
	if orig == null or orig.shader == null or not orig.shader.code.contains(INC):
		return null
	var key: String = orig.shader.resource_path
	var sh: Shader = cache.get(key)
	if sh == null:
		var inc: String = FileAccess.get_file_as_string("res://shaders/cimen_desen.gdshaderinc")
		if not inc.contains(ESKI):
			push_error("CAP cimen_desen stil 1 satiri bulunamadi")
		inc = "uniform sampler2D ad_doku : filter_nearest, repeat_enable;\nuniform vec3 ad_carpan = vec3(1.0);\n" + inc.replace(ESKI, YENI)
		sh = Shader.new()
		sh.code = orig.shader.code.replace(INC, inc)
		cache[key] = sh
	var m := ShaderMaterial.new()
	m.shader = sh
	for u: Dictionary in orig.shader.get_shader_uniform_list():
		var val: Variant = orig.get_shader_parameter(u["name"])
		if val != null:
			m.set_shader_parameter(u["name"], val)
	m.set_shader_parameter("ad_doku", doku)
	m.set_shader_parameter("ad_carpan", _carpan(v))
	return m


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
	var doku: Texture2D = _tex(DIR + "doku.png")
	var layers: Array[TileMapLayer] = []
	var originals: Array = []
	for path: String in LAYERS:
		var l := harita.get_node_or_null(path) as TileMapLayer
		layers.append(l)
		originals.append(l.material if l != null else null)
		print("CAP katman %s: %s" % [path, (l.material as ShaderMaterial).shader.resource_path if l != null and l.material is ShaderMaterial else "-"])
	var cache: Dictionary = {}
	var mats: Dictionary = {}
	var sprites: Dictionary = {}
	for v: String in VARIANTS:
		if v == "su_an":
			continue
		var arr: Array = []
		for i in range(layers.size()):
			arr.append(_variant_mat(originals[i] as ShaderMaterial, v, cache, doku))
		mats[v] = arr
		var sp := Sprite2D.new()
		sp.texture = _tex(DIR + "out/zemin_%s.png" % v)
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = zemin.position
		var zm := (zemin.material as ShaderMaterial).duplicate() as ShaderMaterial
		zm.set_shader_parameter("cim_efekt", 0.0)
		sp.material = zm
		sp.visible = false
		zemin.get_parent().add_child(sp)
		zemin.get_parent().move_child(sp, zemin.get_index() + 1)
		sprites[v] = sp
	print("CAP zemin konum %s olcek %s" % [str(zemin.global_position), str(zemin.global_scale)])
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
			zemin.visible = v == "su_an"
			for k: String in sprites:
				(sprites[k] as CanvasItem).visible = k == v
			for i in range(layers.size()):
				if layers[i] == null:
					continue
				var m: Variant = originals[i] if v == "su_an" else mats[v][i]
				if m != null:
					layers[i].material = m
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
