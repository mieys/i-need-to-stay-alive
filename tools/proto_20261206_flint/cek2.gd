extends SceneTree

const DIRS: Array[String] = ["down", "left", "right", "up"]
const PLACE_SHOTS: Array[int] = [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34]


func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String, tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var world := Node2D.new()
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
	var ps: Array = []
	var rs: Array = []
	for i in 4:
		var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
		world.add_child(p)
		p.scale = Vector2(0.5, 0.5)
		p.z_index = 1
		p.global_position = Vector2(-90.0 + 60.0 * i, -35.0)
		p.set("facing", DIRS[i])
		p.set("max_health", 1000.0)
		p.set("health", 1000.0)
		p.set("item_shield_max", 1000.0)
		p.set("item_shield_hp", 1000.0)
		ps.append(p)
		var r: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
		world.add_child(r)
		r.scale = Vector2(0.5, 0.5)
		r.z_index = 1
		r.call("setup", 1234 + i, 9, "")
		r.global_position = Vector2(-90.0 + 60.0 * i, 40.0)
		r.call("update_extra_state_from_net", 800.0, 1000.0, 0.0, 0.0, false, false, [], {})
		r.call("update_position_and_anim_from_net", r.global_position, "idle_" + DIRS[i])
		rs.append(r)
	for i in 3:
		await process_frame
	for c: Node in root.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(4.0, 4.0)
	world.add_child(cam)
	cam.make_current()
	for i in 60:
		await process_frame
	var out := ProjectSettings.globalize_path("res://tools/proto_20261206_flint/out")
	for i in 4:
		ps[i].set("facing", DIRS[i])
		ps[i].call("_korsan_try_place_bomb")
		rs[i].call("korsan_bomb_event", "add", 1, rs[i].global_position + (load("res://scripts/korsan_fx_math.gd").PLACE_GROUND[DIRS[i]] as Vector2), i)
	for f in 45:
		await process_frame
		for i in 4:
			rs[i].call("update_position_and_anim_from_net", Vector2(-90.0 + 60.0 * i, 40.0), String((ps[i].get("anim") as AnimatedSprite2D).animation))
		if PLACE_SHOTS.has(f):
			await _shot(out, "e_%02d" % f)
			print("SHOT e ", f, " ", (ps[0].get("anim") as AnimatedSprite2D).animation, "/", (ps[0].get("anim") as AnimatedSprite2D).frame)
	for i in 4:
		for b in ps[i].get("_korsan_bombs"):
			b.queue_free()
		ps[i].set("_korsan_bombs", [])
		rs[i].call("korsan_bomb_event", "gone", 1, Vector2.ZERO, 0)
	for i in 20:
		await process_frame
	for i in 4:
		ps[i].set("facing", DIRS[i])
		ps[i].call("_korsan_try_leap")
		rs[i].call("korsan_bomb_event", "seat", 0, rs[i].global_position + (load("res://scripts/korsan_leap.gd").SEAT_POS[DIRS[i]] as Vector2), i)
	for f in 46:
		await process_frame
		for i in 4:
			rs[i].call("update_position_and_anim_from_net", Vector2(-90.0 + 60.0 * i, 40.0), String((ps[i].get("anim") as AnimatedSprite2D).animation))
		if f % 2 == 0:
			await _shot(out, "q_%02d" % f)
	print("SHOT bitti")
	quit()
