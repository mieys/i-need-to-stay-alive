extends "res://tools/proto_20261224/ninja_civi/oyun_cek.gd"


func _spawn(_c: int, _a: float, _b: float, _h: float) -> void:
	pass


func _snap(_nm: String) -> void:
	var w: Node = (_p.get("owned_weapon_nodes") as Array).back()
	(w.get("fire_timer") as Timer).stop()
	(w.get("fire_timer") as Timer).paused = true
	var dirs := {"sag": Vector2(1.0, 0.25), "sol": Vector2(-1.0, 0.1), "asagi": Vector2(0.15, 1.0), "yukari": Vector2(-0.2, -1.0)}
	for nm: String in dirs:
		for o in get_nodes_in_group("enemies"):
			o.queue_free()
		if _field() != null:
			(_field().get("nails") as Array).clear()
		var e: Node2D = (load("res://scenes/creatures/enemy_goblin1.tscn") as PackedScene).instantiate()
		current_scene.add_child(e)
		e.global_position = _p.global_position + (dirs[nm] as Vector2).normalized() * 110.0
		e.set("max_health", 6.0e8)
		e.set("health", 6.0e8)
		e.set("speed", 0.0)
		e.set("damage", 0.0)
		await _wait(0.4)
		w.call("_fire_at", e)
		var k: int = 0
		for f in 45:
			paused = false
			await process_frame
			if f in [2, 6, 8, 10, 14, 20, 28, 42]:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
				img.get_region(Rect2i(Vector2i(c) - Vector2i(150, 190), Vector2i(300, 260))).save_png(_dir.path_join("%s_%d.png" % [nm, k]))
				k += 1
	print("BITTI")
	quit()
	await _wait(5.0)
