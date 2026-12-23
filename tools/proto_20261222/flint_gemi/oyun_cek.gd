extends SceneTree


var _dir: String = OS.get_environment("GE_DIR")
var _scene: Node2D
var _n: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _crowd(at: Vector2, count: int, spread: Vector2) -> void:
	for i in count:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "gnoll1"][i % 3]) as PackedScene).instantiate()
		_scene.add_child(e)
		e.global_position = at + Vector2(randf_range(-1, 1) * spread.x, randf_range(-1, 1) * spread.y)


func _run() -> void:
	await process_frame
	seed(7)
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	root.get_node("UISound").set("show_fps", false)
	gm.set("selected_char_id", 9)
	gm.set("selected_character", 18)
	gm.set("debug_immortal", true)
	_scene = Node2D.new()
	root.add_child(_scene)
	current_scene = _scene
	var map: Node2D = (load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate()
	_scene.add_child(map)
	var c: Vector2 = (load("res://scripts/map_profiles.gd") as GDScript).call("spawn_position")
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	p.scale = Vector2(0.5, 0.5)
	_scene.add_child(p)
	p.global_position = c + Vector2(-210, 40)
	p.set_physics_process(false)
	p.visible = false
	for i in 3:
		await process_frame
	for cc: Node in root.find_children("*", "Camera2D", true, false):
		(cc as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	_scene.add_child(cam)
	cam.make_current()
	cam.global_position = c + Vector2(20, 60)
	p.visible = true
	p.set("damage_bonus", 40.0)
	var plan: Array = [["down", Vector2(40, -40), Vector2(40, 190)], ["up", Vector2(60, 215), Vector2(60, 20)], ["right", Vector2(-230, 60), Vector2(130, 60)]]
	for step: Array in plan:
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		await process_frame
		p.global_position = c + step[1]
		p.set("facing", step[0])
		(p.get("anim") as AnimatedSprite2D).play("idle_" + step[0])
		_crowd(c + step[2], 42, Vector2(75, 50))
		_crowd(c + (step[1] as Vector2).lerp(step[2], 0.4), 5, Vector2(30, 30))
		for i in 12:
			await process_frame
		p.call("_skill_korsan_ghost_ship")
		var was: int = get_nodes_in_group("enemies").size()
		for f in 84:
			await process_frame
			for q: Node in _scene.get_children():
				if q.scene_file_path.ends_with("fx_korsan_gemi_patlama.tscn") and not q.has_meta(&"seen"):
					q.set_meta(&"seen", true)
					print("SHOT ", step[0], " patlama kare=", f, " uzaklik=", ((q as Node2D).global_position - p.global_position).round())
			if f % 2 == 0:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				var s: Vector2i = img.get_size()
				img = img.get_region(Rect2i(s.x / 5, s.y / 10, s.x * 3 / 5, s.y * 4 / 5))
				img.save_png(_dir + "/oyun_%03d.png" % _n)
				_n += 1
		var alive: int = get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.get("is_dead") != true).size()
		print("SHOT ", step[0], " yaratik ", was, " -> ", alive)
	print("BITTI")
	quit()
