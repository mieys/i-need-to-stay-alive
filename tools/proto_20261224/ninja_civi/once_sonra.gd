extends "res://tools/proto_20261224/ninja_civi/oyun_cek.gd"


func _spawn(_c: int, _a: float, _b: float, _h: float) -> void:
	pass


func _shoot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
	img.get_region(Rect2i(Vector2i(c) - Vector2i(170, 260), Vector2i(700, 520))).save_png(_dir.path_join(nm + ".png"))


func _snap(_nm: String) -> void:
	for o in get_nodes_in_group("enemies"):
		o.queue_free()
	if _field() != null:
		(_field().get("nails") as Array).clear()
	var w: Node = (_p.get("owned_weapon_nodes") as Array).back()
	(w.get("fire_timer") as Timer).stop()
	(w.get("fire_timer") as Timer).paused = true
	seed(5)
	await _wait(0.3)
	var kinds := ["goblin1", "gnoll1", "goblin1", "iskelet1", "slime1"]
	var mob: Array = []
	for i in 14:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % kinds[i % 5]) as PackedScene).instantiate()
		current_scene.add_child(e)
		e.global_position = _p.global_position + Vector2(175.0 + 24.0 * float(i / 4), -48.0 + 30.0 * float(i % 4) + 6.0 * float(i / 4))
		e.set("max_health", 6.0e8)
		e.set("health", 6.0e8)
		e.set("damage", 0.0)
		mob.append(e)
	for f in 210:
		paused = false
		if f in [0, 40]:
			w.call("_fire_at", mob[1])
		await process_frame
		if f == 13:
			await _shoot("hava")
		if f == 36:
			await _shoot("yer")
		if f >= 60 and f % 3 == 0:
			await _shoot("yuru_%03d" % ((f - 60) / 3))
	print("KY basan ", _field().get("steps"))
	print("BITTI")
	quit()
	await _wait(5.0)
