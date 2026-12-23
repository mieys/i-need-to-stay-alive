extends SceneTree

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(_dir.path_join(n + ".png"))
	print("SHOT ", n)


func _open(key: String, elite: bool, phone: bool = false) -> Node:
	var gm: Node = root.get_node("GameManager")
	gm.set("pending_chest_gold", {"normal": [156], "elite": [0]})
	var menu: Node = (load("res://scenes/chest_menu.tscn") as PackedScene).instantiate()
	current_scene.add_child(menu)
	menu.set("_player", get_first_node_in_group("player"))
	menu.set("_is_elite", elite)
	menu.set("_phone", phone)
	menu.set("_chest_gold", 0 if elite else 156)
	menu.set("_reward_tier", 3 if elite else 1)
	(menu.get_node("Dim") as ColorRect).color = Color(Color("#140e09"), 0.72)
	menu.call("_dock_countdown")
	menu.call("_play_chest_open_sequence", {"type": "item", "key": key})
	return menu


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("SANDIK_DIR")
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_pet", "peri")
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	await _wait(3.0)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(3.0)
	paused = true
	var menu: Node = _open("ayakkabi_bagcigi", false)
	while menu.get("_view") == null:
		await process_frame
	await _wait(2.6)
	var view: Node = menu.get("_view")
	var al: Button = view.get("al_button")
	var ev := InputEventMouseMotion.new()
	ev.position = al.get_global_rect().get_center()
	ev.global_position = ev.position
	root.push_input(ev, true)
	await _wait(0.1)
	print("KONTROL pencere ", root.size, " uzerindeki=", root.gui_get_hovered_control(), " al=", al, " dugme=", al.get_global_rect())
	await _wait(0.3)
	await _shot("4_al_uzerinde")
	var dn := InputEventMouseButton.new()
	dn.button_index = MOUSE_BUTTON_LEFT
	dn.pressed = true
	dn.position = ev.position
	dn.global_position = ev.position
	root.push_input(dn, true)
	await _wait(0.1)
	await _shot("5_al_basili")
	dn = dn.duplicate()
	dn.pressed = false
	root.push_input(dn, true)
	await _wait(0.2)
	print("KONTROL al sonrasi: menu kapandi=", not is_instance_valid(menu), " esyalar=", gm.get("owned_items"))
	if is_instance_valid(menu):
		menu.free()
	for q: Array in [["kemik_kolye", "6_epik"], ["sarsilmaz_kabuk", "7_epik_uzun"]]:
		menu = _open(q[0], true)
		await _wait(2.4)
		await _shot(q[1])
		menu.free()
	gm.set("owned_items", [{"key": "kemik_kolye"}])
	menu = _open("kemik_kolye", true)
	await _wait(2.4)
	(menu.get("countdown_panel") as Control).visible = true
	await _wait(0.2)
	await _shot("8_dolu_ve_sayac")
	menu.free()
	menu = _open("sarsilmaz_kabuk", true, true)
	await _wait(2.4)
	await _shot("9_telefon_epik")
	menu.free()
	menu = _open("ayakkabi_bagcigi", false, true)
	await _wait(3.4)
	await _shot("10_telefon_parca")
	menu.free()
	print("BITTI")
	quit()
