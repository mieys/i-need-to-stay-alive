extends SceneTree

## DÜNYA HARİTASI ekran çekimi: örnek durum ada bitti, çöl açık + seçili, bataklık / dağ kilitli;
## sonra oylama kipi. Kayıt geçici dosyada (meta.cfg'ye dokunmaz). Çıktı tools/dunya_haritasi/out/d_ekran_*.png.
## DUNYA_DIL=en / DUNYA_MOBIL=1 ortam değişkenleri: dil ve dokunmatik düzen.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/dunya_haritasi/uret.ps1 -Script ekran_cekim_d.gd

const META_TMP := "user://ekran_cekim_d_meta.cfg"


func _initialize() -> void:
	_run.call_deferred()


func _out() -> String:
	var d: String = OS.get_environment("DUNYA_OUT")
	if d == "":
		d = ProjectSettings.globalize_path("res://tools/dunya_haritasi/out")
	return d


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_out().path_join(name))
	print("SHOT %s" % name)


func _run() -> void:
	await process_frame
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size = Vector2i(1920, 1080)
	root.size = Vector2i(1920, 1080)
	var dil: String = OS.get_environment("DUNYA_DIL")
	(load("res://scripts/localization.gd") as GDScript).call("apply", dil if dil != "" else "tr")
	var mobil: bool = OS.get_environment("DUNYA_MOBIL") == "1"
	if mobil:
		(load("res://scripts/mobile_ui.gd") as GDScript).set("enabled", true)
	AudioServer.set_bus_mute(0, true)
	root.get_node("UISound").set("show_fps", false)
	var mp: GDScript = load("res://scripts/meta_progress.gd")
	mp.call("set_path_override", META_TMP)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))
	mp.call("set_path_override", META_TMP)
	mp.call("mark_map_cleared", "dort_kose")
	root.get_node("GameManager").set("selected_map", "dort_kose")
	root.get_node("GameManager").set("selected_char_id", 4)
	change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(3.0)
	var cs: Node = current_scene
	cs.call("_on_character_pressed", 4)
	await _wait(0.5)
	cs.call("_on_start_pressed")
	await _wait(0.25)
	await _shot("d_ekran_0_bulut_dagiliyor.png")
	await _wait(2.4)
	await _shot("d_ekran_1_secim.png")
	var wm: Control = cs.get("_world_map")
	wm.queue_free()
	cs.set("_world_map", null)
	var nm: Node = root.get_node("NetworkManager")
	nm.set("lobby_players", {
		1: {"name": "Ahmet", "char_id": 4}, 2: {"name": "Ece", "char_id": 1},
		3: {"name": "Can", "char_id": 7}})
	var voter: Control = (load("res://scripts/world_map_screen.gd") as GDScript).new()
	voter.set("voting", true)
	voter.set("initial_map", "col_ada")
	cs.add_child(voter)
	await _wait(0.5)
	voter.call("set_votes", {1: "col_ada", 2: "dort_kose", 3: "col_ada"}, 1, 3)
	await _wait(0.3)
	await _shot("d_ekran_2_oylama.png")
	voter.queue_free()
	nm.set("lobby_players", {})
	for m: String in ["col_ada", "bataklik_ada", "kis_ada"]:
		mp.call("mark_map_cleared", m)
		mp.call("mark_map_revealed", m)
	for m: String in ["dort_kose", "kis_ada", "iki_ada"]:
		var acik: Control = (load("res://scripts/world_map_screen.gd") as GDScript).new()
		acik.set("initial_map", m)
		cs.add_child(acik)
		await _wait(0.4)
		await _shot("d_ekran_3_%s.png" % m)
		acik.queue_free()
	mp.call("set_path_override", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_TMP))
	quit()
