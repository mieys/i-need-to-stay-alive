extends SceneTree

## Zehirli Gonca gerçek oyunda (madde 1078): uzun zehir tükürüğü ("puskurtme"), yakın ısırık ("isirik") kırpılmış kareleri
## + Filiz / boss itme sonrası yer değiştirme ölçümü (SABIT satırları). Ortam: BT_DIR = çıktı klasörü, HARITA.
## -s betikleri autoload'lardan ÖNCE derlenir: oyun betiklerini preload ETME.

const SLOW := 0.3
const MIN_GAP_MS := 45
const SPIT_PATH := "res://scripts/bitki_spit.gd"

var _dir: String = OS.get_environment("BT_DIR")
var _gm: Node = null
var _main: Node2D = null
var _player: Node2D = null
var _spawner: Node = null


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


func _quiet(kit: Object) -> void:
	for k in ["_seed_cd", "_ring_cd", "_migrate_cd", "_spray_cd", "_bite_cd"]:
		kit.set(k, 999.0)


func _record(clip: String, game_sec: float, center: Vector2, size: Vector2) -> void:
	Engine.time_scale = SLOW
	var idx: int = 0
	var start: int = Time.get_ticks_msec()
	var last: int = -1000
	while Time.get_ticks_msec() - start < int(game_sec * 1000.0 / SLOW):
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_msec()
		if now - last < MIN_GAP_MS:
			continue
		last = now
		idx = _shot(clip, idx, center, size)
	Engine.time_scale = 1.0
	print("SHOT ", clip, " kare=", idx)


func _run() -> void:
	await process_frame
	await _setup_main()
	var base: Vector2 = _player.global_position
	var boss: Node2D = _spawner.call("_spawn_creature", "gonca1", base + Vector2(230, 0), 990201)
	boss.add_to_group("boss")
	_spawner.call("_setup_boss_enemy", boss, "gonca1", 5, 1)
	boss.call("_init_abilities")
	var kit: Object = (boss.get("_abilities") as Object).get("_boss_kit")
	_quiet(kit)
	await _wait(1.0)
	var bp: Vector2 = boss.global_position
	print("BOSS ", bp, " anchored=", boss.get("anchored"))
	_player.global_position = bp + Vector2(-240, 30)
	_player.set("velocity", Vector2.ZERO)
	await _wait(0.4)
	kit.set("_spray_cd", 0.2)
	var t0: int = Time.get_ticks_msec()
	var fx: Node2D = null
	while fx == null and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
		fx = _spit_node()
	print("SHOT puskurtme fx=", fx != null)
	if fx != null:
		_quiet(kit)
		await _record("puskurtme", 2.0, (bp + _player.global_position) * 0.5 + Vector2(0, -20), Vector2(420, 230))
	await _wait(0.5)
	_player.global_position = bp + Vector2(-72, 12)
	await _wait(0.3)
	kit.set("_busy", 0.0)
	kit.set("_bite_cd", 0.05)
	await _wait(0.06)
	_quiet(kit)
	await _record("isirik", 0.9, bp + Vector2(0, -35), Vector2(240, 190))
	_player.global_position = bp + Vector2(-300, 0)
	await _wait(0.3)
	var f: Node2D = _spawner.call("spawn_summon", "filiz1", bp + Vector2(-150, 60), boss)
	await _wait(0.8)
	var f0: Vector2 = f.global_position
	var b0: Vector2 = boss.global_position
	for i in 6:
		f.call("apply_knockback_force", Vector2.LEFT, 600.0)
		f.call("apply_knockback_distance", Vector2.UP, 200.0)
		boss.call("apply_knockback_force", Vector2.RIGHT, 600.0)
		await _wait(0.1)
	_player.global_position = f0 + Vector2(4, 0)
	await _wait(0.6)
	print("SABIT filiz_kayma=", f.global_position.distance_to(f0), " boss_kayma=", boss.global_position.distance_to(b0))
	print("BITTI")
	quit()
