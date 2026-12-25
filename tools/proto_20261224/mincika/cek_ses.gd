extends SceneTree


const CROP := Vector2i(680, 600)
var STYLES: Array = Array(OS.get_environment("MK_STYLES").split(",")).map(func(x): return "" if x == "0" else x)
var _dir: String = OS.get_environment("BE_DIR")
var _cid: int = int(OS.get_environment("MK_CHAR"))
var _p: Node2D = null
var _buf: Array = []
var _tag := ""
var _t0 := 0
var _last := -100
var _rec := false
var _slimes: Array = []
var _n := 0
var _k: Node = null
var _w: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _fr(sec: float) -> void:
	for i in int(sec * 60.0):
		paused = false
		if _w != null and is_instance_valid(_w):
			_w.set("_mincika_last_msec", Time.get_ticks_msec())
		await process_frame


func _spawn() -> void:
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var kinds := ["enemy_slime1", "enemy_iskelet1", "enemy_slime1"]
	for i in 9:
		var s: Node2D = (load("res://scenes/creatures/%s.tscn" % kinds[i % 3]) as PackedScene).instantiate()
		current_scene.add_child(s)
		var an: float = TAU * float(i) / 9.0 * 0.62 - 0.9 + 0.13 * float(i % 3)
		s.global_position = _p.global_position + Vector2.from_angle(an) * (105.0 + 22.0 * float(i % 3))
		s.set("speed", 48.0)
		s.set("max_health", 6000000.0)
		s.set("health", 6000000.0)
		s.set("damage", 0.0)
		_slimes.append(s)


func _run() -> void:
	await process_frame
	physics_interpolation = false
	DirAccess.make_dir_recursive_absolute(_dir)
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
	_p.global_position += Vector2(30, 60)
	await _wait(3.0)
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	await _wait(0.2)
	var home: Vector2 = _p.global_position
	var gm2: Node = root.get_node("GameManager")
	gm2.set("owned_weapons", [{"key": "mincika", "level": 1}])
	print("KY al ", _p.call("buy_weapon_copy", "mincika", 1))
	var w: Node = (_p.get("owned_weapon_nodes") as Array)[0]
	if OS.get_environment("MK_FINAL") == "1":
		w.call("set_enchant", {"id": "ayaklari_yerden", "ups": [0, 1, 2, 3], "final": true})
	for n: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		var res: String = (n as AudioStreamPlayer).stream.resource_path if (n as AudioStreamPlayer).stream != null else ""
		if (n as AudioStreamPlayer).playing:
			(n as AudioStreamPlayer).stop()
			print("KY sustur ", res)
	for l: Node in main.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var rig: Node2D = w.get("_mincika_rig")
	var snd: Node = rig.get("snd")
	snd.set("compensate", false)
	_w = w
	var ev: Array = []
	snd.set("on_play", func(kind: String, remain: float, _l: float, pitch: float) -> void:
		ev.append([Engine.get_process_frames(), kind, remain, pitch]))
	var start: int = Engine.get_process_frames()
	await _fr(2.5)
	_spawn()
	await _fr(8.0)
	var hizli: int = Engine.get_process_frames()
	w.set("fire_rate", float(w.get("fire_rate")) * 0.5)
	await _fr(4.0)
	var f := FileAccess.open(_dir.path_join("olay.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"start": start, "hizli": hizli, "end": Engine.get_process_frames(), "ev": ev}))
	f.close()
	print("KY olay=", ev.size(), " hiz=", w.call("_melee_effect_speed_scale"))
	print("BITTI")
	quit(0)
