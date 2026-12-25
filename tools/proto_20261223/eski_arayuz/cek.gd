extends SceneTree

var _out: String = OS.get_environment("EA_DIR").replace("\\", "/")
var _only: PackedStringArray = OS.get_environment("EA_ONLY").split(",", false)
var _t0: int = Time.get_ticks_msec()
var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - _t0 > 110000:
		print("SHOT takildi")
		quit(1)
	return false


func _wait(sec: float) -> void:
	var t: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, tag])
	print("SHOT ", tag)


func _want(tag: String) -> bool:
	return _only.is_empty() or _only.has(tag)


func _run() -> void:
	await process_frame
	seed(11)
	var Loc: GDScript = load("res://scripts/localization.gd")
	Loc.call("apply", "tr")
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var after: int = int(MU.xp_for_level(8)) + 420
	var gained: int = after - int(MU.xp_for_level(6)) - 500
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 340)
	cfg.set_value("meta", "total_earned", 9000)
	cfg.set_value("meta", "mastery_xp", after)
	cfg.save("user://ea_meta.cfg")
	MP.set_path_override("user://ea_meta.cfg")
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	main = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	Loc.call("apply", "tr")
	await _wait(3.0)
	var p: Node = main.get_node("Player")
	if _want("yeniden"):
		main.call("_on_restart_request_received")
		await _wait(0.6)
		await _shot("yeniden")
		var dlg: Node = main.get("_restart_confirm_dialog")
		if dlg.has_method("_answer"):
			dlg.call("_answer", true)
			await _wait(0.2)
			await _shot("yeniden_bekle")
		main.call("_hide_restart_confirm_dialog")
		paused = false
	if _want("ipucu"):
		var hud: Node = main.get("hud")
		p.call("apply_stun", 30.0)
		p.call("apply_move_slow", 0.3, 40.0)
		await _wait(0.6)
		var row: Node = hud.get("status_debuff_row")
		if row.get_child_count() > 0:
			row.get_child(0).call("_on_mouse_entered")
			await _wait(0.3)
		await _shot("ipucu")
		for c: Node in row.get_children():
			c.call("_on_mouse_exited")
	if _want("sonsuz"):
		gm.set("endless_active", true)
		gm.set("endless_layer", 7)
		main.call("_update_endless_label")
		await _wait(0.3)
		await _shot("sonsuz")
		gm.set("endless_active", false)
		main.call("_update_endless_label")
	if _want("dirilt"):
		p.set("is_dead", true)
		gm.set("gold", 5000)
		main.call("_refresh_mini_shop_revive_prompt")
		await _wait(0.4)
		await _shot("dirilt")
		p.set("is_dead", false)
		main.call("_refresh_mini_shop_revive_prompt")
	if _want("oldun"):
		main.call("_show_death_overlay", false)
		await _wait(0.5)
		await _shot("oldun")
		main.call("_set_death_window_compact", true)
		await _wait(0.3)
		await _shot("izle")
		main.call("_set_death_window_compact", false)
		paused = false
	if _want("bekle"):
		var w: Node = (load("res://scripts/wait_overlay.gd") as GDScript).call("open", main, "level_up")
		await _wait(0.6)
		await _shot("bekle")
		w.queue_free()
	if _want("zafer"):
		main.set("_run_results", {"shards": 86, "mastery": gained, "records": [], "achievements": []})
		var vo: CanvasLayer = CanvasLayer.new()
		vo.set_script(load("res://scripts/victory_overlay.gd"))
		vo.call("setup", main.call("_run_summary", true), true, true)
		main.add_child(vo)
		vo.call("set_results", main.get("_run_results"))
		await _wait(4.5)
		await _shot("zafer")
		vo.queue_free()
	if _want("bitti"):
		main.set("_run_results", {"shards": 86, "mastery": gained, "records": [], "achievements": []})
		gm.set("is_game_over", true)
		main.call("_show_death_overlay", true)
		await _wait(1.3)
		await _shot("bitti_sayim")
		await _wait(3.2)
		await _shot("bitti_son")
	MP.set_path_override("")
	quit()
