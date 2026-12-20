extends SceneTree

## Yeni yaratık yetenekleri + kuşatma olayları gerçek oyunda (kf_run.ps1): gerçek Main, gerçek yaratıklar; her senaryonun
## kareleri KF_DIR'e. -s betikleri autoload'lardan ÖNCE derlenir: oyun betiklerini preload ETME.

const SLOW := 0.35
const MIN_GAP_MS := 70

var _dir: String = OS.get_environment("KF_DIR")
var _only: String = OS.get_environment("KF_ONLY")
var _gm: Node = null
var _main: Node2D = null
var _player: Node2D = null
var _spawner: Node = null
var _hud: CanvasLayer = null
var _net: int = 990500


func _diag_lane() -> void:
	var sg: Object = _spawner.get("_siege")
	var pts: PackedVector2Array = _spawner.call("outside_points")
	var center: Vector2 = _player.global_position
	var water: TileMapLayer = _gm.call("get_water_layer")
	var stats: Dictionary = {}
	var n: int = 0
	for o in pts:
		var dd: float = o.distance_to(center)
		if dd < 360.0 or dd > 700.0:
			continue
		n += 1
		if n > 40:
			break
		var d: Vector2 = (center - o).normalized()
		var b: Vector2 = center + d * 380.0
		var reason: String = "ok"
		var t: float = 0.0
		var land_from: Vector2 = Vector2.INF
		var land_to: Vector2 = Vector2.INF
		while t <= o.distance_to(b):
			var p: Vector2 = o + d * t
			t += 16.0
			var wet: bool = water != null and water.get_cell_source_id(water.local_to_map(water.to_local(p))) != -1
			var zone: bool = not bool(_spawner.call("_spawn_point_invalid", p))
			if zone or wet:
				if land_from.is_finite() and zone:
					break
				continue
			if not land_from.is_finite():
				land_from = p
			land_to = p
			if _gm.call("is_position_blocked_by_walls", p):
				reason = "walls@" + str(int(p.distance_to(o)))
				break
			if _gm.call("is_position_blocked_by_terrain", p):
				reason = "terrain@" + str(int(p.distance_to(o)))
				break
		if reason == "ok" and land_from.is_finite():
			var ep: GDScript = load("res://scripts/enemy_pathing.gd")
			if ep.call("line_blocked", land_from, land_to):
				reason = "astar"
		if reason == "ok" and not land_from.is_finite():
			reason = "noland"
		var key: String = reason.split("@")[0]
		stats[key] = int(stats.get(key, 0)) + 1
		if n <= 8:
			print("LANE ", o, " dd=", int(dd), " ", reason)
	print("LANE stats ", stats, " pts=", pts.size())


func _watch_runners() -> void:
	for i in 7:
		await _wait(1.0)
		var ds: Array = []
		for e in get_nodes_in_group("enemies"):
			if str(e.get_meta("siege", "")) == "akin":
				ds.append(int((e as Node2D).global_position.distance_to(_player.global_position)))
		print("RUN t=", i + 1, " dists=", ds)


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0 / Engine.time_scale):
		await process_frame


func _shot(clip: String, idx: int, world_center: Vector2, world_size: Vector2) -> int:
	var img: Image = root.get_texture().get_image()
	if world_size == Vector2.ZERO:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_NEAREST)
		img.save_png(_dir.path_join("%s_%03d.png" % [clip, idx]))
		return idx + 1
	var k: float = float(img.get_width()) / float(root.get_visible_rect().size.x)
	var ct: Transform2D = _main.get_viewport().get_canvas_transform()
	var c: Vector2 = (ct * world_center) * k
	var z: float = ct.x.x * k
	var sz := Vector2i(int(world_size.x * z), int(world_size.y * z))
	var r := Rect2i(int(c.x) - sz.x / 2, int(c.y) - sz.y / 2, sz.x, sz.y)
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(_dir.path_join("%s_%03d.png" % [clip, idx]))
	return idx + 1


