extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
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
	gm.set("selected_char_id", 4)
	gm.set("selected_character", 4)
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	world.add_child(p)
	p.scale = Vector2(0.5, 0.5)
	p.z_index = 1
	p.global_position = Vector2(-60.0, -20.0)
	p.set("facing", "down")
	p.set("max_health", 1000.0)
	p.set("health", 1000.0)
	p.set("item_shield_max", 1000.0)
	p.set("item_shield_hp", 1000.0)
	var evo: String = OS.get_environment("LYRA_EVO")
	if evo != "":
		p.get("skill_evolutions")[evo] = true
	var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	world.add_child(r)
	r.scale = Vector2(0.5, 0.5)
	r.call("setup", 1234, 4, "Uzak")
	r.z_index = 1
	r.global_position = Vector2(-60.0, 75.0)
	r.call("update_extra_state_from_net", 800.0, 1000.0, 0.0, 0.0, false, false, [], {})
	for i in 3:
		await process_frame
	for c: Node in root.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(4.0, 4.0)
	cam.position = Vector2(-20.0, 15.0)
	world.add_child(cam)
	cam.make_current()
	for i in 40:
		await process_frame
	var out := ProjectSettings.globalize_path("res://tools/proto_20261207/lyra_krater/out")
	p.set("buyucu_variation_set", 1)
	p.call("_play_cast_animation")
	p.call("_skill_buyucu_meteor")
	var fx: Node = (load("res://scenes/fx_buyucu_meteor_channel.tscn") as PackedScene).instantiate()
	fx.set("duration", 3.0)
	fx.set("interval", 0.4)
	r.add_child(fx)
	print("SHOT kanal=", p.get("_buyucu_meteor_channel_active"))
	for f in 210:
		if f == 80:
			Input.action_press("move_right")
		if f == 125:
			Input.action_release("move_right")
			Input.action_press("move_up")
		if f == 150:
			Input.action_release("move_up")
			Input.action_press("move_left")
		if f == 190:
			Input.action_release("move_left")
		await process_frame
		var anim: AnimatedSprite2D = p.get("anim")
		if f % 3 == 0:
			r.call("update_position_and_anim_from_net", p.global_position + Vector2(0.0, 95.0), String(anim.animation))
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("poz_%03d.png" % (f / 3)))
		if f % 15 == 0:
			var ra: AnimatedSprite2D = r.get("anim")
			print("SHOT ", f, " ", anim.animation, "/", anim.frame, " off=", anim.offset, " | uzak ", ra.animation, "/", ra.frame)
	quit()
