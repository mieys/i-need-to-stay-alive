extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var worst: float = 0.0
	var total: float = 0.0
	var n: int = 0
	for f in DirAccess.get_files_at("res://scenes/creatures"):
		if not f.ends_with(".tscn"):
			continue
		var e: Node = (load("res://scenes/creatures/" + f) as PackedScene).instantiate()
		e.set("frame_sprite", e.get_node_or_null("Sprite2D"))
		await process_frame
		await process_frame
		var t0: int = Time.get_ticks_usec()
		e.call("get_aim_lift")
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		total += ms
		n += 1
		if ms > worst:
			worst = ms
			print("SHOT en uzun ", f, " ", ms)
		e.free()
	print("SHOT ort=", total / float(n), " en=", worst, " n=", n)
	quit()
