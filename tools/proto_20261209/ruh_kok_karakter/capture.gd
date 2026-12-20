extends SceneTree

var _dir: String = OS.get_environment("SHOP_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var tmp: String = _dir.path_join("_meta_kok.cfg")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 340)
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", int(MU.xp_for_level(14)) + 260)
	MP.SecureCfgScript.save_cfg(cfg, tmp, "meta", false)
	MP.set_path_override(tmp)
	MP.set_unlock_all(true)
	MU.set_view_char(1)
	for id: String in ["c1", "c1", "c2b", "s1", "s1", "s1", "k1", "t1"]:
		MU.buy(id)
	MU.set_view_char(0)
	var menu: Node = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _wait(1.5)
	menu.call("_on_tree_pressed")
	await _wait(0.6)
	var sh: Node = menu.get_children().filter(func(c: Node) -> bool: return c.get("tree_only") == true).back()
	var view: Control = sh.get("_list")
	print("VIEW_CHAR ", MU.current_char())
	await _shot("kok_1_agac")
	(view.call("button", "root") as Button).pressed.emit()
	await _shot("kok_2_secici")
	view.call("pick_char", 3)
	await _wait(0.3)
	view = sh.get("_list")
	await _shot("kok_3_matthew")
	view.call("_show_tip", view.call("button", "root"))
	await _shot("kok_4_ipucu")
	quit()
