extends SceneTree

const D := "res://tools/proto_20261223/evcil_baykus/"
const TX := 0.8075
const CROP := Vector2(236, 170)
const CLIPS := {"sag": [Vector2(-20, 12), Vector2(134, 6)], "capraz": [Vector2(20, -16), Vector2(-104, 84)], "yukari": [Vector2(14, 16), Vector2(24, -112)]}
var _out: String = OS.get_environment("EV_DIR").replace("\\", "/")
var _kinds: PackedStringArray = OS.get_environment("EV_KINDS").split(",")
var _dirs: PackedStringArray = OS.get_environment("EV_DIRS").split(",")
var main: Node
var player: Node2D
var foes: Array = []
var layers: Array = []
var beat := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 15000:
		print("EVCIL takildi")
		quit(1)
	return false


func _frame() -> void:
	for h: Node in _emo:
		if is_instance_valid(h):
			(h as CanvasItem).visible = false
	if Engine.get_process_frames() % 6 == 0:
		for h: Node in root.find_children("*", "Node2D", true, false):
			var hs: Script = h.get_script()
			if hs != null and hs.resource_path.ends_with("fear_emote.gd") and not _emo.has(h):
				h.process_mode = Node.PROCESS_MODE_DISABLED
				_emo.append(h)
		layers = root.find_children("*", "CanvasLayer", true, false)
		if is_instance_valid(player):
			for h: Node in player.get_children():
				var sc: Script = h.get_script()
				if h.name == "OverheadBar" or (sc != null and sc.resource_path.contains("emote")):
					(h as CanvasItem).visible = false
	beat = Time.get_ticks_msec()
	paused = false
	for l: Variant in layers:
		if is_instance_valid(l):
			l.visible = false
	await process_frame


func _wait(n: int) -> void:
	for i in n:
		await _frame()


func _shot(mid: Vector2, tag: String) -> void:
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		l.visible = false
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var k: float = float(img.get_width()) / root.get_visible_rect().size.x
	var c: Vector2 = (player.get_viewport().get_canvas_transform() * mid) * k
	img.get_region(Rect2i(Vector2i((c - CROP * k * 0.5).round()), Vector2i(CROP * k))).save_png("%s/%s.png" % [_out, tag])


func _foes(a: Vector2, b: Vector2) -> void:
	for e: Variant in foes:
		if is_instance_valid(e):
			e.queue_free()
	foes.clear()
	var u: Vector2 = (b - a).normalized()
	var n := Vector2(-u.y, u.x)
	var i := 0
	for d: Array in [[0.3, -9.0], [0.38, 11.0], [0.5, -4.0], [0.55, 24.0], [0.62, -20.0], [0.68, 8.0], [0.8, -10.0], [0.88, 13.0], [0.74, 38.0], [0.42, -40.0]]:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1", "gnoll1"][i % 3]) as PackedScene).instantiate()
		e.set("max_health", 5000.0)
		e.set("health", 5000.0)
		e.position = a + u * a.distance_to(b) * d[0] + n * d[1] + u * 14.0
		main.add_child(e)
		foes.append(e)
		i += 1


func _hit(e: Node2D, u: Vector2) -> void:
	e.call("apply_skill_push", u, 46.0)
	e.call("take_damage", 36.0)


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(5).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_pet", "baykus")
	gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	main = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(90)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(30)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	layers = root.find_children("*", "CanvasLayer", true, false)
	player = main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_factor = 1.0
	for w: Node in player.find_children("*", "", true, false):
		if w.is_in_group("weapons") or String(w.name).begins_with("Weapon"):
			w.process_mode = Node.PROCESS_MODE_DISABLED
	for w: String in ["Pet"]:
		var q: Node = player.get_node_or_null(w)
		if q is CanvasItem:
			(q as CanvasItem).visible = false
	await _wait(30)
	player.call("set_mana_shield", false)
	await _wait(60)
	(player.get("shield_visual") as Node2D).modulate.a = 0.0
	for w: Variant in player.get("owned_weapon_nodes"):
		(w as Node).process_mode = Node.PROCESS_MODE_DISABLED
		if w is CanvasItem:
			(w as CanvasItem).visible = false
	var evcil: Node2D = player.get_node("BasitEvcil")
	for k: String in _kinds:
		var hedef: Node2D = _sahne(k)
		await _wait(30)
		evcil.act.timer = 0.2
		for f in 130:
			for z in 2:
				if k == "Y" and f > 40 and f < 110:
					player.global_position += Vector2(0.9, 0.5)
				await _frame()
			if f in [60, 78, 96]:
				var h: float = hedef.health
				hedef.call("take_damage", 120.0, true)
				print("EVCIL ", k, " f", f, " isaret=", is_instance_valid(hedef.owl_mark), " hasar=", h - hedef.health)
			await _shot(player.global_position + Vector2(30, -14 if k == "N" else -58), "%s_sag_%03d" % [k, f])
	print("SHOT bitti")
	quit(0)


func _sahne(k: String) -> Node2D:
	var ilk: Node2D = null
	var ana: String = "minotaur1" if k == "B" else "gnoll3"
	for d: Array in [[ana, 72, 4], ["goblin1", 46, 30], ["slime1", 34, -36], ["goblin1", 98, 28]]:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % d[0]) as PackedScene).instantiate()
		if d[0] == ana and k == "B":
			e.set("is_boss", true)
		e.set("max_health", 9000.0 if ilk == null else 500.0)
		e.set("health", e.get("max_health"))
		e.set("speed", 3.0)
		e.position = player.global_position + Vector2(d[1], d[2])
		main.add_child(e)
		if ilk == null:
			ilk = e
			if k == "E":
				e.call("make_elite")
	return ilk


var _emo: Array = []
