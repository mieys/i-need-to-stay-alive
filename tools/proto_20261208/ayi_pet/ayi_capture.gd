extends SceneTree

## Ayı evcili gerçek oyunda: gerçek Main, gerçek yaratıklar; durum değişimlerinde kırpılmış kare. Ortam: AYI_DIR = çıktı klasörü.


var _dir: String = OS.get_environment("AYI_DIR")
var _gm: Node = null
var _main: Node2D = null
var _player: Node2D = null
var _spawner: Node = null
var _t0: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0 / Engine.time_scale):
		await process_frame


func _shot(clip: String, idx: int, world_center: Vector2, world_size: Vector2) -> int:
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_width()) / float(root.get_visible_rect().size.x)
	var ct: Transform2D = _main.get_viewport().get_canvas_transform()
	var c: Vector2 = (ct * world_center) * k
	var z: float = ct.x.x * k
	var sz := Vector2i(int(world_size.x * z), int(world_size.y * z))
	var r := Rect2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2, sz.x, sz.y)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(_dir.path_join("%s_%03d.png" % [clip, idx]))
	return idx + 1


func _setup_main() -> void:
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_char_id", 13)
	_gm.set("selected_character", chars.get_def(13).get("skill", 1))
	_gm.set("debug_immortal", true)
	_gm.set("selected_pet", "ayi")
	_gm.set("debug_mode_unlocked", true)
	root.get_node("UISound").set("damage_numbers_mode", 2)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	_main = current_scene as Node2D
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.5)
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	_spawner = _main.get_node_or_null("EnemySpawner")
	if _spawner:
		_spawner.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
	var hud: Node = _main.get_node_or_null("HUD")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = false
	for fog in get_nodes_in_group("vision_fog"):
		if fog is CanvasLayer:
			(fog as CanvasLayer).visible = false
	_player = _main.get_node("Player")
	_player.set("health", 1.0e6)
	while (_player.get("owned_weapon_nodes") as Array).size() > 0:
		_player.call("remove_owned_weapon", 0)
	await _wait(0.5)



func _crop(tag: String) -> void:
	await RenderingServer.frame_post_draw
	_shot(tag, 0, _player.global_position, Vector2(260, 170))


func _stat(b: Node2D) -> String:
	var on_bear: int = 0
	var on_player: int = 0
	var far: float = 0.0
	for e in get_nodes_in_group("enemies"):
		if e.get("is_dead") == true:
			continue
		if float(e.get("_taunt_timer")) > 0.0 and e.get("_taunt_target") == b:
			on_bear += 1
			far = maxf(far, e.global_position.distance_to(b.global_position))
		else:
			on_player += 1
	return "durum=%d can=%.0f/%.0f ayida=%d diger=%d d=%.0f" % [b.get("state"), b.get("health"), b.get("max_health"), on_bear, on_player, b.global_position.distance_to(_player.global_position)]


func _run() -> void:
	await process_frame
	await _setup_main()
	var b: Node2D = _player.get("ayi_pet")
	print("SHOT ayi=", b != null, " ", _stat(b) if b else "")
	if b == null:
		quit()
		return
	var z0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - z0 < 13000:
		_spawner.set("_spawn_timer", 1.0e9)
		for e in get_nodes_in_group("enemies"):
			if not e.is_queued_for_deletion():
				e.queue_free()
		await process_frame
	await _crop("uyku")
	print("SHOT uyku ", _stat(b))
	var n: int = 0
	for i in range(14):
		var a: float = TAU * i / 14.0
		var e: Node2D = _spawner.call("_spawn_creature", "goblin1", _player.global_position + Vector2.from_angle(a) * 105.0, 991000 + i)
		if e != null:
			e.set("max_health", 4000.0)
			e.set("health", 4000.0)
			n += 1
	print("SHOT yaratik=", n)
	var seen: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	var last: int = 0
	var forced: bool = false
	while Time.get_ticks_msec() - t0 < 62000:
		await process_frame
		var el: int = Time.get_ticks_msec() - t0
		var st: int = b.get("state")
		var key: String = "d%d" % st
		if st == 1:
			key = "%s_%d" % [b.get("_seq"), b.get("_seq_i")]
		elif st == 7 and float(b.get("_t")) > 0.6:
			key = "goz"
		elif st == 6 and float(b.get("_t")) > 0.15:
			key = "kacis"
		elif st == 10 and float(b.get("_t")) > 0.15:
			key = "zipla"
		if not seen.has(key) and (st != 1 or bool(b.get("_seq_fired"))):
			seen[key] = true
			await _crop(key)
		if el - last > 2000:
			last = el
			print("SHOT t=%.0f %s" % [el / 1000.0, _stat(b)])
		if el > 14000 and not forced:
			forced = true
			b.set("health", float(b.get("max_health")) * 0.22)
		if st == 8 and float(b.get("_cooldown")) > 3.0:
			b.set("_cooldown", 3.0)
		if forced and seen.has("zipla") and st <= 1 and el > 26000:
			break
	await _wait(1.0)
	await _crop("son")
	print("BITTI")
	quit()
