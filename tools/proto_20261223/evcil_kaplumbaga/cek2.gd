extends SceneTree

const D := "res://tools/proto_20261223/evcil_kaplumbaga/"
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
	if Engine.get_process_frames() % 6 == 0:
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
	for w: String in ["BasitEvcil", "Pet"]:
		var q: Node = player.get_node_or_null(w)
		if q is CanvasItem:
			(q as CanvasItem).visible = false
	await _wait(30)
	var pk: float = 1.0 / player.global_scale.x
	var ped := _spr("kaplumbaga_sheet.png", 5, 4)
	main.add_child(ped)
	ped.scale = Vector2.ONE * TX
	ped.offset = Vector2(0, 18 - 33)
	var sv: Node2D = player.get("shield_visual")
	var balon: AnimatedSprite2D = sv.get_node("BubbleSprite")
	for k: String in _kinds:
		var home: Vector2 = player.global_position + Vector2(-32.0 * TX, 13.0)
		_foes(player.global_position + Vector2(30, 10), player.global_position + Vector2(110, 10))
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = FileAccess.get_file_as_string(D + "balon_kabuk.gdshader")
		sm.set_shader_parameter("dolgu", 0.2)
		sm.set_shader_parameter("dikis", 0.62)
		var sa: ShaderMaterial = sm.duplicate()
		sa.set_shader_parameter("arka", true)
		sa.set_shader_parameter("dolgu", 0.62)
		sa.set_shader_parameter("dikis", 0.5)
		var geri := AnimatedSprite2D.new()
		geri.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		geri.sprite_frames = sv.get("_default_frames")
		geri.material = sa
		geri.show_behind_parent = true
		geri.scale = balon.scale
		geri.visible = false
		player.add_child(geri)
		await _wait(6)
		for f in 82:
			var t: float = (f - 12) / 30.0
			if f == 12:
				player.set("item_shield_hp", 0.5)
				root.get_node("GameManager").set("debug_immortal", false)
				player.call("take_damage", 6.0)
				root.get_node("GameManager").set("debug_immortal", true)
			if f == 13:
				player.set("item_shield_hp", 15.0)
				player.set("_bubble_active", true)
				player.set("_mana_show_timer", 1.35)
				if k != "N":
					balon.material = sm
				balon.sprite_frames = sv.get("_default_frames")
				sv.call("open_mana", false)
			player.set("item_shield_regen_delay", 9.0)
			for z in 2:
				var u: float = t - 1.0 / 30.0
				geri.visible = k != "N" and sv.visible and u > 0.0 and u < 1.0
				geri.animation = balon.animation
				geri.frame = balon.frame
				if balon.animation == &"grow":
					sm.set_shader_parameter("cap", [2.6, 5.2, 8.8, 9.8, 10.4, 10.4][mini(balon.frame, 5)])
				else:
					sm.set_shader_parameter("cap", 10.4)
				sm.set_shader_parameter("kabuk", 1.0 - smoothstep(0.75, 1.0, u))
				sm.set_shader_parameter("buyuyor", balon.animation == &"grow" and balon.frame < 5)
				for ad: String in ["cap", "kabuk", "buyuyor"]:
					sa.set_shader_parameter(ad, sm.get_shader_parameter(ad))
				ped.global_position = home
				var col := 1
				if t > 0.0 and t < 1.3:
					col = 3 if t < 0.05 or t > 1.2 else 4
				ped.frame = 2 * 5 + col
				t += 1.0 / 60.0
				await _frame()
			await _shot(player.global_position + Vector2(8, -10), "%s_sag_%03d" % [k, f])
		balon.material = null
		geri.queue_free()
	print("SHOT bitti")
	quit(0)


func _spr(ad: String, h: int, v: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(Image.load_from_file(D + ad))
	s.hframes = h
	s.vframes = v
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s
