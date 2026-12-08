extends SceneTree

const SHOTS: Array[int] = [8, 18, 24, 32, 42, 54, 63, 69, 80, 92, 99, 110, 122, 129, 138, 150]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var nm: Node = root.get_node("NetworkManager")
	nm.set("is_multiplayer_active", false)
	var world := Node2D.new()
	world.y_sort_enabled = true
	root.add_child(world)
	current_scene = world
	var bg := ColorRect.new()
	bg.color = Color(0.4784, 0.6784, 0.3333)
	bg.size = Vector2(6000, 6000)
	bg.position = Vector2(-3000, -3000)
	bg.z_index = -100
	world.add_child(bg)
	gm.set("selected_char_id", 9)
	gm.set("selected_character", 18)
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	world.add_child(p)
	p.scale = Vector2(0.5, 0.5)
	p.z_index = 1
	p.global_position = Vector2(-230.0, -40.0)
	p.set("facing", "right")
	p.set("max_health", 1000.0)
	p.set("health", 1000.0)
	p.set("item_shield_max", 1000.0)
	p.set("item_shield_hp", 1000.0)
	p.get("skill_evolutions")["korsan_qf"] = true
	var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	world.add_child(r)
	r.scale = Vector2(0.5, 0.5)
	r.call("setup", 1234, 9, "Flint")
	r.z_index = 1
	r.global_position = Vector2(-230.0, 70.0)
	r.call("update_extra_state_from_net", 800.0, 1000.0, 0.0, 0.0, false, false, [], {})
	for i in 3:
		await process_frame
	for c: Node in root.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.0, 2.0)
	world.add_child(cam)
	cam.make_current()
	for i in 40:
		await process_frame
	var out := ProjectSettings.globalize_path("res://tools/proto_20261206_flint/out")
	Input.action_press("move_right")
	Input.action_press("skill")
	await process_frame
	await process_frame
	Input.action_release("skill")
	print("SHOT leaping=", p.get("_korsan_leaping"), " unlocked? charges=", p.get("korsan_leap_charges"))
	if not bool(p.get("_korsan_leaping")):
		p.call("_korsan_try_leap")
		print("SHOT dogrudan cagri leaping=", p.get("_korsan_leaping"))
	for f in 156:
		await process_frame
		if f == 66:
			Input.action_release("move_right")
			Input.action_press("move_up")
		if f == 98:
			Input.action_release("move_up")
			Input.action_press("move_right")
		if f == 125:
			Input.action_release("move_right")
		var anim: AnimatedSprite2D = p.get("anim")
		if f % 3 == 0:
			r.call("update_position_and_anim_from_net", p.global_position + Vector2(0.0, 110.0), String(anim.animation))
		if SHOTS.has(f):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("k_%03d.png" % f))
			var ra: AnimatedSprite2D = r.get("anim")
			print("SHOT ", f, " pos=", p.global_position.round(), " clip=", anim.animation, "/", anim.frame, " lift=", p.get("leap_lift"), " | uzak ", ra.animation, "/", ra.frame, " lift=", r.get("leap_lift"))
	print("SHOT bitti leaping=", p.get("_korsan_leaping"), " offset=", (p.get("anim") as AnimatedSprite2D).offset)
	quit()
