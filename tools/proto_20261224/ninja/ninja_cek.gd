extends SceneTree

const DIRS := ["down", "left", "up", "right"]
const SHOW := [["idle", 32], ["walk", 48], ["run", 40], ["power", 26], ["strike", 26], ["chop", 26], ["shrug", 26], ["dash", 14], ["odak", 30], ["hurt", 20], ["downed", 30], ["death", 40]]
var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var player: Node2D
var twin: AnimatedSprite2D
var main: Node
var clip := ""
var face := "down"
var clip_t := 0.0
var beat := 0
var n := 0
var part: String = OS.get_environment("PX_PART")


class Late extends Node:
	var cb: Callable
	func _process(d: float) -> void:
		cb.call(d)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 15000:
		print("NINJA takildi")
		quit(1)
	return false


func late(d: float) -> void:
	if part != "gece":
		for l: Node in root.find_children("*", "CanvasLayer", true, false):
			l.set("visible", false)
	clip_t += d
	if clip == "":
		return
	var a: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	var nm: String = clip + "_" + face
	var c: int = a.sprite_frames.get_frame_count(nm)
	var f: int = int(clip_t * a.sprite_frames.get_animation_speed(nm))
	a.animation = nm
	a.frame = f % c if a.sprite_frames.get_animation_loop(nm) else mini(f, c - 1)


func rec(tag: String, frames: int, step: int = 3) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame
		if step > 0 and i % step == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
			var c: Vector2 = player.get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -8)) * ratio
			var s: Vector2 = Vector2(120, 100) * ratio
			img.get_region(Rect2i(Vector2i(c - s * 0.5), Vector2i(s))).save_png("%s/%s_%04d.png" % [_out, tag, n])
			n += 1


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", 36)
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	main = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await rec("", 120, 0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await rec("", 50, 0)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	player = main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	var frames: SpriteFrames = load("res://assets/characters/ninja_frames.tres")
	print("NINJA klip ", frames.get_animation_names().size())
	(player.get_node("AnimatedSprite2D") as AnimatedSprite2D).sprite_frames = frames
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(960, 540)
	var lt := Late.new()
	lt.cb = late
	lt.process_priority = 1000
	main.add_child(lt)
	await rec("", 60, 0)
	if part != "gece":
		for d: String in ["left", "up", "right", "down"]:
			Input.action_press("move_" + d)
			await rec("kos", 36)
			Input.action_release("move_" + d)
		await rec("kos", 20)
		for s: Array in SHOW:
			for d: String in DIRS:
				clip = s[0]
				face = d
				clip_t = 0.0
				await rec("poz_%s_%s" % [s[0], d], int(s[1]), 5)
	clip = "idle"
	for t: float in [150.0, 360.0, 480.0]:
		atmo.call("debug_set_time", t)
		face = "down"
		await rec("", 70, 0)
		await rec("saat_%d" % int(t), 1, 1)
	print("NINJA bitti")
	quit()
