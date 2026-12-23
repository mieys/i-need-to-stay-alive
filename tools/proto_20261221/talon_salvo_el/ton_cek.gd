extends SceneTree


const PAL := {3: 195.0, 2: 115.0, 17: 28.0, 16: 330.0, 11: 275.0, 13: 352.0}
var SAT: Array = Array(OS.get_environment("RE_SAT").split(",")).map(func(x): return float(x)) if OS.get_environment("RE_SAT") != "" else [1.0, 1.6, 0.6]
const WEAPONS := ["uzunkilic", "tabanca", "yay"]
const TRAIL_DEF := [Color(0.247, 0.4, 0.706), Color(0.525, 0.722, 0.933), Color(0.831, 0.925, 1.0)]
const CROP := Vector2i(520, 520)

var _dir: String = OS.get_environment("RE_DIR")
var _cid: int = int(OS.get_environment("RE_CHAR"))
var _buf: Array = []
var _p: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _p.get_global_transform_with_canvas().origin * (Vector2(img.get_size()) / root.get_visible_rect().size)
	var r := Rect2i(Vector2i(c) - CROP / 2 - Vector2i(0, 30), CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	_buf.append([name, img.get_region(r)])


static func recolor(c: Color, hue: float, sat_mul: float) -> Color:
	var n := Color.from_hsv(hue, clampf(c.s * sat_mul, 0.0, 1.0), c.v)
	var y0: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var y1: float = maxf(n.r * 0.299 + n.g * 0.587 + n.b * 0.114, 0.001)
	var k: float = y0 / y1
	return Color(clampf(n.r * k, 0, 1), clampf(n.g * k, 0, 1), clampf(n.b * k, 0, 1))


const TONES := [["mavi", -1.0, 1.0], ["kor", 30.0, 1.1], ["kor_doygun", 26.0, 1.7], ["gumus", 40.0, 0.15], ["gumus_soguk", 210.0, 0.12]]


func _apply(v: int) -> int:
	var shader: Shader = load("res://tools/proto_20261221/ruh_eli_renk/renk_el.gdshader")
	var hue: float = float(TONES[v][1]) / 360.0
	var sat: float = float(TONES[v][2])
	var n: int = 0
	for sh: Node in current_scene.find_children("*", "Node2D", true, false):
		var sc: Script = sh.get_script()
		if sc == null or not sc.resource_path.ends_with("spirit_hand.gd"):
			continue
		n += 1
		var hand: Sprite2D = sh.get("hand")
		if v == 0:
			hand.material = null
		else:
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("hue", hue)
			m.set_shader_parameter("sat_mul", sat)
			hand.material = m
		for tn in ["trail", "spin"]:
			var tr: Sprite2D = sh.get(tn)
			if tr == null or not (tr.material is ShaderMaterial):
				continue
			var tm: ShaderMaterial = tr.material
			for i in 3:
				var base: Color = TRAIL_DEF[i]
				var col: Color = (sc as GDScript).call("tint", base, 1) if v == 0 else recolor(base, hue, sat)
				tm.set_shader_parameter(["deep", "mid", "core"][i], Vector3(col.r, col.g, col.b))
	return n


func _run() -> void:
	await process_frame
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_char_id", _cid)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(_cid).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(1.5)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd") or sc.resource_path.ends_with("enemy_spawner.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	_p = main.get_node("Player")
	_p.global_position += Vector2(30, 30)
	await _wait(3.0)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	await _wait(0.2)
	for k in WEAPONS:
		_p.call("buy_weapon_copy", k, 1)
	_p.call("_reposition_weapon_icons")
	for o in [Vector2(92, 8), Vector2(-120, 30), Vector2(40, 85)]:
		var s: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
		main.add_child(s)
		s.global_position = _p.global_position + o
		s.set("speed", 0.0)
		s.set("max_health", 600000.0)
		s.set("health", 600000.0)
	await _wait(1.0)
	for v in TONES.size():
		print("SHOT el=", _apply(v))
		await _wait(0.3)
		await _grab("normal_%s" % TONES[v][0])
	_apply(0)
	_p.call("_skill_talon_weapon_salvo")
	await _wait(0.5)
	for v in TONES.size():
		_apply(v)
		await _wait(0.25)
		await _grab("salvo_%s" % TONES[v][0])
	for b in _buf:
		(b[1] as Image).save_png(_dir.path_join(b[0] + ".png"))
	print("BITTI kare=", _buf.size())
	quit(0)
