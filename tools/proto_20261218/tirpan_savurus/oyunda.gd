extends SceneTree

const FOE_OFFS := [Vector2(54, 5), Vector2(78, -22), Vector2(60, 34)]

var _glow: GDScript = null


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _foes(scene: Node2D, c: Vector2, side: float) -> void:
	for o: Vector2 in FOE_OFFS:
		var e: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		scene.add_child(e)
		e.global_position = c + o * Vector2(side, 1)
		e.set("speed", 0.0)
		e.max_health = 600000.0
		e.health = 600000.0


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	if OS.get_environment("TIRPAN_GLOW") == "1":
		_glow = load("res://scripts/fx_glow_auto.gd")
		node_added.connect(func(n: Node) -> void: _glow.queue(n))
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	scene.add_child((load("res://scenes/%s_baked.tscn" % OS.get_environment("TIRPAN_HARITA")) as PackedScene).instantiate())
	var c := Vector2(float(OS.get_environment("TIRPAN_X")), float(OS.get_environment("TIRPAN_Y")))
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = c
	player.set_physics_process(false)
	_foes(scene, c, 1.0)
	var pc: Vector2 = c + Vector2(-50, 0)
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	scene.add_child(puppet)
	puppet.setup(77, 5, "Dost")
	puppet.global_position = pc
	puppet.set("_target_position", pc)
	puppet.call("update_weapon_visuals", ["pence"])
	_foes(scene, pc, -1.0)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = c + Vector2(-25, 0)
	cam.make_current()
	player.call("buy_weapon_copy", "pence", 1)
	await _frames(62)
	var t: Vector2 = pc + FOE_OFFS[0] * Vector2(-1, 1)
	var d: Vector2 = (t - pc).normalized()
	puppet.call("_animate_weapon_fire_full", {"slot_index": 0, "direction_x": d.x, "direction_y": d.y,
		"target_pos_x": t.x, "target_pos_y": t.y, "hold_duration": 0.0, "pence_size": 1.0, "pence_speed": 1.0})
	await _frames(28)
	quit()
