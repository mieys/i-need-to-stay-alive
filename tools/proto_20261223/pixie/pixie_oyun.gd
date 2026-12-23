extends SceneTree

const DIRV := {"down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP}
var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var player: Node2D
var rp: Node2D
var anim: AnimatedSprite2D
var main: Node
var clip := ""
var clip_t := 0.0
var clip_fps := 10.0
var clip_loop := false
var face := "down"
var n := 0
var tag := ""
var foes: Array = []
var hp: Dictionary = {}
var glow := false
var fly := false
var aura := ""
var tick := 0
var beat := 0
var layers: Array = []
var crop := Vector2(210, 160)
var look := Vector2(30, -10)
var ally := ""
var part: String = OS.get_environment("PX_PART")


class Late extends Node:
	var cb: Callable
	func _process(d: float) -> void:
		cb.call(d)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 8000:
		print("PIXIE takildi, kapaniyor")
		quit(1)
	return false


func _wait(frames: int) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame


func late(_d: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		layers.clear()
		layers = root.find_children("*", "CanvasLayer", true, false)
	for l: Variant in layers:
		if is_instance_valid(l):
			l.visible = false
	for h: Node in [player, rp]:
		for c: Node in h.get_children():
			var sc: Script = c.get_script()
			if sc != null and sc.resource_path.contains("emote"):
				(c as CanvasItem).visible = false


func rec(frames: int) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
			var size := crop
			var c: Vector2 = cam_at() * ratio
			img.get_region(Rect2i(Vector2i(c - size * 0.5 * ratio), Vector2i(size * ratio))).save_png("%s/%s_%03d.png" % [_out, tag, n])
			n += 1


func cam_at() -> Vector2:
	return player.get_viewport().get_canvas_transform() * (player.global_position + look)


func begin(t: String) -> void:
	tag = t
	n = 0
	print("SHOT ", t)


func foe(p: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1"][foes.size() % 2]) as PackedScene).instantiate()
	e.set("max_health", 70.0)
	e.set("health", 70.0)
	e.position = p
	main.add_child(e)
	foes.append(e)


func ring(c: int, r: float) -> void:
	for i in c:
		var a: float = TAU * i / float(c) + randf() * 0.3
		foe(player.global_position + Vector2(30 + cos(a) * r, sin(a) * r * 0.75))


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 19)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(19).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	main = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(150)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(60)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		layers.append(l)
		(l as CanvasLayer).visible = false
	player = main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	anim = player.get_node("AnimatedSprite2D")
	for k: String in ["yay", "tabanca", "dagger", "crossbow"]:
		print("PIXIE silah ", k, " ", player.call("buy_weapon_copy", k, 1))
	rp = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate() as Node2D
	rp.set("peer_id", 5)
	rp.set("character_id", 7)
	main.add_child(rp)
	rp.global_position = player.global_position + Vector2(78, 6)
	rp.set("_target_position", rp.global_position)
	rp.call("update_weapon_visuals", ["yay", "dagger", "tabanca"])
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_factor = 1.0
	var lt := Late.new()
	lt.cb = late
	lt.process_priority = 1000
	main.add_child(lt)
	await _wait(60)
	player.set("level", 20)
	player.set("damage_bonus", 60.0)
	player.set("item_shield_max", 900.0)
	player.set("item_shield_hp", 900.0)
	rp.set("max_health", 500.0)
	rp.set("health", 200.0)
	rp.set("item_shield_max", 500.0)
	rp.set("item_shield_hp", 100.0)
	if part == "q":
		crop = Vector2(210, 160)
		look = Vector2(34, -10)
		ring(8, 150.0)
		await _wait(25)
		begin("oyun_q")
		await rec(10)
		player.call("_activate_skill")
		await rec(70)
		ring(7, 120.0)
		await rec(90)
	if part == "e":
		crop = Vector2(210, 160)
		look = Vector2(34, -8)
		await _wait(20)
		begin("oyun_e")
		await rec(10)
		player.call("_activate_skill2")
		await rec(50)
		for step: Array in [["left", 36], ["up", 30], ["right", 36], ["down", 30]]:
			Input.action_press("move_" + step[0])
			for i in int(step[1]) / 2:
				rp.set("_target_position", player.global_position + Vector2(66, 4))
				rp.global_position = player.global_position + Vector2(66, 4)
				await rec(2)
			Input.action_release("move_" + step[0])
		await rec(120)
	if part == "r" or part == "s":
		crop = Vector2(210, 180)
		look = Vector2(33, -22)
		begin("oyun_r" if part == "r" else "oyun_s")
		await rec(6)
		player.call("_pixie_toggle_wish")
		await rec(50)
		player.call("_pixie_pick_wish", 2 if part == "r" else 3)
		await rec(190)
	print("SHOT bitti")
	quit(0)
