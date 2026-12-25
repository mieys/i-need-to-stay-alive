extends SceneTree

var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var keys: String = OS.get_environment("PX_PART")
var player: Node2D
var anim: AnimatedSprite2D
var main: Node
var fx: Node
var layers: Array = []
var beat := 0
var n := 0
var tag := ""
var foes: Array = []
var pose := -1.0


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


func late(d: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		layers = root.find_children("*", "CanvasLayer", true, false)
	for l: Variant in layers:
		if is_instance_valid(l):
			l.visible = false
	for c: Node in player.get_children():
		var sc: Script = c.get_script()
		if sc != null and sc.resource_path.contains("emote"):
			(c as CanvasItem).visible = false
	if fx != null and fx.is_big():
		player.set("skill2_state", "active")
		player.set("skill2_timer", 5.0)
	elif player.get("skill2_state") == "active":
		player.set("skill2_state", "ready")
		player.set("skill2_timer", 0.0)
	if pose >= 0.0:
		pose += d
		if not fx.is_big():
			anim.animation = "power_down"
			anim.frame = mini(3, int(pose * 7.0))


func rec(frames: int) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
			var size := Vector2(150, 126)
			var c: Vector2 = player.get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -14)) * ratio
			img.get_region(Rect2i(Vector2i(c - size * 0.5 * ratio), Vector2i(size * ratio))).save_png("%s/%s_%03d.png" % [_out, tag, n])
			n += 1


func foe(p: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1"][foes.size() % 2]) as PackedScene).instantiate()
	e.set("max_health", 60.0)
	e.set("health", 60.0)
	e.position = p
	main.add_child(e)
	foes.append(e)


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
	await _wait(120)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(50)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	player = main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	anim = player.get_node("AnimatedSprite2D")
	for k: String in ["yay", "tabanca", "dagger"]:
		print("PIXIE silah ", k, " ", player.call("buy_weapon_copy", k, 1))
	fx = (load("res://tools/proto_20261224/pixie_final/final2_fx.gd") as GDScript).new()
	main.add_child(fx)
	fx.build(player, anim)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_factor = 1.0
	var lt := Late.new()
	lt.cb = late
	lt.process_priority = 1000
	main.add_child(lt)
	await _wait(40)
	print("PIXIE govde olcek ", anim.global_scale, " offset ", anim.offset, " kamera ", player.get_viewport().get_canvas_transform().get_scale())
	for k: String in keys:
		await part(k)
	print("SHOT bitti")
	quit(0)


func part(k: String) -> void:
	seed(21)
	player.global_position = Vector2(1620, 610)
	player.set("facing", "down")
	await _wait(30)
	tag = "f_" + k
	n = 0
	print("SHOT ", tag)
	await rec(24)
	pose = 0.0
	fx.start(k)
	await rec(66)
	pose = -1.0
	await rec(54)
	for step: Array in [["left", 42], ["right", 42], ["up", 30], ["down", 30]]:
		Input.action_press("move_" + step[0])
		await rec(step[1])
		print("PIXIE ", step[0], " ", anim.animation)
		Input.action_release("move_" + step[0])
	for i in 6:
		var a: float = [PI, 0.0, PI * 1.15, -PI * 0.15, PI * 1.35, -PI * 0.35][i]
		foe(player.global_position + Vector2(cos(a) * 85.0, sin(a) * 75.0))
	await rec(66)
	fx.finish()
	await rec(60)
	for e: Variant in foes:
		if is_instance_valid(e):
			e.queue_free()
	foes.clear()
	await _wait(20)
