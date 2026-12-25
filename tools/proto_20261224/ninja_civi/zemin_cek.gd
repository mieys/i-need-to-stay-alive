extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var map: Node2D = (load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate()
	scene.add_child(map)
	var mp: GDScript = load("res://scripts/map_profiles.gd")
	var c: Vector2 = mp.call("spawn_position")
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.make_current()
	for iy in 3:
		for ix in 3:
			cam.global_position = c + Vector2((ix - 1) * 960, (iy - 1) * 540)
			for i in 25:
				await process_frame
			await RenderingServer.frame_post_draw
			var im: Image = root.get_texture().get_image()
			print("KY ", im.get_size(), " ", root.get_visible_rect().size)
			im.save_png(OS.get_environment("BE_DIR") + "/z%d%d.png" % [iy, ix])
	print("BITTI")
	quit()
