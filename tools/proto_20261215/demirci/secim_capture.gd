extends SceneTree

var _dir: String = OS.get_environment("DMC_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _wait(90)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("secim_ust.png"))
	var desk: Control = scene.get("_desk")
	for id in [6, 7, 8, 9, 10, 11]:
		var b := Button.new()
		b.custom_minimum_size = (desk.get("_cards")[1]["btn"] as Button).custom_minimum_size
		b.text = str(id)
		(desk.get("_char_scroll") as ScrollContainer).get_child(0).get_child(0).add_child(b)
	await _wait(5)
	desk.call("show_character", 17, false)
	await _wait(5)
	(desk.get("_char_scroll") as ScrollContainer).scroll_vertical = 9999
	await _wait(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("secim_alt.png"))
	var sc: ScrollContainer = desk.get("_char_scroll")
	print("KARE scroll h=%.0f v=%d max=%.0f" % [sc.size.y, sc.scroll_vertical, sc.get_v_scroll_bar().max_value])
	print("BITTI")
	quit()
