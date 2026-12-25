extends SceneTree

const MOBS := ["enemy_goblin1", "enemy_iskelet1", "enemy_ork1", "enemy_mantar1"]

var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var part: String = OS.get_environment("PX_PART")
var player: Node2D
var main: Node2D
var beat := 0
var n := 0
var worst := 0.0
var home := Vector2(1620, 610)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 20000:
		print("NINJA takildi")
		quit(1)
	return false


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 20)
	gm.set("selected_character", 66)
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	main = current_scene as Node2D
	main.set("_run_end_recorded", true)
	await step(120)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await step(50)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	player = main.get_node("Player") as Node2D
	player.global_position = home
	await step(5)
	player.set("damage_bonus", 40.0)
	player.set("level", 20)
	main.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	await step(40)
	for face: String in ["down", "up", "left", "right"] if part.contains("q") else []:
		await try_q(face, face == "right")
	for face: String in ["right", "up", "left"]:
		await try_e(face)
	await try_r()
	print("NINJA bitti ", n, " kare_ms en kotu ", worst)
	quit()


func reset_player(face: String) -> void:
	player.global_position = home
	player.call("reset_physics_interpolation")
	for k: String in ["skill", "skill2", "skill3"]:
		player.set(k + "_state", "ready")
		player.set(k + "_timer", 0.0)
	player.set("facing", face)
	await step(20)
	player.set("facing", face)


func crowd() -> void:
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	await step(3)
	for i in 12:
		var e: Node2D = (load("res://scenes/creatures/%s.tscn" % MOBS[i % 4]) as PackedScene).instantiate()
		main.add_child(e)
		e.global_position = home + Vector2.from_angle(TAU * i / 12.0) * (60.0 + 45.0 * (i % 3))
		e.set("speed", 0.0)
		e.set("max_health", 100000.0)
		e.set("health", 100000.0)


func shoot(tag: String, whole: bool = false) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if not whole:
		var ct: Transform2D = player.get_viewport().get_canvas_transform()
		var r: float = float(img.get_width()) / root.get_visible_rect().size.x
		var c: Vector2 = ct * home * r
		var sz: Vector2 = Vector2(330, 230) * ct.get_scale().x * r
		img = img.get_region(Rect2i(Vector2i(c - sz * 0.5), Vector2i(sz)))
	img.save_png("%s/%s.png" % [_out, tag])
	n += 1


func try_q(face: String, whole: bool) -> void:
	await crowd()
	await reset_player(face)
	player.call("_ninja_press", "skill")
	await step(9)
	await shoot("q_%s_1" % face)
	await step(9)
	await shoot("q_%s_2" % face)
	await step(20)
	await shoot("q_%s_3" % face)
	await step(60)
	await shoot("q_%s_4" % face)
	if whole:
		await shoot("q_tam", true)
	print("NINJA q ", face, " gizli=", player.get("is_invisible"), " a=", player.modulate.a, " konum=", player.global_position - home)
	player.call("_ninja_end_all")
	for c: Node in main.get_children():
		if c.get_script() != null and (c.get_script() as Script).resource_path == "res://scripts/ninja_gas.gd":
			c.free()
	await step(20)


func try_e(face: String) -> void:
	await crowd()
	await reset_player(face)
	player.call("_ninja_press", "skill2")
	for i in 4:
		await step(5)
		await shoot("e_%s_%d" % [face, i + 1])
	await step(50)
	(player.get("_toggle_opened_msec") as Dictionary)["skill2"] = -1000000
	player.call("_ninja_press", "skill2")
	await step(6)
	await shoot("e_%s_5" % face)
	print("NINJA e ", face, " donus=", player.global_position - home)


func try_r() -> void:
	await crowd()
	await reset_player("down")
	player.call("_ninja_press", "skill3")
	await step(7)
	await shoot("r_1")
	await step(50)
	await shoot("r_2")
	for c: Node in player.find_children("*", "CanvasItem", true, false):
		if (c as CanvasItem).is_visible_in_tree() and (c.get_script() != null or (c as CanvasItem).material != null or c is Sprite2D or c is AnimatedSprite2D):
			print("NINJA dugum ", player.get_path_to(c), " ", (c.get_script() as Script).resource_path if c.get_script() else c.get_class())
	await step(10)
	(player.get("_toggle_opened_msec") as Dictionary)["skill3"] = -1000000
	player.call("_ninja_press", "skill3")
	await step(9)
	await shoot("r_3")


func step(cnt: int = 1) -> void:
	for i in cnt:
		beat = Time.get_ticks_msec()
		paused = false
		var t0: int = Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, float(Time.get_ticks_usec() - t0) / 1000.0) if n > 0 else 0.0
