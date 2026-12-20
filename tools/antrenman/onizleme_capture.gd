extends SceneTree

## KARAKTER SEÇİMİ ÖNİZLEMESİ görsel denetimi (2026-12-16): gerçek çizici, 1920x1080, seçim ekranı açılır -> Önizleme ve Hikaye kipleri
## + yalnız önizleme alanı x2 -> tools/antrenman/out/cekim_*.png; ayrıca açılıştaki en uzun kare süresi. Gizli masaüstünde:
## tools/antrenman/onizleme_cekim.ps1. Sahneler preload EDİLMEZ (-s betiği derlenirken autoload'lar yok).

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/antrenman/out")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _shot(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_out.path_join("cekim_%s.png" % name))
	print("SHOT ", name, " ", img.get_size())
	return img


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 1
	gm.selected_character = 1
	var t0: int = Time.get_ticks_usec()
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	var open_ms: float = (Time.get_ticks_usec() - t0) / 1000.0
	var worst: float = 0.0
	var last: int = Time.get_ticks_usec()
	for _i in range(90):
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		if (now - last) / 1000.0 > 25.0:
			print("OLCUM uzun_kare i=%d ms=%.1f" % [_i, (now - last) / 1000.0])
		last = now
	print("OLCUM acilis_ms=%.1f ilk90kare_en_uzun_ms=%.1f" % [open_ms, worst])
	var desk: Node = scene.get("_desk")
	var sc: Control = desk.get("_showcase") if desk else null
	print("ONIZLEME hazir=", sc.call("is_ready_world") if sc else "yok", " boyut=", sc.size if sc else Vector2.ZERO)
	var img: Image = await _shot("onizleme")
	if sc:
		var k: float = float(img.get_width()) / 1920.0  ## pencere 1920x1080 tabanından ölçeklenmiş olabilir (canvas_items)
		var r: Rect2 = sc.get_global_rect()
		var crop: Image = img.get_region(Rect2i(Rect2(r.position * k, r.size * k)))
		crop.save_png(_out.path_join("cekim_onizleme_alan.png"))
	desk.call("_set_hero_mode", "story")
	await _frames(3)
	for nm: String in ["_story_row", "_hero_side", "_lore_col", "_lore_scroll", "_lore_text", "_head_spacer", "_showcase_box"]:
		var c: Control = desk.get(nm)
		if c:
			print("BOYUT ", nm, " size=", c.size, " min=", c.get_combined_minimum_size(), " vis=", c.visible)
	var st: Control = (desk.get("_story_row") as Control).get_parent()
	print("BOYUT stack size=", st.size, " min=", st.get_combined_minimum_size(), " parent=", st.get_parent().size)
	await _shot("hikaye")
	quit(0)
