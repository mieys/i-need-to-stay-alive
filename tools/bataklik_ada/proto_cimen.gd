extends SceneTree
## SİSLİ BATAKLIK ÇİMEN PROTOTİPİ (kullanıcı 2026-12-04: "asıl renk iyi bide çimenin shaderını ada çimenlerindeki shaderla değiştirip rengini
## bataklıkla uyumlu hale getirip gösterir misin"). Çamur = kullanıcının dokusu (camur_dokulu; varsayılan oyunun dokusu, CAP_DOKULAR ile başkaları). "Yer/Zemin Çimen"e adanın (Dört Köşe) çimen
## malzemesi: scenes/çimen yaprak.gdshader, cim_stil 1 "Örnek çayır" + cim_zeytin + cim_taban = bataklık çimeni #90a347 + cim_renk_donus
## (YIQ ton derece, doygunluk, parlaklık; çöl yarımadası madde 949 gibi). CAP_NOKTA "x,y;x,y" -> <CAP_OUT>/cimen_<tur>_<nokta>.png (tur 0 =
## bataklığın şimdiki çimeni). bataklik_ada_tur.ps1 -Betik res://tools/bataklik_ada/proto_cimen.gd -Nokta "66,72;58,52".
const DOKU := "res://assets/map/bataklik_ada_camur.png"
## ada tabanı #237b4b -> bataklık çimeni #90a347: ton +77 derece, doygunluk 0,75, parlaklık 1,61 (tıpkı); diğerleri koyulaştırılmış
## (ilk turda koyular fazla canlı yeşildi: koyulaştıkça doygunluk da düşer, ton zeytine biraz daha döner)
const TURLER := {1: Vector3(77.0, 0.75, 1.61), 2: Vector3(85.0, 0.58, 1.3), 3: Vector3(92.0, 0.5, 1.08)}
const KATMANLAR: PackedStringArray = ["Harita/Yer/Zemin Çimen", "Harita/Su/Su ayrıntılar 2"]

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
	var noktalar: PackedStringArray = OS.get_environment("CAP_NOKTA").split(";")
	var xy0: PackedStringArray = noktalar[0].split(",")
	p.global_position = Vector2(float(xy0[0]) * 16.0 + 8.0, float(xy0[1]) * 16.0 + 8.0)
	p.reset_physics_interpolation()
	await _wait(2.5)
	var zm := main.get_node("Harita/Yer/Zemin Toprak").material as ShaderMaterial
	zm.set_shader_parameter("camur_dokulu", true)
	zm.set_shader_parameter("camur_doku", load(DOKU))
	## CAP_TURLER="2,3": yalnız bu çimen türleri; CAP_DOKULAR="res://..a1.png,...": her tür her çamur dokusuyla -> cimen_<tur>_<doku>_<nokta>.png
	var turler: Array = [0, 1, 2, 3]
	if OS.get_environment("CAP_TURLER") != "":
		turler = Array(OS.get_environment("CAP_TURLER").split(",")).map(func(v: String) -> int: return int(v))
	var dokular: Array = [DOKU]
	if OS.get_environment("CAP_DOKULAR") != "":
		dokular = Array(OS.get_environment("CAP_DOKULAR").split(","))
	## Zemin Çimen + kıyı aynı yeni malzeme (scenes/bataklik_ada_cimen.gdshader); eski malzemenin ortak parametreleri (bulanık su: water_fx
	## attach yazdı) kopyalanır
	var katman: Array[TileMapLayer] = []
	var eski: Array[Material] = []
	for yol: String in KATMANLAR:
		var l := main.get_node(yol) as TileMapLayer
		katman.append(l)
		eski.append(l.material)
	var esm := eski[1] as ShaderMaterial
	for tur: int in turler:
		var cm: ShaderMaterial = null
		if tur > 0:
			cm = ShaderMaterial.new()
			cm.shader = load("res://scenes/bataklik_ada_cimen.gdshader")
			var adlar := {}
			for u: Dictionary in cm.shader.get_shader_uniform_list():
				adlar[u["name"]] = true
			for u: Dictionary in esm.shader.get_shader_uniform_list():
				var v: Variant = esm.get_shader_parameter(u["name"])
				if adlar.has(u["name"]) and v != null:
					cm.set_shader_parameter(u["name"], v)
			cm.set_shader_parameter("cim_stil", 1)
			cm.set_shader_parameter("cim_zeytin", true)
			cm.set_shader_parameter("cim_taban", Color8(144, 163, 71))
			cm.set_shader_parameter("cim_tolerans", 0.045)
			cm.set_shader_parameter("cim_renk_donus", TURLER[tur])
		for j: int in katman.size():
			katman[j].material = eski[j] if tur == 0 else cm
			katman[j].use_parent_material = false
		for doku: String in dokular:
			zm.set_shader_parameter("camur_doku", load(doku))
			var dad: String = doku.get_file().get_basename().trim_prefix("camur_doku_")
			for i: int in noktalar.size():
				var xy: PackedStringArray = noktalar[i].split(",")
				p.global_position = Vector2(float(xy[0]) * 16.0 + 8.0, float(xy[1]) * 16.0 + 8.0)
				await _wait(0.8)
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				img.save_png(OS.get_environment("CAP_OUT").path_join("cimen_%d_%s_%d.png" % [tur, dad, i]))
				print("CAP cimen %d doku %s nokta %d" % [tur, dad, i])
	quit(0)
