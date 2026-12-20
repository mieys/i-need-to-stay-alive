extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAR_OUT") + "/" + nm + ".png")


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 2
	gm.selected_character = 2
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var map: Node2D = (load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate()
	scene.add_child(map)
	var mp: GDScript = load("res://scripts/map_profiles.gd")
	var c: Vector2 = mp.call("spawn_position")
	print("SPAWN ", c)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.make_current()
	var k: int = 0
	for o: Vector2 in [Vector2.ZERO, Vector2(420, 0), Vector2(-420, 0), Vector2(0, 300), Vector2(0, -300), Vector2(500, 330)]:
		cam.global_position = c + o
		await _frames(25)
		await _snap("zemin%d" % k)
		k += 1
	cam.global_position = c
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	scene.add_child(player)
	player.global_position = c
	player.set_physics_process(false)
	var i: int = 0
	for nm: String in ["goblin1", "goblin1", "slime1", "golem1", "gnoll1"]:
		var p: String = "res://scenes/creatures/enemy_%s.tscn" % nm
		if not ResourceLoader.exists(p):
			continue
		var e: Node2D = (load(p) as PackedScene).instantiate()
		scene.add_child(e)
		e.global_position = c + Vector2(60 + 60 * i, 10)
		e.set("speed", 0.0)
		e.max_health = 600000.0
		e.health = 600000.0
		if i != 1:
			e.call("apply_root", 30.0)
		print(nm, " ", e.scale, " r=", e.get("_body_radius"))
		i += 1
	await _frames(60)
	await _snap("olcek")
	print("BITTI")
	quit()
