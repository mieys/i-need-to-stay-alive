extends SceneTree

## Herkes olunce son sahne (HouseRaidCinematic) GERCEK Main'de: oyuncu olur, sahne kare kare yakalanir. Kareler OSC_CAP_DIR'e + ozet sheet.png.

const SHOTS: Array[float] = [0.5, 1.3, 2.3, 3.3, 3.9, 4.7, 5.5, 6.3, 7.2, 8.1, 9.3, 11.0]
const COLS := 4
const CELL := Vector2i(640, 360)

var _dir: String = OS.get_environment("OSC_CAP_DIR")
var _imgs: Array[Image] = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab(i: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_dir.path_join("f%02d.png" % i))
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	_imgs.append(img)


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(5).get("skill", 1))
	var map_id: String = OS.get_environment("OSC_MAP")
	gm.set("selected_map", map_id if map_id != "" else "dort_kose")
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	current_scene.set("_run_end_recorded", true)
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	var intro: Node = house.get_node_or_null("HouseIntro")
	house.call("_do_exit_house")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.0)
	var p: Node2D = current_scene.get_node("Player")
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	var door: Vector2 = house.call("exterior_door_pos")
	p.global_position = door + Vector2(70.0, 170.0)
	if p.has_method("reset_physics_interpolation"):
		p.call("reset_physics_interpolation")
	var roster: Array = sp.call("_spawnable_roster", 2)
	sp.call("debug_spawn_creature", roster[0], 2, 3, door + Vector2(-60.0, 320.0))
	await _wait(1.2)
	var g: Node = house.call("get_babaanne")
	print("TRACE door=%s granny_outside=%s enemies=%d" % [door, g.get("outside"), get_nodes_in_group("enemies").size()])
	p.call("_finalize_death")
	var shots: Array[float] = SHOTS.duplicate()
	var env_shots: String = OS.get_environment("OSC_SHOTS")
	if env_shots != "":
		shots.clear()
		for s: String in env_shots.split(","):
			shots.append(float(s))
	var t0: int = Time.get_ticks_msec()
	for i in shots.size():
		while float(Time.get_ticks_msec() - t0) / 1000.0 < shots[i]:
			await process_frame
		await _grab(i)
	var cin: Node = current_scene.get_node_or_null("HouseRaidCinematic")
	print("TRACE cin=%s done=%s granny_dead=%s kacirildi=%s" % [cin != null, cin.call("is_done") if cin else false, g.get("is_dead"), gm.get("bebek_kacirildi")])
	var rows: int = int(ceil(float(_imgs.size()) / COLS))
	var sheet: Image = Image.create(CELL.x * COLS, CELL.y * rows, false, _imgs[0].get_format())
	for i in _imgs.size():
		sheet.blit_rect(_imgs[i], Rect2i(Vector2i.ZERO, CELL), Vector2i((i % COLS) * CELL.x, (i / COLS) * CELL.y))
	sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	sheet.save_png(_dir.path_join("sheet.png"))
	quit()