func _setup_main() -> void:
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_char_id", 13)
	_gm.set("selected_character", chars.get_def(13).get("skill", 1))
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	root.get_node("UISound").set("damage_numbers_mode", 2)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	_main = current_scene as Node2D
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.5)
	var intro: Node = _main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	_spawner = _main.get_node_or_null("EnemySpawner")
	_spawner.set("_spawn_timer", 1.0e9)
	_clear()
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
	_hud = _main.get_node_or_null("HUD") as CanvasLayer
	if _hud:
		_hud.visible = false
	for fog in get_nodes_in_group("vision_fog"):
		if fog is CanvasLayer:
			(fog as CanvasLayer).visible = false
	_player = _main.get_node("Player")
	_player.set("health", 1.0e6)
	while (_player.get("owned_weapon_nodes") as Array).size() > 0:
		_player.call("remove_owned_weapon", 0)
	await _wait(0.5)


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()


func _spawn(id: String, at: Vector2) -> Node2D:
	_net += 1
	var e: Node2D = _spawner.call("_spawn_creature", id, at, _net)
	e.call("_init_abilities")
	return e


func _ab(e: Node) -> Object:
	return e.get("_abilities") as Object


func _film(clip: String, center: Vector2, size: Vector2, dur: float, slow: float = SLOW) -> void:
	Engine.time_scale = slow
	var idx: int = 0
	var start: int = Time.get_ticks_msec()
	var last: int = -1000
	var gap: int = MIN_GAP_MS if size != Vector2.ZERO else 220
	while Time.get_ticks_msec() - start < int(dur * 1000.0 / slow):
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_msec()
		if now - last < gap:
			continue
		last = now
		idx = _shot(clip, idx, center, size)
	Engine.time_scale = 1.0
	print("SHOT ", clip, " kare=", idx)


func _diag(tag: String, e: Node) -> void:
	if e == null or not is_instance_valid(e):
		print("DIAG ", tag, " yok")
		return
	var ab: Object = _ab(e)
	print("DIAG ", tag, " feared=", e.get("is_feared"), " lock=", e.get("ability_move_lock"), " state=", e.get("_state"),
		" cd=", ab.get("_cd") if ab else null, " pend=", ab.get("_pending") if ab else null,
		" dist=", (e as Node2D).global_position.distance_to(_player.global_position))


func _want(clip: String) -> bool:
	return _only == "" or _only.split(",").has(clip)


func _reset(base: Vector2) -> void:
	_clear()
	_player.global_position = base
	_player.set("velocity", Vector2.ZERO)
	await _wait(0.6)


