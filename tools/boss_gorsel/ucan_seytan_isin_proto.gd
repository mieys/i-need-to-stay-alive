extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")
var _gm: Node = null
var _main: Node = null
var _player: Node2D = null
var _spawner: Node = null
var _boss: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("[isin_proto] " + s)


func _frames(n: int) -> void:
	for i in range(n):
		if is_instance_valid(_player):
			_player.set("health", float(_player.get("max_health")))
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _boss_px(img: Image) -> Vector2:
	var k: float = float(img.get_width()) / root.get_visible_rect().size.x
	return (_boss.get_global_transform_with_canvas().origin + Vector2(0.0, -21.0)) * k


func _crop(img: Image, center: Vector2, size: Vector2i) -> Image:
	var x: int = clampi(int(center.x) - size.x / 2, 0, img.get_width() - size.x)
	var y: int = clampi(int(center.y) - size.y / 2, 0, img.get_height() - size.y)
	return img.get_region(Rect2i(x, y, size.x, size.y))


func _snap_anim(prefix: String, count: int, beam: Node) -> void:
	for i in range(count):
		if not is_instance_valid(beam):
			return
		var img: Image = await _grab()
		var c: Image = _crop(img, _boss_px(img), Vector2i(1920, 1080))
		c.resize(720, 405, Image.INTERPOLATE_BILINEAR)
		c.save_png(_dir.path_join("%s_%02d.png" % [prefix, i]))
		await _frames(3)


func _snap_zoom(name: String) -> void:
	var img: Image = await _grab()
	_crop(img, _boss_px(img), Vector2i(1280, 720)).save_png(_dir.path_join(name + ".png"))


func _sky(t: float) -> void:
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", t)
		atmo.call("debug_set_weather", 0)


func _find_beam() -> Node:
	for c in current_scene.get_children():
		if c.get_script() != null and str((c.get_script() as Script).resource_path).ends_with("cosmic_beam.gd"):
			return c
	return null


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 4)
	_gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(4).get("skill", 1))
	_gm.set("selected_map", "col_ada")
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_main = current_scene
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	t0 = Time.get_ticks_msec()
	while get_first_node_in_group("loading_overlay") != null and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_player = _main.get_node_or_null("Player") as Node2D
	_spawner = _main.get_node_or_null("EnemySpawner")
	var house: Node = _main.get_node_or_null("HouseInterior")
	Engine.time_scale = 4.0
	await _frames(60)
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = _main.find_child("HouseIntro", true, false)
	t0 = Time.get_ticks_msec()
	while intro and is_instance_valid(intro) and int(intro.get("phase")) < 3 and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	Engine.time_scale = 1.0
	_spawner.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	_sky(150.0)
	await _frames(20)
	var nid: int = 990778
	_spawner.set("_next_network_enemy_id", nid + 1)
	_boss = _spawner.call("_spawn_creature", "ucansetan1", _player.global_position + Vector2(-30, -40), nid)
	_boss.add_to_group("boss")
	_spawner.call("_setup_boss_enemy", _boss, "ucansetan1", 10, 1)
	_boss.call("_init_abilities")
	await _frames(2)
	var kit: Object = (_boss.get("_abilities") as Object).get("_boss_kit")
	kit.set("_fire_cd", 999.0)
	kit.set("_melee_cd", 999.0)
	kit.set("_beam_cd", 0.0)
	var beam: Node = null
	t0 = Time.get_ticks_msec()
	while beam == null and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		beam = _find_beam()
	if beam == null:
		_log("HATA isin yok")
		quit(3)
		return
	await _snap_anim("w", 12, beam)
	while is_instance_valid(beam) and float(beam.get("_t")) < 1.35:
		await process_frame
	await _snap_zoom("z0")
	for k in range(24):
		if not is_instance_valid(beam):
			break
		await _snap_anim("g%02d" % k, 1, beam)
		await _frames(22)
		if k == 6 or k == 12 or k == 18:
			await _snap_zoom("z%d" % (k / 6))
	_sky(450.0)
	await _frames(10)
	if is_instance_valid(beam):
		await _snap_zoom("n0")
	_log("bitti t=%.2f" % (float(beam.get("_t")) if is_instance_valid(beam) else -1.0))
	quit(0)
