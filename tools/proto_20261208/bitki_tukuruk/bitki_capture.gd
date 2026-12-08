extends SceneTree

## Bitki "Zehir Tükürüğü" gerçek oyunda (madde 1067): gerçek Main + HARITA ortam değişkeni, oyuncunun yanına gerçek bitki2 doğar,
## tükürük efekti (bitki_spit.gd) doğduğu andan 1,6 sn (oyun saati) kırpılmış kareler. Ortam: BT_DIR = çıktı klasörü.
## -s betikleri autoload'lardan ÖNCE derlenir: oyun betiklerini preload ETME.

const SLOW := 0.3
const MIN_GAP_MS := 45
const SPIT_PATH := "res://scripts/bitki_spit.gd"

var _dir: String = OS.get_environment("BT_DIR")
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


func _spit_node() -> Node2D:
	for c in current_scene.get_children():
		var sc: Script = c.get_script()
		if sc != null and sc.resource_path == SPIT_PATH and not c.is_queued_for_deletion():
			return c as Node2D
	return null


func _run() -> void:
	await process_frame
	await _setup_main()
	var base: Vector2 = _player.global_position
	var dirs: Array = [Vector2(1, 0), Vector2(0, 1)]
	var clips: Array = ["yan", "asagi"]
	for n in range(dirs.size()):
		_player.global_position = base
		_player.set("velocity", Vector2.ZERO)
		var at: Vector2 = base + (dirs[n] as Vector2) * 62.0
		var plant: Node2D = _spawner.call("_spawn_creature", "bitki2", at, 990101 + n)
		plant.call("_init_abilities")
		var ab: Variant = plant.get("_abilities")
		if ab != null:
			(ab as Object).set("_cd", 0.4)
		var t0: int = Time.get_ticks_msec()
		var fx: Node2D = null
		while fx == null and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
			fx = _spit_node()
		print("SHOT ", clips[n], " fx=", fx != null, " mouth=", fx.get("data").get("mouth") if fx else null)
		if fx == null:
			plant.queue_free()
			continue
		Engine.time_scale = SLOW
		var mid: Vector2 = (base + plant.global_position) * 0.5
		var idx: int = 0
		var start: int = Time.get_ticks_msec()
		var last: int = -1000
		while Time.get_ticks_msec() - start < int(1.6 * 1000.0 / SLOW):
			await RenderingServer.frame_post_draw
			var now: int = Time.get_ticks_msec()
			if now - last < MIN_GAP_MS:
				continue
			last = now
			idx = _shot(clips[n], idx, mid, Vector2(220, 150))
		Engine.time_scale = 1.0
		print("SHOT ", clips[n], " kare=", idx)
		plant.queue_free()
		await _wait(0.6)
	print("BITTI")
	quit()
