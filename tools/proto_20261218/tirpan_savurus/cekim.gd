extends SceneTree

const DIR := "res://tools/proto_20261218/tirpan_savurus/out/"
const FOE_OFFS := [Vector2(54, 5), Vector2(78, -22), Vector2(86, 14), Vector2(60, 34), Vector2(102, -6), Vector2(62, -40), Vector2(84, 40)]

var _yeni: bool = OS.get_environment("TIRPAN_FX") == "yeni"
var _sets: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _load_set(nm: String) -> SpriteFrames:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "meta.json"))
	var tex := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + nm + ".png")))
	var sf := SpriteFrames.new()
	sf.add_animation(&"play")
	sf.set_animation_loop(&"play", false)
	sf.set_animation_speed(&"play", float(meta["fps"]))
	for i in int(meta["n"]):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * int(meta["w"]), 0, int(meta["w"]), int(meta["h"]))
		sf.add_frame(&"play", at)
	return sf


func _swap(n: Node) -> void:
	var f: String = n.scene_file_path.get_file()
	if f == "fx_tirpan_trail.tscn":
		(n as AnimatedSprite2D).sprite_frames = _sets["trail"]
	elif f == "fx_tirpan_top.tscn":
		(n as AnimatedSprite2D).sprite_frames = _sets["top"]
	elif f == "fx_tirpan_ground.tscn":
		(n as AnimatedSprite2D).modulate.a = 0.0


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	if _yeni:
		_sets = {"trail": _load_set("trail"), "top": _load_set("top")}
		node_added.connect(_swap)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var map: Node2D = (load("res://scenes/iki_ada_baked.tscn") as PackedScene).instantiate()
	scene.add_child(map)
	var meta: GDScript = load("res://scripts/map_profiles.gd")
	var c: Vector2 = Vector2(float(OS.get_environment("TIRPAN_X")), float(OS.get_environment("TIRPAN_Y")))
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = c
	player.set_physics_process(false)
	var foes: Array = []
	for o: Vector2 in FOE_OFFS:
		var e: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		scene.add_child(e)
		e.global_position = c + o
		e.set("speed", 0.0)
		e.max_health = 600000.0
		e.health = 600000.0
		foes.append(e)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = c
	cam.make_current()
	player.call("buy_weapon_copy", "pence", 1)
	await _frames(118)
	for i in foes.size():
		(foes[i] as Node2D).global_position = c + FOE_OFFS[i] * Vector2(-1, 1)
	await _frames(90)
	print("BITTI")
	quit()
