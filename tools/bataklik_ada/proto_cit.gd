extends SceneTree
## BATAKLIK ÇİTİ PROTOTİPİ (kullanıcı 2026-12-04: "bu haritadaki çitlerin shaderının bataklığa uygun olması gerekiyor 4 prototip hazırla").
## HARITA=bataklik_ada ile oyunu kurar, evden çıkar, oyuncuyu CAP_NOKTA hücresine koyar; "Çit/Çit" katmanına shaders/bataklik_cit.gdshader
## takıp stil 0..4 için tam ekran görüntü alır: <CAP_OUT>/cit_stil<n>.png. Sayfa: tools/bataklik_ada/proto_cit_sayfa.py.
## bataklik_ada_tur.ps1 -Betik res://tools/bataklik_ada/proto_cit.gd -Nokta "64,38" ile gizli masaüstünde koşulur.

var _gm: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 1)
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_character", chars.get_def(1).get("skill", 1))
	_gm.set("selected_start_weapon", "sword")
	_gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(5.0)
	if main.get_node_or_null("HouseInterior") != null:
		main.get_node("HouseInterior").call("_do_exit_house")
		await _wait(1.0)
	var p: Node2D = main.get_node("Player")
	var xy: PackedStringArray = OS.get_environment("CAP_NOKTA").split(",")
	p.global_position = Vector2(float(xy[0]) * 16.0 + 8.0, float(xy[1]) * 16.0 + 8.0)
	p.reset_physics_interpolation()
	await _wait(2.5)
	var cit := main.get_node("Harita/Çit/Çit") as TileMapLayer
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/bataklik_cit.gdshader")
	cit.material = mat
	cit.use_parent_material = false
	## CAP_STILLER="4,5,6,7": yalnız bu stiller (yoksa 0..4)
	var stiller: Array = [0, 1, 2, 3, 4]
	if OS.get_environment("CAP_STILLER") != "":
		stiller = Array(OS.get_environment("CAP_STILLER").split(",")).map(func(v: String) -> int: return int(v))
	for stil: int in stiller:
		mat.set_shader_parameter("stil", stil)
		p.global_position = Vector2(float(xy[0]) * 16.0 + 8.0, float(xy[1]) * 16.0 + 8.0)
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OS.get_environment("CAP_OUT").path_join("cit_stil%d.png" % stil))
		print("CAP cit stil %d %s" % [stil, img.get_size()])
	quit(0)
