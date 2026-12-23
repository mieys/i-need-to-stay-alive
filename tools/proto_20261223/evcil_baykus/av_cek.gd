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
	player.call("set_mana_shield", false)
	await _wait(60)
	(player.get("shield_visual") as Node2D).modulate.a = 0.0
	for k: String in _kinds:
		var hedef: Node2D = _sahne()
		var b := _spr("baykus_sheet.png", 6, 4)
		main.add_child(b)
		b.scale = Vector2.ONE * TX
		b.z_index = 2
		var vis: Sprite2D = hedef.get("frame_sprite")
		var kat := Sprite2D.new()
		kat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = FileAccess.get_file_as_string(D + "av_govde.gdshader")
		kat.material = m
		vis.get_parent().add_child(kat)
		var goz := _spr("goz.png", 4, 1)
		hedef.add_child(goz)
		goz.z_index = 2
		goz.visible = false
		await _wait(20)
		var yuva: Vector2 = player.global_position + Vector2(-17, 18)
		var vur := -9.0
		var onceki := yuva
		for f in 126:
			var t: float = f / 30.0
			for z in 2:
				var hp: Vector2 = hedef.global_position
				var pos: Vector2 = yuva
				var lift := 0.0
				var col := 4 if t > 3.3 and t < 3.42 else 3
				var uc := false
				if t > 0.25 and t < 2.0:
					uc = true
					if t < 0.85:
						var u: float = (t - 0.25) / 0.6
						u = u * u * (3.0 - 2.0 * u)
						pos = yuva.lerp(hp + Vector2(-4, 2), u) + Vector2(0, -sin(u * PI) * 10.0)
						lift = 26.0 * minf(1.0, u * 2.4)
					else:
						var u: float = smoothstep(0.0, 1.0, (t - 0.85) / 1.15)
						var a: Vector2 = hp + Vector2(-4, 2)
						var c1: Vector2 = hp + Vector2(58, -34)
						var c2: Vector2 = player.global_position + Vector2(10, -84)
						pos = a.bezier_interpolate(c1, c2, yuva, u)
						lift = 26.0 * minf(1.0, (1.0 - u) * 4.0)
				b.global_position = pos + Vector2(0, -lift - 9.0 * TX)
				if uc:
					var v: Vector2 = b.global_position - onceki
					var row: int = (2 if v.x > 0.0 else 1) if absf(v.x) > absf(v.y) * 0.7 else (0 if v.y > 0.0 else 3)
					b.frame = row * 6 + (2 if t > 0.6 and t < 0.95 else [0, 1, 2, 1][int(t * 12.0) % 4])
				else:
					b.frame = col
				onceki = b.global_position
				kat.texture = vis.texture
				kat.hframes = vis.hframes
				kat.vframes = vis.vframes
				kat.frame = vis.frame
				kat.transform = vis.transform
				kat.offset = vis.offset
				kat.flip_h = vis.flip_h
				var r: Rect2 = _govde(vis)
				m.set_shader_parameter("ust", r.position.y)
				m.set_shader_parameter("alt", r.end.y)
				m.set_shader_parameter("orta", r.get_center() + Vector2(0, r.size.y * 0.08))
				var w: float = clampf(1.0 - (t - vur) / 0.28, 0.0, 1.0)
				var son: float = 1.0 - smoothstep(3.55, 3.9, t)
				var nefes: float = 0.86 + 0.14 * sin(t * 4.2)
				m.set_shader_parameter("vurus", w)
				if k == "A" or k == "C":
					m.set_shader_parameter("guc", nefes * son if t > 0.82 else 0.0)
					m.set_shader_parameter("tarama", (t - 0.82) / 0.34)
				if k != "A":
					goz.visible = t > 0.84 and t < 3.86
					goz.global_scale = Vector2.ONE * TX
					var usty: float = r.position.y
					if goz.get_meta("y", 0.0) == 0.0 or absf(goz.get_meta("y") - usty) > 3.0:
						goz.set_meta("y", usty)
					goz.position = vis.position + Vector2(r.get_center().x, goz.get_meta("y")) * vis.scale + Vector2(0, -7.0 + roundf(sin(t * 3.0)))
					var g := 2
					if t < 0.90 or t > 3.78 or (t > 2.72 and t < 2.78):
						g = 0
					elif t < 0.96 or t > 3.68 or (t > 2.66 and t < 2.84):
						g = 1
					elif w > 0.3:
						g = 3
					goz.frame = g
				t += 1.0 / 60.0
				await _frame()
			if f in [44, 60, 75, 94]:
				vur = t
				hedef.call("take_damage", 120.0, true)
			await _shot(player.global_position + Vector2(30, -14), "%s_sag_%03d" % [k, f])
		b.queue_free()
	print("SHOT bitti")
	quit(0)


func _sahne() -> Node2D:
	var ilk: Node2D = null
	for d: Array in [["gnoll3", 72, 4], ["goblin1", 46, 30], ["slime1", 34, -36], ["goblin1", 98, 28]]:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % d[0]) as PackedScene).instantiate()
		e.set("max_health", 9000.0)
		e.set("health", 9000.0)
		e.set("speed", 3.0)
		e.position = player.global_position + Vector2(d[1], d[2])
		main.add_child(e)
		if ilk == null:
			ilk = e
	return ilk


var _emo: Array = []
var _kutu: Dictionary = {}


func _govde(v: Sprite2D) -> Rect2:
	var an := "%s_%d_%s" % [v.texture.get_rid(), v.frame, v.flip_h]
	if not _kutu.has(an):
		var tam: Image = v.texture.get_image()
		if tam.is_compressed():
			tam.decompress()
		var hu := Vector2i(tam.get_width() / v.hframes, tam.get_height() / v.vframes)
		var im: Image = tam.get_region(Rect2i(v.frame_coords * hu, hu))
		var r := Rect2(im.get_width(), im.get_height(), 0, 0)
		var a := Vector2(9999, 9999)
		var z := Vector2(-9999, -9999)
		for y in im.get_height():
			for x in im.get_width():
				if im.get_pixel(x, y).a > 0.85:
					a = a.min(Vector2(x, y))
					z = z.max(Vector2(x + 1, y + 1))
		r = Rect2(a - Vector2(im.get_size()) * 0.5 + v.offset, z - a)
		if v.flip_h:
			r.position.x = -r.end.x
		_kutu[an] = r
	return _kutu[an]


func _spr(ad: String, h: int, v: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(Image.load_from_file(D + ad))
	s.hframes = h
	s.vframes = v
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s
