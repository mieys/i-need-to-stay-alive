extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	root.get_node("GameManager").set("selected_char_id", 19)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 40:
		await process_frame
	var desk: Control = scene.get("_desk")
	desk.call("show_character", 19, false)
	for i in 10:
		await process_frame
	var sc: ScrollContainer = desk.get("_char_scroll")
	sc.scroll_vertical = 9999
	for i in 2:
		await process_frame
	var d: String = OS.get_environment("RF_DIR")
	var n: int = 0
	while n < 1500:
		n += 1
		await process_frame
		var hot: bool = false
		if n % 2 == 0:
			for x: Node in root.find_children("PixieFx", "", true, false):
				hot = hot or not (x.get("_comets") as Array).is_empty()
		if hot:
			break
	print("PIXIE q karesi ", n)
	for i in 45:
		await RenderingServer.frame_post_draw
		if i % 3 == 0:
			root.get_texture().get_image().get_region(Rect2i(1700, 48, 800, 372)).save_png(d.path_join("onizleme_%02d.png" % (i / 3)))
	print("PIXIE onizleme bitti")
	quit(0)
