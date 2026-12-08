extends SceneTree

var _out: String = ProjectSettings.globalize_path("res://tools/proto_20261207/debug_menu/out")
var _gm: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("SHOT ", shot_name)


func _find_btn(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text and (n as Button).is_visible_in_tree():
		return n
	for c: Node in n.get_children():
		var b: Button = _find_btn(c, text)
		if b != null:
			return b
	return null


func _click(menu: Node, text: String) -> void:
	var b: Button = _find_btn(menu, text)
	if b == null:
		print("!! düğme yok: ", text)
		return
	var pos: Vector2 = root.get_final_transform() * b.get_global_rect().get_center()
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		ev.global_position = pos
		Input.parse_input_event(ev)
		await process_frame
	await process_frame
	print("CLICK ", text, " -> ", (menu.get("_status_label") as Label).text, " | odak=", root.gui_get_focus_owner())


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame
	await process_frame


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_map", "dort_kose")
	_gm.set("selected_char_id", 1)
	_gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	_gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(6.0)
	print("paused=", paused, " time=", _gm.get("game_time"))
	var menu: Control = main.get_node("HUD/DebugMenu")
	await _shot("0_kapali")
	await _key(KEY_F9)
	print("F9 açtı=", menu.visible)
	await _click(menu, "KAPALI")
	print("ölümsüz=", _gm.get("debug_immortal"))
	menu.set("_auto_cards", true)
	await _click(menu, "+10")
	await _click(menu, "+1000")
	await _wait(1.5)
	print("level=", _gm.get("team_level"), " gold=", _gm.get("gold"), " ekran=", main.get("_active_level_up_screen"), " duraklı=", paused)
	await _shot("1_oyuncu")
	var sp: Node = main.get_node("EnemySpawner")
	var t0: int = Time.get_ticks_msec()
	while bool(_gm.get("invasion_pending")) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var pl: Node2D = main.get_node("Player")
	print("ev=", pl.get("is_indoors"), " bekleyen istila=", _gm.get("invasion_pending"))
	if pl.get("is_indoors") == true:
		for hi: Node in main.get_children():
			if hi.has_method("_exit_house"):
				hi.call("_exit_house")
	await _wait(2.0)
	await _click(menu, "3")
	await _wait(6.0)
	print("kademe=", sp.call("debug_current_tier"), " doğuş kademesi=", sp.get("_spawn_tier"), " yaratık=", get_nodes_in_group("enemies").size(), " süre=", _gm.get("game_time"))
	await _click(menu, "5")
	await _wait(10.0)
	print("kademe=", sp.call("debug_current_tier"), " doğuş kademesi=", sp.get("_spawn_tier"), " boss=", get_nodes_in_group("boss").map(func(n: Node) -> String: return str(n.get_meta("creature_id", ""))), " süre=", _gm.get("game_time"))
	_gm.set("debug_free_skills", true)
	for i in range(3):
		await _key(KEY_Q)
		await _wait(0.1)
		print("Q durumu=", pl.get("skill_state"), " sayaç=", pl.get("skill_timer"), " mana=", pl.get("item_shield_hp"), "/", pl.get("item_shield_max"))
		await _wait(1.0)
	await _click(menu, "6")
	await _wait(6.0)
	print("kademe=", sp.call("debug_current_tier"), " doğuş kademesi=", sp.get("_spawn_tier"), " boss=", get_nodes_in_group("boss").size())
	menu.call("_show_page", 1)
	await _wait(0.3)
	await _click(menu, "Minotaur")
	menu.call("_set_count", 10)
	(menu.get("_creature_buttons")["goblin2"] as Button).pressed.emit()
	await _wait(1.2)
	await _shot("2_yaratik")
	await _click(menu, "Öldür (ödüllü)")
	await _wait(0.3)
	print("canlı=", get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n.get("is_dead") != true).size())
	((menu.get("_pages") as Array)[1] as ScrollContainer).scroll_vertical = 5000
	await _wait(1.5)
	await _shot("2_yaratik_alt")
	menu.call("_show_page", 2)
	await _wait(0.3)
	(menu.get("_weapon_buttons")["yay"] as Button).pressed.emit()
	await _wait(0.5)
	await _shot("3_esya")
	menu.call("_show_page", 3)
	await _wait(0.5)
	await _shot("4_dunya")
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	print("Esc sonrası menü=", menu.visible, " duraklı=", paused)
	menu.set("_auto_cards", false)
	menu.call("open")
	menu.call("_show_page", 0)
	await _wait(0.2)
	await _click(menu, "+1")
	await _wait(3.0)
	print("kartlı level=", _gm.get("team_level"), " ekran=", main.get("_active_level_up_screen"))
	await _shot("5_kart_ekrani")
	quit(0)