func _run() -> void:
	await process_frame
	await _setup_main()
	var base: Vector2 = _player.global_position + Vector2(70.0, float(OS.get_environment("KF_DY")) if OS.get_environment("KF_DY") != "" else 150.0)
	_player.global_position = base
	await _wait(4.0)
	if _want("ork_hucum"):
		await _reset(base)
		var o: Node2D = _spawn("ork1", base + Vector2(165, 0))
		await _wait(0.1)
		_ab(o).set("_cd", 0.0)
		o.call("_ew_wake")
		_ab(o).set("_entry_delay", 0.0)
		o.call("_ew_wake")
		await _wait(0.4)
		_diag("ork1", o)
		await _film("ork_hucum", base + Vector2(85, -8), Vector2(300, 150), 2.2)
	if _want("ork_nara"):
		await _reset(base)
		var c: Vector2 = base + Vector2(150, 0)
		var o3: Node2D = _spawn("ork3", c)
		for i in 6:
			var m: Node2D = _spawn("ork1", c + Vector2.from_angle(float(i) / 6.0 * TAU) * 70.0)
			_ab(m).set("_cd", 99.0)
			m.call("_ew_wake")
		await _wait(0.1)
		_ab(o3).set("_cd", 99.0)
		o3.call("_ew_wake")
		_ab(o3).set("_cd2", 0.0)
		o3.call("_ew_wake")
		_diag("ork3", o3)
		await _film("ork_nara", c - Vector2(30, 10), Vector2(380, 230), 2.4)
	for g in [["golem1", "golem_sarsinti"], ["golem2", "golem2_sarsinti"]]:
		if not _want(g[1]):
			continue
		await _reset(base)
		var gl: Node2D = _spawn(g[0], base + Vector2(70, 0))
		await _wait(0.1)
		_ab(gl).set("_cd", 0.0)
		gl.call("_ew_wake")
		_diag(g[0], gl)
		await _film(g[1], base + Vector2(50, -6), Vector2(250, 160), 2.6)
	if _want("golem3_kaya"):
		await _reset(base)
		var g3: Node2D = _spawn("golem3", base + Vector2(230, 0))
		await _wait(0.1)
		_ab(g3).set("_cd", 99.0)
		g3.call("_ew_wake")
		_ab(g3).set("_cd2", 0.0)
		g3.call("_ew_wake")
		_diag("golem3", g3)
		await _film("golem3_kaya", base + Vector2(115, -20), Vector2(360, 200), 2.8)
	if _want("mantar_patlama"):
		await _reset(base)
		var m2: Node2D = _spawn("mantar2", base + Vector2(42, 0))
		await _wait(0.3)
		m2.call("die")
		await _film("mantar_patlama", base + Vector2(40, -8), Vector2(190, 130), 1.9)
	if _want("mantar_spor"):
		await _reset(base)
		var m3: Node2D = _spawn("mantar3", base + Vector2(170, 0))
		await _wait(0.1)
		_ab(m3).set("_cd", 0.0)
		m3.call("_ew_wake")
		_ab(m3).set("_entry_delay", 0.0)
		m3.call("_ew_wake")
		_diag("mantar3", m3)
		await _film("mantar_spor", base + Vector2(85, -8), Vector2(260, 140), 2.2)
	if _want("mantar_filiz"):
		await _reset(base)
		var m1: Node2D = _spawn("mantar1", base + Vector2(140, 0))
		await _wait(0.1)
		_ab(m1).set("_cd", 0.0)
		m1.call("_ew_wake")
		_diag("mantar1", m1)
		await _film("mantar_filiz", base + Vector2(140, -8), Vector2(220, 140), 2.4)
	if _want("fare_kosu"):
		await _reset(base)
		var rats: Array = []
		for i in 4:
			rats.append(_spawn("rat2", base + Vector2(230, 0) + Vector2.from_angle(float(i) / 4.0 * TAU) * 22.0))
		await _wait(0.1)
		for r in rats:
			_ab(r).set("_cd", 99.0)
			r.call("_ew_wake")
			r.call("_ew_wake")
		_ab(rats[0]).set("_cd", 0.0)
		rats[0].call("_ew_wake")
		_diag("rat2", rats[0])
		await _film("fare_kosu", base + Vector2(120, -8), Vector2(320, 160), 2.6)
	_gm.set("game_time", 2.5 * float(_spawner.get("tier_duration")))
	for kind in ["halka", "akin", "duvar"]:
		var clip: String = "kusatma_" + kind
		if not _want(clip):
			continue
		await _reset(base)
		if _hud:
			_hud.visible = true
		var ok: bool = bool((_spawner.get("_siege") as Object).call("start", kind, 3, _player))
		print("SIEGE ", kind, " ok=", ok)
		if not ok and kind == "akin":
			_diag_lane()
		if ok:
			await _wait(0.4)
			var mark: Node2D = null
			for ch in current_scene.get_children():
				var sc: Script = ch.get_script()
				if sc != null and sc.resource_path == "res://scripts/siege_mark.gd":
					mark = ch
					break
			if mark != null:
				var tmp_cam: Vector2 = _player.global_position
				print("MARK at ", mark.global_position, " dist=", mark.global_position.distance_to(tmp_cam))
			if kind == "akin":
				_watch_runners.call_deferred()
			await _film(clip, Vector2.ZERO, Vector2.ZERO, 6.5, 0.5)
		if _hud:
			_hud.visible = false
		_spawner.get("_siege").set("_queue", [])
		_spawner.get("_siege").set("_runners", [])
	if _want("kusatma_isaret"):
		await _reset(base)
		var tree: SceneTree = self
		var ab_script: GDScript = load("res://scripts/enemy_abilities.gd")
		var sea: Vector2 = base + Vector2(90, 0)
		ab_script.spawn_world_fx(tree, "siege_mark", sea, {"warn": 1.7, "style": "sea"}, false)
		ab_script.spawn_world_fx(tree, "siege_mark", sea + Vector2(-180, 0), {"warn": 1.7, "style": "forest"}, false)
		ab_script.spawn_world_fx(tree, "siege_mark", sea + Vector2(-90, 60), {"warn": 1.7, "style": "forest", "snow": true}, false)
		await _film("kusatma_isaret", base + Vector2(0, 25), Vector2(320, 150), 2.3)
	print("BITTI")
	quit()
