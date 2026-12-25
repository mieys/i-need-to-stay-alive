extends SceneTree

const OUT := "res://tools/proto_20261224/gorev_penceresi/out/"


func _initialize() -> void:
	create_timer(50.0).timeout.connect(func() -> void: quit(3))
	_run.call_deferred()


func shot(n: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "son_%s.png" % n))
	var c: Control = current_scene.find_child("TreeCard*", true, false)
	print("AK ", n, " ", c.get_global_rect(), " ic ", c.get_node("Panel").get_combined_minimum_size())


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	change_scene_to_file("res://scenes/main_menu.tscn")
	for i in 60:
		await process_frame
	var m: Node = current_scene
	for lang: String in ["tr", "en"]:
		load("res://scripts/localization.gd").apply(lang)
		m._build_tree_card()
		await shot("normal_" + lang)
	load("res://scripts/localization.gd").apply("tr")
	m._tree_card_hover(true)
	await shot("ustunde")
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	print("AK acik ", MU.path_open_count(), " secili ", MU.path_picks())
	MU.set_view_char(MU.default_view_char())
	for r in 10:
		var id: String = MU.path_pick(r)
		if id != "" and r >= 2:
			MU.set_path_pick(r, "")
	m._build_tree_card()
	await shot("rozet")
	MU.path_mode = false
	m._build_tree_card()
	await shot("agac")
	quit()
