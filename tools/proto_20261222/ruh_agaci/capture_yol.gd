extends SceneTree

var _dir: String = OS.get_environment("SHOP_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()
	create_timer(50.0).timeout.connect(quit.bind(3))


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _meta(level: int) -> void:
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var tmp: String = _dir.path_join("_meta_gecici.cfg")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", int(MU.xp_for_level(level)) + 260)
	MP.SecureCfgScript.save_cfg(cfg, tmp, "meta", false)
	MP.set_path_override(tmp)
	MP.set_unlock_all(true)
	MU.set_view_char(1)
	for i in MU.path_open_count():
		if i != 2 or level > 30:
			MU.set_path_pick(i, str(MU.PATH_ROWS[i]["nodes"][(i * 2) % 3]))
	MU.set_view_char(0)


func _run() -> void:
	await process_frame
	(load("res://scripts/localization.gd") as GDScript).call("apply", "tr")
	_meta(26)
	var menu: Node = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _wait(1.0)
	await _shot("yol_menu")
	menu.call("_on_tree_pressed")
	await _wait(1.2)
	await _shot("yol_26")
	var sc: Node = get_first_node_in_group("ruh_yolu_screen")
	sc.call("pick", 2, "c3")
	for c in sc.get("_cards"):
		if c.line_count() > 2:
			print("SHOT TASMA ", c.nid, " ", c.plain)
	sc.call("_on_back")
	await process_frame
	_meta(40)
	var nm: Node = root.get_node("NetworkManager")
	nm.set("is_multiplayer_active", true)
	nm.set("is_host", true)
	nm.set("_host_peer", 1)
	nm.set("lobby_players", {1: {"name": "A", "char_id": 1, "is_ready": true}, 77: {"name": "B", "char_id": 5, "is_ready": true}, 88: {"name": "C", "char_id": 9, "is_ready": true}})
	nm.call("host_begin_soul_path")
	var s2: Node = (load("res://scripts/ruh_yolu_screen.gd") as GDScript).new()
	s2.set("check", true)
	s2.set("timed", true)
	s2.set("char_id", 1)
	root.add_child(s2)
	nm.call("_host_record_soul_path_ready", 77, true)
	await _wait(1.0)
	await _wait(0.4)
	await _shot("yol_kontrol")
	quit()
