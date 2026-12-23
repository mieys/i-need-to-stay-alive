extends SceneTree


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void: quit(1))
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for _i in range(3):
		await process_frame
	var sc: Control = scene.get("_desk").get("_showcase")
	while not bool(sc.call("is_ready_world")) or sc.call("demo_player") == null:
		await process_frame
	var yeni: PackedScene = load("res://scenes/antrenman_baked.tscn")
	var eski: PackedScene = load("res://tools/proto_20261223/antrenman/out/eski.tscn")
	for it: Array in [["yeni", yeni], ["eski", eski]]:
		(it[1] as PackedScene).take_over_path("res://scenes/antrenman_baked.tscn")
		var old: Variant = sc.call("demo_main")
		sc.call("show_demo", 9, "skill", "skill", 0 if it[0] == "yeni" else 1)
		while sc.call("demo_main") == null or sc.call("demo_main") == old:
			await process_frame
		var lo: float = INF
		var off: float = 0.0
		var t0: int = Time.get_ticks_msec()
		var last: int = t0
		while Time.get_ticks_msec() - t0 < 12000:
			await process_frame
			var now: int = Time.get_ticks_msec()
			var p: Node2D = sc.call("demo_player")
			if p != null:
				lo = minf(lo, p.global_position.x)
				if p.global_position.x < 172.0:
					off += (now - last) / 1000.0
			last = now
		print("PROTO flint ", it[0], " en_sol_x=", lo, " kadraj_disi_sn=", off, " agac=", sc.call("demo_main").get_node_or_null("Harita/Shader Eklenecek/Ağaç 0") != null)
	quit(0)
