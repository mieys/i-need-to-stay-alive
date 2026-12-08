extends SceneTree

var Wound: GDScript = null
const ROSTER: Array = [["goblin1", Vector2(34, -4)], ["gnoll1", Vector2(-36, 4)], ["ork1", Vector2(14, 34)], ["iskelet1", Vector2(-22, 34)], ["zombie1", Vector2(22, -30)], ["golem1", Vector2(-30, -30)]]


func _initialize() -> void:
	_run.call_deferred()


func _world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var bg := ColorRect.new()
	bg.color = Color8(104, 159, 87)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	bg.z_index = -100
	world.add_child(bg)
	return world


func _enemy(world: Node2D, id: String, at: Vector2) -> Node2D:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % id) as PackedScene).instantiate()
	e.set("speed", 12.0)
	world.add_child(e)
	e.set("max_health", 9999999.0)
	e.set("health", 9999999.0)
	e.global_position = at
	e.z_index = 2
	return e


func _cam(world: Node2D, zoom: float) -> void:
	for c: Node in root.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(zoom, zoom)
	cam.position = Vector2(0, -8)
	world.add_child(cam)
	cam.make_current()
	for c: Node in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false


func _run() -> void:
	await process_frame
	Wound = load("res://scripts/bleed_wound_fx.gd")
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261207/kanama/out")
	gm.set("selected_char_id", 3)
	for key: String in ["pence", "dagger"]:
		var world := _world()
		var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
		world.add_child(p)
		p.scale = Vector2(0.5, 0.5)
		p.z_index = 1
		for w: Node in (p.get("owned_weapon_nodes") as Array).duplicate():
			w.queue_free()
		(p.get("owned_weapon_nodes") as Array).clear()
		gm.set("owned_weapons", [{"key": key, "level": 1}])
		p.call("buy_weapon_copy", key, 1)
		var es: Array = []
		for r: Array in ROSTER:
			es.append(_enemy(world, r[0], r[1]))
		for i in 3:
			await process_frame
		_cam(world, 4.0)
		var t0: int = Time.get_ticks_msec()
		var shots: Array = []
		var next: int = 2600
		while Time.get_ticks_msec() - t0 < 4200:
			await process_frame
			p.set("health", p.get("max_health"))
			if Time.get_ticks_msec() - t0 >= next and shots.size() < 24:
				next += 50
				await RenderingServer.frame_post_draw
				shots.append(root.get_texture().get_image())
		var n := 0
		for e: Node2D in es:
			var fx: Node2D = Wound.call("of", e)
			n += 1 if fx != null else 0
			print("SHOT ", key, " ", e.name, " yara=", fx != null, " kesik=", fx.get("_level") if fx else 0)
		for i in shots.size():
			(shots[i] as Image).save_png(out.path_join("oyun_%s_%02d.png" % [key, i]))
		print("SHOT ", key, " yarali=", n, " kare=", shots.size())
		world.free()
		await process_frame
	var w2 := _world()
	_cam(w2, 2.0)
	var many: Array = []
	for i in 60:
		many.append(_enemy(w2, "goblin1", Vector2(-180 + (i % 12) * 32, -90 + int(i / 12) * 38)))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for round in 4:
		for on: bool in [false, true]:
			for i in many.size():
				if on:
					Wound.call("show_on", many[i], 5, 24.0, 0)
					many[i].global_position.x += 0.01
				else:
					Wound.call("clear_on", many[i], 0)
			for i in 60:
				await process_frame
			var peak := 0
			var fr := 0
			var a: int = Time.get_ticks_usec()
			while Time.get_ticks_usec() - a < 3000000:
				await process_frame
				fr += 1
				peak = maxi(peak, int(Wound.get("_live_drops")))
			if on:
				var b: int = Time.get_ticks_usec()
				for k in 60:
					for e: Node2D in many:
						var fx: Node2D = Wound.call("of", e)
						if fx != null:
							fx.call("_process", 1.0 / 60.0)
				print("SHOT betik 60 yara, 60 fps'te kare basina ms=%.3f" % (float(Time.get_ticks_usec() - b) / 60000.0))
			print("SHOT olcum 60 goblin yara=", on, " kare_ms=%.3f" % (3000.0 / fr), " en_cok_damla=", peak)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("oyun_kalabalik.png"))
	quit()
