extends SceneTree

const KEYS: Array[String] = ["lightning_staff"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261207/nisan/out")
	gm.set("selected_char_id", 3)
	for key: String in KEYS:
		var world := Node2D.new()
		root.add_child(world)
		current_scene = world
		var bg := ColorRect.new()
		bg.color = Color(0.12, 0.3, 0.3)
		bg.size = Vector2(4000, 4000)
		bg.position = Vector2(-2000, -2000)
		bg.z_index = -100
		world.add_child(bg)
		var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
		world.add_child(p)
		p.scale = Vector2(0.5, 0.5)
		p.z_index = 1
		p.global_position = Vector2(-45.0, -5.0)
		for w: Node in (p.get("owned_weapon_nodes") as Array).duplicate():
			w.queue_free()
		(p.get("owned_weapon_nodes") as Array).clear()
		gm.set("owned_weapons", [{"key": key, "level": 1}])
		print("SHOT ", key, " verildi=", p.call("buy_weapon_copy", key, 1))
		var e: Node2D = (load("res://scenes/creatures/enemy_minotaur1.tscn") as PackedScene).instantiate()
		e.set("speed", 0.0)
		world.add_child(e)
		e.set("max_health", 999999.0)
		e.set("health", 999999.0)
		e.call("_scale_body", 1.5)
		e.global_position = Vector2(20.0, 25.0)
		e.z_index = 2
		for i in 3:
			await process_frame
		for c: Node in root.find_children("*", "Camera2D", true, false):
			(c as Camera2D).enabled = false
		var cam := Camera2D.new()
		cam.zoom = Vector2(4.0, 4.0)
		cam.position = Vector2(0, -15)
		world.add_child(cam)
		cam.make_current()
		for c: Node in root.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
		for f in 150:
			await process_frame
			if is_instance_valid(p):
				p.set("health", p.get("max_health"))
			if is_instance_valid(e):
				e.global_position = Vector2(20.0, 25.0)
				e.z_index = 2
			if f >= 60 and f % 6 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%s_%03d.png" % [key, f]))
		print("SHOT ", key, " can=", e.get("health"), " lift=", e.call("get_aim_lift"))
		world.free()
	quit()
