extends SceneTree

## Karakter seçim ekranının OYUNDAKİ hali (tek oyunculu). Çıktı SS_OUT/ekran.png (tam ekran).


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


func _run() -> void:
	await process_frame
	var dir: String = OS.get_environment("SS_OUT")
	DirAccess.make_dir_recursive_absolute(dir)
	AudioServer.set_bus_mute(0, true)
	load("res://scripts/meta_progress.gd").set_unlock_all(true)
	change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(3.0)
	await _shot(dir.path_join("ekran.png"))
	## Vitrin: kutuya en çok yer kaplayan / en kısa karakterler yan yana.
	var desk: Node = current_scene.get("_desk")
	var cards: Dictionary = desk.get("_cards")
	var preview: Control = desk.get("_preview")
	var strip: Image = null
	var ids: Array = [1, 4, 10, 11, 12, 13] ## Talon, Lyra, Seraphine, Morgana, Ulric, Damian
	for i in ids.size():
		(cards[ids[i]]["btn"] as Button).pressed.emit()
		await _wait(0.2)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var s: float = img.get_width() / 1920.0
		var r: Rect2 = (preview.get_parent() as Control).get_global_rect()
		var part: Image = img.get_region(Rect2i(Vector2i(r.position * s), Vector2i(r.size * s)))
		if strip == null:
			strip = Image.create(part.get_width() * ids.size() + 8 * (ids.size() - 1), part.get_height(), false, part.get_format())
		strip.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i((part.get_width() + 8) * i, 0))
	strip.save_png(dir.path_join("vitrin.png"))
	(cards[0]["btn"] as Button).pressed.emit()
	await _wait(0.5)
	await _shot(dir.path_join("ekran_rastgele.png"))
	load("res://scripts/meta_progress.gd").set_unlock_all(false)
	print("BITTI")
	quit(0)
