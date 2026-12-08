extends SceneTree

const OUT := "res://tools/wood_font/out/"


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _save(file: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	print("WF kaydedildi ", file)


func _shot(scene: String, file: String) -> void:
	change_scene_to_file(scene)
	await _wait(240)
	await _save(file)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await process_frame
	load("res://scripts/localization.gd").call("apply", OS.get_environment("WF_LANG") if OS.get_environment("WF_LANG") != "" else "tr")
	await _shot("res://scenes/main_menu.tscn", "ana_menu.png")
	var soul: CanvasLayer = load("res://scripts/soul_shop_screen.gd").new()
	current_scene.add_child(soul)
	await _wait(120)
	await _save("ruh_magaza.png")
	await _shot("res://scenes/room_browser.tscn", "oda.png")
	await _shot("res://scenes/character_select.tscn", "kahraman.png")
	quit(0)
