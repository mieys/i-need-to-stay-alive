extends SceneTree

const CROP := Vector2i(860, 620)

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null
var _main: Node2D = null
var _es: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _save(nm: String, center: Vector2) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * center * (float(img.get_width()) / 1920.0)
	img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png(_dir.path_join(nm + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 17)
	gm.set("selected_character", int(chars.DEFS[17]["skill"]))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	_main = current_scene as Node2D
	_main.set("_run_end_recorded", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _frames(60)
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _frames(45)
	_main.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	(_main.get_node("HUD") as CanvasLayer).visible = false
	_player = _main.get_node("Player")
	var start: Vector2 = _player.global_position + Vector2(-40.0, 100.0)
	print("BE harita=%s zemin=%s" % [gm.get("selected_map"), load("res://scripts/buldozer_pile.gd").call("soil_of_map")])
	await _take("0", start)
	print("BITTI")
	quit()


func _take(style: String, start: Vector2) -> void:
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var old: Node = _player.get_node_or_null("DemirciBuldozer")
	if old != null:
		old.name = "eski"
		old.free()
	_player.global_position = start
	_player.set("max_health", 1000.0)
	_player.set("health", 1000.0)
	_player.set("level", 10)
	await _frames(20)
	if style != "0":
		var p: Node2D = (load("res://tools/proto_20261224/bram_e/efekt_pile.gd") as GDScript).new()
		p.name = "DemirciBuldozer"
		p.set("style", style)
		p.set("body", _player)
		_player.add_child(p)
	var names: Array = ["enemy_goblin1", "enemy_iskelet1", "enemy_ork1", "enemy_mantar1"]
	for i in 10:
		var e: Node2D = (load("res://scenes/creatures/%s.tscn" % names[i % 4]) as PackedScene).instantiate()
		_main.add_child(e)
		e.global_position = start + Vector2(-70.0 - 24.0 * float(i / 4), -30.0 + 20.0 * float(i % 4))
		e.set("max_health", 1.0e5)
		e.set("health", 1.0e5)
	await _frames(6)
	var input: Dictionary = {"v": Vector2.LEFT}
	_player.set("input_override", _Pad.new(input))
	_player.set("skill2_state", "ready")
	_player.set("health", 1000.0)
	_player.call("_dmc_toggle_e")
	print("BE stil=%s aktif=%s anim=%s" % [style, _player.get("_dmc_e_active"), (_player.get("anim") as AnimatedSprite2D).animation])
	var cam: Vector2 = start + Vector2(-70.0, 25.0)
	for f in 84:
		cam = cam.lerp(_player.global_position, 0.12)
		if f == 26:
			input["v"] = Vector2.DOWN
		elif f == 36:
			input["v"] = Vector2.RIGHT
		elif f == 62 and _player.get("_dmc_e_active"):
			_player.call("_dmc_toggle_e")
		if f == 58:
			var pile: Node = _player.get_node("DemirciBuldozer")
			print("BE stil=%s yigin=%d aktif=%s yer=%s" % [style, pile.call("count"), _player.get("_dmc_e_active"), str(_player.global_position - start)])
		await process_frame
		if f % 2 == 0 and f >= 10:
			await _save("%s_%02d" % [style, f / 2], cam)
	_player.call("_dmc_end_e")
	input["v"] = Vector2.ZERO
	await _frames(30)


class _Pad extends RefCounted:
	var d: Dictionary

	func _init(x: Dictionary) -> void:
		d = x

	func move_vector() -> Vector2:
		return d["v"]

	func just_pressed(_a: StringName) -> bool:
		return false

	func held(_a: StringName) -> bool:
		return false

	func spirit_id() -> String:
		return ""

	func pet_kind() -> String:
		return ""
